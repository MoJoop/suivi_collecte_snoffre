# -*- coding: utf-8 -*-
"""Pre-classifie les commentaires non-parses via keywords + heuristiques.

Lit `_pending.jsonl` et applique la taxonomy YAML pour produire `_results.jsonl`
avec une classification automatique (categorie + confidence + action).

Limites : approche deterministe ; les cas vraiment ambigus tombent en `noise`
avec une confidence faible. Pour un raffinage qualitatif, passer un agent
Claude sur le sous-ensemble `confidence < 0.70`.

Usage :
    python auto_classify.py --pending _pending.jsonl --results _results.jsonl
                            --taxonomy semantic_categories.yaml
"""
from __future__ import annotations

import argparse
import json
import re
import unicodedata
from pathlib import Path

import yaml


def normalize(s: str) -> str:
    s = str(s).strip().strip('"').strip("'")
    s = unicodedata.normalize("NFKD", s)
    s = "".join(c for c in s if not unicodedata.combining(c))
    s = s.replace("’", "'").replace("`", "'")
    return re.sub(r"\s+", " ", s).lower()


# Liste blanche des institutions connues (alimente la detection 'redirect')
KNOWN_INSTITUTIONS = [
    "sonam", "wari", "ria", "western union", "moneygram", "money gram",
    "small world", "orange money", "wave", "free money", "express union",
    "bceao", "bicis", "ecobank", "uba", "sgsn", "cbao", "bnde", "bhs",
    "mtn", "moov", "asusu", "amifa", "pamecas", "u-imcec", "credit mutuel",
    "bicis", "boa", "ria", "siege", "maison-mere", "maison mere",
    "groupe", "filiale", "holding",
]


# Reconnaissance de periodes (annee, trimestre, semestre)
PERIOD_PATTERNS = [
    re.compile(r"\b(20\d{2})\b"),
    re.compile(r"\bt[1-4]\b"),
    re.compile(r"\b1er trim|2e trim|3e trim|4e trim|premier trimestre|"
               r"deuxieme trimestre|troisieme trimestre|quatrieme trimestre\b"),
    re.compile(r"\bdepuis\b|\bjusqu'a\b|\bavant\b|\bapres\b"),
]


def classify_one(comment: str, var: str, taxonomy: dict) -> dict:
    norm = normalize(comment)
    cats = taxonomy["categories"]
    priority = taxonomy.get("priority_order", [])

    # 1. NOISE (texte tres court, sans mots significatifs)
    if len(norm) < 3 or norm in {"ok", "rien", "ca", ".", "voir",
                                  "oui", "non", ""}:
        return {
            "semantic_category": "noise", "redirected_to": "",
            "confidence": 0.95,
            "action_suggested": "ignore",
            "reasoning": "Texte trop court ou vide.",
        }

    # 2. REFUSAL
    refusal_kw = ["confidentiel", "secret", "non communicable",
                  "non communique", "ne souhaite pas", "ne veut pas",
                  "refuse", "refusons", "interne uniquement",
                  "non divulgable"]
    for kw in refusal_kw:
        if kw in norm:
            return {
                "semantic_category": "refusal", "redirected_to": "",
                "confidence": 0.92,
                "action_suggested": "mark_missing_a",
                "reasoning": f"Refus explicite : '{kw}' detecte.",
            }

    # 3. REDIRECT / DELEGATED (institution detectee)
    found_inst = None
    for inst in KNOWN_INSTITUTIONS:
        if inst in norm:
            found_inst = inst
            break
    redirect_kw = ["voir avec", "demander a", "se rapprocher",
                   "tout passe par", "intermediaire", "pour le compte de"]
    delegated_kw = ["geree par", "delegue", "centralise",
                    "appartient a", "filiale de", "sous-traite",
                    "gere par"]
    if found_inst and any(kw in norm for kw in redirect_kw):
        return {
            "semantic_category": "redirect",
            "redirected_to": found_inst.upper(),
            "confidence": 0.92,
            "action_suggested": f"route_to:{found_inst.upper()}",
            "reasoning": f"Redirection vers {found_inst.upper()} ('voir/demander/passer par').",
        }
    if found_inst and any(kw in norm for kw in delegated_kw):
        return {
            "semantic_category": "delegated",
            "redirected_to": found_inst.upper(),
            "confidence": 0.85,
            "action_suggested": f"route_to:{found_inst.upper()}",
            "reasoning": f"Activite deleguee a {found_inst.upper()}.",
        }
    if found_inst and len(norm) > 10:
        # Mention d'institution sans mot-cle redirect explicite : confidence moyenne
        return {
            "semantic_category": "redirect",
            "redirected_to": found_inst.upper(),
            "confidence": 0.65,
            "action_suggested": f"route_to:{found_inst.upper()}",
            "reasoning": f"Institution {found_inst.upper()} mentionnee, redirection probable.",
        }

    # 4. PARTIAL TEMPORAL (annee/trimestre + mot signal)
    has_period = any(p.search(norm) for p in PERIOD_PATTERNS)
    partial_kw = ["uniquement", "seulement", "que pour", "manque", "pas de detail"]
    if has_period and any(kw in norm for kw in partial_kw):
        # Extraire la periode
        years = re.findall(r"20\d{2}", norm)
        trims = re.findall(r"t[1-4]", norm)
        period = "+".join(years + trims) or "non specifiee"
        return {
            "semantic_category": "partial_temporal",
            "redirected_to": "",
            "confidence": 0.82,
            "action_suggested": f"flag_partial:{period}",
            "reasoning": f"Periode mentionnee ({period}) avec signal de partialite.",
        }

    # 5. PARTIAL SEGMENT
    partial_seg_kw = ["pas de segmentation", "pas par categorie",
                      "pas par age", "pas par genre", "pas par region",
                      "global uniquement", "total uniquement",
                      "pas par tranche", "uniquement le total"]
    for kw in partial_seg_kw:
        if kw in norm:
            return {
                "semantic_category": "partial_segment",
                "redirected_to": "",
                "confidence": 0.85,
                "action_suggested": "flag_segment_incomplete",
                "reasoning": f"Segmentation incomplete : '{kw}'.",
            }

    # 6. NOT_COLLECTED (donnees non collectees / non suivies)
    not_collected_kw = ["pas de suivi", "ne tient pas", "ne traque pas",
                        "pas dans notre si", "non collecte",
                        "ne fait pas l'objet", "pas dans notre base",
                        "pas dispo", "pas disponible", "non disponible",
                        "donnees non disponible", "donnee non disponible",
                        "non dispo", "pas dispo a leurs niveaux",
                        "n'a pas donne", "ne donne pas"]
    for kw in not_collected_kw:
        if kw in norm:
            return {
                "semantic_category": "not_collected",
                "redirected_to": "",
                "confidence": 0.80,
                "action_suggested": "mark_missing_b",
                "reasoning": f"Donnee non collectee : '{kw}'.",
            }

    # Cas particulier "il n'y a pas de" -> not_collected (modalite manquante CAPI)
    if re.search(r"il\s+n[''e]\s*y?\s*a\s+pas\s+de", norm):
        return {
            "semantic_category": "not_collected",
            "redirected_to": "",
            "confidence": 0.85,
            "action_suggested": "mark_missing_b",
            "reasoning": "Modalite 'il n'y a pas de X' non prevue dans le CAPI.",
        }

    # 7. TECHNICAL ISSUE
    tech_kw = ["bug", "extraction", "panne", "maintenance",
               "probleme technique", "erreur systeme", "indispo technique"]
    for kw in tech_kw:
        if kw in norm:
            return {
                "semantic_category": "technical_issue",
                "redirected_to": "",
                "confidence": 0.85,
                "action_suggested": "flag_for_recall",
                "reasoning": f"Probleme technique : '{kw}'.",
            }

    # 8. BUSINESS_CONTEXT (commentaire long sans signal action)
    if len(norm) >= 30:
        return {
            "semantic_category": "business_context",
            "redirected_to": "",
            "confidence": 0.55,
            "action_suggested": "keep_as_note",
            "reasoning": "Commentaire metier long sans signal d'action automatique.",
        }

    # 9. DEFAULT : noise
    return {
        "semantic_category": "noise",
        "redirected_to": "",
        "confidence": 0.50,
        "action_suggested": "ignore",
        "reasoning": "Aucun signal exploitable detecte.",
    }


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--pending", required=True)
    parser.add_argument("--results", required=True)
    parser.add_argument("--taxonomy", required=True)
    args = parser.parse_args()

    pending = Path(args.pending)
    results = Path(args.results)
    taxonomy = yaml.safe_load(Path(args.taxonomy).read_text(encoding="utf-8"))
    n_in = 0
    n_out = 0

    with pending.open(encoding="utf-8") as fin, \
         results.open("w", encoding="utf-8") as fout:
        for line in fin:
            line = line.strip()
            if not line:
                continue
            n_in += 1
            obj = json.loads(line)
            cls = classify_one(obj["comment"], obj.get("variable", ""), taxonomy)
            obj.update(cls)
            fout.write(json.dumps(obj, ensure_ascii=False) + "\n")
            n_out += 1

    print(f"OK : {n_out}/{n_in} comments classifies -> {results}")


if __name__ == "__main__":
    main()
