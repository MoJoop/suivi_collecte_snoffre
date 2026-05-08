#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""rapport_excel.py — Tableau de bord Excel des incohérences.

Produit Rapports/Retour_terrain/incoherences_<ts>.xlsx avec les onglets :
    - Synthèse (compteurs globaux, par règle, par responsable)
    - Priorité haute (incohérences sans commentaire enquêteur)
    - Priorité basse (déjà commentées par le terrain)
    - Par responsable (chaque responsable a son onglet filtré)
    - Doublons (RG65 isolés, action prioritaire)

Consomme Dataout/incoherences.csv.
"""
from __future__ import annotations

import sys
from datetime import datetime
from pathlib import Path

import pandas as pd
from openpyxl.styles import Alignment, Font, PatternFill
from openpyxl.utils import get_column_letter
from openpyxl.worksheet.table import Table, TableStyleInfo

try:
    sys.stdout.reconfigure(encoding="utf-8")
except Exception:
    pass

ROOT = Path(__file__).resolve().parent.parent
IN_CSV = ROOT / "Dataout" / "incoherences.csv"
OUT_DIR = ROOT / "Rapports" / "Retour_terrain"
OUT_DIR.mkdir(parents=True, exist_ok=True)

TS = datetime.now().strftime("%Y%m%d_%H%M%S")
OUT_XLSX = OUT_DIR / f"incoherences_{TS}.xlsx"

# Couleurs gravité
COLORS = {
    "BLQ": "FFC7CE",  # rouge clair
    "IMP": "FFEB9C",  # jaune
    "AVT": "DDEBF7",  # bleu pâle
}


def log(m: str) -> None:
    print(f"[{datetime.now().strftime('%H:%M:%S')}] {m}")


def fit_columns(ws, df: pd.DataFrame, max_width: int = 60) -> None:
    for i, col in enumerate(df.columns, start=1):
        letter = get_column_letter(i)
        width = min(max(len(str(col)) + 2,
                         df[col].astype(str).str.len().max() if len(df) else 10),
                     max_width)
        ws.column_dimensions[letter].width = width


def colorier_gravite(ws, df: pd.DataFrame) -> None:
    if "gravite" not in df.columns:
        return
    idx_grav = list(df.columns).index("gravite") + 1  # 1-based
    for r, g in enumerate(df["gravite"], start=2):
        fill = COLORS.get(str(g))
        if fill:
            ws.cell(row=r, column=idx_grav).fill = PatternFill(
                start_color=fill, end_color=fill, fill_type="solid")


def ecrire_onglet(writer, nom: str, df: pd.DataFrame, freeze: str = "A2") -> None:
    safe_name = nom[:31]  # Excel limit
    df.to_excel(writer, sheet_name=safe_name, index=False)
    ws = writer.sheets[safe_name]
    ws.freeze_panes = freeze
    # Mise en forme en-tête
    header_font = Font(bold=True, color="FFFFFF")
    header_fill = PatternFill(start_color="305496", end_color="305496", fill_type="solid")
    for c in range(1, len(df.columns) + 1):
        cell = ws.cell(row=1, column=c)
        cell.font = header_font
        cell.fill = header_fill
        cell.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)
    fit_columns(ws, df)
    colorier_gravite(ws, df)


def main() -> None:
    if not IN_CSV.exists():
        sys.exit(f"⛔ Fichier source absent : {IN_CSV}. Lancez verifier_coherences.py d'abord.")
    df = pd.read_csv(IN_CSV, encoding="utf-8-sig")
    log(f"Chargé {len(df)} incohérences depuis {IN_CSV.name}")

    # Synthèse
    synth_par_regle = (df.groupby(["regle_id", "regle_libelle", "gravite"])
                        .size().reset_index(name="n")
                        .sort_values(["gravite", "n"], ascending=[True, False]))
    synth_par_resp = (df.groupby(["responsible", "gravite"])
                       .size().unstack(fill_value=0)
                       .reset_index())
    synth_par_resp["Total"] = synth_par_resp.select_dtypes("number").sum(axis=1)
    synth_par_resp = synth_par_resp.sort_values("Total", ascending=False)

    synth_par_inst = (df.groupby(["nom_institution", "type_institution"])
                       .size().reset_index(name="n_incoherences")
                       .sort_values("n_incoherences", ascending=False))

    priorite_haute = df[df["a_commentaire"] == False].copy()
    priorite_basse = df[df["a_commentaire"] == True].copy()

    doublons = df[df["regle_id"] == "RG65"].copy()

    # Synthèse globale
    totaux = {
        "Total incohérences": len(df),
        "Bloquantes (BLQ)": int((df["gravite"] == "BLQ").sum()),
        "Importantes (IMP)": int((df["gravite"] == "IMP").sum()),
        "Avertissements (AVT)": int((df["gravite"] == "AVT").sum()),
        "Priorité haute (sans commentaire)": len(priorite_haute),
        "Priorité basse (commentée)": len(priorite_basse),
        "Institutions concernées": df["nom_institution"].nunique(),
        "Responsables concernés": df["responsible"].nunique(),
    }
    df_totaux = pd.DataFrame(list(totaux.items()), columns=["Indicateur", "Valeur"])

    with pd.ExcelWriter(OUT_XLSX, engine="openpyxl") as writer:
        ecrire_onglet(writer, "Synthèse", df_totaux)
        ecrire_onglet(writer, "Par règle", synth_par_regle)
        ecrire_onglet(writer, "Par responsable", synth_par_resp)
        ecrire_onglet(writer, "Par institution", synth_par_inst)
        ecrire_onglet(writer, "Priorité haute", priorite_haute)
        ecrire_onglet(writer, "Priorité basse", priorite_basse)
        if not doublons.empty:
            ecrire_onglet(writer, "Doublons (RG65)", doublons)
        # Un onglet par responsable (triés par charge)
        for resp in synth_par_resp["responsible"]:
            sub = df[df["responsible"] == resp]
            if sub.empty:
                continue
            name = f"R_{resp}"[:31]
            ecrire_onglet(writer, name, sub)
    log(f"✓ Excel écrit : {OUT_XLSX}")


if __name__ == "__main__":
    main()
