#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""generer_requetes.py — Orchestrateur R01 -> R34 du CAHIER_DE_REQUETES.md.

Produit pour chaque requete :
  1. `requetes/requeteXX.do` (do-file Stata auditable)
  2. `Rapports/Requetes/<fichier>.xlsx` (sortie Excel directe, controle qualite)

Execution :
  python generer_requetes.py              # Toutes les requetes
  python generer_requetes.py --req R05    # Une seule
"""
from __future__ import annotations

import argparse
import re
import sys
from datetime import datetime
from pathlib import Path

import numpy as np
import pandas as pd

sys.path.insert(0, str(Path(__file__).resolve().parent))
from requete_lib import (
    INST_LABELS, base_identite, load, log, ecrire_excel,
    onglets_par_type, ajouter_pdm_rang, emettre_do,
)


# ─────────────────────────────────────────────────────────────────────
# Helper : reconciliation generique (requete pattern)
# ─────────────────────────────────────────────────────────────────────
def colonnes_finales(df: pd.DataFrame, val_cols: list[str],
                     with_pdm: bool = True) -> pd.DataFrame:
    base = base_identite()
    out = df.merge(base, left_on="interview__key", right_on="Interview_Key",
                   how="left")
    # Ordre cible
    first = ["Interview_Key", "Sigle", "Institution", "Responsable",
             "s01aq01", "Type"]
    first = [c for c in first if c in out.columns]
    rest = [c for c in val_cols if c in out.columns]
    out = out[first + rest + [c for c in out.columns
                                 if c not in first + rest + ["interview__key"]]]
    if with_pdm and val_cols:
        main_val = val_cols[0]
        if main_val in out.columns:
            out = ajouter_pdm_rang(out, main_val)
    return out


# ─────────────────────────────────────────────────────────────────────
# REQUETES
# ─────────────────────────────────────────────────────────────────────
def r02_reseaux_distribution() -> None:
    log("R02 — Reseaux de distribution par institution (taxonomie metier)")
    loc = load("localites.dta")
    if loc.empty:
        log("  (pas de donnees)")
        return
    base = base_identite()

    # Taxonomie : separer points physiques / equipements / instruments
    TAX = {
        "s01bq01b": ("Agences", "physique"),
        "s01bq01c": ("Points_Express_Agents", "physique"),
        "s01bq01d": ("Caisses_Guichets", "physique"),
        "s01bq01i": ("Maisons_PME", "physique"),
        "s01bq01l": ("Autres_Points", "physique"),
        "s01bq01e": ("GAB_DAB", "equipement"),
        "s01bq01f": ("TPE", "equipement"),
        "s01bq01g": ("Cartes_Bancaires_Actives", "instrument"),
        "s01bq01h": ("Comptes_PME_Electronique", "instrument"),
        "s01bq01j": ("Mobile_Accepteurs_Agents_EME", "instrument"),
        "s01bq01k": ("Sites_Internet_Accepteurs", "instrument"),
    }
    cols_src = [c for c in TAX if c in loc.columns]
    mapping = {c: TAX[c][0] for c in cols_src}

    # Agregation par institution (1 ligne par interview)
    agg = loc.groupby("interview__key")[cols_src]\
             .sum(min_count=1).reset_index().rename(columns=mapping)

    # Totaux par categorie metier (pas de total global heterogene)
    grp_phys = [mapping[c] for c in cols_src if TAX[c][1] == "physique"]
    grp_equi = [mapping[c] for c in cols_src if TAX[c][1] == "equipement"]
    grp_inst = [mapping[c] for c in cols_src if TAX[c][1] == "instrument"]
    if grp_phys:
        agg["Total_Points_Physiques"] = agg[grp_phys].fillna(0).sum(axis=1)
    if grp_equi:
        agg["Total_Equipements"] = agg[grp_equi].fillna(0).sum(axis=1)
    if grp_inst:
        agg["Total_Instruments_Digitaux"] = agg[grp_inst].fillna(0).sum(axis=1)

    totaux_cat = [c for c in ("Total_Points_Physiques",
                                "Total_Equipements",
                                "Total_Instruments_Digitaux")
                   if c in agg.columns]
    t1 = colonnes_finales(agg, totaux_cat + list(mapping.values()))

    # Onglet 2 : detail par region
    reg_col = "s01bq01__id" if "s01bq01__id" in loc.columns else None
    if reg_col:
        det = loc.groupby(["interview__key", reg_col])[cols_src]\
                 .sum(min_count=1).reset_index().rename(columns=mapping)
        det = det.merge(
            base[["Interview_Key", "Sigle", "Institution", "Responsable",
                   "s01aq01", "Type"]],
            left_on="interview__key", right_on="Interview_Key", how="left")
        det = det.rename(columns={reg_col: "Region_ID"})
        det = det.drop(columns=["interview__key"])
    else:
        det = pd.DataFrame()

    onglets = {}
    # Note sur la taxonomie en premiere feuille
    onglets["_Taxonomie"] = pd.DataFrame([
        {"Colonne": c, "Libelle": mapping[c], "Categorie": TAX[c][1]}
        for c in cols_src
    ])
    onglets.update(onglets_par_type(t1, inclure_global=True))
    if not det.empty:
        onglets["Detail_Region"] = det
    ecrire_excel("Reseaux_Distribution_SN.xlsx", onglets)

    emettre_do(2, "Reseaux de distribution par institution et par region",
               """
* Agregation par institution
collapse (sum) s01bq01b s01bq01c s01bq01d s01bq01e s01bq01f ///
               s01bq01g s01bq01h s01bq01i s01bq01j s01bq01k s01bq01l, ///
         by(interview__key s01aq01 s01aq02 s01aq03)

gen Total_Points_Physiques = s01bq01b + s01bq01c + s01bq01d + s01bq01i + s01bq01l
gen Total_Equipements      = s01bq01e + s01bq01f
gen Total_Instruments_Digitaux = s01bq01g + s01bq01h + s01bq01j + s01bq01k

label var s01bq01b "Agences"
label var s01bq01c "Points express / Agents"
label var s01bq01d "Caisses / Guichets"
label var s01bq01e "GAB / DAB"
label var s01bq01f "TPE"
label var s01bq01g "Cartes bancaires actives"
label var s01bq01h "Comptes PME electronique"
label var s01bq01i "Maisons PME"
label var s01bq01j "Mobile accepteurs / Agents EME"
label var s01bq01k "Sites internet accepteurs"
label var s01bq01l "Autres points"
""",
               "Reseaux_Distribution_SN.xlsx",
               source_dta="localites.dta",
               vars_valeur=["Total_Points_Physiques"],
               avec_pdm=True)


def r03_profil_personnel() -> None:
    log("R03 — Profil du personnel")
    ros = load("s01aq27a.dta")
    main = load("OffreServiceFinSN2.dta")
    if ros.empty:
        log("  (pas de donnees)")
        return
    # 1 = Cadre, 2 = Non cadre, 3 = <35 cadre, 4 = <35 non cadre
    labels_cat = {1: "Cadre", 2: "Non_cadre",
                   3: "Jeune_cadre", 4: "Jeune_non_cadre"}
    pivot = ros.pivot_table(
        index="interview__key", columns="s01aq27a__id",
        values=["s01aq27aa", "s01aq27ab", "s01aq27ac"],
        aggfunc="sum",
    )
    pivot.columns = [
        f"{labels_cat.get(int(cat), cat)}_{ {'s01aq27aa':'H','s01aq27ab':'F','s01aq27ac':'T'}[var] }"
        for var, cat in pivot.columns
    ]
    pivot = pivot.reset_index()
    # Totaux
    h_cols = [c for c in pivot.columns if c.endswith("_H")]
    f_cols = [c for c in pivot.columns if c.endswith("_F")]
    t_cols = [c for c in pivot.columns if c.endswith("_T")]
    pivot["Total_Hommes"] = pivot[h_cols].fillna(0).sum(axis=1)
    pivot["Total_Femmes"] = pivot[f_cols].fillna(0).sum(axis=1)
    pivot["Total_Effectif"] = pivot[t_cols].fillna(0).sum(axis=1)
    pivot["Taux_Feminisation"] = np.where(
        pivot["Total_Effectif"] > 0,
        100 * pivot["Total_Femmes"] / pivot["Total_Effectif"], np.nan).round(1)

    cadres = pivot.get("Cadre_T", 0).fillna(0) + pivot.get("Jeune_cadre_T", 0).fillna(0)
    pivot["Part_Cadres"] = np.where(
        pivot["Total_Effectif"] > 0,
        100 * cadres / pivot["Total_Effectif"], np.nan).round(1)
    jeunes = pivot.get("Jeune_cadre_T", 0).fillna(0) + pivot.get("Jeune_non_cadre_T", 0).fillna(0)
    pivot["Part_Jeunes"] = np.where(
        pivot["Total_Effectif"] > 0,
        100 * jeunes / pivot["Total_Effectif"], np.nan).round(1)

    # Nationaux / Non nationaux depuis main
    if all(c in main.columns for c in ("s01aq27ba", "s01aq27bb")):
        pivot = pivot.merge(
            main[["interview__key", "s01aq27ba", "s01aq27bb"]],
            on="interview__key", how="left")
        pivot = pivot.rename(columns={"s01aq27ba": "Nationaux",
                                         "s01aq27bb": "Non_Nationaux"})
    merged = colonnes_finales(pivot, ["Total_Effectif"])
    ecrire_excel("Profil_Personnel_SN.xlsx",
                 onglets_par_type(merged, inclure_global=True))
    emettre_do(3, "Profil du personnel par institution",
               """
* Reshape : 1 ligne par interview, colonnes par categorie
collapse (sum) s01aq27aa s01aq27ab s01aq27ac, ///
         by(interview__key s01aq01 s01aq02 s01aq03 s01aq27a__id)

reshape wide s01aq27aa s01aq27ab s01aq27ac, i(interview__key) j(s01aq27a__id)

* Totaux
egen Total_Hommes  = rowtotal(s01aq27aa*)
egen Total_Femmes  = rowtotal(s01aq27ab*)
egen Total_Effectif = rowtotal(s01aq27ac*)

gen Taux_Feminisation = 100 * Total_Femmes / Total_Effectif if Total_Effectif > 0
format Taux_Feminisation %5.1f

* Merge Nationaux/Non-Nationaux
merge 1:1 interview__key using "$datain/OffreServiceFinSN2.dta", ///
    keepusing(s01aq27ba s01aq27bb) keep(master match) nogen
rename s01aq27ba Nationaux
rename s01aq27bb Non_Nationaux
""",
               "Profil_Personnel_SN.xlsx",
               source_dta="s01aq27a.dta",
               vars_valeur=["Total_Effectif"],
               avec_pdm=True)


def r04_forme_juridique() -> None:
    log("R04 — Forme juridique et appartenance a un groupe")
    main = load("OffreServiceFinSN2.dta")
    base = base_identite()
    # Tableau croise forme juridique x type
    if "s01aq21" not in main.columns:
        log("  s01aq21 absent")
        return
    labels_21 = {1: "Cooperative", 2: "SARL", 3: "SA",
                  4: "Association", 99: "Autre"}
    labels_22 = {1: "Sous-regional", 2: "International", 3: "Union-locale"}
    cols = [c for c in ("s01aq21", "s01aq21_autre", "s01aq22",
                         "s01aq22_oui", "s01aq23", "s01aq24", "s01aq25")
             if c in main.columns]
    sub = main[["interview__key"] + cols].copy()
    sub = sub.merge(base, left_on="interview__key", right_on="Interview_Key",
                     how="left")

    onglets = {"Detail_Institutions": sub[[
        "Interview_Key", "Sigle", "Institution", "Responsable", "Type"
    ] + cols]}

    # Tableau croise forme juridique x type
    if "s01aq21" in sub.columns and "Type" in sub.columns:
        cross = pd.crosstab(sub["Type"], sub["s01aq21"].map(
            lambda v: labels_21.get(int(v), f"Code {v}") if pd.notna(v) else "NR"),
            margins=True, margins_name="Total")
        onglets["Croise_Forme_x_Type"] = cross.reset_index()

    # Appartenance groupe
    if "s01aq22" in sub.columns:
        cross2 = pd.crosstab(sub["Type"], sub["s01aq22"].map(
            lambda v: {1: "Oui", 2: "Non"}.get(int(v), "NR") if pd.notna(v) else "NR"),
            margins=True, margins_name="Total")
        onglets["Appartenance_Groupe"] = cross2.reset_index()

    ecrire_excel("Caracteristiques_Institutions_SN.xlsx", onglets)
    emettre_do(4, "Forme juridique et appartenance a un groupe",
               """
* Tableau croise forme juridique x type institution
tab s01aq01 s01aq21, miss
* Appartenance a un groupe
tab s01aq01 s01aq22, miss
""",
               "Caracteristiques_Institutions_SN.xlsx",
               source_dta="OffreServiceFinSN2.dta",
               vars_valeur=[],
               avec_pdm=False)


def r05_capital() -> None:
    log("R05 — Structure du capital")
    main = load("OffreServiceFinSN2.dta")
    cols = ["s01aq26a", "s01aq26b", "s01aq26c", "s01aq26d", "s01aq26e"]
    cols = [c for c in cols if c in main.columns]
    if not cols:
        return
    sub = main[["interview__key"] + cols].copy().rename(columns={
        "s01aq26a": "Capital_Total",
        "s01aq26b": "Nat_Etat",
        "s01aq26c": "Nat_Prives",
        "s01aq26d": "NonNat_Etat",
        "s01aq26e": "NonNat_Prives",
    })
    for c in ("Nat_Etat", "Nat_Prives", "NonNat_Etat", "NonNat_Prives"):
        if c in sub.columns:
            sub[f"Part_{c}"] = np.where(
                sub["Capital_Total"] > 0,
                100 * sub[c].fillna(0) / sub["Capital_Total"],
                np.nan).round(2)
    sub["Somme_Composantes"] = sub[[c for c in
        ("Nat_Etat", "Nat_Prives", "NonNat_Etat", "NonNat_Prives")
        if c in sub.columns]].fillna(0).sum(axis=1)
    sub["Ecart_Total_Composantes"] = sub["Capital_Total"].fillna(0) - sub["Somme_Composantes"]

    merged = colonnes_finales(sub, ["Capital_Total"])
    ecrire_excel("Structure_Capital_SN.xlsx",
                 onglets_par_type(merged, inclure_global=True))
    emettre_do(5, "Structure du capital par institution",
               """
* Parts de chaque composante
gen Part_Nat_Etat       = 100 * s01aq26b / s01aq26a if s01aq26a > 0
gen Part_Nat_Prives     = 100 * s01aq26c / s01aq26a if s01aq26a > 0
gen Part_NonNat_Etat    = 100 * s01aq26d / s01aq26a if s01aq26a > 0
gen Part_NonNat_Prives  = 100 * s01aq26e / s01aq26a if s01aq26a > 0
format Part_* %5.1f

* Coherence : somme composantes vs total declare
egen Somme_Composantes = rowtotal(s01aq26b s01aq26c s01aq26d s01aq26e)
gen Ecart_Total_Composantes = s01aq26a - Somme_Composantes
format s01aq26* Somme_Composantes Ecart_Total_Composantes %20.0fc

rename s01aq26a Capital_Total
rename s01aq26b Nat_Etat
rename s01aq26c Nat_Prives
rename s01aq26d NonNat_Etat
rename s01aq26e NonNat_Prives
""",
               "Structure_Capital_SN.xlsx",
               source_dta="OffreServiceFinSN2.dta",
               vars_valeur=["Capital_Total"],
               avec_pdm=True)


# ─────────────────────────────────────────────────────────────────────
# Helper : requete roster generique
# ─────────────────────────────────────────────────────────────────────
def _filtre_stata(filtre_type: list[int] | None) -> str:
    if not filtre_type:
        return ""
    if len(filtre_type) == 1:
        return f"s01aq01 == {filtre_type[0]}"
    return f"inlist(s01aq01, {','.join(str(x) for x in filtre_type)})"


def requete_roster(numero: int, titre: str, fichier_xlsx: str,
                    rosters_info: list[tuple[str, str, list[str]]],
                    filtre_type: list[int] | None = None) -> None:
    """Requete generique sur un ou plusieurs rosters.
    Chaque element de rosters_info = (dta_name, nom_onglet, cols_a_conserver)."""
    log(f"R{numero:02d} — {titre}")
    onglets = {}
    base = base_identite()
    if filtre_type is not None:
        base = base[base["s01aq01"].isin(filtre_type)]

    for dta, sheet, cols in rosters_info:
        ros = load(dta)
        if ros.empty:
            continue
        # Filtrer par type
        if filtre_type is not None:
            keys = base["Interview_Key"].tolist()
            ros = ros[ros["interview__key"].isin(keys)]
            if ros.empty:
                continue
        keep = ["interview__key"] + [c for c in cols if c in ros.columns]
        idc = [c for c in ros.columns
               if c.endswith("__id") and c != "interview__id"]
        keep += [c for c in idc if c not in keep]
        ros2 = ros[keep].copy()
        merged = ros2.merge(base[["Interview_Key", "Sigle", "Institution",
                                     "Responsable", "s01aq01", "Type"]],
                              left_on="interview__key",
                              right_on="Interview_Key", how="left")
        merged = merged.drop(columns=["interview__key"], errors="ignore")
        # Ordre
        front = [c for c in ("Interview_Key", "Sigle", "Institution",
                               "Responsable", "Type") if c in merged.columns]
        rest = [c for c in merged.columns if c not in front
                and c != "s01aq01"]
        merged = merged[front + rest + (["s01aq01"] if "s01aq01" in merged.columns else [])]
        onglets[sheet] = merged

    if onglets:
        ecrire_excel(fichier_xlsx, onglets)
        # Emettre un .do pour chaque roster principal (on prend le 1er comme source principale)
        src = rosters_info[0][0]
        # Variables numeriques candidates PDM
        vals = [c for c in rosters_info[0][2]
                if c not in ("interview__key",) and not c.endswith("__id")]
        corps = f"""
* Multi-rosters — R{numero:02d}. On commence par {src}; pour chaque roster
* additionnel, relancer ce do-file en adaptant la variable source.
"""
        for rdta, rsheet, rcols in rosters_info[1:]:
            corps += f'\n* Autre roster a exploiter : {rdta} (onglet {rsheet})\n'
        emettre_do(numero, titre, corps, fichier_xlsx,
                    source_dta=src, vars_valeur=vals,
                    avec_pdm=bool(vals),
                    filtre_type=_filtre_stata(filtre_type))
    else:
        log(f"  (aucun roster exploitable pour R{numero:02d})")


# ─────────────────────────────────────────────────────────────────────
# R06-R15 : Banques/IMF/Poste/Tresor offre
# ─────────────────────────────────────────────────────────────────────
def r06_produits_epargne() -> None:
    log("R06 — Produits epargne et taux remuneration")
    main = load("OffreServiceFinSN2.dta")
    prod = load("typesProdDepots.dta")
    filtre = [1, 2, 3, 4]

    onglets = {}
    # Types de depots (choix multiple s02aq01_1__k)
    cols_multi = [c for c in main.columns
                   if re.match(r"^s02aq01_1__\d+$", c)]
    sub = main[main["s01aq01"].isin(filtre)][["interview__key", "s01aq01"] + cols_multi]
    if cols_multi:
        freq_rows = []
        for c in cols_multi:
            k = c.split("__")[-1]
            freq_rows.append({
                "Modalite": f"Code {k}",
                "Total_Coches": int((pd.to_numeric(sub[c], errors="coerce") == 1).sum()),
                "%": round(100 * (pd.to_numeric(sub[c], errors="coerce") == 1).mean(), 1)
                      if len(sub) else 0,
            })
        onglets["Frequence_Depots"] = pd.DataFrame(freq_rows)

    # Taux remuneration par segment (roster typesProdDepots)
    if not prod.empty:
        keys_filtre = main[main["s01aq01"].isin(filtre)]["interview__key"]
        prod_f = prod[prod["interview__key"].isin(keys_filtre)]
        # Stats par variable s02aq01_3a/b/c/d
        for col, lbl in [("s02aq01_3a", "Taux_Particuliers"),
                          ("s02aq01_3b", "Taux_PME"),
                          ("s02aq01_3c", "Taux_GE"),
                          ("s02aq01_3d", "Taux_Autres")]:
            if col not in prod_f.columns:
                continue
            s = pd.to_numeric(prod_f[col], errors="coerce").dropna()
            if s.empty:
                continue
            onglets.setdefault("Taux_Remuneration", pd.DataFrame({
                "Segment": [], "N": [], "Min": [], "Median": [],
                "Mean": [], "Max": []}))
            onglets["Taux_Remuneration"] = pd.concat([
                onglets["Taux_Remuneration"],
                pd.DataFrame([{
                    "Segment": lbl,
                    "N": len(s),
                    "Min": round(s.min(), 2),
                    "Median": round(s.median(), 2),
                    "Mean": round(s.mean(), 2),
                    "Max": round(s.max(), 2),
                }])], ignore_index=True)

        # Duree
        for col, lbl in [("s02aq01_2a", "Duree_Min_mois"),
                          ("s02aq01_2b", "Duree_Max_mois")]:
            if col not in prod_f.columns:
                continue
            s = pd.to_numeric(prod_f[col], errors="coerce").dropna()
            if s.empty:
                continue
            onglets.setdefault("Duree_Moyenne", pd.DataFrame())
            row = pd.DataFrame([{
                "Indicateur": lbl, "N": len(s),
                "Min": s.min(), "Median": s.median(),
                "Mean": round(s.mean(), 2), "Max": s.max(),
            }])
            onglets["Duree_Moyenne"] = pd.concat(
                [onglets["Duree_Moyenne"], row], ignore_index=True)

    if onglets:
        ecrire_excel("Produits_Epargne_Depots_SN.xlsx", onglets)
        emettre_do(6, "Produits epargne et taux remuneration",
                   """
* Stats taux remuneration par segment
summarize s02aq01_3a s02aq01_3b s02aq01_3c s02aq01_3d, detail
* Stats durees
summarize s02aq01_2a s02aq01_2b, detail
""",
                   "Produits_Epargne_Depots_SN.xlsx",
                   source_dta="typesProdDepots.dta",
                   vars_valeur=[],
                   avec_pdm=False,
                   filtre_type="inlist(s01aq01, 1, 2, 3, 4)")


def r07_offre_credit() -> None:
    log("R07 — Offre de credit : types, taux et conditions")
    main = load("OffreServiceFinSN2.dta")
    filtre = [1, 2, 3, 4]
    base = main[main["s01aq01"].isin(filtre)]

    onglets = {}
    # Taux interet moyens
    rows = []
    for col, lbl in [("s02aq03_0a", "Taux_Particuliers"),
                      ("s02aq03_0b", "Taux_PME"),
                      ("s02aq03_0c", "Taux_GE")]:
        if col not in base.columns:
            continue
        s = pd.to_numeric(base[col], errors="coerce").dropna()
        if s.empty:
            continue
        rows.append({"Segment": lbl, "N": len(s),
                     "Min": round(s.min(), 2),
                     "Median": round(s.median(), 2),
                     "Mean": round(s.mean(), 2),
                     "Max": round(s.max(), 2)})
    if rows:
        onglets["Taux_Interet"] = pd.DataFrame(rows)

    # Duree credit
    rows = []
    for col, lbl in [("s02aq03_27", "Duree_Min_mois"),
                      ("s02aq03_28", "Duree_Max_mois")]:
        if col not in base.columns:
            continue
        s = pd.to_numeric(base[col], errors="coerce").dropna()
        if s.empty:
            continue
        rows.append({"Indicateur": lbl, "N": len(s),
                     "Min": s.min(), "Median": s.median(),
                     "Mean": round(s.mean(), 2), "Max": s.max()})
    if rows:
        onglets["Duree_Credit"] = pd.DataFrame(rows)

    # Types credits offerts (choix multiple s02aq01_4__k)
    cols_multi = [c for c in base.columns
                   if re.match(r"^s02aq01_4__\d+$", c)]
    if cols_multi:
        rows = []
        for c in cols_multi:
            k = c.split("__")[-1]
            n = int((pd.to_numeric(base[c], errors="coerce") == 1).sum())
            rows.append({"Modalite": f"Code {k}",
                         "Total_Coches": n,
                         "%": round(100 * n / len(base), 1) if len(base) else 0})
        onglets["Types_Credits"] = pd.DataFrame(rows)

    # Credits par secteur 2023 vs 2024 (roster s02aq03_9_R)
    ros = load("s02aq03_9_R.dta")
    if not ros.empty:
        keys = base["interview__key"]
        sub = ros[ros["interview__key"].isin(keys)]
        agg = sub.groupby("s02aq03_9_R__id").agg(
            N_interviews=("interview__key", "nunique"),
            Total_2023=("s02aq03_9a", "sum"),
            Total_2024=("s02aq03_9b", "sum"),
        ).reset_index()
        agg["Croissance_%"] = np.where(
            agg["Total_2023"] > 0,
            100 * (agg["Total_2024"] - agg["Total_2023"]) / agg["Total_2023"],
            np.nan).round(1)
        onglets["Credits_par_Secteur"] = agg

    if onglets:
        ecrire_excel("Offre_Credit_SN.xlsx", onglets)
        emettre_do(7, "Offre de credit : types, taux et conditions",
                   """
* Taux d'interet par segment
summarize s02aq03_0a s02aq03_0b s02aq03_0c, detail
* Duree credits
summarize s02aq03_27 s02aq03_28, detail
""",
                   "Offre_Credit_SN.xlsx",
                   source_dta="OffreServiceFinSN2.dta",
                   vars_valeur=[],
                   avec_pdm=False,
                   filtre_type="inlist(s01aq01, 1, 2, 3, 4)")


def r08_credits_specifiques() -> None:
    log("R08 — Credits specifiques (Femmes, Jeunes, PME, Verts)")
    main = load("OffreServiceFinSN2.dta")
    filtre = [1, 2, 3, 4]
    base = main[main["s01aq01"].isin(filtre)]
    onglets = {}
    groupes = {
        "Credits_Femmes": r"s02aq03_12[a-z]*",
        "Credits_Jeunes": r"s02aq03_15[a-z]*",
        "Credits_PME": r"s02aq03_17[a-z]*",
        "Credits_Verts": r"s02aq03_29[a-z]*",
    }
    for nom, pat in groupes.items():
        cols = [c for c in base.columns if re.match(pat, c)]
        if not cols:
            continue
        sub = base[["interview__key"] + cols].copy()
        merged = colonnes_finales(sub, [cols[0]])
        onglets[nom] = merged
    if onglets:
        ecrire_excel("Credits_Specifiques_SN.xlsx", onglets)
        emettre_do(8, "Credits specifiques (Femmes, Jeunes, PME, Verts)",
                   """
* Frequence Oui/Non credits Femmes/Jeunes/PME/Verts
foreach pref in 12 15 17 29 {
    capture tab s02aq03_`pref'a, miss
}
""",
                   "Credits_Specifiques_SN.xlsx",
                   source_dta="OffreServiceFinSN2.dta",
                   vars_valeur=[],
                   avec_pdm=False,
                   filtre_type="inlist(s01aq01, 1, 2, 3, 4)")


def r09_encours_credits() -> None:
    log("R09 — Encours credits au bilan")
    filtre = [1, 2, 3, 4]
    rosters_info = [
        ("s02bq01a.dta", "Par_Categorie",
          ["s02bq01a__id", "s02bq01aa", "s02bq01ab"]),
        ("s02bq01b.dta", "Par_Genre",
          ["s02bq01b__id", "s02bq01ba", "s02bq01bb"]),
        ("s02bq01c.dta", "Par_Age",
          ["s02bq01c__id", "s02bq01ca", "s02bq01cb"]),
    ]
    requete_roster(9, "Encours credits au bilan par categorie de clientele",
                    "Encours_Credits_Bilan_SN.xlsx", rosters_info, filtre)


def r10_encours_region() -> None:
    requete_roster(10, "Encours credits par unite administrative (region)",
                    "Encours_Credits_Region_SN.xlsx",
                    [("s02bq02.dta", "Encours_par_Region",
                       ["s02bq02__id", "s02bq02a", "s02bq02b"])],
                    [1, 2, 3, 4])


def r11_titulaires() -> None:
    requete_roster(11, "Nombre de titulaires de comptes",
                    "Titulaires_Comptes_SN.xlsx",
                    [("s02bq03.dta", "Titulaires",
                       ["s02bq03__id", "s02bq03a", "s02bq03b"])],
                    [1, 2, 3, 4])


def r12_productions() -> None:
    requete_roster(12, "Productions nouvelles de credits (accords et rejets)",
                    "Productions_Nouvelles_Credits_SN.xlsx",
                    [("s02bq04a.dta", "Par_Categorie",
                       ["s02bq04a__id", "s02bq04aa", "s02bq04ab",
                        "s02bq04ac", "s02bq04ad"]),
                     ("s02bq04b.dta", "Par_Genre",
                       ["s02bq04b__id", "s02bq04ba", "s02bq04bb",
                        "s02bq04bc", "s02bq04bd"]),
                     ("s02bq04c.dta", "Par_Age",
                       ["s02bq04c__id", "s02bq04ca", "s02bq04cb",
                        "s02bq04cc", "s02bq04cd"]),
                     ("s02bq04d.dta", "Par_Region",
                       ["s02bq04d__id", "s02bq04da", "s02bq04db",
                        "s02bq04dc", "s02bq04dd"])],
                    [1, 2, 3, 4])


def r13_motifs_rejet() -> None:
    log("R13 — Motifs de rejet du credit")
    main = load("OffreServiceFinSN2.dta")
    filtre = [1, 2, 3, 4]
    sub = main[main["s01aq01"].isin(filtre)]
    cols = [c for c in sub.columns if re.match(r"^s02bq05__\d+$", c)]
    if not cols:
        log("  s02bq05 absent")
        return
    # Frequence par modalite, puis par type
    rows = []
    for t_code, grp in sub.groupby("s01aq01"):
        for c in cols:
            k = c.split("__")[-1]
            n = int((pd.to_numeric(grp[c], errors="coerce") == 1).sum())
            rows.append({"Type": INST_LABELS.get(int(t_code), "?"),
                         "Modalite": f"Code {k}", "Effectif": n,
                         "%": round(100 * n / len(grp), 1) if len(grp) else 0})
    res = pd.DataFrame(rows)
    pivot = res.pivot_table(index="Modalite", columns="Type",
                              values="Effectif", fill_value=0).reset_index()
    ecrire_excel("Motifs_Rejet_Credit_SN.xlsx",
                 {"Frequences_par_Type": res, "Pivot_par_Modalite": pivot})
    emettre_do(13, "Motifs de rejet du credit",
               """
* Frequences motifs rejet (s02bq05__1 a s02bq05__k) par type institution
foreach v of varlist s02bq05__* {
    capture tab s01aq01 `v', miss
}
""",
               "Motifs_Rejet_Credit_SN.xlsx",
               source_dta="OffreServiceFinSN2.dta",
               vars_valeur=[],
               avec_pdm=False,
               filtre_type="inlist(s01aq01, 1, 2, 3, 4)")


def r14_hors_bilan() -> None:
    requete_roster(14, "Donnees hors bilan",
                    "Hors_Bilan_SN.xlsx",
                    [("s02cq01a.dta", "Encours_Categorie", []),
                     ("s02cq01b.dta", "Encours_Genre", []),
                     ("s02cq01c.dta", "Encours_Age", []),
                     ("s02cq02a.dta", "Encours_Region", []),
                     ("s02cq03a.dta", "Prod_Categorie", []),
                     ("s02cq03b.dta", "Prod_Genre", []),
                     ("s02cq03c.dta", "Prod_Age", []),
                     ("s02cq03d.dta", "Prod_Region", [])],
                    [1, 2, 3, 4])


def r15_digitale() -> None:
    log("R15 — Offre digitale")
    main = load("OffreServiceFinSN2.dta")
    filtre = [1, 2, 3, 4]
    base = main[main["s01aq01"].isin(filtre)]
    onglets = {}
    # Frequences services digitaux (s02dq01, s02dq02)
    if "s02dq01" in base.columns:
        freq = base["s02dq01"].value_counts(dropna=False).reset_index()
        freq.columns = ["Modalite", "Effectif"]
        onglets["Services_Digitaux_OuiNon"] = freq
    cols = [c for c in base.columns if re.match(r"^s02dq02__\d+$", c)]
    if cols:
        rows = []
        for c in cols:
            k = c.split("__")[-1]
            n = int((pd.to_numeric(base[c], errors="coerce") == 1).sum())
            rows.append({"Modalite": f"Code {k}", "Effectif": n,
                         "%": round(100 * n / len(base), 1) if len(base) else 0})
        onglets["Types_Services"] = pd.DataFrame(rows)
    # Degre digitalisation par type
    if "s02dq03" in base.columns:
        agg = base.groupby("s01aq01")["s02dq03"].agg(
            ["count", "mean", "median", "min", "max"]).reset_index()
        agg["Type"] = agg["s01aq01"].map(INST_LABELS)
        onglets["Degre_Digitalisation"] = agg[
            ["Type", "count", "mean", "median", "min", "max"]]
    # Volume/valeur transactions (roster s02dq05)
    ros = load("s02dq05.dta")
    if not ros.empty:
        keys = base["interview__key"]
        sub = ros[ros["interview__key"].isin(keys)]
        if not sub.empty:
            onglets["Transactions_Numeriques"] = \
                sub.merge(base_identite(),
                           left_on="interview__key",
                           right_on="Interview_Key",
                           how="left").drop(columns=["interview__key"])
    # Barrieres
    cols = [c for c in base.columns if re.match(r"^s02dq04__\d+$", c)]
    if cols:
        rows = []
        for c in cols:
            k = c.split("__")[-1]
            n = int((pd.to_numeric(base[c], errors="coerce") == 1).sum())
            rows.append({"Modalite": f"Code {k}", "Effectif": n,
                         "%": round(100 * n / len(base), 1) if len(base) else 0})
        onglets["Barrieres_Digitalisation"] = pd.DataFrame(rows)
    if onglets:
        ecrire_excel("Offre_Digitale_SN.xlsx", onglets)
        emettre_do(15, "Offre digitale",
                   """
* Frequence services digitaux
tab s02dq01, miss
* Types services
foreach v of varlist s02dq02__* { capture tab `v', miss }
* Degre digitalisation
summarize s02dq03, detail
* Barrieres
foreach v of varlist s02dq04__* { capture tab `v', miss }
""",
                   "Offre_Digitale_SN.xlsx",
                   source_dta="OffreServiceFinSN2.dta",
                   vars_valeur=[],
                   avec_pdm=False,
                   filtre_type="inlist(s01aq01, 1, 2, 3, 4)")


# ─────────────────────────────────────────────────────────────────────
# R16-R19 : Assurances
# ─────────────────────────────────────────────────────────────────────
def r16_contrats_assurance() -> None:
    requete_roster(16, "Contrats d'assurance par segment",
                    "Contrats_Assurance_SN.xlsx",
                    [("s03aq01_1.dta", "Contrats_Segment",
                       ["s03aq01_1__id", "s03aq01_1a", "s03aq01_1b",
                        "s03aq01_1c", "s03aq01_1d", "s03aq01_1e",
                        "s03aq01_1f", "s03aq01_1g", "s03aq01_1h"])],
                    [5])


def r17_assurance_region_age() -> None:
    requete_roster(17, "Contrats d'assurance par region et age",
                    "Contrats_Assurance_Region_Age_SN.xlsx",
                    [("s03aq03.dta", "Par_Region",
                       ["s03aq03__id", "s03aq03a", "s03aq03b"]),
                     ("s03aq04.dta", "Par_Age",
                       ["s03aq04__id", "s03aq04a", "s03aq04b", "s03aq04c",
                        "s03aq04d", "s03aq04e", "s03aq04f"])],
                    [5])


def r18_approbations_rejets() -> None:
    requete_roster(18, "Approbations et rejets dossiers d'assurance",
                    "Approbations_Rejets_Assurance_SN.xlsx",
                    [("s03aq05a.dta", "Par_Categorie", []),
                     ("s03aq05b.dta", "Par_Genre", []),
                     ("s03aq05c.dta", "Par_Age", []),
                     ("s03aq05d.dta", "Par_Region", [])],
                    [5])


def r19_motifs_assurance() -> None:
    requete_roster(19, "Motifs rejet et digitalisation assurances",
                    "Motifs_Digitalisation_Assurance_SN.xlsx",
                    [("s03cq01a.dta", "Motifs_Contrats_a", []),
                     ("s03cq01b.dta", "Motifs_Contrats_b", []),
                     ("s03dq01a.dta", "Motifs_Sinistres_a", []),
                     ("s03dq01b.dta", "Motifs_Sinistres_b", []),
                     ("s03eq01a.dta", "Obstacles_a", []),
                     ("s03eq01b.dta", "Obstacles_b", [])],
                    [5])


# ─────────────────────────────────────────────────────────────────────
# R20-R22 : EME
# ─────────────────────────────────────────────────────────────────────
def r20_comptes_eme() -> None:
    log("R20 — Comptes EME par segment")
    ros1 = load("s04aq01.dta")
    ros2 = load("s04aq02.dta")
    onglets = {}
    base = base_identite()
    base_eme = base[base["s01aq01"] == 6]
    keys = base_eme["Interview_Key"].tolist()

    for name, df, lbl in [
        ("s04aq01", ros1, "Comptes_Ouverts_Actifs_1"),
        ("s04aq02", ros2, "Comptes_Ouverts_Actifs_2"),
    ]:
        if df.empty:
            continue
        sub = df[df["interview__key"].isin(keys)].copy()
        if sub.empty:
            continue
        # a = ouverts 2023, b = actifs 2023, c = ouverts 2024, d = actifs 2024
        a, b, c, d = f"{name}a", f"{name}b", f"{name}c", f"{name}d"
        for col in (a, b, c, d):
            if col not in sub.columns:
                sub[col] = np.nan
        sub["Taux_activite_2023"] = np.where(
            sub[a] > 0, 100 * sub[b] / sub[a], np.nan).round(1)
        sub["Taux_activite_2024"] = np.where(
            sub[c] > 0, 100 * sub[d] / sub[c], np.nan).round(1)
        # Check cohérence : actifs <= ouverts
        sub["Coh_2023_Actif_LEQ_Ouvert"] = np.where(
            sub[[a, b]].notna().all(axis=1), sub[b] <= sub[a], np.nan)
        sub["Coh_2024_Actif_LEQ_Ouvert"] = np.where(
            sub[[c, d]].notna().all(axis=1), sub[d] <= sub[c], np.nan)
        merged = sub.merge(base[["Interview_Key", "Sigle", "Institution",
                                   "Responsable", "Type"]],
                              left_on="interview__key",
                              right_on="Interview_Key", how="left")
        merged = merged.drop(columns=["interview__key"])
        onglets[lbl] = merged
    if onglets:
        ecrire_excel("Comptes_EME_SN.xlsx", onglets)
        emettre_do(20, "Comptes EME par segment de marche",
                   """
* Taux activite 2023 et 2024
gen Taux_activite_2023 = 100 * s04aq01b / s04aq01a if s04aq01a > 0
gen Taux_activite_2024 = 100 * s04aq01d / s04aq01c if s04aq01c > 0
format Taux_* %6.2f
format s04aq01* %20.0fc
""",
                   "Comptes_EME_SN.xlsx",
                   source_dta="s04aq01.dta",
                   vars_valeur=["s04aq01a"],
                   avec_pdm=True,
                   filtre_type="s01aq01 == 6")


def r21_transferts_eme() -> None:
    requete_roster(21, "Transferts numeriques EME",
                    "Transferts_EME_SN.xlsx",
                    [("s04bq01a.dta", "Envoyes",
                       ["s04bq01a__id", "s04bq01aa", "s04bq01ab",
                        "s04bq01ac", "s04bq01ad"]),
                     ("s04bq01b.dta", "Recus",
                       ["s04bq01b__id", "s04bq01ba", "s04bq01bb",
                        "s04bq01bc", "s04bq01bd"])],
                    [6])


def r22_couts_eme() -> None:
    requete_roster(22, "Couts et obstacles EME",
                    "Couts_Obstacles_EME_SN.xlsx",
                    [("s04cq01.dta", "Couts_Prestations",
                       ["s04cq01__id", "s04cq01a", "s04cq01b", "s04cq01c",
                        "s04cq01d", "s04cq01e", "s04cq01f"]),
                     ("s04cq02.dta", "Exclusifs_NonExclusifs",
                       ["s04cq02__id", "s04cq02a", "s04cq02b", "s04cq02c"]),
                     ("s04aq06b.dta", "Points_Service_b", []),
                     ("s04aq06c.dta", "Points_Service_c", [])],
                    [6])


# ─────────────────────────────────────────────────────────────────────
# R23-R25 : Qualite
# ─────────────────────────────────────────────────────────────────────
def r23_qualite() -> None:
    log("R23 — Rapidite, transparence, protection")
    main = load("OffreServiceFinSN2.dta")
    filtre = [1, 2, 3, 4]
    base = main[main["s01aq01"].isin(filtre)]
    onglets = {}
    # Variables s05aq numeriques
    vars_num = [c for c in base.columns
                if re.match(r"^s05aq\d+[a-z]?$", c)
                and pd.api.types.is_numeric_dtype(base[c])]
    if vars_num:
        agg = base.groupby("s01aq01")[vars_num].agg(
            ["count", "mean", "median"]).reset_index()
        agg.columns = [f"{a}_{b}" if b else a
                        for a, b in agg.columns.to_flat_index()]
        agg["Type"] = agg["s01aq01"].map(INST_LABELS)
        onglets["Qualite_Num"] = agg

    if onglets:
        ecrire_excel("Qualite_Rapidite_Protection_SN.xlsx", onglets)
        emettre_do(23, "Rapidite, transparence, protection",
                   """
* Stats variables qualite s05aq
ds s05aq*, has(type numeric)
local vars_num `r(varlist)'
foreach v of local vars_num {
    summarize `v', detail
}
""",
                   "Qualite_Rapidite_Protection_SN.xlsx",
                   source_dta="OffreServiceFinSN2.dta",
                   vars_valeur=[],
                   avec_pdm=False,
                   filtre_type="inlist(s01aq01, 1, 2, 3, 4)")


def r24_qualite_portefeuille() -> None:
    requete_roster(24, "Qualite du portefeuille de credit",
                    "Qualite_Portefeuille_SN.xlsx",
                    [("s05bq01_1a.dta", "Par_Segment_a", []),
                     ("s05bq01_1b.dta", "Par_Segment_b", []),
                     ("s05bq01_2a.dta", "Par_Genre_a", []),
                     ("s05bq01_2b.dta", "Par_Genre_b", []),
                     ("s05bq01_3a.dta", "Par_Age_a", []),
                     ("s05bq01_3b.dta", "Par_Age_b", []),
                     ("s05bq01_4a.dta", "Par_Region_a", []),
                     ("s05bq01_4b.dta", "Par_Region_b", []),
                     ("s05bq01_5a_R.dta", "Par_Secteur_a", []),
                     ("s05bq01_5b_R.dta", "Par_Secteur_b", [])],
                    [1, 2, 3, 4])


def r25_reglementation() -> None:
    log("R25 — Reglementation, reclamations, obstacles")
    main = load("OffreServiceFinSN2.dta")
    filtre = [1, 2, 3, 4]
    base = main[main["s01aq01"].isin(filtre)]
    onglets = {}
    # s05cq01*
    vars_1 = [c for c in base.columns if re.match(r"^s05cq01(_\d+)?$", c)]
    if vars_1:
        rows = []
        for c in vars_1:
            vc = base[c].value_counts(dropna=False).head(10)
            for v, n in vc.items():
                rows.append({"Variable": c, "Modalite": str(v), "Effectif": int(n)})
        onglets["Reglementation"] = pd.DataFrame(rows)
    # Rosters s05cq02_4/5
    for ros_name, sheet in [("s05cq02_4.dta", "Obstacles_4"),
                              ("s05cq02_5.dta", "Difficultes_5")]:
        ros = load(ros_name)
        if ros.empty:
            continue
        keys = base["interview__key"]
        sub = ros[ros["interview__key"].isin(keys)].copy()
        sub = sub.merge(base_identite()[["Interview_Key", "Sigle", "Institution",
                                               "Responsable", "Type"]],
                         left_on="interview__key",
                         right_on="Interview_Key", how="left")\
                  .drop(columns=["interview__key"])
        onglets[sheet] = sub
    if onglets:
        ecrire_excel("Reglementation_Obstacles_SN.xlsx", onglets)
        emettre_do(25, "Reglementation, reclamations, obstacles",
                   """
* Frequences variables reglementation
foreach v of varlist s05cq01* s05cq02* {
    capture tab `v', miss
}
""",
                   "Reglementation_Obstacles_SN.xlsx",
                   source_dta="OffreServiceFinSN2.dta",
                   vars_valeur=[],
                   avec_pdm=False,
                   filtre_type="inlist(s01aq01, 1, 2, 3, 4)")


# ─────────────────────────────────────────────────────────────────────
# R26 : Refinancement IMF
# ─────────────────────────────────────────────────────────────────────
def r26_refinancement() -> None:
    log("R26 — Refinancement des IMF")
    main = load("OffreServiceFinSN2.dta")
    imf = main[main["s01aq01"] == 2]
    onglets = {}
    # Cols s06q*
    vars_ref = [c for c in imf.columns if re.match(r"^s06q\d+[a-z]?(_autre)?$", c)]
    cols_num = [c for c in vars_ref if pd.api.types.is_numeric_dtype(imf[c])]
    if cols_num:
        sub = imf[["interview__key"] + cols_num].copy()
        merged = colonnes_finales(sub, cols_num[:1])
        onglets["Detail_Institutions_IMF"] = merged
    # Frequence types (s06q01__k choix multiple)
    cols_multi = [c for c in imf.columns if re.match(r"^s06q01__\d+$", c)]
    if cols_multi:
        rows = []
        for c in cols_multi:
            k = c.split("__")[-1]
            n = int((pd.to_numeric(imf[c], errors="coerce") == 1).sum())
            rows.append({"Modalite": f"Code {k}", "Effectif": n,
                         "%": round(100 * n / len(imf), 1) if len(imf) else 0})
        onglets["Types_Refinancement"] = pd.DataFrame(rows)
    if onglets:
        ecrire_excel("Refinancement_IMF_SN.xlsx", onglets)
        emettre_do(26, "Refinancement des IMF",
                   """
* Frequence types refinancement
foreach v of varlist s06q01__* { capture tab `v', miss }
* Stats variables numeriques s06q
ds s06q*, has(type numeric)
foreach v of local r(varlist) { capture summarize `v', detail }
""",
                   "Refinancement_IMF_SN.xlsx",
                   source_dta="OffreServiceFinSN2.dta",
                   vars_valeur=[],
                   avec_pdm=False,
                   filtre_type="s01aq01 == 2")


# ─────────────────────────────────────────────────────────────────────
# R27-R28 : Transferts
# ─────────────────────────────────────────────────────────────────────
def r27_volume_transferts() -> None:
    requete_roster(27, "Volume cumule des transferts",
                    "Transferts_Volume_SN.xlsx",
                    [("s07aq01a.dta", "Par_Devise",
                       ["s07aq01a__id", "s07aq01aa", "s07aq01ab",
                        "s07aq01ac", "s07aq01ad"]),
                     ("s07aq01b.dta", "Par_Corridor",
                       ["s07aq01b__id", "s07aq01ba", "s07aq01bb",
                        "s07aq01bc", "s07aq01bd"]),
                     ("s07aq01c.dta", "Par_Zone",
                       ["s07aq01c__id", "s07aq01ca", "s07aq01cb",
                        "s07aq01cc", "s07aq01cd"]),
                     ("s07aq01d.dta", "Detail_d",
                       ["s07aq01d__id", "s07aq01da", "s07aq01db",
                        "s07aq01dc", "s07aq01dd"])],
                    [1, 2, 3, 4, 6])


def r28_motifs_transferts() -> None:
    requete_roster(28, "Motifs des transferts",
                    "Motifs_Transferts_SN.xlsx",
                    [("s07bq01a.dta", "Motifs_Recus", []),
                     ("s07bq02a.dta", "Motifs_Envoyes", []),
                     ("s07bq02b.dta", "Societes_b", []),
                     ("s07bq02c.dta", "Societes_c", [])],
                    [1, 2, 3, 4, 6])


# ─────────────────────────────────────────────────────────────────────
# R29-R31 : Autres IF
# ─────────────────────────────────────────────────────────────────────
def r29_amf() -> None:
    requete_roster(29, "Intervenants AMF-UEMOA",
                    "Intervenants_AMF_SN.xlsx",
                    [("s08aq02.dta", "Actifs", []),
                     ("s08aq03.dta", "Detail_03", []),
                     ("s08aq04.dta", "Detail_04", []),
                     ("s08aq05.dta", "Produits", []),
                     ("s08aq06a.dta", "Detail_06a", []),
                     ("s08aq06b.dta", "Detail_06b", []),
                     ("s08aq07.dta", "Detail_07", [])],
                    [7])


def r30_fonds_garantie() -> None:
    requete_roster(30, "Fonds de garantie",
                    "Fonds_Garantie_SN.xlsx",
                    [("s08bq05_R.dta", "Detail_05R", []),
                     ("s08bq06.dta", "Detail_06", []),
                     ("s08bq07.dta", "Detail_07", [])],
                    [8])


def r31_autres_if() -> None:
    requete_roster(31, "Fonds nationaux, caisses, capital-risque",
                    "Autres_Institutions_SN.xlsx",
                    [("s08dq01.dta", "FondsNat_01", []),
                     ("s08dq02.dta", "FondsNat_02", []),
                     ("s08eq01.dta", "Caisses_01", []),
                     ("s08eq02.dta", "Caisses_02", []),
                     ("s08eq03.dta", "Caisses_03", [])],
                    [10, 11, 12])


# ─────────────────────────────────────────────────────────────────────
# R32-R34 : Indicateurs transversaux
# ─────────────────────────────────────────────────────────────────────
def r32_bancarisation() -> None:
    log("R32 — Taux de bancarisation")
    # Utilise categoriesComptes + s01bq04
    cat = load("categoriesClients.dta")
    pop = 7_000_000  # popAdultes (du do-file original)

    if cat.empty:
        log("  pas de donnees")
        return
    # Total global = somme des s01bq03ca
    if "s01bq03ca" in cat.columns:
        total = cat["s01bq03ca"].fillna(0).sum()
        total_h = cat["s01bq03aa"].fillna(0).sum() \
            if "s01bq03aa" in cat.columns else 0
        total_f = cat["s01bq03ba"].fillna(0).sum() \
            if "s01bq03ba" in cat.columns else 0
        synth = pd.DataFrame([
            {"Indicateur": "Total_Comptes", "Valeur": int(total),
             "Population_Adulte": pop,
             "Taux_%": round(100 * total / pop, 2)},
            {"Indicateur": "Total_Hommes", "Valeur": int(total_h),
             "Population_Adulte": pop,
             "Taux_%": round(100 * total_h / pop, 2)},
            {"Indicateur": "Total_Femmes", "Valeur": int(total_f),
             "Population_Adulte": pop,
             "Taux_%": round(100 * total_f / pop, 2)},
        ])
    else:
        synth = pd.DataFrame()

    # Par type d'institution
    base = base_identite()
    merged = cat.merge(base, left_on="interview__key",
                        right_on="Interview_Key", how="left")
    agg = merged.groupby("Type").agg(
        N_Institutions=("Interview_Key", "nunique"),
        Total_Comptes=("s01bq03ca", "sum"),
    ).reset_index()
    agg["Taux_%"] = round(100 * agg["Total_Comptes"] / pop, 2)

    ecrire_excel("Taux_Bancarisation_SN.xlsx",
                 {"Global": synth, "Par_Type": agg})
    emettre_do(32, "Taux de bancarisation",
               """
global popAdultes 7000000
egen Total_Comptes = total(s01bq03ca), missing
gen Taux_Bancarisation = 100 * Total_Comptes / $popAdultes
format Total_Comptes %20.0fc
format Taux_Bancarisation %6.2f
""",
               "Taux_Bancarisation_SN.xlsx",
               source_dta="categoriesClients.dta",
               vars_valeur=["s01bq03ca"],
               avec_pdm=True)


def r33_penetration() -> None:
    log("R33 — Penetration demographique et geographique (taxonomie metier)")
    loc = load("localites.dta")
    if loc.empty:
        return
    pop = 7_000_000
    superficie = 196_712  # km2 Senegal

    # Utiliser SEULEMENT les points physiques (pas les cartes / comptes digitaux)
    COLS_PHYSIQUE = ["s01bq01b", "s01bq01c", "s01bq01d", "s01bq01i", "s01bq01l"]
    COLS_EQUIP = ["s01bq01e", "s01bq01f"]
    cols_phys = [c for c in COLS_PHYSIQUE if c in loc.columns]
    cols_equip = [c for c in COLS_EQUIP if c in loc.columns]

    # Par region
    if "s01bq01__id" in loc.columns:
        par_region = loc.groupby("s01bq01__id")[cols_phys + cols_equip]\
                          .sum(min_count=1).reset_index()
        par_region["Total_Physique"] = par_region[cols_phys].fillna(0).sum(axis=1) \
            if cols_phys else 0
        par_region["Total_Equipements"] = par_region[cols_equip].fillna(0).sum(axis=1) \
            if cols_equip else 0
        par_region["Pen_Demo_Physique_10k"] = round(
            10000 * par_region["Total_Physique"] / pop, 2)
        par_region["Pen_Geo_Physique_1000km2"] = round(
            1000 * par_region["Total_Physique"] / superficie, 2)
        par_region["Pen_Demo_Equip_10k"] = round(
            10000 * par_region["Total_Equipements"] / pop, 2)
    else:
        par_region = pd.DataFrame()

    # Par type
    base = base_identite()
    merged = loc.merge(base, left_on="interview__key",
                        right_on="Interview_Key", how="left")
    if cols_phys or cols_equip:
        par_type = merged.groupby("Type")[cols_phys + cols_equip]\
                           .sum(min_count=1).reset_index()
        par_type["Total_Physique"] = par_type[cols_phys].fillna(0).sum(axis=1) \
            if cols_phys else 0
        par_type["Total_Equipements"] = par_type[cols_equip].fillna(0).sum(axis=1) \
            if cols_equip else 0
        par_type["Pen_Demo_Physique_10k"] = round(
            10000 * par_type["Total_Physique"] / pop, 2)
    else:
        par_type = pd.DataFrame()

    note = pd.DataFrame([
        {"Note": "Penetration calculee UNIQUEMENT sur les points physiques "
                  "(agences, cash points, guichets, maisons PME, autres) + "
                  "equipements (GAB/TPE). Les instruments digitaux (cartes, "
                  "comptes electroniques, sites) NE SONT PAS inclus car "
                  "heterogenes aux points d'acces."},
    ])
    ecrire_excel("Penetration_Acces_SN.xlsx",
                 {"_Note": note, "Par_Region": par_region, "Par_Type": par_type})
    emettre_do(33, "Penetration demographique et geographique",
               """
global popAdultes 7000000
global superficie 196712

collapse (sum) s01bq01b s01bq01c s01bq01d s01bq01e s01bq01f ///
               s01bq01i s01bq01l, ///
         by(s01bq01__id s01aq01 s01aq02 s01aq03)
egen Total_Physique = rowtotal(s01bq01b s01bq01c s01bq01d s01bq01i s01bq01l)
egen Total_Equipements = rowtotal(s01bq01e s01bq01f)
gen Pen_Demo_Physique_10k = 10000 * Total_Physique / $popAdultes
gen Pen_Geo_Physique_1000km2 = 1000 * Total_Physique / $superficie
format Pen_* %8.2f
""",
               "Penetration_Acces_SN.xlsx",
               source_dta="localites.dta",
               vars_valeur=["Total_Physique"],
               avec_pdm=True)


def r34_synthese() -> None:
    log("R34 — Synthese par type d'institution")
    main = load("OffreServiceFinSN2.dta")
    ros_pers = load("s01aq27a.dta")
    loc = load("localites.dta")
    cat = load("categoriesClients.dta")
    rows = []
    for code, lbl in INST_LABELS.items():
        sub = main[main["s01aq01"] == code]
        if sub.empty:
            continue
        keys = sub["interview__key"].tolist()

        # Personnel
        pers = ros_pers[ros_pers["interview__key"].isin(keys)] \
            if not ros_pers.empty else pd.DataFrame()
        total_h = pers["s01aq27aa"].fillna(0).sum() if "s01aq27aa" in pers.columns else 0
        total_f = pers["s01aq27ab"].fillna(0).sum() if "s01aq27ab" in pers.columns else 0
        total_t = pers["s01aq27ac"].fillna(0).sum() if "s01aq27ac" in pers.columns else 0

        # Points d'acces — SEPARATION metier (biais corrige v2)
        loc_sub = loc[loc["interview__key"].isin(keys)] if not loc.empty else pd.DataFrame()
        # Physiques uniquement pour le "Total_Points_Acces"
        cols_phys = [c for c in ("s01bq01b", "s01bq01c", "s01bq01d",
                                   "s01bq01i", "s01bq01l")
                       if c in loc_sub.columns]
        cols_equip = [c for c in ("s01bq01e", "s01bq01f")
                        if c in loc_sub.columns]
        cols_instr = [c for c in ("s01bq01g", "s01bq01h",
                                    "s01bq01j", "s01bq01k")
                        if c in loc_sub.columns]
        total_pts_phys = loc_sub[cols_phys].fillna(0).values.sum() if cols_phys else 0
        total_equip = loc_sub[cols_equip].fillna(0).values.sum() if cols_equip else 0
        total_instr = loc_sub[cols_instr].fillna(0).values.sum() if cols_instr else 0
        total_agences = loc_sub["s01bq01b"].fillna(0).sum() if "s01bq01b" in loc_sub.columns else 0
        total_gab = loc_sub["s01bq01e"].fillna(0).sum() if "s01bq01e" in loc_sub.columns else 0
        total_tpe = loc_sub["s01bq01f"].fillna(0).sum() if "s01bq01f" in loc_sub.columns else 0
        total_cartes = loc_sub["s01bq01g"].fillna(0).sum() if "s01bq01g" in loc_sub.columns else 0

        # Clientele
        cat_sub = cat[cat["interview__key"].isin(keys)] if not cat.empty else pd.DataFrame()
        total_clients = cat_sub["s01bq03ca"].fillna(0).sum() if "s01bq03ca" in cat_sub.columns else 0
        total_cli_h = cat_sub["s01bq03aa"].fillna(0).sum() if "s01bq03aa" in cat_sub.columns else 0
        total_cli_f = cat_sub["s01bq03ba"].fillna(0).sum() if "s01bq03ba" in cat_sub.columns else 0

        # Capital
        cap_moy = sub["s01aq26a"].dropna().mean() if "s01aq26a" in sub.columns else 0

        rows.append({
            "Type": lbl,
            "N_Institutions": len(sub),
            "Total_Clients": int(total_clients),
            "Total_Personnel": int(total_t),
            "Taux_Feminisation_Personnel": round(
                100 * total_f / total_t, 1) if total_t else 0,
            "Taux_Feminisation_Clients": round(
                100 * total_cli_f / total_clients, 1) if total_clients else 0,
            "Points_Physiques": int(total_pts_phys),
            "Equipements_GAB_TPE": int(total_equip),
            "Instruments_Digitaux": int(total_instr),
            "Total_Agences": int(total_agences),
            "Total_GAB_DAB": int(total_gab),
            "Total_TPE": int(total_tpe),
            "Total_Cartes_Actives": int(total_cartes),
            "Capital_Moyen_FCFA": round(cap_moy, 0) if cap_moy else 0,
        })
    synth = pd.DataFrame(rows)
    ecrire_excel("Synthese_Institutions_SN.xlsx", {"Synthese": synth})
    emettre_do(34, "Synthese par type d'institution",
               """
* Agregation type par type, a completer avec les autres rosters selon besoin
collapse (count) N_Institutions=s01aq02 ///
         (sum) Capital_Total_Agrege=s01aq26a ///
         (mean) Capital_Moyen=s01aq26a ///
         (mean) Nb_Regions_Moyen=s01aq08, ///
         by(s01aq01)
format Capital_* %20.0fc
format Nb_Regions_Moyen %6.2f
""",
               "Synthese_Institutions_SN.xlsx",
               source_dta="OffreServiceFinSN2.dta",
               vars_valeur=[],
               avec_pdm=False)


# ─────────────────────────────────────────────────────────────────────
# Main
# ─────────────────────────────────────────────────────────────────────
REQUETES = {
    "R02": r02_reseaux_distribution,
    "R03": r03_profil_personnel,
    "R04": r04_forme_juridique,
    "R05": r05_capital,
    "R06": r06_produits_epargne,
    "R07": r07_offre_credit,
    "R08": r08_credits_specifiques,
    "R09": r09_encours_credits,
    "R10": r10_encours_region,
    "R11": r11_titulaires,
    "R12": r12_productions,
    "R13": r13_motifs_rejet,
    "R14": r14_hors_bilan,
    "R15": r15_digitale,
    "R16": r16_contrats_assurance,
    "R17": r17_assurance_region_age,
    "R18": r18_approbations_rejets,
    "R19": r19_motifs_assurance,
    "R20": r20_comptes_eme,
    "R21": r21_transferts_eme,
    "R22": r22_couts_eme,
    "R23": r23_qualite,
    "R24": r24_qualite_portefeuille,
    "R25": r25_reglementation,
    "R26": r26_refinancement,
    "R27": r27_volume_transferts,
    "R28": r28_motifs_transferts,
    "R29": r29_amf,
    "R30": r30_fonds_garantie,
    "R31": r31_autres_if,
    "R32": r32_bancarisation,
    "R33": r33_penetration,
    "R34": r34_synthese,
}


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--req", default="all",
                     help="R02, R05, all, ou liste: R02,R05,R06")
    args = ap.parse_args()

    if args.req == "all":
        to_run = list(REQUETES.keys())
    else:
        to_run = [x.strip().upper() for x in args.req.split(",")]

    for key in to_run:
        fn = REQUETES.get(key)
        if fn is None:
            log(f"  ! Requete inconnue : {key}")
            continue
        try:
            fn()
        except Exception as e:
            log(f"  ✗ {key} a echoue : {e!r}")
    log(f"\n✓ Termine. {len(to_run)} requete(s) traitee(s).")


if __name__ == "__main__":
    main()
