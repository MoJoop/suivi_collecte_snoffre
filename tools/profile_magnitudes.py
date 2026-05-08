# -*- coding: utf-8 -*-
"""Profiling des ordres de grandeur attendus par variable numerique.

Sortie :
- tools/expected_magnitudes.json
- tools/magnitudes_report.md
"""
from __future__ import annotations

import json
import math
import re
from collections import Counter
from pathlib import Path

import numpy as np
import pandas as pd
import pyreadstat

ROOT = Path(r"d:/gdi_traitement__")
PROV = ROOT / "DonneesProvisoires"
OUT_JSON = ROOT / "tools" / "expected_magnitudes.json"
OUT_MD = ROOT / "tools" / "magnitudes_report.md"

# Rosters prioritaires (avec >=20 commentaires) + secondaires
PRIORITY_ROSTERS = [
    "s02aq03_9_R", "s05bq01_5b_R", "s05bq01_5a_R", "s05bq01_4a", "s05bq01_4b",
    "s05bq01_1a", "s05bq01_2a", "s01bq04", "typesProdDepots", "s02cq03d",
    "s03aq04", "categoriesClients", "categoriesComptes", "s02bq04d",
    "s02aq03_01", "s03aq02a", "s03aq02", "s05bq01_3a", "s05bq01_3b",
    "s05bq01_2b", "s05bq01_1b", "s02bq01a", "s02bq04c",
]


def classify_type(label: str, name: str, series: pd.Series) -> str:
    """Devine le type semantique : fcfa | pct | count | year | unknown."""
    lab = (label or "").lower()
    nm = name.lower()
    if "%" in lab or "taux" in lab or "annuel" in lab and "rem" in lab:
        return "pct"
    if "fcfa" in lab or "encours" in lab or "montant" in lab or "produit" in lab and "net" in lab:
        return "fcfa"
    if re.search(r"\bnombre|^nb\b|effectif|clients?|comptes?|agences?|personnel",
                 lab):
        return "count"
    if re.search(r"^20\d\d$", lab.strip()):
        return "year_or_value"
    # fallback heuristique sur valeurs
    s = series.dropna()
    if len(s) == 0:
        return "unknown"
    med = float(s.median()) if len(s) else 0.0
    mx = float(s.max()) if len(s) else 0.0
    if 0.0 <= s.min() and mx <= 100.0 and med <= 100:
        return "pct_or_count_small"
    if med >= 1e6:
        return "fcfa"
    return "count_or_unknown"


def variable_stats(series: pd.Series) -> dict:
    s = pd.to_numeric(series, errors="coerce").dropna()
    n = len(s)
    nz = int((s != 0).sum())
    if n == 0:
        return {"n_obs": 0, "n_nonzero": 0,
                "min": None, "p25": None, "median": None,
                "p75": None, "p95": None, "max": None,
                "log10_median": None}
    q = s.quantile([0.25, 0.5, 0.75, 0.95]).to_dict()
    med = float(q[0.5])
    return {
        "n_obs": int(n),
        "n_nonzero": nz,
        "min": float(s.min()),
        "p25": float(q[0.25]),
        "median": med,
        "p75": float(q[0.75]),
        "p95": float(q[0.95]),
        "max": float(s.max()),
        "log10_median": (math.log10(med) if med > 0 else None),
    }


def detect_suspect(series: pd.Series, vtype: str, median_val: float | None) -> dict:
    """Compte les valeurs suspectes selon le type."""
    s = pd.to_numeric(series, errors="coerce").dropna()
    if len(s) == 0:
        return {"n_suspicious_low": 0, "threshold": None}
    if vtype == "fcfa" and median_val is not None and median_val > 1e6:
        susp = int(((s > 0) & (s < 1e3)).sum())
        return {"n_suspicious_low": susp,
                "threshold": "0 < val < 1e3 alors que median > 1e6"}
    if vtype == "pct":
        susp = int(((s < 0) | (s > 100)).sum())
        return {"n_suspicious_low": susp, "threshold": "val hors [0,100]"}
    return {"n_suspicious_low": 0, "threshold": None}


def main() -> None:
    # --- charger comptages comments ---
    cdf, _ = pyreadstat.read_dta(str(PROV / "interview__comments.dta"))
    comment_counts: Counter[str] = Counter(cdf["variable"].astype(str).tolist())

    results: dict[str, dict] = {}
    for roster in PRIORITY_ROSTERS:
        path = PROV / f"{roster}.dta"
        if not path.exists():
            continue
        try:
            df, m = pyreadstat.read_dta(str(path))
        except Exception as exc:
            print(f"  ! skip {roster}: {exc}")
            continue
        labels = m.column_names_to_labels
        for v in df.columns:
            if v in {"interview__key", "interview__id", "s01aq01", "s01aq02",
                     "s01aq03", "s01aq04"} or v.endswith("__id"):
                continue
            ser = df[v]
            try:
                ser_num = pd.to_numeric(ser, errors="coerce")
            except Exception:
                continue
            if ser_num.dropna().empty:
                continue
            stats = variable_stats(ser_num)
            if stats["n_obs"] == 0:
                continue
            vtype = classify_type(labels.get(v, ""), v, ser_num)
            susp = detect_suspect(ser_num, vtype, stats["median"])
            results[v] = {
                "roster": roster,
                "type": vtype,
                **stats,
                "n_suspicious_low": susp["n_suspicious_low"],
                "suspicious_threshold": susp["threshold"],
                "comment_count": comment_counts.get(v, 0),
                "label": (labels.get(v, "") or "")[:160],
            }

    OUT_JSON.write_text(json.dumps(results, ensure_ascii=False, indent=2,
                                   default=str), encoding="utf-8")
    print(f"  -> {OUT_JSON}  ({len(results)} variables profilees)")

    # --- markdown report ---
    md: list[str] = []
    md.append("# Profiling des magnitudes attendues\n")
    md.append(f"Variables profilees : **{len(results)}**\n")
    md.append("Rosters source : " + ", ".join(f"`{r}`" for r in PRIORITY_ROSTERS) + "\n")

    md.append("## 1. Top 30 variables avec valeurs SUSPECTES (potentielles cibles d'apurement)\n")
    susp_sorted = sorted(results.items(),
                         key=lambda kv: (kv[1]["n_suspicious_low"],
                                         kv[1]["comment_count"]),
                         reverse=True)
    md.append("| Variable | type | n_obs | median | n_suspect | comments | label |")
    md.append("|---|---|---:|---:|---:|---:|---|")
    for v, r in susp_sorted[:30]:
        med = r["median"] or 0
        med_s = f"{med:,.0f}" if med >= 1 else f"{med:.3g}"
        lbl = (r["label"] or "").replace("|", "/")[:60]
        md.append(f"| {v} | {r['type']} | {r['n_obs']} | {med_s} | "
                  f"{r['n_suspicious_low']} | {r['comment_count']} | {lbl} |")
    md.append("")

    md.append("## 2. Top 20 variables FCFA (median > 1e6)\n")
    fcfa = [(v, r) for v, r in results.items()
            if r["type"] == "fcfa" and (r["median"] or 0) > 1e6]
    fcfa.sort(key=lambda kv: kv[1]["median"], reverse=True)
    md.append("| Variable | n_obs | min | median | p95 | max | label |")
    md.append("|---|---:|---:|---:|---:|---:|---|")
    for v, r in fcfa[:20]:
        md.append(f"| {v} | {r['n_obs']} | {r['min']:,.0f} | {r['median']:,.0f} | "
                  f"{r['p95']:,.0f} | {r['max']:,.0f} | "
                  f"{(r['label'] or '')[:50].replace('|','/')} |")
    md.append("")

    md.append("## 3. Variables potentiellement % (range [0,100])\n")
    pct = [(v, r) for v, r in results.items()
           if r["type"] == "pct" or
           (r["max"] is not None and r["max"] <= 100 and r["median"] is not None
            and r["median"] <= 100 and r["min"] is not None and r["min"] >= 0)]
    md.append("| Variable | n_obs | min | median | p95 | max | type | label |")
    md.append("|---|---:|---:|---:|---:|---:|---|---|")
    for v, r in sorted(pct, key=lambda kv: kv[1]["comment_count"], reverse=True)[:20]:
        md.append(f"| {v} | {r['n_obs']} | {r['min']:.2f} | {r['median']:.2f} | "
                  f"{r['p95']:.2f} | {r['max']:.2f} | {r['type']} | "
                  f"{(r['label'] or '')[:40].replace('|','/')} |")
    md.append("")

    md.append("## 4. Regles de typage par convention de nom (heuristique)\n")
    md.append("- Variables se terminant par `aa`, `ab`, `ac`, `ad`, `ae`, `af` "
              "avec median > 1e6 : `fcfa` (montants par categorie de client).")
    md.append("- Variables `*_2b`, `*_3a`, `*_3b`, `*_3c`, `*_3d` dans le roster "
              "`typesProdDepots` : `pct` (taux de remuneration).")
    md.append("- Variables `s05bq01_*aa`, `*ab`, `*ac`, `*ba`, `*bb`, `*bc` : montants en FCFA.")
    md.append("- Variables `s01bq04*` : nombres de clients (count) ou montants (FCFA) selon suffixe.")
    md.append("- Variables `s02aq03_9a`, `s02aq03_9b` : encours credits (FCFA, median attendu > 1e7).")
    md.append("")

    md.append("## 5. Insights pour le sanity check du parser\n")
    md.append("- Si une cellule Stata vaut `[1, 999]` alors que la variable est `fcfa` "
              "avec median > 1e6 : declencher la recherche du commentaire associe.")
    md.append("- Si une cellule `pct` est hors [0, 100] : suspect, requiert verification.")
    md.append("- Si un commentaire dit `\"X milliards\"` et la cellule = X (sans multiplicateur) : "
              "tres forte presomption de correction par x1e9.")
    md.append("- Le ratio `commentaire_value / stata_value` proche de 1e6 ou 1e9 = signature claire.")
    md.append("")

    OUT_MD.write_text("\n".join(md), encoding="utf-8")
    print(f"  -> {OUT_MD}")

    # --- summary console ---
    n_susp_total = sum(r["n_suspicious_low"] for r in results.values())
    n_fcfa = sum(1 for r in results.values() if r["type"] == "fcfa")
    n_pct = sum(1 for r in results.values() if r["type"] == "pct")
    print()
    print("=== RESUME ===")
    print(f"Variables profilees: {len(results)}")
    print(f"  type fcfa:            {n_fcfa}")
    print(f"  type pct:             {n_pct}")
    print(f"Cellules suspectes (low values FCFA / hors range pct): {n_susp_total}")
    print()
    print("Top 5 cibles d'apurement (suspect_count, comment_count) :")
    for v, r in susp_sorted[:5]:
        print(f"  {v}: suspect={r['n_suspicious_low']}, "
              f"comments={r['comment_count']}, median={r['median']:,.0f}, "
              f"label='{(r['label'] or '')[:50]}'")


if __name__ == "__main__":
    main()
