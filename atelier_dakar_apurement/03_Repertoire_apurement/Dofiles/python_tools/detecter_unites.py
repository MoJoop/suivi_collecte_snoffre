#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""detecter_unites.py — Inventaire des unités de saisie mentionnées dans les commentaires.

Problème : certaines valeurs monétaires ont été saisies en milliers, millions
ou milliards (pas en FCFA bruts). Le commentaire de l'enquêteur l'indique
parfois explicitement ("2966533115 millions", "milliards", etc.).

Ce script :
1. Parcourt interview__comments.dta
2. Détecte les commentaires mentionnant une unité (millier/million/milliard)
3. Croise avec la valeur saisie pour chaque (interview, variable)
4. Compare à la distribution générale de la variable (p10, p50, p90)
5. Propose un coefficient multiplicateur plausible (×1, ×1e3, ×1e6, ×1e9)
6. Produit Rapports/Retour_terrain/unites_a_corriger.xlsx pour validation humaine

**Sortie stricte pour validation** : aucune correction n'est appliquée
automatiquement. L'utilisateur valide le coefficient pour chaque ligne et
peut ensuite relancer `appliquer_unites.py` (à venir).
"""
from __future__ import annotations

import re
import sys
from datetime import datetime
from pathlib import Path

import numpy as np
import pandas as pd
from openpyxl.styles import Alignment, Font, PatternFill
from openpyxl.utils import get_column_letter

try:
    sys.stdout.reconfigure(encoding="utf-8")
except Exception:
    pass

ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = ROOT / "OffreServiceFinSN2_3_STATA_All_20260419T1615Z"
OUT_DIR = ROOT / "Rapports" / "Retour_terrain"
OUT_DIR.mkdir(parents=True, exist_ok=True)

UNITE_PATTERNS = {
    "milliard": (r"\bmilliard", 1_000_000_000),
    "million":  (r"\bmillion(?!.*milliard)", 1_000_000),   # « million » sans « milliard »
    "millier":  (r"\b(millier|mille\b|en\s*mille\b)", 1_000),
    "fcfa":     (r"\bFCFA\b|\bCFA\b|\bF\s*CFA", 1),
}

# Benchmarks plausibles par variable (ordre de grandeur attendu en FCFA)
# Source : moyennes observées dans la base + benchmarks sectoriels UEMOA
BENCH = {
    "s01aq26a": ("Capital total", 1e6, 1e12),       # de 1 M à 1 T
    "s01aq26b": ("Capital nat. État", 0, 1e12),
    "s01aq26c": ("Capital nat. privés", 0, 1e12),
    "s01aq26d": ("Capital non-nat. État", 0, 1e12),
    "s01aq26e": ("Capital non-nat. privés", 0, 1e12),
    "s02aq02_1a": ("Dépôts épargne", 0, 2e12),
    "s02aq02_1b": ("Dépôts courants", 0, 2e12),
    "s02aq02_1c": ("Dépôts terme", 0, 2e12),
    "s02aq02_1d": ("Dépôts autre 1", 0, 2e12),
    "s02aq02_1e": ("Dépôts autre 2", 0, 2e12),
    "s02aq02_1f": ("Total dépôts", 0, 3e12),
    "s02aq03_9a": ("Crédits totaux 2023", 0, 3e12),
    "s02aq03_9b": ("Crédits totaux 2024", 0, 3e12),
}


def log(m: str) -> None:
    print(f"[{datetime.now().strftime('%H:%M:%S')}] {m}")


def detect_unite(comment: str) -> tuple[str | None, int | None]:
    if not isinstance(comment, str):
        return None, None
    c_low = comment.lower()
    for nom, (pat, coef) in UNITE_PATTERNS.items():
        if re.search(pat, c_low):
            return nom, coef
    return None, None


def charger_main_valeurs() -> tuple[pd.DataFrame, pd.DataFrame]:
    """Charge la base principale (valeurs par interview × variable, large)."""
    main = pd.read_stata(DATA_DIR / "OffreServiceFinSN2.dta", convert_categoricals=False)
    # On ne garde que les colonnes candidates à un problème d'unité
    candidats = [c for c in main.columns
                 if pd.api.types.is_numeric_dtype(main[c])
                 and (c.startswith("s01aq26") or c.startswith("s02aq02_1")
                      or c.startswith("s02aq03_") or c.startswith("s02bq"))]
    long = main.melt(id_vars=["interview__key"],
                      value_vars=candidats,
                      var_name="variable", value_name="valeur_saisie")
    long = long.dropna(subset=["valeur_saisie"])
    return main, long


def charger_rosters() -> pd.DataFrame:
    """Mélange toutes les valeurs numériques de tous les rosters en un format long."""
    parts = []
    skip = {"OffreServiceFinSN2.dta", "interview__diagnostics.dta",
            "interview__comments.dta", "interview__actions.dta",
            "interview__errors.dta", "assignment__actions.dta"}
    for p in sorted(DATA_DIR.glob("*.dta")):
        if p.name in skip:
            continue
        try:
            df = pd.read_stata(p, convert_categoricals=False)
        except Exception:
            continue
        num_cols = [c for c in df.columns if pd.api.types.is_numeric_dtype(df[c])
                    and not c.endswith("__id")]
        if "interview__key" not in df.columns or not num_cols:
            continue
        sub = df.melt(id_vars=["interview__key"],
                      value_vars=num_cols,
                      var_name="variable", value_name="valeur_saisie")
        sub["fichier_source"] = p.name
        parts.append(sub.dropna(subset=["valeur_saisie"]))
    if not parts:
        return pd.DataFrame()
    return pd.concat(parts, ignore_index=True)


def proposer_coef(valeur: float, unite_coef: int, bench: tuple[float, float] | None) -> tuple[int, str]:
    """Propose un coefficient à appliquer : soit 1 (valeur déjà correcte) soit
    l'unité annoncée par le commentaire (si ça remet dans le benchmark), soit
    une autre puissance de 10 à valider."""
    if bench is None:
        return unite_coef, "Pas de benchmark — coefficient du commentaire retenu par défaut"
    low, high = bench
    if low <= valeur <= high:
        return 1, "Valeur brute déjà dans le benchmark — coefficient 1 suggéré"
    # Essayer le coefficient du commentaire
    if low <= valeur * unite_coef <= high:
        return unite_coef, f"Valeur × {unite_coef:,} remet dans le benchmark"
    # Tester 1e3, 1e6, 1e9
    for c in (1_000, 1_000_000, 1_000_000_000):
        if c == unite_coef:
            continue
        if low <= valeur * c <= high:
            return c, f"Valeur × {c:,} remet dans le benchmark (diffère du commentaire)"
    return unite_coef, "Ni brute ni × commentaire dans benchmark — validation humaine requise"


def main() -> None:
    log(f"Chargement des commentaires depuis {DATA_DIR}")
    comments = pd.read_stata(DATA_DIR / "interview__comments.dta",
                              convert_categoricals=False)
    log(f"  {len(comments)} commentaires")

    # Filtrer sur mentions d'unités
    comments["_unite"], comments["_coef"] = zip(*comments["comment"].apply(detect_unite))
    units = comments[comments["_unite"].notna()].copy()
    log(f"  → {len(units)} commentaires mentionnent une unité ({units['_unite'].value_counts().to_dict()})")

    # Charger les valeurs de la base (main + rosters)
    log("Chargement des valeurs numériques (main + rosters)…")
    main, long_main = charger_main_valeurs()
    long_ros = charger_rosters()
    log(f"  main long : {len(long_main):,} · rosters long : {len(long_ros):,}")

    all_long = pd.concat([
        long_main.assign(fichier_source="OffreServiceFinSN2.dta"),
        long_ros,
    ], ignore_index=True)

    # Enrichir avec diag pour responsible
    diag = pd.read_stata(DATA_DIR / "interview__diagnostics.dta",
                          convert_categoricals=False)
    diag_keep = ["interview__key"] + [c for c in ("responsible", "supervisor")
                                         if c in diag.columns]
    # Enrichir avec s01aq02 (nom institution) du fichier principal
    nom_inst = main[["interview__key", "s01aq02", "s01aq01"]]

    # Jointure unités × valeurs
    merged = units.merge(
        all_long, on=["interview__key", "variable"], how="left", suffixes=("", "_val"))
    merged = merged.merge(diag[diag_keep], on="interview__key", how="left")
    merged = merged.merge(nom_inst, on="interview__key", how="left")

    # Distribution observée par variable (p10/p50/p90) à titre indicatif
    dist = (all_long.groupby("variable")["valeur_saisie"]
            .agg(["count", "min",
                  lambda s: s.quantile(0.1),
                  "median",
                  lambda s: s.quantile(0.9),
                  "max"]))
    dist.columns = ["n", "min_obs", "p10_obs", "median_obs", "p90_obs", "max_obs"]
    dist = dist.reset_index()
    merged = merged.merge(dist, on="variable", how="left")

    # Proposer un coefficient
    rows_out = []
    for _, r in merged.iterrows():
        v = r.get("valeur_saisie")
        if pd.isna(v):
            continue
        bench = BENCH.get(r["variable"])
        coef_propose, justif = proposer_coef(float(v), int(r["_coef"]), bench[1:3] if bench else None)
        rows_out.append({
            "interview__key": r["interview__key"],
            "responsible": r.get("responsible", ""),
            "nom_institution": r.get("s01aq02", ""),
            "type_institution": r.get("s01aq01", ""),
            "variable": r["variable"],
            "fichier_source": r.get("fichier_source", ""),
            "valeur_saisie": v,
            "commentaire_enqueteur": r["comment"],
            "unite_detectee": r["_unite"],
            "coef_suggere": coef_propose,
            "valeur_corrigee": v * coef_propose,
            "justification": justif,
            "median_obs_var": r.get("median_obs", np.nan),
            "p90_obs_var": r.get("p90_obs", np.nan),
            "decision_humaine": "",  # ← à remplir par l'utilisateur
            "coef_valide": "",        # ← 1, 1000, 1000000, 1000000000
        })
    out = pd.DataFrame(rows_out)
    log(f"  → {len(out)} lignes (interview × variable) croisées.")

    # Également : commentaires mentionnant une unité mais sans valeur dans la base
    sans_val = merged[merged["valeur_saisie"].isna()][
        ["interview__key", "variable", "comment", "_unite"]
    ].rename(columns={"_unite": "unite_detectee",
                       "comment": "commentaire_enqueteur"})

    # Écriture Excel
    ts = datetime.now().strftime("%Y%m%d_%H%M%S")
    out_xlsx = OUT_DIR / f"unites_a_corriger_{ts}.xlsx"

    with pd.ExcelWriter(out_xlsx, engine="openpyxl") as writer:
        # Synthèse
        synth = out.groupby(["variable", "unite_detectee"]).size().reset_index(name="n")
        synth.to_excel(writer, sheet_name="Synthèse", index=False)
        # Détail
        out.sort_values(["responsible", "nom_institution", "variable"]).to_excel(
            writer, sheet_name="À valider", index=False)
        # Sans valeur
        sans_val.to_excel(writer, sheet_name="Comments sans valeur", index=False)
        # Mise en forme entêtes
        for sh in writer.sheets.values():
            sh.freeze_panes = "A2"
            for c in range(1, sh.max_column + 1):
                cell = sh.cell(row=1, column=c)
                cell.font = Font(bold=True, color="FFFFFF")
                cell.fill = PatternFill(start_color="305496",
                                         end_color="305496", fill_type="solid")
                cell.alignment = Alignment(horizontal="center", wrap_text=True)
                sh.column_dimensions[get_column_letter(c)].width = 22

    log(f"✓ {out_xlsx}")
    # Dataout pour réutilisation
    out.to_csv(ROOT / "Dataout" / "unites_a_corriger.csv",
                index=False, encoding="utf-8-sig")
    log(f"✓ Dataout/unites_a_corriger.csv")

    # Synthèse textuelle
    print("\n=== Synthèse par variable ===")
    print(synth.to_string(index=False))


if __name__ == "__main__":
    main()
