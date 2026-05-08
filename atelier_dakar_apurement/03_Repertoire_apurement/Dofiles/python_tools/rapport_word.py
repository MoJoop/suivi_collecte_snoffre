#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""rapport_word.py — Un document Word par responsable.

Pour chaque responsable (enquêteur) figurant dans Dataout/incoherences.csv,
produit Rapports/Retour_terrain/retour_<responsable>.docx listant toutes
ses incohérences, triées par institution et gravité. Chaque ligne contient
interview__key, nom institution, règle, valeur, message.

Usage :
    python rapport_word.py
"""
from __future__ import annotations

import sys
from datetime import datetime
from pathlib import Path

import pandas as pd
from docx import Document
from docx.enum.table import WD_ALIGN_VERTICAL
from docx.shared import Cm, Pt, RGBColor

try:
    sys.stdout.reconfigure(encoding="utf-8")
except Exception:
    pass

ROOT = Path(__file__).resolve().parent.parent
IN_CSV = ROOT / "Dataout" / "incoherences.csv"
OUT_DIR = ROOT / "Rapports" / "Retour_terrain"
OUT_DIR.mkdir(parents=True, exist_ok=True)

GRAV_LABEL = {
    "BLQ": ("Bloquante", RGBColor(0xC0, 0x00, 0x00)),
    "IMP": ("Importante", RGBColor(0xE8, 0x8B, 0x00)),
    "AVT": ("Avertissement", RGBColor(0x00, 0x5A, 0xA7)),
}


def log(m: str) -> None:
    print(f"[{datetime.now().strftime('%H:%M:%S')}] {m}")


def add_title(doc: Document, text: str, level: int = 1) -> None:
    doc.add_heading(text, level=level)


def _fmt_date(d: datetime) -> str:
    return d.strftime("%d/%m/%Y %H:%M")


def un_document_par_responsable(df: pd.DataFrame, responsable: str) -> Path:
    sub = df[df["responsible"] == responsable].copy()
    if sub.empty:
        return None  # type: ignore[return-value]
    # Nettoyer le nom de fichier
    fname = "".join(c if c.isalnum() or c in "-_." else "_" for c in str(responsable))
    out = OUT_DIR / f"retour_{fname}.docx"

    doc = Document()
    # Titres
    doc.add_heading(f"Retour terrain — {responsable}", level=0)
    p = doc.add_paragraph()
    p.add_run(f"Enquête BCEAO · Offre de Services Financiers · Sénégal 2026\n").bold = True
    p.add_run(f"Document généré le {_fmt_date(datetime.now())}\n")
    p.add_run(f"Responsable : {responsable}    ·    "
              f"Interviews concernées : {sub['interview__key'].nunique()}    ·    "
              f"Incohérences : {len(sub)}")

    # Synthèse en tête
    doc.add_heading("Synthèse", level=1)
    sy = sub.groupby("gravite").size().to_dict()
    tbl = doc.add_table(rows=1, cols=4)
    tbl.style = "Light List Accent 1"
    hdr = tbl.rows[0].cells
    hdr[0].text = "Gravité"
    hdr[1].text = "Nombre"
    hdr[2].text = "Institutions"
    hdr[3].text = "Action"
    actions = {
        "BLQ": "À corriger avant approbation",
        "IMP": "À corriger si possible, sinon documenter",
        "AVT": "À vérifier",
    }
    for g in ("BLQ", "IMP", "AVT"):
        lbl, _ = GRAV_LABEL[g]
        row = tbl.add_row().cells
        row[0].text = f"{lbl} ({g})"
        row[1].text = str(sy.get(g, 0))
        ninst = sub[sub["gravite"] == g]["nom_institution"].nunique()
        row[2].text = str(ninst)
        row[3].text = actions[g]

    # Détail par institution
    doc.add_heading("Incohérences par institution", level=1)
    for (nom, typ), grp in sub.groupby(["nom_institution", "type_institution"]):
        doc.add_heading(f"{nom} ({typ})", level=2)
        cles = grp["interview__key"].dropna().unique()
        doc.add_paragraph(f"Interview(s) : {', '.join(cles)}").italic = True

        # Trier par gravité BLQ > IMP > AVT
        ordre = {"BLQ": 0, "IMP": 1, "AVT": 2}
        grp = grp.assign(_o=grp["gravite"].map(ordre)).sort_values(["_o", "regle_id"])

        tbl = doc.add_table(rows=1, cols=5)
        tbl.style = "Light Grid Accent 1"
        tbl.autofit = True
        hdr = tbl.rows[0].cells
        hdr[0].text = "Règle"
        hdr[1].text = "Gravité"
        hdr[2].text = "Variable"
        hdr[3].text = "Valeur"
        hdr[4].text = "Message"

        for _, r in grp.iterrows():
            row = tbl.add_row().cells
            row[0].text = str(r["regle_id"])
            lbl, color = GRAV_LABEL.get(str(r["gravite"]), ("", None))
            run = row[1].paragraphs[0].add_run(lbl or str(r["gravite"]))
            if color:
                run.font.color.rgb = color
                run.bold = True
            row[2].text = str(r["variable_principale"])
            row[3].text = str(r["valeur_declaree"])[:50]
            msg_cell = row[4]
            msg_cell.text = str(r["message"])[:300]
            # Si déjà commentaire enquêteur, ajouter en italique
            if r.get("a_commentaire") and str(r.get("dernier_commentaire", "")).strip():
                p = msg_cell.add_paragraph()
                run = p.add_run(f"↪ Commentaire enquêteur : "
                                 f"{str(r['dernier_commentaire'])[:250]}")
                run.italic = True
                run.font.size = Pt(9)

    # Footer
    doc.add_paragraph()
    foot = doc.add_paragraph(
        "Document produit automatiquement par le pipeline de contrôle qualité. "
        "Les lignes marquées « Commentaire enquêteur » ont déjà été documentées par "
        "vous ou votre équipe et sont en priorité basse."
    )
    foot.runs[0].font.size = Pt(9)
    foot.runs[0].italic = True

    doc.save(out)
    return out


def main() -> None:
    if not IN_CSV.exists():
        sys.exit(f"⛔ Fichier source absent : {IN_CSV}")
    df = pd.read_csv(IN_CSV, encoding="utf-8-sig")
    log(f"Chargé {len(df)} incohérences.")

    responsables = sorted(df["responsible"].dropna().unique())
    log(f"Génération de {len(responsables)} documents Word…")
    for resp in responsables:
        p = un_document_par_responsable(df, resp)
        if p:
            sub = df[df["responsible"] == resp]
            log(f"  ✓ {p.name} ({len(sub)} incohérences)")


if __name__ == "__main__":
    main()
