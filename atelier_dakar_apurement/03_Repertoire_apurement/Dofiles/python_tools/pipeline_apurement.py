#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""pipeline_apurement.py — Orchestrateur bout-en-bout de l'apurement.

Chaîne complète, à chaque itération v<N>:
  1. corriger_unites.py        → Dataout/corrections_unites.csv
  2. gerer_doublons.py         → Dataout/corrections_doublons.csv
                              → Dataout/interviews_a_supprimer.csv
  3. Merge des corrections     → Dataout/corrections_v<N>.csv
  4. appliquer_corrections.py  → Dataout/base_corrigee_v<N>/
  5. Relance verifier_coherences.py sur la base corrigée
  6. Relance calculer_indicateurs.py sur la base corrigée
  7. Produit un rapport de comparaison baseline ↔ v<N>

Usage :
    python pipeline_apurement.py --version v1
"""
from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
from datetime import datetime
from pathlib import Path

import pandas as pd

try:
    sys.stdout.reconfigure(encoding="utf-8")
except Exception:
    pass

ROOT = Path(__file__).resolve().parent.parent
PYTHON = Path(sys.executable)
OUT_DIR = ROOT / "Dataout"
OUT_DIR.mkdir(exist_ok=True)


def log(m: str = "") -> None:
    print(f"[{datetime.now().strftime('%H:%M:%S')}] {m}")


def run(cmd: list[str]) -> int:
    log(f"▶ {' '.join(cmd)}")
    env = os.environ.copy()
    env["PYTHONIOENCODING"] = "utf-8"
    r = subprocess.run(cmd, env=env, cwd=str(ROOT))
    return r.returncode


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--version", default="v1", help="Ex. v1, v2…")
    ap.add_argument("--skip-unites", action="store_true")
    ap.add_argument("--skip-doublons", action="store_true")
    args = ap.parse_args()

    V = args.version

    # ─── 1. Corrections d'unités ──────────────────────────────────
    if not args.skip_unites:
        log("=== 1/7 Détection unités ===")
        rc = run([str(PYTHON), str(ROOT / "Python" / "corriger_unites.py")])
        if rc != 0:
            sys.exit(f"⛔ corriger_unites.py a échoué (rc={rc})")

    # ─── 2. Doublons ──────────────────────────────────────────────
    if not args.skip_doublons:
        log("=== 2/7 Gestion doublons ===")
        rc = run([str(PYTHON), str(ROOT / "Python" / "gerer_doublons.py")])
        if rc != 0:
            sys.exit(f"⛔ gerer_doublons.py a échoué (rc={rc})")

    # ─── 3. Merger les corrections ────────────────────────────────
    log("=== 3/7 Fusion des corrections ===")
    parts = []
    for src in ("corrections_unites.csv", "corrections_doublons.csv"):
        p = OUT_DIR / src
        if p.exists():
            df = pd.read_csv(p, encoding="utf-8-sig")
            parts.append(df)
            log(f"  + {src} : {len(df)}")
    if not parts:
        log("  (aucune correction à appliquer)")
        merged = pd.DataFrame(columns=["interview__key", "fichier_source",
                                         "variable", "ancienne_valeur",
                                         "nouvelle_valeur", "regle"])
    else:
        merged = pd.concat(parts, ignore_index=True)
    out_csv = OUT_DIR / f"corrections_{V}.csv"
    merged.to_csv(out_csv, index=False, encoding="utf-8-sig")
    log(f"  → {out_csv} ({len(merged)} corrections totales)")

    # ─── 4. Appliquer ─────────────────────────────────────────────
    log("=== 4/7 Application ===")
    supp_csv = OUT_DIR / "interviews_a_supprimer.csv"
    cmd = [str(PYTHON), str(ROOT / "Python" / "appliquer_corrections.py"),
           "--input", str(out_csv), "--version", V]
    if supp_csv.exists():
        cmd.extend(["--supprimer", str(supp_csv)])
    rc = run(cmd)
    if rc != 0:
        sys.exit(f"⛔ appliquer_corrections.py a échoué (rc={rc})")

    # ─── 5. Relancer le vérificateur sur la base corrigée ─────────
    log(f"=== 5/7 Re-vérification sur base_corrigee_{V} ===")
    base_v = OUT_DIR / f"base_corrigee_{V}"
    # On patch temporairement le DATA_DIR du verifier en passant via variable d'env
    env_override = os.environ.copy()
    env_override["GDI_DATA_DIR"] = str(base_v)
    env_override["GDI_OUT_SUFFIX"] = f"_{V}"
    env_override["PYTHONIOENCODING"] = "utf-8"
    rc = subprocess.run(
        [str(PYTHON), str(ROOT / "Python" / "verifier_coherences.py")],
        env=env_override, cwd=str(ROOT),
    ).returncode
    if rc != 0:
        log(f"  ⚠ verifier a retourné {rc}")

    # ─── 6. Relance indicateurs ───────────────────────────────────
    log(f"=== 6/7 Indicateurs sur base_corrigee_{V} ===")
    env_override2 = os.environ.copy()
    env_override2["GDI_DATA_DIR"] = str(base_v)
    env_override2["GDI_OUT_SUFFIX"] = f"_{V}"
    env_override2["PYTHONIOENCODING"] = "utf-8"
    rc = subprocess.run(
        [str(PYTHON), str(ROOT / "Python" / "calculer_indicateurs.py")],
        env=env_override2, cwd=str(ROOT),
    ).returncode
    if rc != 0:
        log(f"  ⚠ calculer_indicateurs a retourné {rc}")

    # ─── 7. Comparaison baseline ↔ version ────────────────────────
    log(f"=== 7/7 Comparaison v0 vs {V} ===")
    v0 = OUT_DIR / "incoherences.csv"
    vN = OUT_DIR / f"incoherences_{V}.csv"
    if v0.exists() and vN.exists():
        df0 = pd.read_csv(v0, encoding="utf-8-sig")
        dfN = pd.read_csv(vN, encoding="utf-8-sig")
        recap = pd.DataFrame([
            {"Indicateur": "Total incohérences",
             "v0": len(df0), V: len(dfN), "Δ": len(dfN) - len(df0)},
            {"Indicateur": "Bloquantes (BLQ)",
             "v0": int((df0['gravite']=='BLQ').sum()),
             V: int((dfN['gravite']=='BLQ').sum()),
             "Δ": int((dfN['gravite']=='BLQ').sum())
                - int((df0['gravite']=='BLQ').sum())},
            {"Indicateur": "Importantes (IMP)",
             "v0": int((df0['gravite']=='IMP').sum()),
             V: int((dfN['gravite']=='IMP').sum()),
             "Δ": int((dfN['gravite']=='IMP').sum())
                - int((df0['gravite']=='IMP').sum())},
            {"Indicateur": "Avertissements (AVT)",
             "v0": int((df0['gravite']=='AVT').sum()),
             V: int((dfN['gravite']=='AVT').sum()),
             "Δ": int((dfN['gravite']=='AVT').sum())
                - int((df0['gravite']=='AVT').sum())},
        ])
        recap.to_csv(OUT_DIR / f"comparaison_{V}.csv", index=False,
                      encoding="utf-8-sig")
        print("\n" + recap.to_string(index=False))
        log(f"✓ {OUT_DIR / f'comparaison_{V}.csv'}")
    else:
        log(f"  ! baseline manquante ({v0}) ou {V} manquante ({vN})")

    log(f"\n✓ Pipeline {V} terminé.")


if __name__ == "__main__":
    main()
