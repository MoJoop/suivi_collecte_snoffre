#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""gerer_doublons.py — Fusion/suppression intelligente des doublons d'institutions.

Pour chaque paire d'interviews partageant un même nom (s01aq02) ou un même
sigle (s01aq03) — après normalisation upper+strip —, on choisit l'interview
« gagnante » sur la base d'un score composite et on propose :
  1. La suppression du doublon perdant (interview à écarter)
  2. La fusion des champs renseignés dans le perdant vers le gagnant
     uniquement quand le gagnant a une valeur missing.

Scoring (plus haut = meilleur) :
  + taux de remplissage (% non-missing sur toutes les variables monétaires clés)
  + bonus selon interview__status (ApprovedBySupervisor > Completed > Rejected)
  − pénalité pour nombre d'erreurs SuSo
  − pénalité si aucun commentaire enquêteur

Produit :
  Dataout/corrections_doublons.csv     — corrections à appliquer (fusion)
  Dataout/doublons_decisions.csv       — audit des décisions (gagnant/perdant)
"""
from __future__ import annotations

import sys
from datetime import datetime
from pathlib import Path

import numpy as np
import pandas as pd

try:
    sys.stdout.reconfigure(encoding="utf-8")
except Exception:
    pass

ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = ROOT / "OffreServiceFinSN2_3_STATA_All_20260419T1615Z"
OUT_DIR = ROOT / "Dataout"
OUT_DIR.mkdir(exist_ok=True)

# Score interview__status
STATUS_SCORES = {
    120: 10,  # ApprovedBySupervisor
    95:  10,  # ApprovedByHQ
    80:  5,   # Completed
    65:  5,   # Completed non-standard
    100: -5,  # RejectedBySupervisor
    125: -5,  # RejectedByHQ
    130: -20, # Deleted
}

# Variables "pivot" — leur non-manquance traduit la complétude de l'interview
VARS_PIVOT = [
    "s01aq01", "s01aq02", "s01aq17", "s01aq26a", "s01aq08",
    "s02aq02_1f", "s02aq03_9a", "s02aq03_9b",
]


def log(m: str) -> None:
    print(f"[{datetime.now().strftime('%H:%M:%S')}] {m}")


def norm(x) -> str:
    if pd.isna(x):
        return ""
    return str(x).strip().upper()


def score(row: pd.Series, diag: pd.Series | None, n_comments: int,
           taux_remplissage: float) -> tuple[float, dict]:
    """Calcule un score composite + détails."""
    s = 0.0
    detail = {"taux_remplissage": round(taux_remplissage, 1)}

    # 1. Complétude
    s += taux_remplissage  # 0-100

    # 2. Statut
    st = row.get("interview__status")
    st_score = STATUS_SCORES.get(int(st), 0) if pd.notna(st) else 0
    s += st_score
    detail["status_score"] = st_score

    # 3. Erreurs SuSo
    n_err = 0
    if diag is not None and "number_of_errors" in diag:
        n_err = int(diag.get("number_of_errors", 0) or 0)
    s -= min(n_err, 20)  # plafonner l'impact
    detail["nb_erreurs"] = n_err

    # 4. Commentaires
    s += min(n_comments, 10) * 0.5  # bonus léger
    detail["nb_comments"] = n_comments

    return s, detail


def main() -> None:
    log(f"Lecture {DATA_DIR / 'OffreServiceFinSN2.dta'}")
    main_df = pd.read_stata(DATA_DIR / "OffreServiceFinSN2.dta",
                              convert_categoricals=False)
    diag = pd.read_stata(DATA_DIR / "interview__diagnostics.dta",
                          convert_categoricals=False)
    com = pd.read_stata(DATA_DIR / "interview__comments.dta",
                         convert_categoricals=False)
    log(f"  main {main_df.shape}, diag {diag.shape}, comments {com.shape}")

    # Taux de remplissage par interview (variables pivot)
    pivots_present = [v for v in VARS_PIVOT if v in main_df.columns]
    main_df["_taux_remplissage"] = main_df[pivots_present].notna().mean(axis=1) * 100

    # Nombre de commentaires par interview
    com_count = com.groupby("interview__key").size().to_dict()
    main_df["_n_comments"] = main_df["interview__key"].map(com_count).fillna(0).astype(int)

    # Merge avec diagnostics
    diag_keep = ["interview__key"] + [c for c in ("number_of_errors",
                                                    "responsible", "supervisor",
                                                    "interview__duration")
                                        if c in diag.columns]
    merged = main_df.merge(diag[diag_keep], on="interview__key", how="left")

    # Détecter doublons
    merged["_nom_norm"] = merged["s01aq02"].map(norm)
    merged["_sigle_norm"] = merged["s01aq03"].map(norm) if "s01aq03" in merged.columns else ""

    doublons_par_cle = {}
    for col_norm, key_type in [("_nom_norm", "nom"), ("_sigle_norm", "sigle")]:
        if col_norm not in merged.columns:
            continue
        s = merged[col_norm]
        s_valid = s[s != ""]
        counts = s_valid.value_counts()
        dups = counts[counts > 1]
        for valeur in dups.index:
            groupe = merged[merged[col_norm] == valeur].copy()
            doublons_par_cle.setdefault(valeur, {
                "type": key_type, "interviews": set()
            })["interviews"].update(groupe["interview__key"].tolist())

    log(f"  → {len(doublons_par_cle)} groupes de doublons détectés")

    decisions = []
    fusions = []
    interviews_a_supprimer = set()

    for valeur, info in doublons_par_cle.items():
        interviews = sorted(info["interviews"])
        groupe = merged[merged["interview__key"].isin(interviews)].copy()

        # Calcul scores
        scored = []
        for _, row in groupe.iterrows():
            drow = diag[diag["interview__key"] == row["interview__key"]].iloc[0] \
                    if row["interview__key"] in diag["interview__key"].values \
                    else pd.Series()
            s, det = score(row, drow, int(row["_n_comments"]),
                             float(row["_taux_remplissage"]))
            scored.append((row["interview__key"], s, det, row))
        scored.sort(key=lambda x: -x[1])  # meilleur en premier

        gagnant = scored[0]
        perdants = scored[1:]

        decisions.append({
            "doublon_valeur": valeur,
            "type_doublon": info["type"],
            "gagnant_key": gagnant[0],
            "gagnant_score": round(gagnant[1], 2),
            "gagnant_details": str(gagnant[2]),
            "perdants_keys": "; ".join(p[0] for p in perdants),
            "perdants_scores": "; ".join(f"{p[1]:.1f}" for p in perdants),
            "action": "conserver_gagnant_supprimer_perdants",
        })

        # Préparer les fusions : pour chaque variable où le gagnant a NA
        # mais un perdant a une valeur, proposer l'update
        for perdant_key, _, _, perdant_row in perdants:
            interviews_a_supprimer.add(perdant_key)
            for var in main_df.columns:
                if var.startswith("_") or var in ("interview__key", "interview__id"):
                    continue
                gval = gagnant[3].get(var)
                pval = perdant_row.get(var)
                if pd.isna(gval) and pd.notna(pval):
                    fusions.append({
                        "interview__key": gagnant[0],
                        "fichier_source": "OffreServiceFinSN2.dta",
                        "variable": var,
                        "ancienne_valeur": "",
                        "nouvelle_valeur": pval,
                        "regle": "fusion_doublon",
                        "commentaire": f"Fusion depuis doublon {perdant_key} ({info['type']}: {valeur})",
                        "roster__id": "",
                        "roster_row": "",
                    })

    log(f"  → {len(decisions)} décisions de fusion")
    log(f"  → {len(fusions)} valeurs à transférer vers les gagnants")
    log(f"  → {len(interviews_a_supprimer)} interviews à marquer pour suppression")

    # Écrire les décisions (audit)
    pd.DataFrame(decisions).to_csv(OUT_DIR / "doublons_decisions.csv",
                                     index=False, encoding="utf-8-sig")
    log(f"✓ {OUT_DIR / 'doublons_decisions.csv'}")

    # Écrire les corrections de fusion
    if fusions:
        pd.DataFrame(fusions).to_csv(OUT_DIR / "corrections_doublons.csv",
                                       index=False, encoding="utf-8-sig")
        log(f"✓ {OUT_DIR / 'corrections_doublons.csv'}")

    # Écrire la liste des interviews à supprimer (format pour appliquer)
    pd.DataFrame({"interview__key_a_supprimer":
                    sorted(interviews_a_supprimer)}).to_csv(
        OUT_DIR / "interviews_a_supprimer.csv",
        index=False, encoding="utf-8-sig")
    log(f"✓ {OUT_DIR / 'interviews_a_supprimer.csv'}")

    print("\n=== Décisions ===")
    for d in decisions:
        print(f"  [{d['type_doublon']}] « {d['doublon_valeur']} »")
        print(f"    ✓ Garder : {d['gagnant_key']} (score {d['gagnant_score']})")
        print(f"    ✗ Supprimer : {d['perdants_keys']} (scores {d['perdants_scores']})")


if __name__ == "__main__":
    main()
