# -*- coding: utf-8 -*-
"""Tableau de bord — taux de progression de l'apurement par section x type.

Croise les 9 fichiers Outputs/Relance_*.xlsx avec Base_Offre_merge.dta pour
produire :
- une matrice heatmap (section x type d'institution)
- un detail par institution
- un top 20 des cas a relancer en priorite

Sortie : Outputs/Dashboard_Progression.xlsx
"""
from __future__ import annotations

import re
from pathlib import Path

import pandas as pd
import pyreadstat
from openpyxl import Workbook, load_workbook
from openpyxl.formatting.rule import ColorScaleRule
from openpyxl.styles import Alignment, Font, PatternFill
from openpyxl.utils import get_column_letter

ROOT = Path(r"d:/gdi_traitement__")
SRC_DTA = ROOT / "DonneesNettoyees" / "Base_Offre_merge.dta"
OUTPUTS = ROOT / "Outputs"
OUT = OUTPUTS / "Dashboard_Progression.xlsx"

INSTITUTIONS = {
    1: "Banque", 2: "IMF", 3: "Poste", 4: "Trésor",
    5: "Assurance", 6: "EME", 7: "Intervenants AMF",
    8: "Fonds garantie", 9: "Crédit-bail",
    10: "Fonds nationaux", 11: "Caisse retraites",
    12: "Capital-risque",
}

# Pour chaque section, types d'institution pertinents (autres = n/a)
SECTION_PERTINENCE = {
    "I":    list(range(1, 13)),           # toutes
    "II":   [1, 2, 3, 4, 9],              # banques + IMF + Poste + Tresor + EFCB
    "III":  [5],                           # assurances
    "IV":   [6],                           # EME
    "V":    [1, 2, 3, 4, 9],              # qualite portefeuille
    "VI":   [2],                           # refinancement specifique IMF
    "VII":  [1, 2, 3, 6],                  # transferts
    "VIII": [7, 8, 9, 10, 11, 12],        # autres IF
    "IX":   list(range(1, 13)),           # synthese transversale
}

SECTION_FILES = {
    "I":    ("Relance_PresentationGenerale.xlsx",       "Section I — Présentation Générale"),
    "II":   ("Relance_BanquesIMFPosteTresor.xlsx",      "Section II — Banques / IMF / Poste / Trésor"),
    "III":  ("Relance_Assurances.xlsx",                  "Section III — Assurances"),
    "IV":   ("Relance_EME.xlsx",                         "Section IV — EME"),
    "V":    ("Relance_Qualite.xlsx",                     "Section V — Qualité portefeuille"),
    "VI":   ("Relance_Refinancement.xlsx",               "Section VI — Refinancement (IMF)"),
    "VII":  ("Relance_Transferts.xlsx",                  "Section VII — Transferts"),
    "VIII": ("Relance_AutresIF.xlsx",                    "Section VIII — Autres IF"),
    "IX":   ("Relance_Synthese.xlsx",                    "Section IX — Synthèse"),
}


def parse_inst_label(label: str) -> int | None:
    """'1 - Banque' -> 1"""
    if not label:
        return None
    m = re.match(r"^\s*(\d+)\b", str(label))
    return int(m.group(1)) if m else None


def load_section_relance(section: str) -> tuple[pd.DataFrame, int]:
    """
    Charge l'onglet Relance_Wide d'un fichier Relance_*.xlsx.
    Retourne (df, n_vars_total_dans_section).
    Le n_vars est lu depuis l'onglet Synthese.
    """
    fname, _ = SECTION_FILES[section]
    path = OUTPUTS / fname
    if not path.exists():
        return pd.DataFrame(), 0

    wb = load_workbook(path, read_only=True, data_only=True)
    # Onglet Relance_Wide : (key, responsible, s01aq01_label, ..., n_manquants, manq_*)
    ws = wb["Relance_Wide"]
    headers = [c.value for c in ws[1]]
    rows = []
    for row in ws.iter_rows(min_row=2, values_only=True):
        if row[0] is None:
            continue
        rec = dict(zip(headers, row))
        rec["s01aq01"] = parse_inst_label(rec.get("s01aq01_label", ""))
        rows.append({
            "interview__key": rec.get("interview__key", ""),
            "s01aq01": rec["s01aq01"],
            "s01aq02": rec.get("s01aq02 (Nom institution)", ""),
            "s01aq03": rec.get("s01aq03 (Sigle)", ""),
            "n_manquants": int(rec.get("n_manquants", 0) or 0),
        })
    df = pd.DataFrame(rows)

    # n_vars total de la section : dans Synthese col "Vars s01* totales"
    ws_synth = wb["Synthese"]
    n_vars = 0
    headers_synth = [c.value for c in ws_synth[1]]
    col_idx = None
    for i, h in enumerate(headers_synth):
        if h and "totales" in str(h).lower():
            col_idx = i
            break
    if col_idx is not None:
        for row in ws_synth.iter_rows(min_row=2, values_only=True):
            if row[col_idx]:
                n_vars = int(row[col_idx])
                break
    wb.close()
    return df, n_vars


def main() -> None:
    print("[1/4] Chargement Base_Offre_merge.dta...")
    df_main, _ = pyreadstat.read_dta(str(SRC_DTA))
    n_inst_total = len(df_main)
    counts_by_type = df_main["s01aq01"].dropna().astype(int).value_counts().to_dict()
    print(f"  {n_inst_total} institutions, repartition : {counts_by_type}")

    print("[2/4] Chargement des 9 fichiers Relance_*.xlsx...")
    sections_data = {}
    for section in SECTION_FILES:
        df_sec, n_vars = load_section_relance(section)
        if df_sec.empty:
            print(f"  ! {section} : fichier absent ou vide")
            continue
        sections_data[section] = (df_sec, n_vars)
        print(f"  {section}: {len(df_sec)} institutions, {n_vars} vars")

    print("[3/4] Calcul de la matrice de progression...")
    types_present = sorted({t for t in counts_by_type if t in INSTITUTIONS})

    # Matrice taux : section x type
    matrice = []
    for section in SECTION_FILES:
        if section not in sections_data:
            continue
        df_sec, n_vars = sections_data[section]
        row = {"Section": f"{section} — {SECTION_FILES[section][1].split('—', 1)[1].strip()}"}
        for t in types_present:
            if t not in SECTION_PERTINENCE[section]:
                row[INSTITUTIONS[t]] = None  # n/a
                continue
            n_inst_t = counts_by_type.get(t, 0)
            if n_inst_t == 0 or n_vars == 0:
                row[INSTITUTIONS[t]] = None
                continue
            sub = df_sec[df_sec["s01aq01"] == t]
            n_manq_t = int(sub["n_manquants"].sum())
            n_attendu = n_inst_t * n_vars
            taux = 1 - n_manq_t / n_attendu
            row[INSTITUTIONS[t]] = round(100 * taux, 1)
        matrice.append(row)
    df_matrice = pd.DataFrame(matrice)

    # Detail par institution : 1 ligne / institution, colonnes = sections
    print("[4/4] Detail par institution + top relances...")
    detail = {}
    for section, (df_sec, n_vars) in sections_data.items():
        for _, r in df_sec.iterrows():
            key = r["interview__key"]
            t = r["s01aq01"]
            detail.setdefault(key, {
                "interview__key": key,
                "type": INSTITUTIONS.get(t, "?"),
                "s01aq01": t,
                "s01aq02": r["s01aq02"],
                "s01aq03": r["s01aq03"],
                "n_manq_total": 0,
            })
            # Calcul taux par section pour cette institution
            if t in SECTION_PERTINENCE[section] and n_vars > 0:
                taux = 1 - (r["n_manquants"] / n_vars)
                detail[key][f"taux_{section}"] = round(100 * taux, 1)
                detail[key][f"manq_{section}"] = int(r["n_manquants"])
                detail[key]["n_manq_total"] += int(r["n_manquants"])
            else:
                detail[key][f"taux_{section}"] = None
                detail[key][f"manq_{section}"] = 0
    df_detail = pd.DataFrame(list(detail.values()))
    df_detail = df_detail.sort_values(["s01aq01", "n_manq_total"], ascending=[True, False])

    # Top 20 cas a relancer
    df_top = df_detail.sort_values("n_manq_total", ascending=False).head(20)

    # ============ ECRITURE EXCEL ============
    OUT.parent.mkdir(parents=True, exist_ok=True)
    wb = Workbook()
    wb.remove(wb.active)

    HEADER_FILL = PatternFill("solid", fgColor="1F4E79")
    HEADER_FONT = Font(bold=True, color="FFFFFF", size=10)
    NA_FILL = PatternFill("solid", fgColor="D9D9D9")
    ALIGN_C = Alignment(horizontal="center", vertical="center")

    # ===== Onglet Matrice (heatmap) =====
    ws = wb.create_sheet("Matrice")
    ws.append(["Section"] + [INSTITUTIONS[t] for t in types_present])
    for col in range(1, ws.max_column + 1):
        c = ws.cell(row=1, column=col)
        c.fill = HEADER_FILL
        c.font = HEADER_FONT
        c.alignment = ALIGN_C
    for _, r in df_matrice.iterrows():
        vals = [r["Section"]] + [r[INSTITUTIONS[t]] for t in types_present]
        ws.append(vals)
    # Format des cellules : pourcentage + n/a en gris
    last_row = ws.max_row
    last_col = ws.max_column
    for row in range(2, last_row + 1):
        for col in range(2, last_col + 1):
            c = ws.cell(row=row, column=col)
            if c.value is None:
                c.value = "n/a"
                c.fill = NA_FILL
                c.alignment = ALIGN_C
                c.font = Font(italic=True, color="666666")
            else:
                c.number_format = '0.0"%"'
                c.alignment = ALIGN_C
    # Heatmap : echelle de couleurs sur les valeurs numeriques
    rule = ColorScaleRule(
        start_type="num", start_value=0,   start_color="F8696B",  # rouge
        mid_type="num",   mid_value=50,    mid_color="FFEB84",    # jaune
        end_type="num",   end_value=100,   end_color="63BE7B",    # vert
    )
    cell_range = f"B2:{get_column_letter(last_col)}{last_row}"
    ws.conditional_formatting.add(cell_range, rule)
    ws.column_dimensions["A"].width = 38
    for col in range(2, last_col + 1):
        ws.column_dimensions[get_column_letter(col)].width = 14
    ws.freeze_panes = "B2"

    # ===== Onglet Detail_Inst =====
    ws = wb.create_sheet("Detail_Inst")
    cols = ["interview__key", "type", "s01aq02", "s01aq03", "n_manq_total"]
    for s in SECTION_FILES:
        cols.append(f"taux_{s}")
        cols.append(f"manq_{s}")
    ws.append(cols)
    for col in range(1, len(cols) + 1):
        c = ws.cell(row=1, column=col)
        c.fill = HEADER_FILL
        c.font = HEADER_FONT
        c.alignment = ALIGN_C
    for _, r in df_detail.iterrows():
        ws.append([r.get(c, "") if r.get(c) is not None else "" for c in cols])
    # Format taux % + heatmap par colonne
    for s in SECTION_FILES:
        col_letter = get_column_letter(cols.index(f"taux_{s}") + 1)
        rng = f"{col_letter}2:{col_letter}{ws.max_row}"
        ws.conditional_formatting.add(rng, rule)
        for row in range(2, ws.max_row + 1):
            c = ws[f"{col_letter}{row}"]
            if isinstance(c.value, (int, float)):
                c.number_format = '0.0"%"'
                c.alignment = ALIGN_C
            elif c.value in (None, ""):
                c.value = "n/a"
                c.fill = NA_FILL
                c.font = Font(italic=True, color="999999")
                c.alignment = ALIGN_C
    ws.column_dimensions["A"].width = 14
    ws.column_dimensions["B"].width = 18
    ws.column_dimensions["C"].width = 32
    ws.column_dimensions["D"].width = 14
    ws.column_dimensions["E"].width = 14
    for i in range(6, len(cols) + 1):
        ws.column_dimensions[get_column_letter(i)].width = 11
    ws.freeze_panes = "F2"

    # ===== Onglet Top_Relances =====
    ws = wb.create_sheet("Top_Relances")
    ws.append(["#", "interview__key", "type", "s01aq02 (Nom)", "s01aq03 (Sigle)",
               "n_manq_total", "Sections les + en retard"])
    for col in range(1, 8):
        c = ws.cell(row=1, column=col)
        c.fill = HEADER_FILL
        c.font = HEADER_FONT
        c.alignment = ALIGN_C
    for i, (_, r) in enumerate(df_top.iterrows(), 1):
        retard = []
        for s in SECTION_FILES:
            taux = r.get(f"taux_{s}")
            if isinstance(taux, (int, float)) and taux < 50:
                retard.append(f"{s} ({taux:.0f}%)")
        ws.append([i, r["interview__key"], r["type"], r["s01aq02"],
                   r["s01aq03"], r["n_manq_total"], ", ".join(retard) or "—"])
    ws.column_dimensions["A"].width = 5
    ws.column_dimensions["B"].width = 14
    ws.column_dimensions["C"].width = 18
    ws.column_dimensions["D"].width = 32
    ws.column_dimensions["E"].width = 14
    ws.column_dimensions["F"].width = 14
    ws.column_dimensions["G"].width = 50
    ws.freeze_panes = "A2"

    # ===== Onglet Methodologie =====
    ws = wb.create_sheet("Methodologie")
    notes = [
        ("Méthodologie du Dashboard de progression d'apurement", True),
        ("", False),
        ("Indicateur : Taux d'apurement(Section, Type)", True),
        ("Formule    : 1 - (cellules_manquantes / cellules_attendues)", False),
        ("           où cellules_attendues = N_inst(Type) × N_vars(Section)", False),
        ("           et cellules_manquantes = somme des n_manquants pour", False),
        ("           les institutions de Type dans Outputs/Relance_<Section>.xlsx", False),
        ("", False),
        ("Pertinence : pour chaque section, seuls les types d'institutions concernés", True),
        ("             entrent dans le calcul (les autres affichent « n/a » en gris).", False),
        ("", False),
        ("  Section I (Présentation)        : tous les types", False),
        ("  Section II (Banques/IMF/Poste/Trésor) : 1, 2, 3, 4, 9 (EFCB)", False),
        ("  Section III (Assurances)        : 5", False),
        ("  Section IV (EME)                : 6", False),
        ("  Section V (Qualité)             : 1, 2, 3, 4, 9", False),
        ("  Section VI (Refinancement IMF)  : 2", False),
        ("  Section VII (Transferts)        : 1, 2, 3, 6", False),
        ("  Section VIII (Autres IF)        : 7, 8, 9, 10, 11, 12", False),
        ("  Section IX (Synthèse)           : tous les types", False),
        ("", False),
        ("Lecture des couleurs :", True),
        ("  Vert   ≥ 80 %  : section quasi complète, peu de relance nécessaire", False),
        ("  Jaune  50-80 % : zone d'attention, planifier des relances ciblées", False),
        ("  Rouge  < 50 %  : retard critique, relance prioritaire", False),
        ("  Gris « n/a »   : section non applicable à ce type d'institution", False),
        ("", False),
        ("Source des données :", True),
        (f"  Base : {SRC_DTA}", False),
        (f"  Relances : {OUTPUTS}/Relance_*.xlsx (9 fichiers)", False),
    ]
    for line, is_bold in notes:
        ws.append([line])
        if is_bold:
            ws.cell(row=ws.max_row, column=1).font = Font(bold=True, size=11,
                                                          color="1F4E79")
    ws.column_dimensions["A"].width = 100

    wb.save(OUT)
    print()
    print(f"OK -> {OUT}")
    print()
    print("=== APERCU MATRICE ===")
    print(df_matrice.to_string(index=False))


if __name__ == "__main__":
    main()
