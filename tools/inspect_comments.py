# -*- coding: utf-8 -*-
"""Cartographie des patterns dans interview__comments.dta.

Sortie :
- tools/comment_patterns_report.md
- tools/comment_patterns_data.json
"""
from __future__ import annotations

import json
import re
import unicodedata
from collections import Counter, defaultdict
from pathlib import Path

import pyreadstat

ROOT = Path(r"d:/gdi_traitement__")
COMMENTS = ROOT / "DonneesProvisoires" / "interview__comments.dta"
OUT_MD = ROOT / "tools" / "comment_patterns_report.md"
OUT_JSON = ROOT / "tools" / "comment_patterns_data.json"


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
def normalize(s: str) -> str:
    """Lowercase, strip diacritics, normalize whitespace and quotes."""
    if s is None:
        return ""
    s = str(s).strip().strip('"').strip("'").strip()
    s = unicodedata.normalize("NFKD", s)
    s = "".join(c for c in s if not unicodedata.combining(c))
    s = s.replace(" ", " ").replace("’", "'")
    s = re.sub(r"\s+", " ", s)
    return s.lower()


def parse_num(token: str) -> float | None:
    """Convert '26,836' or '26.836' to 26.836 (float). Heuristic on French dec sep."""
    t = token.replace(" ", "")
    if "," in t and "." in t:
        # both — assume '.' is thousand sep (FR style: 1.234,56)
        t = t.replace(".", "").replace(",", ".")
    elif "," in t:
        t = t.replace(",", ".")
    try:
        return float(t)
    except ValueError:
        return None


# ---------------------------------------------------------------------------
# Pattern catalogue (ordered by priority; first match wins)
# ---------------------------------------------------------------------------
NUM = r"(\d+(?:[.,]\d+)?)"

PHONE_VARS = {"s01aq06"}  # variables a EXCLURE de valeurs_brutes (numero de tel)

PATTERNS = [
    # Milliards (orthographe propre + variantes)
    ("milliards", re.compile(rf"\b{NUM}\s*milliards?\b"), 1e9),
    ("milliards", re.compile(rf"\b{NUM}\s*(?:millards?|miliards?|milliars?|miliars?)\b"), 1e9),
    ("milliards", re.compile(rf"\b{NUM}\s*(?:mlds?|mrds?|mds?)\b"), 1e9),
    # Millions
    ("millions", re.compile(rf"\b{NUM}\s*millions?\b"), 1e6),
    ("millions", re.compile(rf"\b{NUM}\s*(?:mns?|mio)\b"), 1e6),
    # Milliers / FCFA explicite
    ("milliers", re.compile(rf"\b{NUM}\s*milliers?\b"), 1e3),
    # Plages "entre X et Y"
    ("plages", re.compile(rf"entre\s*{NUM}\s*(?:%)?\s*(?:et|a)\s*{NUM}\s*(?:%)?"), None),
    # Taux explicite avec %
    ("taux_pct", re.compile(rf"\b{NUM}\s*%"), None),
    # Non-applicable / inexistant (categorie distincte de manquant)
    ("non_applicable", re.compile(
        r"(?:il\s+)?n[''e]?\s*(?:y\s+)?a\s+pas\s+de|"
        r"ne\s+s['e]\s*applique\s+pas|"
        r"pas\s+(?:concerne|applicable)|"
        r"sans\s+objet"
    ), None),
    # Non-disponible / inconnu (etend les variantes)
    ("non_disponible", re.compile(
        r"\b(?:non|pas)\s*(?:disponible|dispo|communique|renseigne|fournie?|connue?)\b|"
        r"\bn[/.]?[ad]\b|^nd$|"
        r"information\s+non|donnee?s?\s+non|"
        r"ne\s+(?:disposent?|connait?|connaissent?|savent?|sait)\s*pas|"
        r"n['e]?\s*existe?\s+pas|"
        r"\bpas\s+(?:de\s+)?donne?es?\b|aucun(?:e)?\s+donnee|"
        r"\b(?:rien|aucune?)\s+a\s+(?:signaler|declarer)|"
        r"impossible\s+(?:de\s+)?(?:savoir|repondre|estimer)|"
        r"non\s+evalue"
    ), None),
    # Valeurs brutes longues : >=7 chiffres, et PAS un numero de tel (vars sentinel)
    ("valeurs_brutes", re.compile(r"^[\d][\d\s.,]{6,}\d$"), None),
]


def _is_phone_var(var_name: str) -> bool:
    return any(var_name == p for p in PHONE_VARS)


def classify(comment_raw: str, var_name: str = "") -> tuple[str, float | None, str | None]:
    """Return (category, extracted_value_in_target_unit, raw_match_str)."""
    if comment_raw is None or str(comment_raw).strip() == "":
        return ("vide", None, None)
    norm = normalize(comment_raw)
    for cat, regex, mult in PATTERNS:
        m = regex.search(norm)
        if not m:
            continue
        if cat == "valeurs_brutes" and _is_phone_var(var_name):
            # numero de tel sentinel : ne pas traiter comme FCFA
            return ("hors_fcfa_tel", None, m.group(0))
        if cat in ("non_disponible", "non_applicable"):
            return (cat, None, m.group(0))
        if cat == "plages":
            v1 = parse_num(m.group(1))
            v2 = parse_num(m.group(2))
            if v1 is not None and v2 is not None:
                return (cat, (v1 + v2) / 2.0, m.group(0))
            return (cat, None, m.group(0))
        if cat == "valeurs_brutes":
            t = m.group(0).replace(" ", "").replace(".", "").replace(",", "")
            try:
                return (cat, float(t), m.group(0))
            except ValueError:
                return (cat, None, m.group(0))
        # numeric with multiplier
        v = parse_num(m.group(1))
        if v is None:
            return (cat, None, m.group(0))
        return (cat, v * (mult or 1.0), m.group(0))
    # qualitatif si commentaire long sans chiffre exploitable
    if len(norm) > 30 and not re.search(r"\d", norm):
        return ("qualitatif", None, None)
    return ("autres", None, None)


# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
def main() -> None:
    df, meta = pyreadstat.read_dta(str(COMMENTS))
    df.columns = [c for c in df.columns]
    n = len(df)

    cat_counts: Counter[str] = Counter()
    by_cat: dict[str, list[dict]] = defaultdict(list)
    var_counts: Counter[str] = Counter()
    var_by_cat: dict[str, Counter[str]] = defaultdict(Counter)
    edge_cases: list[dict] = []

    for _, row in df.iterrows():
        c = row.get("comment")
        var = row.get("variable") or ""
        roster = row.get("roster") or ""
        cat, val, raw = classify(c, str(var))
        cat_counts[cat] += 1
        var_counts[str(var)] += 1
        var_by_cat[cat][str(var)] += 1
        if len(by_cat[cat]) < 50:
            by_cat[cat].append({
                "interview_id": row.get("interview__id"),
                "interview_key": row.get("interview__key"),
                "variable": str(var),
                "roster": str(roster),
                "id1": (None if row.get("id1") is None or
                        (isinstance(row.get("id1"), float) and row.get("id1") != row.get("id1"))
                        else row.get("id1")),
                "id2": (None if row.get("id2") is None or
                        (isinstance(row.get("id2"), float) and row.get("id2") != row.get("id2"))
                        else row.get("id2")),
                "comment": str(c),
                "extracted_value": val,
                "match": raw,
            })
        # edge cases : nombres sans unite, ortho approx, abreviations
        norm = normalize(c) if c else ""
        if cat == "valeurs_brutes" and len(edge_cases) < 30:
            edge_cases.append({"type": "valeur_brute_sans_unite", "var": str(var),
                               "comment": str(c)})
        elif re.search(r"\b(millards?|miliards?|mlds?|mrds?|mds?)\b", norm) and len(edge_cases) < 30:
            edge_cases.append({"type": "ortho_milliard_approx", "var": str(var),
                               "comment": str(c)})

    # ---------- markdown ----------
    md_lines: list[str] = []
    md_lines.append("# Cartographie des commentaires d'apurement\n")
    md_lines.append(f"Source : `{COMMENTS}`  \nLignes totales : **{n}**\n")
    md_lines.append("## 1. Distribution par categorie\n")
    md_lines.append("| Categorie | n | % |")
    md_lines.append("|---|---:|---:|")
    for cat, k in cat_counts.most_common():
        md_lines.append(f"| {cat} | {k} | {100*k/n:.1f}% |")
    md_lines.append("")

    md_lines.append("## 2. Top 30 variables commentees\n")
    md_lines.append("| Variable | n_comments | label |")
    md_lines.append("|---|---:|---|")
    # try to load var labels from one of the roster files
    var_labels: dict[str, str] = {}
    for cand in ["s02aq03_9_R", "s05bq01_5b_R", "s05bq01_5a_R", "s01bq04",
                 "typesProdDepots", "categoriesClients", "s02aq03_01"]:
        p = ROOT / "DonneesProvisoires" / f"{cand}.dta"
        if p.exists():
            try:
                _, m = pyreadstat.read_dta(str(p), metadataonly=True)
                var_labels.update(m.column_names_to_labels)
            except Exception:
                pass
    main_p = ROOT / "DonneesProvisoires" / "menages.dta"
    if main_p.exists():
        try:
            _, m = pyreadstat.read_dta(str(main_p), metadataonly=True)
            var_labels.update(m.column_names_to_labels)
        except Exception:
            pass
    for v, k in var_counts.most_common(30):
        lbl = (var_labels.get(v) or "").replace("|", "/")[:80]
        md_lines.append(f"| {v} | {k} | {lbl} |")
    md_lines.append("")

    md_lines.append("## 3. Exemples par categorie (verbatim)\n")
    for cat in cat_counts:
        md_lines.append(f"### {cat} (n={cat_counts[cat]})\n")
        for ex in by_cat[cat][:12]:
            cm = (ex["comment"] or "").replace("|", "/").replace("\n", " ")[:140]
            md_lines.append(f"- `{ex['variable']}` ({ex['roster']}) : "
                            f"\"{cm}\""
                            + (f" → **{ex['extracted_value']:.0f}**" if ex["extracted_value"] else ""))
        md_lines.append("")

    md_lines.append("## 4. Cas limites\n")
    for e in edge_cases[:30]:
        cm = e["comment"].replace("|", "/")[:120]
        md_lines.append(f"- [{e['type']}] `{e['var']}` : \"{cm}\"")
    md_lines.append("")

    md_lines.append("## 5. Catalogue de patterns regex\n")
    md_lines.append("Ordre de priorité (premier match gagne) :\n")
    md_lines.append("| # | Categorie | Regex (Python) | Multiplicateur | Coverage |")
    md_lines.append("|---|---|---|---|---:|")
    for i, (cat, regex, mult) in enumerate(PATTERNS, 1):
        cov = sum(1 for k, lst in by_cat.items() if k == cat for _ in lst)
        md_lines.append(f"| P{i} | {cat} | `{regex.pattern}` | {mult} | bucket={cat_counts[cat]} |")
    md_lines.append("")

    md_lines.append("## 6. Suggestions pour le parser\n")
    md_lines.append("- **Auto-applicables** (confidence ≥ 0.85) : `milliards` + `millions` + "
                    "`valeurs_brutes` (avec sanity check d'ordre de grandeur).")
    md_lines.append("- **Revue manuelle** : `plages` (taux ou montant), `taux_pct` (vérifier "
                    "que la variable cible est bien un %), `valeurs_brutes` ambigus (4-6 chiffres).")
    md_lines.append("- **Action `missing`** : `non_disponible`. Idéalement `.a` (refus enquêté) "
                    "ou `.b` (ne sait pas) selon contexte ; `.` simple par défaut.")
    md_lines.append("- **Ignore** : `qualitatif` (annotations métier), `autres` (court, sans signal).")
    md_lines.append("")

    OUT_MD.write_text("\n".join(md_lines), encoding="utf-8")
    print(f"  → {OUT_MD}")

    # ---------- json ----------
    OUT_JSON.write_text(
        json.dumps({
            "totals": dict(cat_counts),
            "top_vars": [{"variable": v, "n": k, "label": var_labels.get(v, "")}
                         for v, k in var_counts.most_common(30)],
            "samples_by_category": {k: v[:50] for k, v in by_cat.items()},
            "edge_cases": edge_cases[:30],
        }, ensure_ascii=False, indent=2, default=str),
        encoding="utf-8",
    )
    print(f"  → {OUT_JSON}")

    # ---------- console summary ----------
    print()
    print("=== RÉSUMÉ EXÉCUTIF ===")
    auto = cat_counts["milliards"] + cat_counts["millions"] + cat_counts["valeurs_brutes"]
    review = cat_counts["plages"] + cat_counts["taux_pct"]
    nasign = cat_counts["non_disponible"]
    ignore = cat_counts["qualitatif"] + cat_counts["autres"] + cat_counts["vide"]
    print(f"Auto-applicables (numeric):  {auto:4d} ({100*auto/n:.1f}%)")
    print(f"Revue manuelle:              {review:4d} ({100*review/n:.1f}%)")
    print(f"À mettre en missing:         {nasign:4d} ({100*nasign/n:.1f}%)")
    print(f"Ignorables (qualitatif):     {ignore:4d} ({100*ignore/n:.1f}%)")
    print()
    print("Top 5 variables prioritaires :")
    for v, k in var_counts.most_common(5):
        print(f"  - {v}: {k} comments  | {var_labels.get(v, '')[:60]}")


if __name__ == "__main__":
    main()
