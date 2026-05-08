#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""calculer_indicateurs.py — Calcul des indicateurs du Plan d'analyse BCEAO.

Produit, dans Rapports/Indicateurs/, un fichier Excel par chapitre du
plan d'analyse, et un fichier 00_synthese.xlsx récapitulatif.

Chapitres couverts :
    I-II  Caractéristiques institutionnelles + points d'accès
    III   Offre de services (épargne, crédit, portefeuille)
    IV    Digitalisation + EME
    V     Assurances
    VI    Qualité du système financier
    VII   Refinancement spécifique IMF
    VIII  Transferts
    IX    Autres IF (AMF, fonds de garantie, crédit-bail, etc.)

Chaque tableau suit le gabarit N | Min | Q25 | Mean | Std | Q75 | Max
quand il porte sur une variable continue, ou Count / % quand il s'agit
d'une répartition.

Aucune modification des .dta.
"""
from __future__ import annotations

import json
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

import os

ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = Path(os.environ.get("GDI_DATA_DIR",
    str(ROOT / "OffreServiceFinSN2_3_STATA_All_20260419T1615Z")))
OUT_SUFFIX = os.environ.get("GDI_OUT_SUFFIX", "")
OUT_DIR = ROOT / "Rapports" / f"Indicateurs{OUT_SUFFIX}"
OUT_DIR.mkdir(parents=True, exist_ok=True)
CFG_PATH = ROOT / "Programmes" / "config.json"

with CFG_PATH.open(encoding="utf-8") as f:
    CFG = json.load(f)

INST_LABELS = {int(k): v for k, v in CFG["libelles_type_institution"].items()}

TS = datetime.now().strftime("%Y%m%d_%H%M%S")


def log(m: str = "") -> None:
    print(f"[{datetime.now().strftime('%H:%M:%S')}] {m}")


# ─────────────────────────────────────────────────────────────────────
# Helpers
# ─────────────────────────────────────────────────────────────────────
def load_main() -> pd.DataFrame:
    df = pd.read_stata(DATA_DIR / "OffreServiceFinSN2.dta", convert_categoricals=False)
    df["type_institution"] = df["s01aq01"].map(INST_LABELS) if "s01aq01" in df.columns else None
    return df


def load_roster(name: str) -> pd.DataFrame:
    path = DATA_DIR / name
    if not path.exists():
        log(f"  ! {name} absent")
        return pd.DataFrame()
    return pd.read_stata(path, convert_categoricals=False)


def stat_7(series: pd.Series) -> dict:
    """Renvoie N | Min | Q25 | Mean | Std | Q75 | Max."""
    s = pd.to_numeric(series, errors="coerce").dropna()
    if len(s) == 0:
        return dict(N=0, Min=np.nan, Q25=np.nan, Mean=np.nan,
                    Std=np.nan, Q75=np.nan, Max=np.nan)
    return dict(
        N=int(len(s)),
        Min=float(s.min()),
        Q25=float(s.quantile(0.25)),
        Mean=float(s.mean()),
        Std=float(s.std(ddof=0)),
        Q75=float(s.quantile(0.75)),
        Max=float(s.max()),
    )


def stat_7_par_groupe(df: pd.DataFrame, var: str, groupe: str = "type_institution") -> pd.DataFrame:
    """Stats N/Min/Q25/Mean/Std/Q75/Max de `var` par modalité de `groupe`.
    Renvoie un DataFrame avec une colonne 'Ensemble' ajoutée."""
    lignes = []
    if groupe in df.columns:
        for g, sub in df.groupby(groupe, dropna=False):
            row = {groupe: g or "(NR)"}
            row.update(stat_7(sub[var]) if var in sub.columns else stat_7(pd.Series(dtype=float)))
            lignes.append(row)
    # Ensemble
    row_all = {groupe: "Ensemble"}
    row_all.update(stat_7(df[var]) if var in df.columns else stat_7(pd.Series(dtype=float)))
    lignes.append(row_all)
    return pd.DataFrame(lignes)


def repartition(df: pd.DataFrame, var: str, label_map: dict | None = None) -> pd.DataFrame:
    """Répartition count + %."""
    if var not in df.columns:
        return pd.DataFrame()
    s = df[var].dropna()
    vc = s.value_counts(dropna=False).sort_index()
    n = len(s)
    out = pd.DataFrame({
        "Modalité": [label_map.get(int(k), f"Code {int(k)}") if label_map and pd.notna(k)
                     and (isinstance(k, (int, float)) and float(k).is_integer())
                     else str(k) for k in vc.index],
        "Effectif": vc.values,
        "%": [round(100.0 * v / n, 1) for v in vc.values] if n > 0 else [0] * len(vc),
    })
    return out


def agreger_multi(df: pd.DataFrame, pattern: str, labels: dict | None = None) -> pd.DataFrame:
    """Pour les variables choix multiple de forme varname__k, calcule le
    nombre d'institutions ayant coché chaque modalité."""
    cols = [c for c in df.columns if re.fullmatch(pattern, c)]
    rows = []
    n_total = len(df)
    for c in cols:
        # Extraire l'indice k
        m = re.search(r"__(\d+|99)$", c)
        k = m.group(1) if m else c
        s = pd.to_numeric(df[c], errors="coerce")
        cocher = int((s == 1).sum())
        # label mapping optionnel
        try:
            lbl = labels.get(int(k), f"Code {k}") if labels else f"Code {k}"
        except Exception:
            lbl = f"Code {k}"
        rows.append({"Modalité": lbl, "Variable": c, "Effectif": cocher,
                     "%": round(100.0 * cocher / n_total, 1) if n_total else 0})
    return pd.DataFrame(rows).sort_values("Effectif", ascending=False)


# ─────────────────────────────────────────────────────────────────────
# Export Excel
# ─────────────────────────────────────────────────────────────────────
def ecrire_chapitre(nom_fichier: str, titre: str, tables: dict[str, pd.DataFrame],
                     description: str = "") -> Path:
    out = OUT_DIR / nom_fichier
    with pd.ExcelWriter(out, engine="openpyxl") as writer:
        # Index
        idx = pd.DataFrame({"Table": list(tables.keys()),
                            "Lignes": [len(t) for t in tables.values()]})
        idx.to_excel(writer, sheet_name="Index", index=False)
        ws = writer.sheets["Index"]
        ws.cell(1, 4).value = titre
        ws.cell(1, 4).font = Font(bold=True, size=14)
        if description:
            ws.cell(2, 4).value = description
            ws.cell(2, 4).alignment = Alignment(wrap_text=True)
        # Tables
        for nom, tbl in tables.items():
            if tbl is None or tbl.empty:
                continue
            # Sanitize : Excel interdit \ / ? * [ ] :
            safe = re.sub(r"[\\/?*\[\]:]", "-", nom)[:31]
            sheet = safe
            tbl.to_excel(writer, sheet_name=sheet, index=False)
            ws = writer.sheets[sheet]
            ws.freeze_panes = "A2"
            # Style entête
            for c in range(1, len(tbl.columns) + 1):
                cell = ws.cell(row=1, column=c)
                cell.font = Font(bold=True, color="FFFFFF")
                cell.fill = PatternFill(start_color="305496", end_color="305496",
                                         fill_type="solid")
                cell.alignment = Alignment(horizontal="center", wrap_text=True)
            # Auto-width
            for i, col in enumerate(tbl.columns, start=1):
                letter = get_column_letter(i)
                try:
                    max_len = max(len(str(col)) + 2,
                                   tbl[col].astype(str).str.len().max()
                                   if len(tbl) else 10)
                except Exception:
                    max_len = 15
                ws.column_dimensions[letter].width = min(max_len, 60)
    log(f"  ✓ {out.name}")
    return out


# ─────────────────────────────────────────────────────────────────────
# Chapitre I-II — Caractéristiques institutionnelles + points d'accès
# ─────────────────────────────────────────────────────────────────────
def chapitre_1_2(main: pd.DataFrame) -> dict[str, pd.DataFrame]:
    log("=== Chapitre I-II — Caractéristiques institutionnelles ===")
    out: dict[str, pd.DataFrame] = {}

    # Répartition par type
    out["I.1 Type institution"] = repartition(main, "s01aq01", INST_LABELS)

    # Nombre de régions d'intervention (s01aq08)
    out["I.2 Nb régions interv."] = stat_7_par_groupe(main, "s01aq08")

    # Zones d'intervention (s01aq09__1 urbaine, __2 rurale)
    zones = pd.DataFrame()
    if "s01aq09__1" in main.columns and "s01aq09__2" in main.columns:
        tmp = main.groupby("type_institution", dropna=False).apply(
            lambda g: pd.Series({
                "Urbaine (n)": int(pd.to_numeric(g["s01aq09__1"], errors="coerce").sum()),
                "Rurale (n)": int(pd.to_numeric(g["s01aq09__2"], errors="coerce").sum()),
                "Total interviews": len(g),
            }),
            include_groups=False,
        ).reset_index()
        tmp["% Urbaine"] = round(100 * tmp["Urbaine (n)"] / tmp["Total interviews"], 1)
        tmp["% Rurale"] = round(100 * tmp["Rurale (n)"] / tmp["Total interviews"], 1)
        zones = tmp
    out["I.3 Zones d'intervention"] = zones

    # Produits/services offerts (s01aq14__k choix multiple)
    labels_prod = {
        1: "Épargne", 2: "Compte courant/chèque", 3: "Crédit",
        4: "Assurance", 5: "EME", 6: "Transferts", 7: "Capital-risque",
        8: "Crédit-bail", 9: "Fonds de garantie", 10: "Retraite",
        11: "Fonds nationaux", 12: "Autre",
    }
    out["I.4 Produits offerts"] = agreger_multi(
        main, r"s01aq14__(\d+|99)", labels=labels_prod)

    # Capital (s01aq26a) par type
    out["I.5 Capital total"] = stat_7_par_groupe(main, "s01aq26a")

    # Personnel : on aggrège sur le roster s01aq27a
    personnel = load_roster("s01aq27a.dta")
    if not personnel.empty and "s01aq27ac" in personnel.columns:
        personnel = personnel.merge(main[["interview__key", "type_institution"]],
                                      on="interview__key", how="left")
        # Total personnel par interview (sum across roster rows)
        agg = (personnel.groupby(["interview__key", "type_institution"])["s01aq27ac"]
               .sum(min_count=1).reset_index().rename(columns={"s01aq27ac": "total_personnel"}))
        out["I.6 Effectif total"] = stat_7_par_groupe(agg, "total_personnel")
        # Ventilation H/F
        agg_hf = personnel.groupby(["interview__key", "type_institution"])[
            ["s01aq27aa", "s01aq27ab"]].sum(min_count=1).reset_index()
        agg_hf["taux_feminisation"] = (
            100 * agg_hf["s01aq27ab"] /
            (agg_hf["s01aq27aa"] + agg_hf["s01aq27ab"]).replace(0, np.nan)
        )
        out["I.7 Taux féminisation (%)"] = stat_7_par_groupe(agg_hf, "taux_feminisation")

    # Points d'accès (s01bq04 roster) : différents types
    pts_acces = load_roster("s01bq04.dta")
    if not pts_acces.empty:
        # colonnes attendues : s01bq04aa à 04ag/cf typologie
        # On prend simplement les moyennes numériques par id de point
        num = [c for c in pts_acces.columns if c.startswith("s01bq04") and c != "s01bq04__id"]
        if num:
            pts_acces = pts_acces.merge(main[["interview__key", "type_institution"]],
                                         on="interview__key", how="left")
            # Agrégation par interview : somme
            agg = (pts_acces.groupby(["interview__key", "type_institution"])[num]
                   .sum(min_count=1).reset_index())
            # Stats pour chaque colonne
            rows = []
            for c in num:
                row = {"Variable": c}
                row.update(stat_7(agg[c]))
                rows.append(row)
            out["II.1 Points d'accès"] = pd.DataFrame(rows)

    return out


# ─────────────────────────────────────────────────────────────────────
# Chapitre III — Offre de services (épargne, crédit, portefeuille)
# ─────────────────────────────────────────────────────────────────────
def chapitre_3(main: pd.DataFrame) -> dict[str, pd.DataFrame]:
    log("=== Chapitre III — Offre de services ===")
    out: dict[str, pd.DataFrame] = {}

    # III.A.1 Types de dépôts offerts (s02aq01_1__1..5)
    labels_dep = {1: "Dépôts à vue", 2: "Dépôts à terme", 3: "Compte épargne",
                   4: "Portefeuille électronique", 5: "Autre"}
    out["III.A.1 Types dépôts"] = agreger_multi(
        main, r"s02aq01_1__(\d+|99)", labels=labels_dep)

    # III.A.2 Dépôts par catégorie (s02aq02_1a à _1f)
    cols = {"s02aq02_1a": "Épargne", "s02aq02_1b": "Courant",
            "s02aq02_1c": "Terme", "s02aq02_1d": "Autre 1",
            "s02aq02_1e": "Autre 2", "s02aq02_1f": "TOTAL"}
    rows = []
    for c, lbl in cols.items():
        if c in main.columns:
            stats = stat_7(main[c])
            rows.append({"Rubrique": lbl, "Variable": c, **stats})
    out["III.A.2 Dépôts par catégorie"] = pd.DataFrame(rows)

    # III.A.2 Dépôts totaux par type d'institution
    if "s02aq02_1f" in main.columns:
        out["III.A.2b Dépôts par type inst."] = stat_7_par_groupe(main, "s02aq02_1f")

    # III.A.3 Crédits par secteur (s02aq03_NN a=2023 b=2024)
    # On agrège pour tous les secteurs
    pattern_a = re.compile(r"^s02aq03_(\d+)a$")
    secteurs = {}
    for c in main.columns:
        m = pattern_a.match(c)
        if m:
            sec = m.group(1)
            c_b = f"s02aq03_{sec}b"
            secteurs[sec] = (c, c_b if c_b in main.columns else None)
    rows = []
    for sec, (c23, c24) in sorted(secteurs.items(), key=lambda x: int(x[0])):
        s23 = pd.to_numeric(main[c23], errors="coerce") if c23 in main.columns else pd.Series(dtype=float)
        s24 = pd.to_numeric(main[c24], errors="coerce") if c24 in main.columns else pd.Series(dtype=float)
        rows.append({
            "Secteur": sec,
            "Var 2023": c23,
            "N 2023": int(s23.notna().sum()),
            "Total 2023": float(s23.sum()),
            "Moy 2023": float(s23.mean()) if s23.notna().any() else np.nan,
            "N 2024": int(s24.notna().sum()),
            "Total 2024": float(s24.sum()),
            "Moy 2024": float(s24.mean()) if s24.notna().any() else np.nan,
        })
    out["III.A.3 Crédits par secteur"] = pd.DataFrame(rows)

    # III.A.3.1 Crédits nouveaux PME/Femmes/Jeunes etc. (s02aq04 à s02aq07)
    # On cherche les variables numériques "nouveaux crédits"
    for bloc, pat in [
        ("III.A.3.1 PME", r"s02aq05[a-z]+"),
        ("III.A.3.2 Femmes", r"s02aq06[a-z]+"),
        ("III.A.3.3 Jeunes", r"s02aq07[a-z]+"),
    ]:
        cols = [c for c in main.columns if re.match(pat, c)
                and pd.api.types.is_numeric_dtype(main[c])]
        if not cols:
            continue
        rows = []
        for c in cols:
            rows.append({"Variable": c, **stat_7(main[c])})
        out[bloc] = pd.DataFrame(rows)

    # III.B Encours / Productions (rosters s02bq01, s02bq02, s02bq04)
    for ros_name, lbl in [
        ("s02bq01a.dta", "III.B.1a Comptes par catégorie"),
        ("s02bq02.dta", "III.B.2 Comptes par admin"),
        ("s02bq03.dta", "III.B.3 Encours crédits"),
        ("s02bq04a.dta", "III.B.4a Nouveaux crédits"),
        ("s02bq04b.dta", "III.B.4b Crédits par genre"),
        ("s02bq04c.dta", "III.B.4c Crédits par âge"),
    ]:
        ros = load_roster(ros_name)
        if ros.empty:
            continue
        # Merge pour obtenir type_institution
        ros = ros.merge(main[["interview__key", "type_institution"]],
                         on="interview__key", how="left")
        num = [c for c in ros.columns if pd.api.types.is_numeric_dtype(ros[c])
               and not c.endswith("__id")]
        rows = []
        for c in num:
            rows.append({"Variable": c, **stat_7(ros[c])})
        out[lbl] = pd.DataFrame(rows)

    return out


# ─────────────────────────────────────────────────────────────────────
# Chapitre IV — Digitalisation + EME
# ─────────────────────────────────────────────────────────────────────
def chapitre_4(main: pd.DataFrame) -> dict[str, pd.DataFrame]:
    log("=== Chapitre IV — Digitalisation + EME ===")
    out: dict[str, pd.DataFrame] = {}

    # IV.A.1 Banque en ligne disponible (s02dq01)
    if "s02dq01" in main.columns:
        out["IV.A.1 Banque en ligne"] = repartition(main, "s02dq01",
                                                      {1: "Oui", 2: "Non"})
    # IV.A.2 Types services digitaux (s02dq02__k)
    labels_d = {1: "Consultation", 2: "Virement", 3: "Paiement",
                 4: "Épargne", 5: "Crédit"}
    out["IV.A.2 Services digitaux"] = agreger_multi(
        main, r"s02dq02__(\d+|99)", labels=labels_d)

    # IV.A.3 Degré digitalisation (s02dq03)
    if "s02dq03" in main.columns:
        out["IV.A.3 Degré digitalisation"] = stat_7_par_groupe(main, "s02dq03")

    # IV.A.4 Obstacles digitalisation (s02dq04__k)
    obst_d = {1: "Coût", 2: "Internet", 3: "Sécurité", 4: "Compétences",
               5: "Réglementation", 6: "Autre", 7: "Acceptation clients"}
    out["IV.A.4 Obstacles digit."] = agreger_multi(
        main, r"s02dq04__(\d+|99)", labels=obst_d)

    # IV.A.5 Cartes de crédit (roster s02dq05 : 3 types × particuliers/entr.)
    ros = load_roster("s02dq05.dta")
    if not ros.empty:
        ros = ros.merge(main[["interview__key", "type_institution"]],
                         on="interview__key", how="left")
        num = [c for c in ros.columns if pd.api.types.is_numeric_dtype(ros[c])
               and not c.endswith("__id")]
        rows = []
        for c in num:
            rows.append({"Variable": c, **stat_7(ros[c])})
        out["IV.A.5 Cartes crédit"] = pd.DataFrame(rows)

    # IV.B EME : s04aq01/02 (comptes ouverts, comptes actifs 2023/2024 par segment)
    for ros_name, lbl in [
        ("s04aq01.dta", "IV.B.1 Comptes EME ouverts"),
        ("s04aq02.dta", "IV.B.2 Comptes EME actifs"),
        ("s04aq06b.dta", "IV.B.3 Dépôts EME (2023)"),
        ("s04aq06c.dta", "IV.B.4 Dépôts EME (2024)"),
        ("s04bq01a.dta", "IV.B.5 Transferts numériques émis"),
        ("s04bq01b.dta", "IV.B.6 Transferts numériques reçus"),
    ]:
        ros = load_roster(ros_name)
        if ros.empty:
            continue
        ros = ros.merge(main[["interview__key", "type_institution"]],
                         on="interview__key", how="left")
        num = [c for c in ros.columns if pd.api.types.is_numeric_dtype(ros[c])
               and not c.endswith("__id")]
        rows = []
        for c in num:
            rows.append({"Variable": c, **stat_7(ros[c])})
        out[lbl] = pd.DataFrame(rows)

    # IV.C Qualité EME (s04cq01, s04cq02 rosters)
    for ros_name, lbl in [
        ("s04cq01.dta", "IV.C.1 Points de service EME"),
        ("s04cq02.dta", "IV.C.2 Exclusifs/Non exclusifs"),
    ]:
        ros = load_roster(ros_name)
        if ros.empty:
            continue
        num = [c for c in ros.columns if pd.api.types.is_numeric_dtype(ros[c])
               and not c.endswith("__id")]
        rows = []
        for c in num:
            rows.append({"Variable": c, **stat_7(ros[c])})
        out[lbl] = pd.DataFrame(rows)

    # IV.D Obstacles EME (s04dq01__k)
    obst_eme = {1: "Coût", 2: "Infrastructures", 3: "Accès internet",
                 4: "Réglementation", 5: "Sécurité", 6: "Faible demande",
                 7: "Concurrence informelle", 8: "Autre"}
    out["IV.D Obstacles EME"] = agreger_multi(
        main, r"s04dq01__(\d+|99)", labels=obst_eme)

    return out


# ─────────────────────────────────────────────────────────────────────
# Chapitre V — Assurances
# ─────────────────────────────────────────────────────────────────────
def chapitre_5(main: pd.DataFrame) -> dict[str, pd.DataFrame]:
    log("=== Chapitre V — Assurances ===")
    out: dict[str, pd.DataFrame] = {}

    # V.A.1 Contrats par type (roster s03aq01_1)
    for ros_name, lbl in [
        ("s03aq01_1.dta", "V.A.1 Contrats par type"),
        ("s03aq02.dta", "V.A.2 Assurance retraite"),
        ("s03aq03.dta", "V.A.3 Contrats par segment"),
        ("s03aq04.dta", "V.A.4 Contrats par admin"),
        ("s03aq05a.dta", "V.A.5a Primes par taille"),
        ("s03aq05b.dta", "V.A.5b Primes par genre"),
        ("s03aq05c.dta", "V.A.5c Primes par âge"),
        ("s03aq05d.dta", "V.A.5d Primes par secteur"),
        ("s03cq01a.dta", "V.C.1a Digital assurance"),
        ("s03cq01b.dta", "V.C.1b Digital (complément)"),
        ("s03dq01a.dta", "V.D.1 Nouveaux contrats"),
        ("s03dq01b.dta", "V.D.2 Contrats rejetés"),
    ]:
        ros = load_roster(ros_name)
        if ros.empty:
            continue
        num = [c for c in ros.columns if pd.api.types.is_numeric_dtype(ros[c])
               and not c.endswith("__id")]
        rows = []
        for c in num:
            rows.append({"Variable": c, **stat_7(ros[c])})
        out[lbl] = pd.DataFrame(rows)

    # V.B Obstacles digitalisation assurance (s03bq01_2__k, s03bq02_1__k)
    out["V.B.1 Obstacles digit. (s03bq01_2)"] = agreger_multi(
        main, r"s03bq01_2__(\d+|99)")
    out["V.B.2 Obstacles offre (s03bq02_1)"] = agreger_multi(
        main, r"s03bq02_1__(\d+|99)")

    return out


# ─────────────────────────────────────────────────────────────────────
# Chapitre VI — Qualité
# ─────────────────────────────────────────────────────────────────────
def chapitre_6(main: pd.DataFrame) -> dict[str, pd.DataFrame]:
    log("=== Chapitre VI — Qualité ===")
    out: dict[str, pd.DataFrame] = {}

    # VI.A Rapidité, transparence, protection (variables simples s05aq01..12)
    vars_qlt = [c for c in main.columns if re.match(r"s05aq\d+[a-z]?$", c)
                and pd.api.types.is_numeric_dtype(main[c])]
    rows = []
    for c in vars_qlt:
        rows.append({"Variable": c, **stat_7(main[c])})
    if rows:
        out["VI.A Qualité service (num)"] = pd.DataFrame(rows)

    # VI.B Portefeuille (roster s05bq01_1 à _5) — PAR30, PAR90, etc.
    for ros_name, lbl in [
        ("s05bq01_1a.dta", "VI.B.1a Portefeuille (clients particuliers)"),
        ("s05bq01_1b.dta", "VI.B.1b Portefeuille (PME)"),
        ("s05bq01_2a.dta", "VI.B.2a Portefeuille (GE)"),
        ("s05bq01_2b.dta", "VI.B.2b Portefeuille (autres)"),
        ("s05bq01_3a.dta", "VI.B.3a Portefeuille (par genre)"),
        ("s05bq01_3b.dta", "VI.B.3b Portefeuille (par âge)"),
        ("s05bq01_4a.dta", "VI.B.4a Portefeuille (par région 2023)"),
        ("s05bq01_4b.dta", "VI.B.4b Portefeuille (par région 2024)"),
        ("s05bq01_5a_R.dta", "VI.B.5a Portefeuille (par secteur 2023)"),
        ("s05bq01_5b_R.dta", "VI.B.5b Portefeuille (par secteur 2024)"),
    ]:
        ros = load_roster(ros_name)
        if ros.empty:
            continue
        num = [c for c in ros.columns if pd.api.types.is_numeric_dtype(ros[c])
               and not c.endswith("__id")]
        rows = []
        for c in num:
            rows.append({"Variable": c, **stat_7(ros[c])})
        out[lbl] = pd.DataFrame(rows)

    # VI.C Respect réglementation (s05cq01, s05cq02)
    vars_reg = [c for c in main.columns if re.match(r"s05cq\d+(_\d+)?$", c)
                and pd.api.types.is_numeric_dtype(main[c])]
    rows = []
    for c in vars_reg:
        rows.append({"Variable": c, **stat_7(main[c])})
    if rows:
        out["VI.C Réglementation"] = pd.DataFrame(rows)

    return out


# ─────────────────────────────────────────────────────────────────────
# Chapitre VII — Refinancement IMF
# ─────────────────────────────────────────────────────────────────────
def chapitre_7(main: pd.DataFrame) -> dict[str, pd.DataFrame]:
    log("=== Chapitre VII — Refinancement IMF ===")
    out: dict[str, pd.DataFrame] = {}

    # Filtrer sur IMF
    imf = main[main["s01aq01"] == 2].copy() if "s01aq01" in main.columns else main

    # Types de refinancement (s06q01__k)
    out["VII.1 Types refinancement"] = agreger_multi(
        imf, r"s06q01__(\d+|99)")

    # Variables numériques (s06q02, s06q04, s06q05, s06q07, s06q08)
    vars_ref = [c for c in imf.columns if re.match(r"s06q\d+$", c)
                 and pd.api.types.is_numeric_dtype(imf[c])]
    rows = []
    for c in vars_ref:
        rows.append({"Variable": c, **stat_7(imf[c])})
    if rows:
        out["VII.2 Caractéristiques refi."] = pd.DataFrame(rows)

    return out


# ─────────────────────────────────────────────────────────────────────
# Chapitre VIII — Transferts
# ─────────────────────────────────────────────────────────────────────
def chapitre_8(main: pd.DataFrame) -> dict[str, pd.DataFrame]:
    log("=== Chapitre VIII — Transferts ===")
    out: dict[str, pd.DataFrame] = {}

    for ros_name, lbl in [
        ("s07aq01a.dta", "VIII.1a Transferts nationaux"),
        ("s07aq01b.dta", "VIII.1b Transferts régionaux"),
        ("s07aq01c.dta", "VIII.1c Transferts internationaux entrants"),
        ("s07aq01d.dta", "VIII.1d Transferts internationaux sortants"),
        ("s07bq01a.dta", "VIII.2a Motifs transferts reçus"),
        ("s07bq02a.dta", "VIII.2b Motifs transferts envoyés"),
        ("s07bq02b.dta", "VIII.2c Sociétés de transfert (national)"),
        ("s07bq02c.dta", "VIII.2d Sociétés de transfert (international)"),
    ]:
        ros = load_roster(ros_name)
        if ros.empty:
            continue
        num = [c for c in ros.columns if pd.api.types.is_numeric_dtype(ros[c])
               and not c.endswith("__id")]
        rows = []
        for c in num:
            rows.append({"Variable": c, **stat_7(ros[c])})
        out[lbl] = pd.DataFrame(rows)

    return out


# ─────────────────────────────────────────────────────────────────────
# Chapitre IX — Autres institutions financières
# ─────────────────────────────────────────────────────────────────────
def chapitre_9(main: pd.DataFrame) -> dict[str, pd.DataFrame]:
    log("=== Chapitre IX — Autres IF ===")
    out: dict[str, pd.DataFrame] = {}

    sous_sec = {
        "IX.A Intervenants AMF": ("s08aq", 7),
        "IX.B Fonds de garantie": ("s08bq", 8),
        "IX.C Crédit-bail": ("s08cq", 9),
        "IX.D Fonds nationaux": ("s08dq", 10),
        "IX.E Caisses retraite": ("s08eq", 11),
    }
    for lbl, (prefix, type_code) in sous_sec.items():
        # Sous-ensemble d'institutions du bon type
        sub = main[main["s01aq01"] == type_code] if "s01aq01" in main.columns else main
        # Variables numériques correspondant
        vars_ = [c for c in sub.columns if c.startswith(prefix)
                 and pd.api.types.is_numeric_dtype(sub[c])]
        if not vars_:
            continue
        rows = []
        for c in vars_:
            rows.append({"Variable": c, **stat_7(sub[c])})
        out[lbl] = pd.DataFrame(rows)

        # Rosters correspondants
        for p in DATA_DIR.glob(f"{prefix}*.dta"):
            ros = pd.read_stata(p, convert_categoricals=False)
            if ros.empty:
                continue
            num = [c for c in ros.columns if pd.api.types.is_numeric_dtype(ros[c])
                   and not c.endswith("__id")]
            if not num:
                continue
            rows = []
            for c in num:
                rows.append({"Variable": c, **stat_7(ros[c])})
            out[f"{lbl} · {p.stem}"[:31]] = pd.DataFrame(rows)

    return out


# ─────────────────────────────────────────────────────────────────────
# Synthèse globale
# ─────────────────────────────────────────────────────────────────────
def synthese(main: pd.DataFrame) -> dict[str, pd.DataFrame]:
    log("=== Synthèse globale ===")
    out: dict[str, pd.DataFrame] = {}

    # Vue d'ensemble par type d'institution
    rows = []
    for t_code, t_lbl in INST_LABELS.items():
        sub = main[main["s01aq01"] == t_code] if "s01aq01" in main.columns else main
        r = {
            "Type": t_lbl,
            "N interviews": len(sub),
            "Capital moyen (Mds FCFA)": round(
                pd.to_numeric(sub.get("s01aq26a", pd.Series(dtype=float)),
                               errors="coerce").mean() / 1e9, 2) if len(sub) else 0,
            "Dépôts moyens (Mds FCFA)": round(
                pd.to_numeric(sub.get("s02aq02_1f", pd.Series(dtype=float)),
                               errors="coerce").mean() / 1e9, 2) if len(sub) else 0,
            "Nb régions médian": float(pd.to_numeric(
                sub.get("s01aq08", pd.Series(dtype=float)),
                errors="coerce").median()) if len(sub) else 0,
        }
        rows.append(r)
    out["Vue d'ensemble"] = pd.DataFrame(rows)

    # Totaux bruts
    tot = {
        "Indicateur": [
            "Nb interviews",
            "Nb institutions uniques (s01aq02)",
            "Total capital agrégé (FCFA)",
            "Total dépôts agrégés (FCFA)",
            "Nombre de régions couvertes max",
        ],
        "Valeur": [
            len(main),
            int(main["s01aq02"].dropna().nunique()) if "s01aq02" in main.columns else 0,
            f"{pd.to_numeric(main.get('s01aq26a'), errors='coerce').sum():,.0f}",
            f"{pd.to_numeric(main.get('s02aq02_1f'), errors='coerce').sum():,.0f}",
            int(pd.to_numeric(main.get("s01aq08"), errors="coerce").max())
                if "s01aq08" in main.columns else 0,
        ],
    }
    out["Totaux agrégés"] = pd.DataFrame(tot)

    return out


# ─────────────────────────────────────────────────────────────────────
# Main
# ─────────────────────────────────────────────────────────────────────
def main() -> None:
    log(f"Chargement de {DATA_DIR / 'OffreServiceFinSN2.dta'}")
    df = load_main()
    log(f"  → {len(df)} interviews, {len(df.columns)} colonnes.")

    chapitres = [
        ("00_synthese.xlsx",      "Synthèse globale",                synthese(df)),
        ("01_caracteristiques.xlsx", "Chap. I-II — Caractéristiques institutionnelles + points d'accès", chapitre_1_2(df)),
        ("02_offre.xlsx",         "Chap. III — Offre de services",    chapitre_3(df)),
        ("03_digital_eme.xlsx",   "Chap. IV — Digitalisation + EME",  chapitre_4(df)),
        ("04_assurance.xlsx",     "Chap. V — Assurances",             chapitre_5(df)),
        ("05_qualite.xlsx",       "Chap. VI — Qualité",               chapitre_6(df)),
        ("06_refinancement_imf.xlsx", "Chap. VII — Refinancement IMF", chapitre_7(df)),
        ("07_transferts.xlsx",    "Chap. VIII — Transferts",          chapitre_8(df)),
        ("08_autres_if.xlsx",     "Chap. IX — Autres IF",             chapitre_9(df)),
    ]

    for fname, titre, tables in chapitres:
        if not tables:
            log(f"  (aucune table pour {titre})")
            continue
        ecrire_chapitre(fname, titre, tables)

    log(f"\n✓ Tous les indicateurs écrits dans : {OUT_DIR}")


if __name__ == "__main__":
    main()
