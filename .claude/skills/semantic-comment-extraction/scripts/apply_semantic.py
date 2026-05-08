# -*- coding: utf-8 -*-
"""Applique les classifications semantiques actionnables sur les .dta cibles.

Lit `tools/semantic_extractions.csv` et :
- pour les actions `mark_missing_a` / `mark_missing_b` (confidence >= seuil),
  met la cellule (interview, variable, id1, id2) en NaN dans les .dta du
  dossier `--target-dir`.
- pour les actions `route_to:*` / `flag_*`, ajoute une ligne au log de
  relance qualitative (pas de modif data) -> Outputs/Relance_Semantique.csv

Usage :
    python apply_semantic.py --target-dir DonneesProvisoires__/ \
        --semantic-csv tools/semantic_extractions.csv \
        --conf-threshold 0.85
"""
from __future__ import annotations

import argparse
import csv
import math
from datetime import datetime
from pathlib import Path

import numpy as np
import pandas as pd
import pyreadstat


def to_int_or_keep(x):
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


def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("--target-dir", required=True,
                   help="Dossier de .dta a modifier (ex. DonneesProvisoires__)")
    p.add_argument("--semantic-csv", required=True,
                   help="CSV produit par export_results.py")
    p.add_argument("--conf-threshold", type=float, default=0.85)
    p.add_argument("--log-dir", default="Log/")
    p.add_argument("--relance-out", default="Outputs/Relance_Semantique.csv",
                   help="CSV regroupant les cas non-actionables (redirect, flag_*)")
    args = p.parse_args()

    target = Path(args.target_dir)
    if not target.exists():
        raise SystemExit(f"ERREUR : {target} introuvable")

    # Lecture CSV
    with Path(args.semantic_csv).open(encoding="utf-8") as f:
        rows = list(csv.DictReader(f))

    # Repartition : actionables-data vs annotations-relance
    data_actions: list[dict] = []  # mark_missing_a / mark_missing_b
    relance_actions: list[dict] = []  # route_to / flag_partial / flag_for_recall / keep_as_note
    skipped = 0
    for r in rows:
        try:
            conf = float(r.get("confidence") or 0)
        except ValueError:
            conf = 0
        action = (r.get("action_suggested") or "").strip()
        if conf < args.conf_threshold:
            skipped += 1
            continue
        if action in ("mark_missing_a", "mark_missing_b"):
            data_actions.append(r)
        elif action.startswith(("route_to:", "flag_partial", "flag_segment",
                                 "flag_for_recall", "keep_as_note")):
            relance_actions.append(r)
        elif action == "ignore":
            pass  # noise, on ignore
        else:
            skipped += 1

    print(f"Cas confidence >= {args.conf_threshold} :")
    print(f"  data_actions   (NaN sur dta)        : {len(data_actions)}")
    print(f"  relance_actions (annotations)       : {len(relance_actions)}")
    print(f"  ignored / sous-seuil                : {skipped + (len(rows) - len(data_actions) - len(relance_actions) - skipped)}")

    # ===== 1. Application des data_actions =====
    by_roster: dict[str, list[dict]] = {}
    for r in data_actions:
        by_roster.setdefault(r.get("roster", "") or "_main_", []).append(r)

    log_dir = Path(args.log_dir)
    log_dir.mkdir(parents=True, exist_ok=True)
    ts = datetime.now().strftime("%Y%m%d_%H%M%S")
    log_path = log_dir / f"skill_semantic_apply_{ts}.log"
    log_lines: list[str] = [
        f"# Skill semantic apply -- {datetime.now().isoformat()}",
        f"Target : {target}",
        f"Source : {args.semantic_csv}",
        f"Conf threshold : {args.conf_threshold}",
        "",
    ]
    n_applied = 0
    n_nomatch = 0
    for roster, rs in sorted(by_roster.items()):
        if roster == "_main_":
            log_lines.append(f"  ! roster vide ({len(rs)} cas) — skip")
            continue
        path = target / f"{roster}.dta"
        if not path.exists():
            log_lines.append(f"  ! {roster}.dta absent dans {target} ({len(rs)} cas) — skip")
            continue
        try:
            df, meta = pyreadstat.read_dta(str(path))
        except Exception as exc:
            log_lines.append(f"  ! {roster}.dta lecture echouee : {exc}")
            continue
        applied_here = 0
        for r in rs:
            iid = r["interview__id"]
            var = r["variable"]
            if var not in df.columns:
                log_lines.append(f"  SKIP [{roster}] {var} : colonne absente")
                continue
            mask = df["interview__id"] == iid
            id_cols = [c for c in df.columns if c.endswith("__id")]
            id1_raw = r.get("id1") or ""
            id2_raw = r.get("id2") or ""
            if id_cols and id1_raw not in (None, ""):
                id1 = to_int_or_keep(id1_raw)
                id_col_1 = next((c for c in id_cols
                                 if c.startswith(roster) or c == f"{roster}__id"),
                                id_cols[0])
                mask &= (df[id_col_1] == id1)
                if id2_raw not in (None, ""):
                    id_col_2 = id_cols[1] if len(id_cols) > 1 else None
                    if id_col_2:
                        id2 = to_int_or_keep(id2_raw)
                        mask &= (df[id_col_2] == id2)
            if int(mask.sum()) == 0:
                log_lines.append(f"  NOMATCH [{roster}] {var} iid={iid[:8]} "
                                 f"id1={id1_raw} id2={id2_raw}")
                n_nomatch += 1
                continue
            old = df.loc[mask, var].tolist()
            df.loc[mask, var] = np.nan
            log_lines.append(
                f"  OK [{roster}] {var} iid={iid[:8]} id1={id1_raw} id2={id2_raw}"
                f" old={old} -> NaN ({r['action_suggested']}) "
                f"conf={r['confidence']} cat={r['semantic_category']}"
            )
            applied_here += 1
            n_applied += 1
        if applied_here > 0:
            try:
                pyreadstat.write_dta(
                    df, str(path),
                    column_labels=meta.column_labels,
                    variable_value_labels=meta.variable_value_labels,
                    variable_format=meta.original_variable_types,
                )
            except Exception as exc:
                pyreadstat.write_dta(df, str(path))
                log_lines.append(f"  ! {roster} : ecriture avec labels echouee ({exc}), fallback")
            print(f"  {roster}: {applied_here} cellules -> NaN")

    log_lines.insert(2, f"Applique : {n_applied}  |  NoMatch : {n_nomatch}")
    log_path.write_text("\n".join(log_lines), encoding="utf-8")

    # ===== 2. Relance qualitative (CSV separe) =====
    relance_path = Path(args.relance_out)
    relance_path.parent.mkdir(parents=True, exist_ok=True)
    if relance_actions:
        with relance_path.open("w", encoding="utf-8", newline="") as f:
            fields = ["interview__id", "interview_key", "roster", "variable",
                      "comment", "semantic_category", "redirected_to",
                      "action_suggested", "confidence", "reasoning"]
            w = csv.DictWriter(f, fieldnames=fields, extrasaction="ignore")
            w.writeheader()
            w.writerows(relance_actions)

    print()
    print("=== TERMINE ===")
    print(f"Cellules .dta mises en NaN : {n_applied}  ({n_nomatch} nomatch)")
    print(f"Cas pour relance qualitative : {len(relance_actions)} -> {relance_path}")
    print(f"Log audit : {log_path}")


if __name__ == "__main__":
    main()
