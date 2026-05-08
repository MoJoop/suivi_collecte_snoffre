# -*- coding: utf-8 -*-
"""Exporte les classifications semantiques vers CSV + log d'audit.

Lit un JSONL de classifications (produit par Claude apres lecture du
_pending.jsonl) et produit :
- tools/semantic_extractions.csv : table enrichie pour validation humaine
- Log/skill_semantic_<timestamp>.log : audit complet

Usage :
    python export_results.py \
        --classifications-jsonl <_results.jsonl> \
        --output tools/semantic_extractions.csv \
        --log-dir Log/
"""
from __future__ import annotations

import argparse
import csv
import json
from collections import Counter
from datetime import datetime
from pathlib import Path

VALID_CATEGORIES = {
    "redirect", "refusal", "partial_temporal", "partial_segment",
    "delegated", "not_collected", "technical_issue",
    "business_context", "noise",
}

REQUIRED_FIELDS = [
    "interview__id", "interview_key", "roster", "variable", "comment",
    "semantic_category", "redirected_to", "confidence",
    "action_suggested", "reasoning",
]


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--classifications-jsonl", required=True)
    parser.add_argument("--output", required=True)
    parser.add_argument("--log-dir", default="Log/")
    args = parser.parse_args()

    src = Path(args.classifications_jsonl)
    out = Path(args.output)
    log_dir = Path(args.log_dir)
    log_dir.mkdir(parents=True, exist_ok=True)
    out.parent.mkdir(parents=True, exist_ok=True)

    if not src.exists():
        raise SystemExit(f"ERREUR : {src} introuvable")

    # Lecture
    rows: list[dict] = []
    invalid = 0
    with src.open(encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            try:
                obj = json.loads(line)
            except json.JSONDecodeError as exc:
                print(f"  ! ligne invalide: {exc} — skip")
                invalid += 1
                continue
            # Validation des champs
            for field in REQUIRED_FIELDS:
                obj.setdefault(field, "")
            cat = obj["semantic_category"]
            if cat not in VALID_CATEGORIES:
                print(f"  ! categorie invalide '{cat}' pour {obj.get('variable')} -> noise")
                obj["semantic_category"] = "noise"
                obj.setdefault("reasoning", "")
                obj["reasoning"] = (obj["reasoning"] + " [auto-corrige: cat invalide]").strip()
            # Confidence dans [0, 1]
            try:
                conf = float(obj.get("confidence", 0))
            except (TypeError, ValueError):
                conf = 0.0
            obj["confidence"] = round(max(0.0, min(1.0, conf)), 2)
            rows.append(obj)

    # Tri par confidence desc puis variable
    rows.sort(key=lambda r: (-r["confidence"], r.get("variable", "")))

    # Ecriture CSV
    with out.open("w", encoding="utf-8", newline="") as f:
        w = csv.DictWriter(f, fieldnames=REQUIRED_FIELDS, extrasaction="ignore")
        w.writeheader()
        w.writerows(rows)

    # Statistiques
    cats = Counter(r["semantic_category"] for r in rows)
    high_conf = sum(1 for r in rows if r["confidence"] >= 0.85)
    mid_conf = sum(1 for r in rows if 0.70 <= r["confidence"] < 0.85)
    low_conf = sum(1 for r in rows if r["confidence"] < 0.70)
    redirects = [r for r in rows if r["semantic_category"] == "redirect"]
    redirect_targets = Counter(r["redirected_to"] for r in redirects
                               if r["redirected_to"])

    # Log d'audit
    ts = datetime.now().strftime("%Y%m%d_%H%M%S")
    log_path = log_dir / f"skill_semantic_{ts}.log"
    with log_path.open("w", encoding="utf-8") as f:
        f.write(f"# Skill semantic-comment-extraction — {datetime.now().isoformat()}\n")
        f.write(f"Source     : {src}\n")
        f.write(f"Output CSV : {out}\n")
        f.write(f"Total rows : {len(rows)}\n")
        f.write(f"Invalid    : {invalid}\n\n")
        f.write("## Distribution par categorie\n")
        for cat, n in cats.most_common():
            f.write(f"  {cat:20s} : {n:4d}\n")
        f.write("\n## Distribution par confidence\n")
        f.write(f"  >= 0.85 (auto)    : {high_conf}\n")
        f.write(f"  0.70-0.84 (revue) : {mid_conf}\n")
        f.write(f"  < 0.70 (manuel)   : {low_conf}\n")
        f.write("\n## Top 10 cibles de redirection\n")
        for tgt, n in redirect_targets.most_common(10):
            f.write(f"  {tgt:30s} : {n}\n")

    print(f"OK : {len(rows)} classifications exportees -> {out}")
    print(f"     audit log -> {log_path}")
    print()
    print("=== RESUME ===")
    for cat, n in cats.most_common():
        pct = 100 * n / max(len(rows), 1)
        print(f"  {cat:20s} : {n:4d}  ({pct:.1f}%)")
    print()
    print(f"Auto-applicables (conf >= 0.85) : {high_conf}")
    print(f"Revue legere (conf 0.70-0.84)   : {mid_conf}")
    print(f"Revue manuelle (conf < 0.70)    : {low_conf}")
    if redirect_targets:
        print()
        print("Top 5 redirections detectees :")
        for tgt, n in redirect_targets.most_common(5):
            print(f"  {tgt:30s} : {n}")


if __name__ == "__main__":
    main()
