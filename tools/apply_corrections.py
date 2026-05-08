# -*- coding: utf-8 -*-
"""Applique tools/corrections.csv aux .dta de DonneesProvisoires/.

Sortie : DonneesProvisoires_apuree/  (copie patchee, non destructif).
Audit log : Log/corrections_applied.log
"""
from __future__ import annotations

import csv
import math
import shutil
import sys
from datetime import datetime
from pathlib import Path

import numpy as np
import pandas as pd
import pyreadstat

ROOT = Path(r"d:/gdi_traitement__")
SRC = ROOT / "DonneesProvisoires"
DST = ROOT / "DonneesProvisoires_apuree"
CORR = ROOT / "tools" / "corrections.csv"
LOG_DIR = ROOT / "Log"
LOG_FILE = LOG_DIR / f"corrections_applied_{datetime.now():%Y%m%d_%H%M%S}.log"


def to_int(x):
    """Convertit en int si c'est un float entier, sinon retourne tel quel."""
    if x is None or x == "":
        return None
    try:
        f = float(x)
        if math.isnan(f):
            return None
        if f == int(f):
            return int(f)
        return f
    except (TypeError, ValueError):
        return x


def make_dst() -> None:
    if DST.exists():
        print(f"  ! {DST} existe deja -> suppression")
        shutil.rmtree(DST)
    print(f"  copie {SRC} -> {DST}")
    shutil.copytree(SRC, DST)


def main() -> None:
    LOG_DIR.mkdir(parents=True, exist_ok=True)
    log_lines: list[str] = []
    log_lines.append(f"# Application corrections -- {datetime.now().isoformat()}")
    log_lines.append(f"Source CSV : {CORR}")

    print("[1/3] Copie DonneesProvisoires -> DonneesProvisoires_apuree...")
    make_dst()

    print("[2/3] Lecture des corrections...")
    with CORR.open(encoding="utf-8") as f:
        rows = list(csv.DictReader(f))
    print(f"  {len(rows)} corrections a appliquer")

    # Group par roster
    by_roster: dict[str, list[dict]] = {}
    for r in rows:
        by_roster.setdefault(r["roster"] or "_main_", []).append(r)
    print(f"  reparties sur {len(by_roster)} fichier(s)")

    print("[3/3] Application par fichier...")
    n_applied = 0
    n_skipped = 0
    for roster, rs in sorted(by_roster.items()):
        if roster == "_main_":
            print(f"  ! roster vide ignore (vars hors roster, n={len(rs)})")
            n_skipped += len(rs)
            continue
        path = DST / f"{roster}.dta"
        if not path.exists():
            print(f"  ! {roster}.dta absent dans dest, skip ({len(rs)} corr.)")
            n_skipped += len(rs)
            continue
        df, meta = pyreadstat.read_dta(str(path))
        # Stata extended missings sont indisponibles via pyreadstat
        # On utilise NaN pour missing_a/missing_b. Dans le do-file applicateur
        # qui suit, on convertira NaN -> .a / .b si necessaire.
        applied_here = 0
        for r in rs:
            iid = r["interview__id"]
            var = r["variable"]
            id1_raw = r.get("id1", "")
            id2_raw = r.get("id2", "")
            if var not in df.columns:
                log_lines.append(f"  SKIP [{roster}] {var}: col absente")
                n_skipped += 1
                continue
            mask = (df["interview__id"] == iid)
            id_cols = [c for c in df.columns if c.endswith("__id")]
            if id_cols and id1_raw not in (None, ""):
                id1 = to_int(id1_raw)
                # premier id_col du roster en general "<roster>__id"
                id_col_1 = next((c for c in id_cols
                                 if c.startswith(roster) or c == f"{roster}__id"), None)
                if id_col_1 is None:
                    id_col_1 = id_cols[0]
                mask &= (df[id_col_1] == id1)
                if id2_raw not in (None, ""):
                    id_col_2 = id_cols[1] if len(id_cols) > 1 else None
                    if id_col_2:
                        id2 = to_int(id2_raw)
                        mask &= (df[id_col_2] == id2)
            n_match = int(mask.sum())
            if n_match == 0:
                log_lines.append(f"  NOMATCH [{roster}] {var} iid={iid[:8]} id1={id1_raw} id2={id2_raw}")
                n_skipped += 1
                continue
            if n_match > 1:
                log_lines.append(f"  WARN_MULTIMATCH [{roster}] {var} iid={iid[:8]} id1={id1_raw} -> {n_match} lignes")
            old_vals = df.loc[mask, var].tolist()
            action = r["action"]
            if action == "replace":
                new_v = float(r["new_value"]) if r["new_value"] != "" else np.nan
                df.loc[mask, var] = new_v
            elif action in ("missing_a", "missing_b"):
                df.loc[mask, var] = np.nan
            else:
                log_lines.append(f"  UNKNOWN_ACTION [{roster}] {var}: {action}")
                n_skipped += 1
                continue
            log_lines.append(
                f"  OK [{roster}] {var} iid={iid[:8]} id1={id1_raw} id2={id2_raw}"
                f" old={old_vals} -> {action}({r['new_value']})"
                f" conf={r['confidence']} cat={r['category']}"
            )
            applied_here += 1
            n_applied += 1
        if applied_here > 0:
            # ecrire la version modifiee avec les labels preserves
            try:
                pyreadstat.write_dta(
                    df, str(path),
                    column_labels=meta.column_labels,
                    variable_value_labels=meta.variable_value_labels,
                    variable_format=meta.original_variable_types,
                )
            except Exception as exc:
                # fallback minimal
                print(f"  ! ecriture avec labels echoue ({exc}), fallback simple")
                pyreadstat.write_dta(df, str(path))
            print(f"  {roster}: {applied_here} corrections appliquees")

    log_lines.insert(2, f"Applique: {n_applied}  |  Skipped: {n_skipped}")
    LOG_FILE.write_text("\n".join(log_lines), encoding="utf-8")
    print()
    print(f"=== TERMINE ===  applied={n_applied}  skipped={n_skipped}")
    print(f"Log detaille : {LOG_FILE}")
    print(f"Base apuree  : {DST}")


if __name__ == "__main__":
    main()
