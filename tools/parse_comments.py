# -*- coding: utf-8 -*-
"""Parser de commentaires d'apurement -> table de corrections.

Entrees :
- DonneesProvisoires/interview__comments.dta
- tools/expected_magnitudes.json
- tous les .dta de DonneesProvisoires/ (pour lire la valeur courante)

Sorties :
- tools/corrections.csv         (auto-applicables, confidence >= 0.85)
- tools/review_manuel.csv       (a valider, 0.5 <= conf < 0.85)
- tools/parse_comments_log.md   (resume + diagnostics)
"""
from __future__ import annotations

import csv
import json
import math
import re
import sys
import unicodedata
from collections import Counter
from pathlib import Path

import pandas as pd
import pyreadstat

ROOT = Path(r"d:/gdi_traitement__")
PROV = ROOT / "DonneesProvisoires"
TOOLS = ROOT / "tools"
COMMENTS = PROV / "interview__comments.dta"
MAGNITUDES = TOOLS / "expected_magnitudes.json"

OUT_AUTO = TOOLS / "corrections.csv"
OUT_REVIEW = TOOLS / "review_manuel.csv"
OUT_LOG = TOOLS / "parse_comments_log.md"

PHONE_VARS = {"s01aq06"}  # numero de telephone, pas FCFA


# ---------------------------------------------------------------------------
# Normalisation
# ---------------------------------------------------------------------------
def normalize(s) -> str:
    if s is None:
        return ""
    s = str(s).strip().strip('"').strip("'").strip()
    s = unicodedata.normalize("NFKD", s)
    s = "".join(c for c in s if not unicodedata.combining(c))
    s = s.replace(" ", " ").replace("’", "'").replace("`", "'")
    return re.sub(r"\s+", " ", s).lower()


def parse_num(token: str) -> float | None:
    t = token.strip().replace(" ", "").replace("'", "")
    if "," in t and "." in t:
        # both : '.' = thousand sep en FR
        t = t.replace(".", "").replace(",", ".")
    elif "," in t:
        t = t.replace(",", ".")
    try:
        return float(t)
    except ValueError:
        return None


# ---------------------------------------------------------------------------
# Patterns avec orthographes approximatives + phrases
# ---------------------------------------------------------------------------
NUM = r"(\d+(?:[.,]\d+)*)"

# tolerance ortho milliard : capture millard, miliard, miliards, milliads,
# milkiards, milliatds, milliadrs, milliars, lilliards (signal frequent)
_MIL = r"(?:m|l)ill?[aiy]?[arts]{1,4}d[ras]{0,3}"

PATTERNS = [
    # Phrase "Le montant pour l'annee X est de NNNNNNNN" -> valeur brute
    ("phrase_montant", re.compile(
        rf"(?:montant|chiffre|valeur|encours)[^\d]*{NUM}"
    ), "phrase"),
    # Milliards explicites (orthographe correcte)
    ("milliards", re.compile(rf"\b{NUM}\s*milliards?\b"), 1e9),
    # Milliards orthographe approximative
    ("milliards_approx", re.compile(rf"\b{NUM}\s*{_MIL}\b"), 1e9),
    # Abreviations
    ("milliards", re.compile(rf"\b{NUM}\s*(?:mlds?|mrds?|mds?)\b"), 1e9),
    # Mot 'milliards' seul (sans nombre) pres d'un nombre ailleurs : marker
    ("milliards_marker", re.compile(rf"{_MIL}"), "marker"),
    # Millions
    ("millions", re.compile(rf"\b{NUM}\s*millions?\b"), 1e6),
    ("millions", re.compile(rf"\b{NUM}\s*(?:mns?|mio)\b"), 1e6),
    # Milliers
    ("milliers", re.compile(rf"\b{NUM}\s*milliers?\b"), 1e3),
    # Plages
    ("plages", re.compile(
        rf"entre\s*{NUM}\s*(?:%)?\s*(?:et|a)\s*{NUM}\s*(?:%)?"
    ), "range"),
    # Taux % explicite
    ("taux_pct", re.compile(rf"\b{NUM}\s*%"), "pct"),
    # Non-applicable
    ("non_applicable", re.compile(
        r"(?:il\s+)?n[''e]?\s*(?:y\s+)?a\s+pas\s+de|"
        r"ne\s+s['e]\s*applique\s+pas|"
        r"pas\s+(?:concerne|applicable)|sans\s+objet"
    ), "na_b"),
    # Non-disponible
    ("non_disponible", re.compile(
        r"\b(?:non|pas)\s*(?:disponible|dispo|communique|renseigne|fournie?|connue?)\b|"
        r"\bn[/.]?[ad]\b|^nd$|"
        r"information\s+non|donnee?s?\s+non|"
        r"ne\s+(?:disposent?|connait?|connaissent?|savent?|sait)\s*pas|"
        r"n['e]?\s*existe?\s+pas|"
        r"\bpas\s+(?:de\s+)?donne?es?\b|aucun(?:e)?\s+donnee|"
        r"impossible\s+(?:de\s+)?(?:savoir|repondre|estimer)|non\s+evalue"
    ), "na_a"),
    # Valeur brute (>=7 chiffres)
    ("valeurs_brutes", re.compile(r"^[\d][\d\s.,]{6,}\d$"), "raw"),
    # Nombre nu (potentiellement court)
    ("nombre_nu", re.compile(rf"^{NUM}$"), "nu"),
]


def classify(comment: str, var: str, current_val,
             expected_median: float | None,
             var_type: str | None) -> dict:
    """
    Retourne dict avec :
      action  : 'replace' | 'missing_a' | 'missing_b' | 'skip'
      new_value : float | None
      category : str
      confidence : float [0..1]
      reason : str explicatif
    """
    if comment is None or str(comment).strip() == "":
        return dict(action="skip", new_value=None, category="vide",
                    confidence=0.0, reason="vide")
    if var in PHONE_VARS:
        return dict(action="skip", new_value=None, category="hors_fcfa_tel",
                    confidence=0.0, reason="variable telephone")
    norm = normalize(comment)

    has_milliards_marker = bool(re.search(_MIL, norm))
    has_millions_marker = "million" in norm

    # Iterate patterns
    for cat, regex, mult in PATTERNS:
        m = regex.search(norm)
        if not m:
            continue
        # Cas missing
        if mult == "na_a":
            return dict(action="missing_a", new_value=None, category="non_disponible",
                        confidence=0.85, reason=f"comment NA: '{m.group(0)}'")
        if mult == "na_b":
            return dict(action="missing_b", new_value=None, category="non_applicable",
                        confidence=0.85, reason=f"comment NA: '{m.group(0)}'")
        # Plage
        if mult == "range":
            v1 = parse_num(m.group(1))
            v2 = parse_num(m.group(2))
            if v1 is not None and v2 is not None:
                return dict(action="replace", new_value=(v1 + v2) / 2.0,
                            category="plages", confidence=0.55,
                            reason=f"plage {v1}-{v2} -> milieu")
            return dict(action="skip", new_value=None, category="plages",
                        confidence=0.0, reason="plage non parsable")
        # Taux %
        if mult == "pct":
            v = parse_num(m.group(1))
            if v is None:
                return dict(action="skip", new_value=None, category="taux_pct",
                            confidence=0.0, reason="taux non parsable")
            # Si current_val est tres grande (>1e6) = enqueteur a saisi un
            # montant FCFA, ignorer le % qui est juste annotation.
            try:
                cv = float(current_val) if current_val is not None else None
            except (TypeError, ValueError):
                cv = None
            if cv is not None and cv > 1e6 and v <= 100:
                return dict(action="skip", new_value=None, category="taux_pct_ignore",
                            confidence=0.0,
                            reason=f"comment dit {v}% mais val_stata={cv:g} = montant FCFA")
            # Sinon : commentaire X% explicit -> tres bonne confiance
            # (enqueteur a explicitement utilise '%' pour signaler la vraie val)
            conf = 0.90 if var_type == "pct" else 0.85
            reason = f"taux % explicit ({v}%)"
            # Boost si val_stata clairement aberrante (0, ou >100 alors comment <=100)
            if cv is not None and (cv == 0 or (v <= 100 and cv > 100)):
                conf = min(0.95, conf + 0.05)
                reason += f" (current={cv:g} aberrante)"
            return dict(action="replace", new_value=v, category="taux_pct",
                        confidence=conf, reason=reason)
        # Phrase "montant ... est de N"
        if mult == "phrase":
            v = parse_num(m.group(1))
            if v is None or v < 1e6:
                continue  # ignore et passe au pattern suivant
            return _replace_with_sanity_check(
                v, current_val, expected_median, var_type,
                category="phrase_montant", base_conf=0.80,
                source=f"phrase->{m.group(1)}")
        # Marqueur 'milliards' seul (sans nombre adjacent)
        if mult == "marker":
            # cherche un nombre ailleurs dans le commentaire
            nums = re.findall(r"\d+(?:[.,]\d+)?", norm)
            if not nums:
                return dict(action="skip", new_value=None,
                            category="milliards_marker_sans_num",
                            confidence=0.0, reason="mot milliards seul")
            # Prend le premier nombre, applique x1e9
            v = parse_num(nums[0])
            if v is None:
                continue
            return _replace_with_sanity_check(
                v * 1e9, current_val, expected_median, var_type,
                category="milliards_marker", base_conf=0.65,
                source=f"marker '{nums[0]}' x 1e9")
        # Brut (>=7 chiffres)
        if mult == "raw":
            t = m.group(0).replace(" ", "").replace(".", "").replace(",", "")
            try:
                v = float(t)
            except ValueError:
                continue
            return _replace_with_sanity_check(
                v, current_val, expected_median, var_type,
                category="valeurs_brutes", base_conf=0.80,
                source=f"brut {t}")
        # Nombre nu (court)
        if mult == "nu":
            v = parse_num(m.group(1))
            if v is None:
                continue
            # Contexte aide
            if has_milliards_marker:
                return _replace_with_sanity_check(
                    v * 1e9, current_val, expected_median, var_type,
                    category="nombre_nu_milliards", base_conf=0.70,
                    source=f"{v} x 1e9 (marker milliards)")
            if has_millions_marker:
                return _replace_with_sanity_check(
                    v * 1e6, current_val, expected_median, var_type,
                    category="nombre_nu_millions", base_conf=0.65,
                    source=f"{v} x 1e6 (marker millions)")
            # Nombre nu court (<100) ressemblant a un % : si val_stata=0 ou
            # tres petite, forte presomption que c'est un % a saisir
            try:
                cv = float(current_val) if current_val is not None else None
            except (TypeError, ValueError):
                cv = None
            if 0 <= v <= 100 and cv is not None and cv >= 0 and cv < 1e3:
                return dict(action="replace", new_value=v,
                            category="nombre_nu_pct_likely", confidence=0.80,
                            reason=f"nombre nu {v} (range %), current={cv:g}")
            # Nombre nu sans contexte : ambigu
            return dict(action="replace", new_value=v,
                        category="nombre_nu", confidence=0.40,
                        reason=f"nombre nu {v}, ambigu")
        # Multiplicateur numerique simple (milliards, millions, milliers)
        if isinstance(mult, (int, float)):
            v = parse_num(m.group(1))
            if v is None:
                continue
            return _replace_with_sanity_check(
                v * mult, current_val, expected_median, var_type,
                category=cat, base_conf=0.90,
                source=f"{v} x {mult:.0e}")

    # Fallback : qualitatif/autres
    if len(norm) > 30 and not re.search(r"\d", norm):
        return dict(action="skip", new_value=None, category="qualitatif",
                    confidence=0.0, reason="texte qualitatif sans chiffre")
    return dict(action="skip", new_value=None, category="autres",
                confidence=0.0, reason="non parsable")


def _replace_with_sanity_check(new_val: float, current_val,
                                expected_median: float | None,
                                var_type: str | None,
                                category: str, base_conf: float,
                                source: str) -> dict:
    """Ajuste la confidence selon coherence avec la median attendue."""
    conf = base_conf
    msg = source
    # Si var attendue FCFA et new_val > 1e5 : coherent
    if var_type == "fcfa" and new_val < 1e4:
        conf -= 0.25
        msg += " (val faible pour fcfa)"
    if expected_median is not None and expected_median > 0 and new_val > 0:
        # ratio ordres de grandeur
        ratio = new_val / expected_median
        log_ratio = abs(math.log10(ratio))
        if log_ratio > 4:  # ecart > 4 ordres
            conf -= 0.15
            msg += f" (ecart 10^{log_ratio:.1f} vs median attendue)"
        elif log_ratio < 1:
            conf += 0.05
    # Si current_val tres petit (val tronquee CAPI) ET new_val gros : forte
    # presomption d'apurement
    try:
        cv = float(current_val) if current_val is not None else None
    except (TypeError, ValueError):
        cv = None
    if cv is not None and cv >= 0 and cv < 1e3 and new_val > 1e6:
        conf += 0.10
        msg += f" (current={cv:g} -> apurement vraisemblable)"
    conf = max(0.0, min(1.0, conf))
    return dict(action="replace", new_value=new_val, category=category,
                confidence=conf, reason=msg)


# ---------------------------------------------------------------------------
# Lecture des valeurs courantes dans les .dta des rosters
# ---------------------------------------------------------------------------
def load_current_values() -> dict:
    """
    Construit un dict (interview__id, roster, id1, id2, variable) -> current_val.
    Pour chaque roster commente, lit le .dta correspondant et indexe les valeurs.
    """
    cdf, _ = pyreadstat.read_dta(str(COMMENTS))
    rosters = sorted({r for r in cdf["roster"].astype(str).tolist() if r and r != "nan"})

    # Identifie aussi les variables hors roster (roster vide) -> fichier principal
    main_files = list(PROV.glob("*.dta"))
    main_candidates = [f for f in main_files
                       if f.stem in ("menages", "data", "main")]

    current: dict = {}
    for roster in rosters:
        path = PROV / f"{roster}.dta"
        if not path.exists():
            continue
        try:
            df, _ = pyreadstat.read_dta(str(path))
        except Exception as exc:
            print(f"  ! skip {roster}: {exc}", file=sys.stderr)
            continue
        # ID columns du roster
        id_cols = [c for c in df.columns if c.endswith("__id")]
        # On indexe par interview__id + tous les __id du roster
        for _, row in df.iterrows():
            iid = row.get("interview__id")
            for var in df.columns:
                if var.endswith("__id") or var in {"interview__key", "interview__id"}:
                    continue
                key = (str(iid), roster, var)
                # Cle complete inclut les ids
                id_vals = tuple(row[c] for c in id_cols)
                current[(str(iid), roster, var, id_vals)] = row[var]
    # Variables hors roster
    for path in main_candidates:
        try:
            df, _ = pyreadstat.read_dta(str(path))
        except Exception:
            continue
        for _, row in df.iterrows():
            iid = row.get("interview__id")
            for var in df.columns:
                if var in {"interview__key", "interview__id"}:
                    continue
                current[(str(iid), "", var, ())] = row[var]
    return current


# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
def main() -> None:
    print("[1/4] Chargement comments + magnitudes...")
    df, _ = pyreadstat.read_dta(str(COMMENTS))
    mags = json.loads(MAGNITUDES.read_text(encoding="utf-8"))
    print(f"  comments: {len(df)} lignes  |  vars profilees: {len(mags)}")

    print("[2/4] Indexation valeurs courantes (peut prendre 30s)...")
    current = load_current_values()
    print(f"  cellules indexees: {len(current)}")

    print("[3/4] Classification...")
    rows_auto: list[dict] = []
    rows_review: list[dict] = []
    cats: Counter[str] = Counter()
    actions: Counter[str] = Counter()

    for _, r in df.iterrows():
        iid = str(r.get("interview__id"))
        ikey = str(r.get("interview__key"))
        roster = str(r.get("roster") or "")
        var = str(r.get("variable") or "")
        id1 = r.get("id1")
        id2 = r.get("id2")
        comment = r.get("comment")

        # Recupere current_val (best effort sur la cle complete d'abord)
        current_val = None
        for key in [
            (iid, roster, var, (id1, id2) if id2 == id2 else (id1,)),
            (iid, roster, var, (id1,)),
            (iid, roster, var, ()),
            (iid, "", var, ()),
        ]:
            try:
                if key in current:
                    current_val = current[key]
                    break
            except TypeError:
                pass
        # Fallback : lookup sans tuple ids
        if current_val is None:
            for k, v in current.items():
                if k[0] == iid and k[1] == roster and k[2] == var:
                    current_val = v
                    break

        meta = mags.get(var, {})
        expected_med = meta.get("median")
        var_type = meta.get("type")

        result = classify(comment, var, current_val, expected_med, var_type)
        cats[result["category"]] += 1
        actions[result["action"]] += 1

        if result["action"] == "skip" or result["confidence"] == 0:
            continue

        out_row = {
            "interview__id": iid,
            "interview__key": ikey,
            "roster": roster,
            "id1": "" if id1 != id1 else id1,
            "id2": "" if id2 != id2 else id2,
            "variable": var,
            "current_value": ("" if current_val is None or
                              (isinstance(current_val, float) and current_val != current_val)
                              else current_val),
            "new_value": result["new_value"] if result["new_value"] is not None else "",
            "action": result["action"],
            "category": result["category"],
            "confidence": round(result["confidence"], 2),
            "source_comment": str(comment).replace("\r", " ").replace("\n", " ")[:200],
            "reason": result["reason"],
            "var_type_expected": var_type or "",
            "expected_median": expected_med if expected_med is not None else "",
        }
        if result["confidence"] >= 0.85:
            rows_auto.append(out_row)
        elif result["confidence"] >= 0.50:
            rows_review.append(out_row)

    print(f"  auto:    {len(rows_auto)}")
    print(f"  review:  {len(rows_review)}")
    print(f"  skipped: {actions['skip']}")

    print("[4/4] Ecriture CSV + log...")
    fieldnames = ["interview__id", "interview__key", "roster", "id1", "id2",
                  "variable", "current_value", "new_value", "action", "category",
                  "confidence", "source_comment", "reason", "var_type_expected",
                  "expected_median"]
    for path, rows in [(OUT_AUTO, rows_auto), (OUT_REVIEW, rows_review)]:
        with path.open("w", encoding="utf-8", newline="") as f:
            w = csv.DictWriter(f, fieldnames=fieldnames)
            w.writeheader()
            w.writerows(rows)
        print(f"  -> {path}  ({len(rows)} lignes)")

    md = ["# Parser comments — log\n"]
    md.append(f"Total comments: {len(df)}\n")
    md.append(f"Auto-applicables: **{len(rows_auto)}**  (confidence >= 0.85)")
    md.append(f"Revue manuelle:   **{len(rows_review)}**  (0.50 <= conf < 0.85)\n")
    md.append("## Repartition par categorie\n")
    md.append("| Categorie | n |")
    md.append("|---|---:|")
    for c, n in cats.most_common():
        md.append(f"| {c} | {n} |")
    md.append("\n## Repartition par action\n")
    md.append("| Action | n |")
    md.append("|---|---:|")
    for a, n in actions.most_common():
        md.append(f"| {a} | {n} |")
    md.append("\n## Top variables impactees (auto)\n")
    auto_vars = Counter(r["variable"] for r in rows_auto)
    md.append("| Variable | n_auto |")
    md.append("|---|---:|")
    for v, n in auto_vars.most_common(20):
        md.append(f"| {v} | {n} |")
    OUT_LOG.write_text("\n".join(md), encoding="utf-8")
    print(f"  -> {OUT_LOG}")


if __name__ == "__main__":
    main()
