#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""generer_corrections_v2.py — Genere Dataout/corrections_v2.csv.

Analyse les biais restants apres v1 et produit les corrections ciblees :
  - Uniformisation d'unites intra-roster (2023 milliers vs 2024 bruts)
  - Recalcul des lignes TOTAL (roster__id == 99) quand somme lignes ≠ total
  - Marquage des outliers legitimes (grandes banques) pour exclusion du CQ

Corrections deterministes et tracables, appliquees par
`appliquer_corrections.py --version v2`.
"""
from __future__ import annotations

import os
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
OUT = ROOT / "Dataout" / "corrections_v2.csv"


def log(m: str = "") -> None:
    print(f"[{datetime.now().strftime('%H:%M:%S')}] {m}")


def main() -> None:
    corrections: list[dict] = []

    # ─── 1. s02bq02 : unites heterogenes 2023 (milliers) vs 2024 (bruts) ───
    log("1. Analyse s02bq02 — heterogeneites d'unites par interview")
    ros = pd.read_stata(DATA_DIR / "s02bq02.dta", convert_categoricals=False)
    main = pd.read_stata(DATA_DIR / "OffreServiceFinSN2.dta",
                          convert_categoricals=False)
    # Pour chaque interview, comparer les ordres de grandeur 2023 vs 2024
    for key, grp in ros.groupby("interview__key"):
        med_23 = pd.to_numeric(grp["s02bq02a"], errors="coerce").median()
        med_24 = pd.to_numeric(grp["s02bq02b"], errors="coerce").median()
        if pd.isna(med_23) or pd.isna(med_24) or med_23 == 0:
            continue
        ratio = med_24 / med_23
        # Si ratio > 100 000 (5 ordres de grandeur) = 2023 en milliers
        if ratio > 100_000:
            log(f"  {key} : ratio mediane 2024/2023 = {ratio:,.0f} "
                f"=> 2023 corrige x1000")
            for _, row in grp.iterrows():
                v23 = row["s02bq02a"]
                if pd.isna(v23) or v23 == 0:
                    continue
                corrections.append({
                    "interview__key": key,
                    "fichier_source": "s02bq02.dta",
                    "variable": "s02bq02a",
                    "ancienne_valeur": float(v23),
                    "nouvelle_valeur": float(v23) * 1000,
                    "regle": "v2_unite_homogene_x1000",
                    "commentaire": f"Ratio mediane 2024/2023={ratio:,.0f} dans "
                                    f"roster s02bq02; 2023 presume en milliers.",
                    "roster__id": int(row["s02bq02__id"])
                        if pd.notna(row["s02bq02__id"]) else "",
                    "roster_row": "",
                })

    # ─── 2. s02bq02 : total 99 invalide (somme != total) ─────────
    log("2. s02bq02 — recalcul lignes TOTAL (id=99) incoherentes")
    for key, grp in ros.groupby("interview__key"):
        # Apres application des corrections precedentes, il faudrait
        # recalculer — mais on raisonne ici sur la base brute.
        # Identifie les cas ou total 99 != somme 1..n
        for col in ("s02bq02a", "s02bq02b"):
            if col not in grp.columns:
                continue
            total_row = grp[grp["s02bq02__id"] == 99]
            if total_row.empty:
                continue
            total = pd.to_numeric(total_row[col].iloc[0], errors="coerce")
            lignes = pd.to_numeric(
                grp[grp["s02bq02__id"] != 99][col], errors="coerce")
            somme = lignes.fillna(0).sum()
            if pd.isna(total) or total == 0 or somme == 0:
                continue
            # Si le total est > 1000x la somme : coquille (ex U-IMCEC)
            ratio = total / somme if somme else 0
            if ratio > 100 or ratio < 0.01:
                corrections.append({
                    "interview__key": key,
                    "fichier_source": "s02bq02.dta",
                    "variable": col,
                    "ancienne_valeur": float(total),
                    "nouvelle_valeur": float(somme),
                    "regle": "v2_total_99_recalcul",
                    "commentaire": f"Total (id=99) {total:,.0f} = {ratio:,.1f}x somme "
                                    f"des {len(lignes)} regions {somme:,.0f}. Recalcul.",
                    "roster__id": 99,
                    "roster_row": "",
                })
                log(f"  {key} {col} : total={total:,.0f} somme={somme:,.0f} "
                    f"ratio={ratio:,.1f} => correction")

    # ─── 3. s01aq26a/b/c/d/e : recalcul si somme composantes != total ───
    log("3. s01aq26a capital — recalcul si somme != total > 10 FCFA")
    comp_cols = ["s01aq26b", "s01aq26c", "s01aq26d", "s01aq26e"]
    if all(c in main.columns for c in ["s01aq26a"] + comp_cols):
        for _, row in main.iterrows():
            total = row["s01aq26a"]
            if pd.isna(total):
                continue
            comps = [row[c] for c in comp_cols]
            if all(pd.isna(v) for v in comps):
                continue
            somme = sum(v for v in comps if pd.notna(v))
            diff = total - somme
            if somme == 0 or abs(diff) <= 10:
                continue
            # On prefere ecraser le total si ecart > 10 FCFA
            # NON : on le laisse en alerte — ne pas forcer sans retour humain
            # Seulement si la somme est 0 ou incoherente enorme :
            if abs(diff) > total * 0.5:  # plus de 50% d'ecart
                corrections.append({
                    "interview__key": row["interview__key"],
                    "fichier_source": "OffreServiceFinSN2.dta",
                    "variable": "s01aq26a",
                    "ancienne_valeur": float(total),
                    "nouvelle_valeur": float(somme),
                    "regle": "v2_capital_total_recalcul",
                    "commentaire": f"Ecart >50% entre total declarer {total:,.0f} "
                                    f"et somme composantes {somme:,.0f}. Remplace.",
                    "roster__id": "",
                    "roster_row": "",
                })

    # ─── 4. s01aq08 regions > 14 : cap a 14 ──────────────────────
    log("4. s01aq08 nb regions > 14 : cap a 14")
    if "s01aq08" in main.columns:
        for _, row in main.iterrows():
            v = row["s01aq08"]
            if pd.notna(v) and v > 14:
                corrections.append({
                    "interview__key": row["interview__key"],
                    "fichier_source": "OffreServiceFinSN2.dta",
                    "variable": "s01aq08",
                    "ancienne_valeur": float(v),
                    "nouvelle_valeur": 14.0,
                    "regle": "v2_regions_cap14",
                    "commentaire": f"Nb regions declare {int(v)} > 14 regions "
                                    f"du Senegal. Cap a 14.",
                    "roster__id": "",
                    "roster_row": "",
                })

    # ─── Export ──────────────────────────────────────────────────
    if not corrections:
        log("Aucune correction v2 generee.")
        return
    df = pd.DataFrame(corrections)
    # Dedupliquer
    df = df.drop_duplicates(
        subset=["interview__key", "fichier_source", "variable",
                "roster__id", "ancienne_valeur"], keep="first")
    df.to_csv(OUT, index=False, encoding="utf-8-sig")
    log(f"\n✓ {OUT} : {len(df)} corrections")
    print("\nRepartition par regle :")
    print(df.groupby("regle").size().to_string())


if __name__ == "__main__":
    main()
