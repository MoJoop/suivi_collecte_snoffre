# -*- coding: utf-8 -*-
"""Genere Outputs/Relance_PresentationGenerale.xlsx — fichier de relance.

Pour chaque institution (interview__key), liste les variables s01* qui
manquent (NaN ou marquees comme 'donnees non disponibles' apres apurement).

Sorties :
- Outputs/Relance_PresentationGenerale.xlsx (1 onglet par type d'institution)
"""
from __future__ import annotations

import re
import xml.etree.ElementTree as ET
from collections import defaultdict
from pathlib import Path

import pandas as pd
import pyreadstat
from openpyxl import Workbook
from openpyxl.styles import Alignment, Font, PatternFill
from openpyxl.utils import get_column_letter


def load_ddi_question_texts() -> dict:
    """
    Parse les ddi.xml de Inputs/*/Questionnaire/ et retourne un dict
    {var_name: question_text} (le texte affiche a l'enqueteur sur la tablette).

    Survey Solutions exporte un DDI 2.x avec la structure :
        <var ID="V18" name="s01aq09__1">
            <labl>...</labl>            <- variable label
            <qstn>
                <qstnLit>...</qstnLit>  <- TEXTE DE LA QUESTION (cible)
                <ivuInstr>...</ivuInstr>
            </qstn>
        </var>

    Parsing fait via regex (le XML SS contient des namespaces et un BOM
    qui compliquent ElementTree).
    """
    inputs_dir = Path(r"d:/gdi_traitement__/Inputs")
    ddi_files = list(inputs_dir.glob("*/Questionnaire/ddi.xml"))
    # Pattern <var ... name="X" ...>...<qstn><qstnLit>(?:CDATA?)Y</qstnLit>
    var_pattern = re.compile(
        r'<var\b[^>]*\bname="([^"]+)"[^>]*>(.*?)</var>',
        re.DOTALL,
    )
    qstn_pattern = re.compile(
        r"<qstnLit>\s*(?:<!\[CDATA\[)?(.*?)(?:\]\]>)?\s*</qstnLit>",
        re.DOTALL,
    )
    questions: dict = {}
    for ddi in ddi_files:
        try:
            txt = ddi.read_text(encoding="utf-8-sig")
        except Exception:
            continue
        for m in var_pattern.finditer(txt):
            name = m.group(1)
            inner = m.group(2)
            qm = qstn_pattern.search(inner)
            if qm:
                text = qm.group(1).strip()
                # Decoder les entites HTML basiques eventuelles
                text = (text.replace("&nbsp;", " ")
                            .replace("&amp;", "&")
                            .replace("&lt;", "<")
                            .replace("&gt;", ">")
                            .replace("&apos;", "'")
                            .replace("&quot;", '"'))
                text = re.sub(r"\s+", " ", text).strip()
                # Premiere version qui matche fait foi
                if text and name not in questions:
                    questions[name] = text
    return questions


def build_label_map(meta, df_columns) -> dict:
    """
    Construit un mapping `var -> libelle de question` enrichi.

    1. PRIORITE 1 : texte de la question (qstnLit) issu de ddi.xml
       — c'est ce qui s'affiche sur la tablette de l'enqueteur.
    2. PRIORITE 2 : label Stata du var (Survey Solutions metadata).
    3. PRIORITE 3 : label d'origine d'une var pre-reshape (strip du suffixe
       numerique final, ex. s01bq04af1 -> s01bq04af).
    4. Charge en complement les labels des .dta des rosters dans
       DonneesNettoyees/.
    """
    # Source primaire : texte de question (qstnLit) du ddi.xml
    qtext = load_ddi_question_texts()
    base = dict(meta.column_names_to_labels)

    # Charger les labels d'origine depuis les rosters individuels
    rosters_dir = Path(r"d:/gdi_traitement__/DonneesNettoyees")
    extra: dict = {}
    for path in rosters_dir.glob("*.dta"):
        # Skip Base_*_merge.dta (deja chargees via meta) pour eviter les
        # labels degenerates post-reshape
        if path.name.startswith("Base_"):
            continue
        try:
            _, m = pyreadstat.read_dta(str(path), metadataonly=True)
            for v, lbl in m.column_names_to_labels.items():
                if lbl and v not in extra:
                    extra[v] = lbl
        except Exception:
            continue

    # Combiner : priorite a qtext (ddi.xml) > base (Stata labels) > extra
    result = {}
    for v in df_columns:
        # 1. Texte de la question depuis ddi.xml
        lbl = qtext.get(v, "")
        # 2. Fallback sur label Stata
        if not lbl:
            lbl = base.get(v, "") or ""
        # 3. Si label Stata degenere (pattern "<num> <varname_origine>"
        # genere par reshape), tenter le var d'origine
        if not lbl or re.match(r"^\d+\s+s\d+\w+$", lbl.strip()):
            stripped = re.sub(r"\d+$", "", v)
            if stripped != v:
                better = qtext.get(stripped) or extra.get(stripped) or base.get(stripped)
                if better:
                    m = re.search(r"(\d+)$", v)
                    suffix = f"[mod {m.group(1)}] " if m else ""
                    lbl = f"{suffix}{better}"
        # 4. Fallback final sur les rosters individuels
        if not lbl:
            lbl = extra.get(v, "")
        result[v] = lbl
    return result


def format_var_label(var: str, labels: dict, max_label_len: int = 100) -> str:
    """Retourne 'var : label tronque' ou juste 'var' si pas de label."""
    lbl = (labels.get(var) or "").strip()
    if not lbl:
        return var
    if len(lbl) > max_label_len:
        lbl = lbl[: max_label_len - 1] + "…"
    return f"{var} : {lbl}"

ROOT = Path(r"d:/gdi_traitement__")
SRC = ROOT / "DonneesNettoyees" / "Base_Offre_merge.dta"
OUT_DIR = ROOT / "Outputs"

# Sections traitees : (prefixe regex, nom de fichier de sortie, libelle)
SECTIONS = [
    ("s01", "Relance_PresentationGenerale.xlsx",
            "Section I — Présentation Générale"),
    ("s02", "Relance_BanquesIMFPosteTresor.xlsx",
            "Section II — Banques / IMF / Poste / Trésor"),
    ("s03", "Relance_Assurances.xlsx",
            "Section III — Assurances"),
    ("s04", "Relance_EME.xlsx",
            "Section IV — Établissements de Monnaie Électronique (EME)"),
    ("s05", "Relance_Qualite.xlsx",
            "Section V — Qualité (portefeuille, créances)"),
    ("s06", "Relance_Refinancement.xlsx",
            "Section VI — Opérations de Refinancement (IMF)"),
    ("s07", "Relance_Transferts.xlsx",
            "Section VII — Transferts (national / UEMOA / RDM)"),
    ("s08", "Relance_AutresIF.xlsx",
            "Section VIII — Autres Institutions Financières et Assimilées"),
    ("s09", "Relance_Synthese.xlsx",
            "Section IX — Synthèse / Questions Transversales"),
]

# Types d'institutions (s01aq01)
INSTITUTIONS = {
    1: "Banque",
    2: "IMF",
    3: "Poste",
    4: "Tresor",
    5: "Assurance",
    6: "EME",
    7: "Intervenants AMF",
    8: "Fonds garantie",
    9: "Credit-bail",
    10: "Fonds nationaux",
    11: "Caisse retraites",
    12: "Capital-risque",
}


def is_missing(val) -> bool:
    """True si valeur manquante (NaN, None, ou chaine vide)."""
    if val is None:
        return True
    if isinstance(val, float) and pd.isna(val):
        return True
    if isinstance(val, str) and val.strip() == "":
        return True
    return False


def build_workbook(df, meta, labels, prefix: str, section_label: str,
                   out_path: Path) -> dict:
    """Construit un fichier Excel de relance pour les variables debutant
    par `prefix` (ex. 's01', 's02', 's03'). Retourne un resume."""

    section_pattern = re.compile(rf"^{prefix}")
    EXCLUDE_FIXED = {"s01aq01", "s01aq02", "s01aq03", "s01aq04",
                     "interview__key", "interview__id"}
    target_vars = [v for v in df.columns
                   if section_pattern.match(v)
                   and v not in EXCLUDE_FIXED
                   and not v.endswith("__id")]
    print(f"  variables {prefix}* analysees : {len(target_vars)}")
    n_with_label = sum(1 for v in target_vars if labels.get(v))
    print(f"  variables avec libelle exploitable : {n_with_label}/{len(target_vars)}")

    # Pour chaque institution, lister les vars manquantes
    missing_per_inst: dict[str, dict] = {}
    for _, row in df.iterrows():
        key = row.get("interview__key")
        if pd.isna(key) or key is None:
            continue
        inst_type = row.get("s01aq01")
        if pd.isna(inst_type):
            inst_type = -1
        missing = []
        for v in target_vars:
            if is_missing(row[v]):
                missing.append(v)
        missing_per_inst[str(key)] = {
            "s01aq01": int(inst_type) if inst_type != -1 else None,
            "s01aq02": row.get("s01aq02") or "",
            "s01aq03": row.get("s01aq03") or "",
            "s01aq04": row.get("s01aq04") or "",
            "missing": missing,
            "n_missing": len(missing),
        }
    print(f"  institutions traitees : {len(missing_per_inst)}")

    # ===== Construction du workbook =====
    out_path.parent.mkdir(parents=True, exist_ok=True)
    wb = Workbook()
    s01_vars = target_vars  # alias pour compat avec le code existant
    OUT = out_path  # alias
    wb.remove(wb.active)  # supprime l'onglet par defaut

    HEADER_FILL = PatternFill("solid", fgColor="1F4E79")
    HEADER_FONT = Font(bold=True, color="FFFFFF", size=10)
    ALERT_FILL = PatternFill("solid", fgColor="FFE699")  # jaune doux
    ALIGN_CENTER = Alignment(horizontal="center", vertical="center", wrap_text=True)
    ALIGN_LEFT = Alignment(horizontal="left", vertical="center", wrap_text=True)

    # ============ Onglet SYNTHESE ============
    ws = wb.create_sheet("Synthese")
    ws.append(["Type d'institution", "n institutions", "Vars s01* totales",
               "Moyenne vars manquantes / inst", "Median manquants",
               "Max manquants"])
    for col in range(1, 7):
        c = ws.cell(row=1, column=col)
        c.fill = HEADER_FILL
        c.font = HEADER_FONT
        c.alignment = ALIGN_CENTER
    by_type = defaultdict(list)
    for k, v in missing_per_inst.items():
        by_type[v["s01aq01"]].append(v["n_missing"])
    for inst_id in sorted(by_type, key=lambda x: (x is None, x)):
        label = INSTITUTIONS.get(inst_id, "Non classe")
        nmiss = by_type[inst_id]
        ws.append([
            f"{inst_id} - {label}" if inst_id else "(NA)",
            len(nmiss),
            len(s01_vars),
            round(sum(nmiss) / len(nmiss), 1) if nmiss else 0,
            int(pd.Series(nmiss).median()) if nmiss else 0,
            max(nmiss) if nmiss else 0,
        ])
    ws.column_dimensions["A"].width = 28
    for letter in "BCDEF":
        ws.column_dimensions[letter].width = 18
    ws.freeze_panes = "A2"

    # ============ Onglet WIDE (1 ligne / institution, vars manquantes
    #              listees une par colonne) ============
    ws = wb.create_sheet("Relance_Wide")
    max_missing = max((v["n_missing"] for v in missing_per_inst.values()),
                      default=0)
    headers = ["interview__key", "responsible", "s01aq01_label",
               "s01aq02 (Nom institution)", "s01aq03 (Sigle)", "n_manquants"]
    headers += [f"manq_{i+1}" for i in range(max_missing)]
    ws.append(headers)
    for col in range(1, len(headers) + 1):
        c = ws.cell(row=1, column=col)
        c.fill = HEADER_FILL
        c.font = HEADER_FONT
        c.alignment = ALIGN_CENTER
    # Trier par type d'institution puis par nb manquants desc
    items = sorted(missing_per_inst.items(),
                   key=lambda kv: (kv[1]["s01aq01"] or 99, -kv[1]["n_missing"]))
    for key, v in items:
        label = INSTITUTIONS.get(v["s01aq01"], "Non classe")
        row = [key, "", f"{v['s01aq01']} - {label}",
               v["s01aq02"], v["s01aq03"], v["n_missing"]]
        row += [format_var_label(var, labels) for var in v["missing"]]
        row += [""] * (max_missing - v["n_missing"])
        ws.append(row)
    ws.freeze_panes = "C2"
    ws.column_dimensions["A"].width = 14
    ws.column_dimensions["B"].width = 18
    ws.column_dimensions["C"].width = 22
    ws.column_dimensions["D"].width = 35
    ws.column_dimensions["E"].width = 14
    ws.column_dimensions["F"].width = 12
    for i in range(7, 7 + max_missing):
        ws.column_dimensions[get_column_letter(i)].width = 50
    # Highlight rows where n_manquants is high (top quartile)
    if items:
        nmiss_list = [v["n_missing"] for _, v in items]
        q3 = pd.Series(nmiss_list).quantile(0.75)
        for r_idx, (_, v) in enumerate(items, start=2):
            if v["n_missing"] >= q3 and v["n_missing"] > 0:
                ws.cell(row=r_idx, column=6).fill = ALERT_FILL

    # ============ Onglets PAR TYPE D'INSTITUTION ============
    for inst_id in sorted(by_type, key=lambda x: (x is None, x)):
        if inst_id is None:
            continue
        sheet_name = f"{inst_id}_{INSTITUTIONS.get(inst_id, 'NC')[:25]}"
        sheet_name = sheet_name.replace("/", "-")[:31]
        ws = wb.create_sheet(sheet_name)
        sub_items = [(k, v) for k, v in items if v["s01aq01"] == inst_id]
        if not sub_items:
            continue
        max_m = max(v["n_missing"] for _, v in sub_items) or 1
        headers = ["interview__key", "responsible",
                   "s01aq02 (Nom institution)", "s01aq03 (Sigle)",
                   "n_manquants"]
        headers += [f"manq_{i+1}" for i in range(max_m)]
        ws.append(headers)
        for col in range(1, len(headers) + 1):
            c = ws.cell(row=1, column=col)
            c.fill = HEADER_FILL
            c.font = HEADER_FONT
            c.alignment = ALIGN_CENTER
        for key, v in sub_items:
            row = [key, "", v["s01aq02"], v["s01aq03"], v["n_missing"]]
            row += [format_var_label(var, labels) for var in v["missing"]]
            row += [""] * (max_m - v["n_missing"])
            ws.append(row)
        ws.freeze_panes = "B2"
        ws.column_dimensions["A"].width = 14
        ws.column_dimensions["B"].width = 18
        ws.column_dimensions["C"].width = 35
        ws.column_dimensions["D"].width = 14
        ws.column_dimensions["E"].width = 12
        for i in range(6, 6 + max_m):
            ws.column_dimensions[get_column_letter(i)].width = 50

    # ============ Onglet LONG (1 ligne / (institution, var manquante)) ============
    ws = wb.create_sheet("Relance_Long")
    ws.append(["interview__key", "responsible", "s01aq01_label",
               "s01aq02 (Nom institution)", "s01aq03 (Sigle)",
               "variable_manquante", "label_variable"])
    for col in range(1, 8):
        c = ws.cell(row=1, column=col)
        c.fill = HEADER_FILL
        c.font = HEADER_FONT
        c.alignment = ALIGN_CENTER
    for key, v in items:
        label = INSTITUTIONS.get(v["s01aq01"], "Non classe")
        for var in v["missing"]:
            ws.append([key, "", f"{v['s01aq01']} - {label}",
                       v["s01aq02"], v["s01aq03"], var,
                       (labels.get(var) or "")[:120]])
    ws.freeze_panes = "B2"
    ws.column_dimensions["A"].width = 14
    ws.column_dimensions["B"].width = 18
    ws.column_dimensions["C"].width = 22
    ws.column_dimensions["D"].width = 32
    ws.column_dimensions["E"].width = 12
    ws.column_dimensions["F"].width = 18
    ws.column_dimensions["G"].width = 50

    # Reordonner : Synthese en premier, puis Wide, puis par type, puis Long
    sheet_order = ["Synthese", "Relance_Wide"]
    sheet_order += [s for s in wb.sheetnames if s not in sheet_order
                    and s != "Relance_Long"]
    sheet_order += ["Relance_Long"]
    wb._sheets = [wb[s] for s in sheet_order if s in wb.sheetnames]

    wb.save(OUT)
    print(f"  -> {OUT}")
    n_total = sum(len(v) for v in by_type.values())
    n_avec_manq = sum(1 for _, v in items if v["n_missing"] > 0)
    return {
        "n_inst": n_total,
        "n_avec_manq": n_avec_manq,
        "n_sans_manq": n_total - n_avec_manq,
        "n_vars": len(s01_vars),
        "n_onglets": len(wb.sheetnames),
        "out": str(OUT),
    }


def main() -> None:
    print(f"[1/2] Chargement {SRC.name}...")
    df, meta = pyreadstat.read_dta(str(SRC))
    print(f"  shape: {df.shape}")

    print("[2/2] Construction du mapping enrichi var -> libelle de question...")
    labels = build_label_map(meta, df.columns)
    print(f"  ddi.xml + Stata labels combines : {sum(1 for v in labels.values() if v)}/{len(labels)}")

    summary = []
    for prefix, fname, section_label in SECTIONS:
        print()
        print(f"===== {section_label} (prefixe {prefix}*) =====")
        out_path = OUT_DIR / fname
        info = build_workbook(df, meta, labels, prefix, section_label, out_path)
        info["section"] = section_label
        summary.append(info)

    print()
    print("=" * 70)
    print("RESUME GLOBAL")
    print("=" * 70)
    for s in summary:
        print(f"\n{s['section']}")
        print(f"  Fichier  : {s['out']}")
        print(f"  Vars     : {s['n_vars']}")
        print(f"  Inst     : {s['n_inst']} (avec manq : {s['n_avec_manq']}, "
              f"sans : {s['n_sans_manq']})")
        print(f"  Onglets  : {s['n_onglets']}")


if __name__ == "__main__":
    main()
