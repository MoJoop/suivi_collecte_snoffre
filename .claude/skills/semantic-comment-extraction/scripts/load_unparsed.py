# -*- coding: utf-8 -*-
"""Extrait les commentaires non parses (categorie 'autres') vers JSONL.

Deux modes d'entree :
- --from-json <path.json> : lit le JSON pre-echantillonne (50 cas / cat)
- --from-dta  <path.dta>  : lit interview__comments.dta directement
                            et applique tools/inspect_comments.classify()
                            pour ne garder que la categorie cible (defaut 'autres')

Usage:
    python load_unparsed.py --from-dta DonneesProvisoires/interview__comments.dta \
        --output _pending.jsonl --category autres
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3].parent  # gdi_traitement__/
TOOLS_DIR = ROOT / "tools"
sys.path.insert(0, str(TOOLS_DIR))


def load_from_json(path: Path, category: str, limit: int) -> list[dict]:
    data = json.loads(path.read_text(encoding="utf-8"))
    samples = data.get("samples_by_category", {})
    target = samples.get(category, [])
    if limit > 0:
        target = target[:limit]
    out = []
    for entry in target:
        comment = (entry.get("comment") or "").strip()
        if not comment or comment.lower() in {"nan", "none"}:
            continue
        out.append({
            "interview__id": entry.get("interview_id", ""),
            "interview_key": entry.get("interview_key", ""),
            "roster": entry.get("roster", "") or "",
            "id1": entry.get("id1"),
            "id2": entry.get("id2"),
            "variable": entry.get("variable", ""),
            "comment": comment,
        })
    return out


def load_from_dta(path: Path, category: str, limit: int) -> list[dict]:
    import pyreadstat
    from inspect_comments import classify
    df, _ = pyreadstat.read_dta(str(path))
    out = []
    for _, row in df.iterrows():
        comment = row.get("comment")
        if comment is None or str(comment).strip() == "":
            continue
        var = str(row.get("variable") or "")
        cat, _val, _raw = classify(comment, var)
        if cat != category:
            continue
        out.append({
            "interview__id": str(row.get("interview__id") or ""),
            "interview_key": str(row.get("interview__key") or ""),
            "roster": str(row.get("roster") or ""),
            "id1": (None if row.get("id1") is None or
                    (isinstance(row.get("id1"), float) and row.get("id1") != row.get("id1"))
                    else int(row.get("id1")) if isinstance(row.get("id1"), (int, float))
                    else row.get("id1")),
            "id2": (None if row.get("id2") is None or
                    (isinstance(row.get("id2"), float) and row.get("id2") != row.get("id2"))
                    else int(row.get("id2")) if isinstance(row.get("id2"), (int, float))
                    else row.get("id2")),
            "variable": var,
            "comment": str(comment),
        })
        if 0 < limit <= len(out):
            break
    return out


def main() -> None:
    parser = argparse.ArgumentParser()
    g = parser.add_mutually_exclusive_group(required=False)
    g.add_argument("--from-json", help="Source JSON pre-echantillonne")
    g.add_argument("--from-dta", help="Source .dta direct (recommande)")
    parser.add_argument("--input", help="(legacy) alias de --from-json")
    parser.add_argument("--output", required=True)
    parser.add_argument("--limit", type=int, default=0)
    parser.add_argument("--category", default="autres")
    args = parser.parse_args()

    dst = Path(args.output)
    dst.parent.mkdir(parents=True, exist_ok=True)

    if args.from_dta:
        rows = load_from_dta(Path(args.from_dta), args.category, args.limit)
        mode = "dta-direct"
    elif args.from_json:
        rows = load_from_json(Path(args.from_json), args.category, args.limit)
        mode = "json-sample"
    elif args.input:
        rows = load_from_json(Path(args.input), args.category, args.limit)
        mode = "json-sample (legacy)"
    else:
        raise SystemExit("ERREUR : --from-dta ou --from-json requis")

    with dst.open("w", encoding="utf-8") as f:
        for r in rows:
            f.write(json.dumps(r, ensure_ascii=False) + "\n")
    print(f"OK : {len(rows)} commentaires extraits ({args.category}) "
          f"[{mode}] -> {dst}")


if __name__ == "__main__":
    main()
