#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""requete_lib.py — Helpers communs aux requêtes R01 à R34.

Patron impose par le cahier (reqs/CAHIER_DE_REQUETES.md) :
  - Reconciliation entre bases (s01bq04, categoriesClients, categoriesComptes)
  - Colonnes : interview__key, Sigle (s01aq03), Institution (s01aq02),
              Responsable (responsible)
  - PDM (part de marche), Ranking, Cumul_PDM quand applicable
  - Format %20.0fc pour les grands nombres (Stata). En Python : format espace.
  - Export Excel : un onglet par type d'institution (s01aq01)
"""
from __future__ import annotations

import os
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
DATA_DIR = Path(os.environ.get(
    "GDI_DATA_DIR", str(ROOT / "Dataout" / "base_corrigee_v2")))
OUT_DIR = ROOT / "Rapports" / "Requetes"
OUT_DIR.mkdir(parents=True, exist_ok=True)

INST_LABELS = {
    1: "Banque", 2: "IMF", 3: "Poste", 4: "Tresor", 5: "Assurance",
    6: "EME", 7: "AMF-UEMOA", 8: "Fonds de garantie",
    9: "Credit-bail", 10: "Fonds nationaux",
    11: "Caisse de retraites", 12: "Capital-risque",
}


def log(m: str = "") -> None:
    print(f"[{datetime.now().strftime('%H:%M:%S')}] {m}")


# ─────────────────────────────────────────────────────────────────────
# Chargement
# ─────────────────────────────────────────────────────────────────────
_CACHE: dict[str, pd.DataFrame] = {}


def load(name: str) -> pd.DataFrame:
    """Charge un .dta avec cache. Renvoie DataFrame vide si absent."""
    if name in _CACHE:
        return _CACHE[name].copy()
    p = DATA_DIR / name
    if not p.exists():
        log(f"  ! {name} absent de {DATA_DIR}")
        _CACHE[name] = pd.DataFrame()
        return _CACHE[name].copy()
    try:
        df = pd.read_stata(p, convert_categoricals=False)
    except Exception as e:
        log(f"  ! {name} illisible : {e!r}")
        df = pd.DataFrame()
    _CACHE[name] = df
    return df.copy()


def base_identite() -> pd.DataFrame:
    """Renvoie un DataFrame avec colonnes Interview_Key/Sigle/Institution/
    Responsable/Type et s01aq01."""
    main = load("OffreServiceFinSN2.dta")
    diag = load("interview__diagnostics.dta")
    cols_main = ["interview__key", "s01aq01", "s01aq02", "s01aq03"]
    cols_main = [c for c in cols_main if c in main.columns]
    out = main[cols_main].copy()
    if "responsible" in diag.columns:
        out = out.merge(
            diag[["interview__key", "responsible"]],
            on="interview__key", how="left",
        )
    else:
        out["responsible"] = ""
    out = out.rename(columns={
        "interview__key": "Interview_Key",
        "s01aq02": "Institution",
        "s01aq03": "Sigle",
        "responsible": "Responsable",
    })
    out["Type"] = out["s01aq01"].map(INST_LABELS)
    return out


# ─────────────────────────────────────────────────────────────────────
# Calculs PDM / Ranking / Cumul
# ─────────────────────────────────────────────────────────────────────
def ajouter_pdm_rang(df: pd.DataFrame, col_val: str,
                     suffixe: str = "") -> pd.DataFrame:
    """Ajoute PDM, Ranking, Cumul_PDM a partir de `col_val`.
    Calcul global (sur tout le df passe). Pour un calcul par type, filtrer
    avant appel."""
    df = df.copy()
    total = df[col_val].fillna(0).sum()
    pdm_col = f"PDM{suffixe}"
    rk_col = f"Ranking{suffixe}"
    cum_col = f"Cumul_PDM{suffixe}"
    if total == 0:
        df[pdm_col] = 0.0
    else:
        df[pdm_col] = 100.0 * df[col_val].fillna(0) / total
    df[rk_col] = df[col_val].fillna(0).rank(
        method="min", ascending=False).astype(int)
    df = df.sort_values([rk_col, col_val], ascending=[True, False])
    df[cum_col] = df[pdm_col].cumsum().round(2)
    df[pdm_col] = df[pdm_col].round(2)
    return df


# ─────────────────────────────────────────────────────────────────────
# Export Excel (1 onglet par type + synthese)
# ─────────────────────────────────────────────────────────────────────
def _fit_columns(ws, df: pd.DataFrame, max_width: int = 50) -> None:
    for i, col in enumerate(df.columns, start=1):
        letter = get_column_letter(i)
        try:
            max_len = max(len(str(col)) + 2,
                          df[col].astype(str).str.len().max() if len(df) else 10)
        except Exception:
            max_len = 15
        ws.column_dimensions[letter].width = min(max_len, max_width)


def _style_header(ws, df: pd.DataFrame) -> None:
    for c in range(1, len(df.columns) + 1):
        cell = ws.cell(row=1, column=c)
        cell.font = Font(bold=True, color="FFFFFF")
        cell.fill = PatternFill(
            start_color="305496", end_color="305496", fill_type="solid")
        cell.alignment = Alignment(horizontal="center", wrap_text=True)


def ecrire_excel(nom_fichier: str,
                 onglets: dict[str, pd.DataFrame]) -> Path:
    """Ecrit un xlsx avec les onglets donnes (clefs = nom onglet)."""
    out = OUT_DIR / nom_fichier
    with pd.ExcelWriter(out, engine="openpyxl") as writer:
        # Synthese en tete
        synth_lignes = []
        for sh, df in onglets.items():
            synth_lignes.append({"Onglet": sh, "Lignes": len(df),
                                  "Colonnes": len(df.columns) if not df.empty else 0})
        synth_df = pd.DataFrame(synth_lignes)
        synth_df.to_excel(writer, sheet_name="_Synthese", index=False)
        _style_header(writer.sheets["_Synthese"], synth_df)
        _fit_columns(writer.sheets["_Synthese"], synth_df)

        for sh, df in onglets.items():
            safe = re.sub(r"[\\/?*\[\]:]", "-", sh)[:31] or "Vide"
            if df is None or df.empty:
                df = pd.DataFrame({"Note": ["(aucune donnee exploitable)"]})
            df.to_excel(writer, sheet_name=safe, index=False)
            ws = writer.sheets[safe]
            ws.freeze_panes = "A2"
            _style_header(ws, df)
            _fit_columns(ws, df)
    log(f"  ✓ {out.name} ({len(onglets)} onglet(s))")
    return out


def onglets_par_type(df: pd.DataFrame, col_type: str = "s01aq01",
                     inclure_global: bool = True) -> dict[str, pd.DataFrame]:
    """Decoupe un DataFrame en un onglet par type d'institution."""
    out: dict[str, pd.DataFrame] = {}
    if inclure_global:
        out["Global"] = df.drop(columns=[col_type], errors="ignore")
    if col_type not in df.columns:
        return out
    for code, sub in df.groupby(col_type, dropna=False):
        lbl = INST_LABELS.get(int(code), f"Type_{int(code)}") \
            if pd.notna(code) else "NR"
        out[lbl] = sub.drop(columns=[col_type])
    return out


# ─────────────────────────────────────────────────────────────────────
# Generation .do (template commun)
# ─────────────────────────────────────────────────────────────────────
def emettre_do(numero: int, titre: str, corps_stata: str,
               fichier_sortie_xlsx: str,
               source_dta: str = "",
               vars_valeur: list[str] | None = None,
               avec_pdm: bool = True,
               filtre_type: str = "") -> Path:
    """Ecrit un do-file Stata EXECUTABLE suivant le patron requete1.do.

    Parametres :
      numero              numero de requete
      titre               titre du rapport
      corps_stata         code Stata additionnel a inserer
      fichier_sortie_xlsx nom du .xlsx produit
      source_dta          .dta source principal (ex. "localites.dta")
      vars_valeur         variables a analyser (pour PDM/Ranking/Cumul)
      avec_pdm            calculer PDM/Ranking/Cumul
      filtre_type         filtre Stata ex. "inlist(s01aq01,1,2,3,4)"
    """
    req_dir = ROOT / "requetes"
    req_dir.mkdir(exist_ok=True)
    path = req_dir / f"requete{numero}.do"
    vars_valeur = vars_valeur or []
    var_pdm = vars_valeur[0] if vars_valeur and avec_pdm else ""

    # Squelette standard
    preambule = f"""/*======================================================================
 Requete R{numero:02d} — {titre}
 Generee automatiquement le {datetime.now():%Y-%m-%d %H:%M}
 Cahier : CAHIER_DE_REQUETES.md
 Patron : reconciliation, Interview_Key/Sigle/Institution/Responsable,
          PDM/Ranking/Cumul, format %20.0fc, un onglet par type s01aq01.
======================================================================*/

clear all
set more off
cap log close
set linesize 255

global root    "D:/gdi_traitement"
global datain  "$root/Dataout/base_corrigee_v2"
global dataout "$root/Rapports/Requetes"
cap mkdir "$dataout"

log using "$root/Log/requete{numero}.log", replace
"""

    # Si source_dta est un roster, on charge d'abord puis on merge avec main+diag
    if source_dta and source_dta != "OffreServiceFinSN2.dta":
        load_block = f"""
* 1. Chargement roster {source_dta}
use "$datain/{source_dta}", clear

* 2. Merge avec fichier principal pour Sigle, Institution, Type
merge m:1 interview__key using "$datain/OffreServiceFinSN2.dta", ///
    keepusing(s01aq01 s01aq02 s01aq03) keep(master match) nogen

* 3. Merge avec diagnostics pour Responsable
merge m:1 interview__key using "$datain/interview__diagnostics.dta", ///
    keepusing(responsible) keep(master match) nogen
"""
    else:
        load_block = f"""
* 1. Chargement fichier principal
use "$datain/OffreServiceFinSN2.dta", clear

* 2. Merge avec diagnostics
merge 1:1 interview__key using "$datain/interview__diagnostics.dta", ///
    keepusing(responsible) keep(master match) nogen
"""

    # Filtre type si precise
    filtre_block = ""
    if filtre_type:
        filtre_block = f"\n* 4. Filtre type institution\nkeep if {filtre_type}\n"

    # Formatage
    fmt_block = ""
    for v in vars_valeur:
        fmt_block += f'format {v} %20.0fc\n'

    # Rename des colonnes d'identite
    rename_block = """
* 5. Colonnes d'identite standard
rename interview__key Interview_Key
rename s01aq02 Institution
rename s01aq03 Sigle
rename responsible Responsable
"""

    # PDM / Ranking / Cumul
    pdm_block = ""
    if avec_pdm and var_pdm:
        pdm_block = f"""
* 6. PDM / Ranking / Cumul_PDM sur {var_pdm}
egen _total_{var_pdm} = total({var_pdm}), missing
gen PDM = 100 * {var_pdm} / _total_{var_pdm}
format PDM %6.2f
drop _total_{var_pdm}
egen Ranking = rank(-{var_pdm}), unique
sort Ranking
gen Cumul_PDM = sum(PDM)
format Cumul_PDM %6.2f
"""

    # Export par type (un onglet par s01aq01)
    export_block = f"""
* 7. Export Excel — un onglet par type s01aq01
cap confirm variable s01aq01
if _rc == 0 {{
    levelsof s01aq01, local(types)
    local first = 1
    foreach t of local types {{
        local lbl : label (s01aq01) `t'
        if "`lbl'" == "" local lbl = "Type_`t'"
        preserve
        keep if s01aq01 == `t'
        if _N > 0 {{
            if `first' == 1 {{
                export excel using "$dataout/{fichier_sortie_xlsx}", ///
                    sheet("`lbl'") firstrow(variables) replace
                local first = 0
            }}
            else {{
                export excel using "$dataout/{fichier_sortie_xlsx}", ///
                    sheet("`lbl'") firstrow(variables) sheetmodify
            }}
        }}
        restore
    }}
    * Onglet Global
    export excel using "$dataout/{fichier_sortie_xlsx}", ///
        sheet("Global") firstrow(variables) sheetmodify
}}
else {{
    export excel using "$dataout/{fichier_sortie_xlsx}", ///
        sheet("Data") firstrow(variables) replace
}}

di as result "✓ requete{numero}.do termine. Sortie : $dataout/{fichier_sortie_xlsx}"
log close
"""

    content = (preambule + load_block + filtre_block
               + "\n* --- Corps specifique (collapse, computes) ---\n"
               + corps_stata
               + "\n* --- Formatage variables de valeur ---\n" + fmt_block
               + rename_block + pdm_block + export_block)
    path.write_text(content, encoding="utf-8")
    return path
