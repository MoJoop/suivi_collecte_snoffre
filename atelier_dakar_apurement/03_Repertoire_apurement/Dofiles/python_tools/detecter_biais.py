#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""detecter_biais.py — Detection systematique des biais / valeurs aberrantes.

Objectif : identifier les variables numeriques de la base dont les valeurs
sortent d'un benchmark raisonnable, pour alimenter un cycle d'apurement v2.

Trois sources de signaux :
  1. Plafond raisonnable explicite (taxonomie_points_acces.json) :
     valeur > plafond = alerte BIAIS_PLAFOND.
  2. Z-score inter-type d'institution > seuil (defaut 4) sur les montants
     monetaires : alerte BIAIS_ZSCORE.
  3. Ratio max/mediane > 1000 : alerte BIAIS_RATIO (dispersion extreme).

Produit :
  Dataout/biais_detectes.csv       toutes les alertes
  Dataout/biais_synthese.csv       aggregee par variable
  Rapports/Retour_terrain/biais_detectes.xlsx
"""
from __future__ import annotations

import json
import os
import re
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
DATA_DIR = Path(os.environ.get(
    "GDI_DATA_DIR", str(ROOT / "Dataout" / "base_corrigee_v1")))
OUT_DIR = ROOT / "Dataout"
XLSX_DIR = ROOT / "Rapports" / "Retour_terrain"
OUT_DIR.mkdir(exist_ok=True)
XLSX_DIR.mkdir(parents=True, exist_ok=True)
TAX_PATH = ROOT / "Programmes" / "taxonomie_points_acces.json"

INST_LABELS = {1: "Banque", 2: "IMF", 3: "Poste", 4: "Tresor",
                5: "Assurance", 6: "EME", 7: "AMF-UEMOA",
                8: "FdG", 9: "Credit-bail", 10: "FN",
                11: "Caisse de retraites", 12: "Capital-risque"}

# Variables a scanner avec z-score (monetaires principales)
VAR_MONETAIRES = [
    ("OffreServiceFinSN2.dta", "s01aq26a", "Capital total"),
    ("OffreServiceFinSN2.dta", "s01aq26b", "Capital nat. Etat"),
    ("OffreServiceFinSN2.dta", "s01aq26c", "Capital nat. prives"),
    ("OffreServiceFinSN2.dta", "s01aq26d", "Capital non-nat. Etat"),
    ("OffreServiceFinSN2.dta", "s01aq26e", "Capital non-nat. prives"),
    ("OffreServiceFinSN2.dta", "s02aq02_1a", "Depots epargne"),
    ("OffreServiceFinSN2.dta", "s02aq02_1b", "Depots courants"),
    ("OffreServiceFinSN2.dta", "s02aq02_1c", "Depots terme"),
    ("OffreServiceFinSN2.dta", "s02aq02_1f", "Total depots"),
    ("s02aq03_9_R.dta", "s02aq03_9a", "Credits 2023"),
    ("s02aq03_9_R.dta", "s02aq03_9b", "Credits 2024"),
    ("s02bq02.dta", "s02bq02a", "Encours region 2023"),
    ("s02bq02.dta", "s02bq02b", "Encours region 2024"),
]

SEUIL_Z = 4.0
SEUIL_RATIO = 1000


def log(m: str = "") -> None:
    print(f"[{datetime.now().strftime('%H:%M:%S')}] {m}")


def charger_base() -> tuple[pd.DataFrame, dict[str, pd.DataFrame]]:
    main = pd.read_stata(DATA_DIR / "OffreServiceFinSN2.dta",
                          convert_categoricals=False)
    fichiers: dict[str, pd.DataFrame] = {
        "OffreServiceFinSN2.dta": main,
    }
    for p in DATA_DIR.glob("*.dta"):
        if p.name.startswith(("interview__", "assignment__")):
            continue
        if p.name in fichiers:
            continue
        try:
            fichiers[p.name] = pd.read_stata(p, convert_categoricals=False)
        except Exception:
            pass
    return main, fichiers


def main_fn() -> None:
    log(f"Lecture {DATA_DIR}")
    main_df, fichiers = charger_base()

    with TAX_PATH.open(encoding="utf-8") as f:
        tax = json.load(f)
    plafonds = {v: d for v, d in tax["localites_dta"].items()
                 if "plafond_raisonnable" in d}

    alertes = []

    # ─── 1. Plafonds raisonnables (localites) ─────────────────────
    log("=== 1. Plafonds raisonnables (s01bq01*) ===")
    loc = fichiers.get("localites.dta")
    if loc is not None and not loc.empty:
        keys_inst = main_df.set_index("interview__key")[
            ["s01aq01", "s01aq02", "s01aq03"]].to_dict("index")
        for var, info in plafonds.items():
            if var not in loc.columns:
                continue
            s = pd.to_numeric(loc[var], errors="coerce")
            mask = s > info["plafond_raisonnable"]
            n = int(mask.sum())
            if n == 0:
                continue
            log(f"  {var:<14} ({info['libelle']}) : {n} valeur(s) > {info['plafond_raisonnable']:,}")
            for _, row in loc[mask].iterrows():
                key = row["interview__key"]
                inst = keys_inst.get(key, {})
                alertes.append({
                    "type_alerte": "BIAIS_PLAFOND",
                    "fichier": "localites.dta",
                    "variable": var,
                    "libelle_variable": info["libelle"],
                    "categorie": info["categorie"],
                    "interview__key": key,
                    "sigle": inst.get("s01aq03", ""),
                    "institution": inst.get("s01aq02", ""),
                    "type_institution": INST_LABELS.get(
                        int(inst["s01aq01"]) if pd.notna(inst.get("s01aq01")) else -1, "?"),
                    "roster_id": row.get("s01bq01__id", ""),
                    "valeur": row[var],
                    "plafond_raisonnable": info["plafond_raisonnable"],
                    "ecart": row[var] - info["plafond_raisonnable"],
                    "suggestion": "Verifier si unite (x1000) ou duplication ligne",
                })

    # ─── 2. Z-score inter-type sur variables monetaires ───────────
    log("=== 2. Z-score par type d'institution ===")
    diag = pd.read_stata(DATA_DIR / "interview__diagnostics.dta",
                          convert_categoricals=False)
    resp_map = diag.set_index("interview__key")["responsible"].to_dict() \
        if "responsible" in diag.columns else {}
    idx_main = main_df.set_index("interview__key")

    for fichier, var, lbl in VAR_MONETAIRES:
        df = fichiers.get(fichier)
        if df is None or df.empty or var not in df.columns:
            continue
        # Fusionner avec main pour avoir s01aq01 (avec suffixe pour éviter collisions)
        main_meta = main_df[["interview__key", "s01aq01", "s01aq02", "s01aq03"]]
        if "s01aq01" in df.columns:
            merged = df.merge(main_meta, on="interview__key", how="left",
                               suffixes=("_drop", ""))
        else:
            merged = df.merge(main_meta, on="interview__key", how="left")
        if "s01aq01" not in merged.columns:
            continue
        n_alertes = 0
        for t_code, grp in merged.groupby("s01aq01", dropna=False):
            s = pd.to_numeric(grp[var], errors="coerce").dropna()
            s = s[s > 0]
            if len(s) < 5:
                continue
            mean, std = s.mean(), s.std(ddof=0)
            if std == 0 or pd.isna(std):
                continue
            # Detect outliers
            for _, row in grp.iterrows():
                v = row[var]
                if pd.isna(v) or v <= 0:
                    continue
                z = (v - mean) / std
                if abs(z) < SEUIL_Z:
                    continue
                alertes.append({
                    "type_alerte": "BIAIS_ZSCORE",
                    "fichier": fichier,
                    "variable": var,
                    "libelle_variable": lbl,
                    "categorie": "monetaire",
                    "interview__key": row["interview__key"],
                    "sigle": row.get("s01aq03", ""),
                    "institution": row.get("s01aq02", ""),
                    "type_institution": INST_LABELS.get(
                        int(t_code) if pd.notna(t_code) else -1, "?"),
                    "roster_id": "",
                    "valeur": v,
                    "plafond_raisonnable": f"moy~{mean:,.0f} (z={z:+.1f})",
                    "ecart": v - mean,
                    "suggestion": "Verifier unite de saisie ou saisie exceptionnelle",
                })
                n_alertes += 1
        if n_alertes:
            log(f"  {var:<14} ({lbl}) : {n_alertes} outlier(s) z > {SEUIL_Z}")

    # ─── 3. Ratio max / mediane ───────────────────────────────────
    log("=== 3. Ratio max / mediane ===")
    for fichier, var, lbl in VAR_MONETAIRES:
        df = fichiers.get(fichier)
        if df is None or df.empty or var not in df.columns:
            continue
        s = pd.to_numeric(df[var], errors="coerce")
        s = s[s > 0].dropna()
        if len(s) < 5:
            continue
        med = s.median()
        mx = s.max()
        if med == 0 or pd.isna(med):
            continue
        ratio = mx / med
        if ratio > SEUIL_RATIO:
            log(f"  {var:<14} : ratio max/med = {ratio:,.0f} (med={med:,.0f}, max={mx:,.0f})")

    # ─── Export ───────────────────────────────────────────────────
    df_al = pd.DataFrame(alertes)
    if df_al.empty:
        log("Aucune alerte detectee.")
        return

    # Ajouter responsable
    df_al["responsable"] = df_al["interview__key"].map(resp_map).fillna("")

    out_csv = OUT_DIR / "biais_detectes.csv"
    df_al.to_csv(out_csv, index=False, encoding="utf-8-sig")
    log(f"✓ {out_csv} : {len(df_al)} alertes")

    # Synthese par variable
    synth = df_al.groupby(["fichier", "variable", "libelle_variable",
                            "type_alerte"]).size().reset_index(name="n")
    synth.to_csv(OUT_DIR / "biais_synthese.csv", index=False,
                  encoding="utf-8-sig")
    log(f"✓ {OUT_DIR / 'biais_synthese.csv'} : {len(synth)} lignes")
    print("\n" + synth.to_string(index=False))

    # Excel multi-onglets pour revue
    with pd.ExcelWriter(XLSX_DIR / "biais_detectes.xlsx",
                         engine="openpyxl") as writer:
        synth.to_excel(writer, sheet_name="Synthese", index=False)
        # Un onglet par variable touchee (limite 20)
        for (var, ), sub in df_al.groupby(["variable"]):
            sheet = str(var)[:31]
            sub.sort_values("valeur", ascending=False).to_excel(
                writer, sheet_name=sheet, index=False)
    log(f"✓ {XLSX_DIR / 'biais_detectes.xlsx'}")


if __name__ == "__main__":
    main_fn()
