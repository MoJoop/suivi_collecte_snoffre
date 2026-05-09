"""Charge les fichiers Outputs/Relance_*.xlsx vers les tables Postgres.

Utilisé depuis la page Admin (upload) ou la CLI.
"""
from __future__ import annotations

import re
from io import BytesIO
from pathlib import Path
from typing import Iterable

import pandas as pd
from openpyxl import load_workbook

from db import execute, executemany

# Mapping nom de fichier -> code section
SECTION_FILES = {
    "Relance_PresentationGenerale.xlsx": "I",
    "Relance_BanquesIMFPosteTresor.xlsx": "II",
    "Relance_Assurances.xlsx": "III",
    "Relance_EME.xlsx": "IV",
    "Relance_Qualite.xlsx": "V",
    "Relance_Refinancement.xlsx": "VI",
    "Relance_Transferts.xlsx": "VII",
    "Relance_AutresIF.xlsx": "VIII",
    "Relance_Synthese.xlsx": "IX",
}


def _parse_section_from_name(name: str) -> str | None:
    """Tolère majuscules, accents et espaces extras."""
    base = Path(name).name
    if base in SECTION_FILES:
        return SECTION_FILES[base]
    base_norm = base.lower().replace("é", "e").replace("è", "e")
    for fname, sec in SECTION_FILES.items():
        if fname.lower().replace("é", "e").replace("è", "e") == base_norm:
            return sec
    return None


def _parse_inst_label(label) -> str | None:
    if label is None:
        return None
    m = re.match(r"^\s*\d+\s*-\s*(.+)$", str(label).strip())
    return (m.group(1) if m else str(label)).strip()


def _split_var_label(cell) -> tuple[str, str]:
    """'s01aq05 : I.A.5. Site web' -> ('s01aq05', 'I.A.5. Site web')."""
    if cell is None:
        return ("", "")
    s = str(cell).strip()
    if " : " in s:
        var, lbl = s.split(" : ", 1)
        return (var.strip(), lbl.strip())
    return (s, "")


def load_excel(file_obj_or_path, section_code: str | None = None) -> dict:
    """
    Lit un fichier Relance_*.xlsx et insère dans relances + manquants.
    Retourne un dict {section, n_relances, n_manquants}.
    """
    if section_code is None:
        section_code = _parse_section_from_name(
            getattr(file_obj_or_path, "name", str(file_obj_or_path))
        )
    if not section_code:
        raise ValueError(
            f"Section non identifiable depuis le nom : "
            f"{getattr(file_obj_or_path, 'name', file_obj_or_path)}"
        )

    if hasattr(file_obj_or_path, "read"):
        wb = load_workbook(filename=BytesIO(file_obj_or_path.read()),
                           read_only=True, data_only=True)
    else:
        wb = load_workbook(filename=str(file_obj_or_path),
                           read_only=True, data_only=True)

    if "Relance_Wide" not in wb.sheetnames:
        raise ValueError(
            f"Onglet 'Relance_Wide' absent. Onglets disponibles : "
            f"{wb.sheetnames}"
        )
    ws = wb["Relance_Wide"]
    headers = [c.value for c in ws[1]]
    # Indices des colonnes utiles (tolere les variantes "s01aq02" / "s01aq02 (Nom institution)")
    def find_col(*candidates: str) -> int | None:
        for i, h in enumerate(headers):
            if not h:
                continue
            h_low = str(h).lower().strip()
            for cand in candidates:
                if cand.lower() in h_low:
                    return i
        return None

    idx = {
        "interview__key": find_col("interview__key"),
        "s01aq01_label":  find_col("s01aq01_label", "s01aq01"),
        "nom":            find_col("nom institution", "s01aq02"),
        "sigle":          find_col("sigle", "s01aq03"),
        "n_manquants":    find_col("n_manquants", "manquants"),
    }
    if idx["interview__key"] is None:
        raise ValueError(
            "Colonne 'interview__key' introuvable. Header reçu : "
            f"{headers[:8]}…"
        )
    manq_cols = [i for i, h in enumerate(headers)
                 if h and re.match(r"^manq_\d+$", str(h))]

    relances_rows: list[tuple] = []
    manquants_rows: list[tuple] = []
    seen_keys: set[str] = set()

    for row in ws.iter_rows(min_row=2, values_only=True):
        if row[idx["interview__key"]] is None:
            continue
        key = str(row[idx["interview__key"]]).strip()
        if not key or key in seen_keys:
            continue
        seen_keys.add(key)
        type_inst = _parse_inst_label(
            row[idx["s01aq01_label"]] if idx["s01aq01_label"] is not None else None
        )
        nom = (row[idx["nom"]] if idx["nom"] is not None else "") or ""
        sigle = (row[idx["sigle"]] if idx["sigle"] is not None else "") or ""
        n_manq = 0
        if idx["n_manquants"] is not None:
            try:
                n_manq = int(row[idx["n_manquants"]] or 0)
            except (TypeError, ValueError):
                n_manq = 0
        relances_rows.append((section_code, key, type_inst,
                              str(nom).strip(), str(sigle).strip(), n_manq))

        for ci in manq_cols:
            cell = row[ci]
            if not cell:
                continue
            var, lbl = _split_var_label(cell)
            if not var:
                continue
            manquants_rows.append((section_code, key, var, lbl))

    wb.close()

    # Insertion : on remplace pour cette section (rejouable)
    execute("DELETE FROM manquants WHERE section = %s", (section_code,))
    execute("DELETE FROM relances WHERE section = %s", (section_code,))
    if relances_rows:
        executemany(
            "INSERT INTO relances (section, interview_key, type_institution, "
            "nom_institution, sigle, n_manquants) VALUES (%s,%s,%s,%s,%s,%s)",
            relances_rows,
        )
    if manquants_rows:
        executemany(
            "INSERT INTO manquants (section, interview_key, var_name, var_label) "
            "VALUES (%s,%s,%s,%s) "
            "ON CONFLICT (section, interview_key, var_name) DO UPDATE "
            "SET var_label = EXCLUDED.var_label",
            manquants_rows,
        )

    return {
        "section": section_code,
        "n_relances": len(relances_rows),
        "n_manquants": len(manquants_rows),
    }


def load_all_from_folder(folder: Path | str) -> list[dict]:
    """Charge tous les Relance_*.xlsx présents dans un dossier."""
    folder = Path(folder)
    results: list[dict] = []
    for fname, sec in SECTION_FILES.items():
        path = folder / fname
        if path.exists():
            results.append(load_excel(path, sec))
    return results
