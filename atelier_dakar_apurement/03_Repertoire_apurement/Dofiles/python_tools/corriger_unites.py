#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""corriger_unites.py — Génère le CSV des corrections d'unités à appliquer.

Règle validée + analyse empirique :
  - Si un commentaire mentionne « million/milliard/millier » ET contient un
    nombre, ce nombre est la VALEUR CORRIGÉE (en FCFA) à saisir.
    La saisie actuelle est en milliers/millions/milliards, et l'enquêteur
    a écrit l'équivalent en FCFA dans son commentaire.
  - Si aucun nombre n'est extrait du commentaire, on applique par défaut
    × 1000 (saisie en milliers — motif dominant observé).

Ciblage :
  - Colonne `roster` du commentaire = nom du fichier roster cible (.dta)
  - Colonne `id1` = identifiant de la ligne du roster (__id)
  - Si `roster` vide → fichier principal OffreServiceFinSN2.dta

Filtrage faux positifs :
  - Les commentaires de type « au delà de X millions la demande… »
    (énoncés métier) sont exclus par heuristique.

Produit Dataout/corrections_unites.csv au format `appliquer_corrections.py`.
"""
from __future__ import annotations

import re
import sys
from datetime import datetime
from pathlib import Path

import pandas as pd

try:
    sys.stdout.reconfigure(encoding="utf-8")
except Exception:
    pass

ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = ROOT / "OffreServiceFinSN2_3_STATA_All_20260419T1615Z"
OUT_DIR = ROOT / "Dataout"
OUT_DIR.mkdir(exist_ok=True)
OUT_CSV = OUT_DIR / "corrections_unites.csv"
OUT_REJET_CSV = OUT_DIR / "corrections_unites_rejetees.csv"

# Ordre de priorité : milliard > million > millier
UNITE_CONFIG = [
    ("milliard", re.compile(r"\bmilliard", re.IGNORECASE), 1_000_000_000),
    ("million",  re.compile(r"\bmillion", re.IGNORECASE),  1_000_000),
    ("millier",  re.compile(r"\b(millier|mille\b)", re.IGNORECASE), 1_000),
]

# Motifs de faux positifs : le commentaire mentionne une unité mais dans
# un contexte métier, pas pour indiquer la saisie.
FAUX_POSITIFS_PATTERNS = [
    re.compile(r"au\s*del[àa].+million", re.IGNORECASE),
    re.compile(r"[àa]\s*partir.+million", re.IGNORECASE),
    re.compile(r"sup[ée]rieur.+million", re.IGNORECASE),
    re.compile(r"plus\s+de.+million", re.IGNORECASE),
    re.compile(r"si[èe]ge", re.IGNORECASE),   # souvent couplé à des seuils métier
]


def log(m: str) -> None:
    print(f"[{datetime.now().strftime('%H:%M:%S')}] {m}")


def detecter_unite(comment: str) -> tuple[str | None, int | None, str]:
    """Renvoie (nom_unite, coef, raison)."""
    if not isinstance(comment, str) or not comment.strip():
        return None, None, "commentaire vide"
    # Filtrer faux positifs
    for fp in FAUX_POSITIFS_PATTERNS:
        if fp.search(comment):
            return None, None, f"faux positif métier ({fp.pattern})"
    for nom, rx, coef in UNITE_CONFIG:
        if rx.search(comment):
            return nom, coef, "ok"
    return None, None, "pas d'unité"


# Extraction d'un nombre du commentaire (ex: "2966533115 millions" → 2966533115)
NOMBRE_RX = re.compile(r"(?<!\d)(\d{1,3}(?:[ \u00a0]?\d{3})+|\d{6,})(?!\d)")


def extraire_nombre(comment: str) -> float | None:
    """Extrait le plus grand nombre (≥ 6 chiffres) du commentaire."""
    if not isinstance(comment, str):
        return None
    # Normaliser les séparateurs de milliers
    clean = comment.replace("\u00a0", " ").replace(".", " ")
    # Chercher les suites de chiffres (éventuellement avec espaces comme séparateurs)
    candidats = []
    for m in re.finditer(r"\d[\d ]{4,}\d|\d{6,}", clean):
        txt = m.group(0).replace(" ", "")
        if txt.isdigit() and len(txt) >= 6:
            candidats.append(int(txt))
    if not candidats:
        return None
    return float(max(candidats))


def trouver_fichier_source(variable: str, roster: str,
                            cache: dict[str, list[str]]) -> str | None:
    """Détermine le fichier .dta qui contient la variable."""
    if roster and isinstance(roster, str) and roster.strip():
        # Forme : le roster column est souvent le nom du fichier sans .dta
        candidat = f"{roster.strip()}.dta"
        if (DATA_DIR / candidat).exists():
            return candidat
    # Sinon chercher la variable dans tous les fichiers
    if variable not in cache:
        cache[variable] = []
        for p in DATA_DIR.glob("*.dta"):
            if p.name.startswith("interview__") or p.name.startswith("assignment__"):
                continue
            try:
                cols = pd.read_stata(p, convert_categoricals=False, chunksize=1)
                first = next(iter(cols))
                if variable in first.columns:
                    cache[variable].append(p.name)
            except Exception:
                continue
    # Préférer fichier principal si dispo
    if "OffreServiceFinSN2.dta" in cache[variable]:
        return "OffreServiceFinSN2.dta"
    return cache[variable][0] if cache[variable] else None


def main() -> None:
    log(f"Lecture commentaires : {DATA_DIR / 'interview__comments.dta'}")
    com = pd.read_stata(DATA_DIR / "interview__comments.dta",
                         convert_categoricals=False)
    log(f"  {len(com)} commentaires")

    # Détecter unités + raison
    detec = com["comment"].apply(detecter_unite)
    com["_unite"] = [d[0] for d in detec]
    com["_coef"] = [d[1] for d in detec]
    com["_raison"] = [d[2] for d in detec]

    with_unit = com[com["_unite"].notna()].copy()
    without_unit = com[com["_unite"].isna() & com["_raison"].str.startswith("faux")]
    log(f"  → {len(with_unit)} commentaires avec unité valide")
    log(f"  → {len(without_unit)} commentaires rejetés (faux positifs métier)")

    if with_unit.empty:
        log("Aucune correction à appliquer.")
        return

    # Pour chaque commentaire, charger le fichier source et retrouver la cellule
    file_cache: dict[str, pd.DataFrame] = {}
    var_file_cache: dict[str, list[str]] = {}
    corrections = []
    rejected = []

    for _, r in with_unit.iterrows():
        fichier = trouver_fichier_source(r["variable"], r.get("roster", ""),
                                           var_file_cache)
        if fichier is None:
            rejected.append({**r.to_dict(), "raison_rejet": "fichier introuvable"})
            continue
        if fichier not in file_cache:
            file_cache[fichier] = pd.read_stata(DATA_DIR / fichier,
                                                  convert_categoricals=False)
        df = file_cache[fichier]
        if r["variable"] not in df.columns:
            rejected.append({**r.to_dict(),
                              "raison_rejet": f"variable absente de {fichier}"})
            continue

        # Trouver la ligne exacte
        mask = df["interview__key"] == r["interview__key"]
        id_col = next((c for c in df.columns
                         if c.endswith("__id") and c not in ("interview__id",)), None)
        rid = r.get("id1")
        if id_col and pd.notna(rid):
            try:
                rid_val = int(float(rid))
                mask = mask & (df[id_col] == rid_val)
            except (ValueError, TypeError):
                pass

        n = int(mask.sum())
        if n == 0:
            rejected.append({**r.to_dict(),
                              "raison_rejet": "aucune ligne ne correspond"})
            continue

        # Extraire les valeurs
        valeurs = pd.to_numeric(df.loc[mask, r["variable"]], errors="coerce").dropna()
        if valeurs.empty:
            rejected.append({**r.to_dict(),
                              "raison_rejet": "aucune valeur numérique"})
            continue

        # Stratégie : si le commentaire contient un nombre, il remplace la saisie.
        # Sinon, on applique × coefficient (fallback).
        nombre_commentaire = extraire_nombre(r["comment"])
        for idx in valeurs.index:
            old = float(valeurs.loc[idx])
            if nombre_commentaire is not None:
                new = nombre_commentaire
                source_reg = f"unite_direct_{r['_unite']}"
            else:
                # Fallback empirique : les saisies monétaires concernées sont
                # en milliers (ratio ~1000 observé). Le mot million/milliard
                # n'indique que l'ordre de grandeur, pas le coefficient.
                new = old * 1000
                source_reg = f"unite_fallback_x1000_{r['_unite']}"
            corrections.append({
                "interview__key": r["interview__key"],
                "fichier_source": fichier,
                "variable": r["variable"],
                "ancienne_valeur": old,
                "nouvelle_valeur": new,
                "regle": source_reg,
                "commentaire": f"Comment enquêteur : {str(r['comment'])[:150]}",
                "roster__id": df.loc[idx, id_col] if id_col else "",
                "roster_row": r.get("id2", ""),
                "_unite": r["_unite"],
            })

    corr_df = pd.DataFrame(corrections)
    log(f"  → {len(corr_df)} corrections candidates")
    if not corr_df.empty:
        # Dédupliquer
        corr_df = corr_df.drop_duplicates(
            subset=["interview__key", "fichier_source", "variable", "roster__id",
                    "ancienne_valeur"],
            keep="first",
        )
        log(f"  → {len(corr_df)} après déduplication")

        # Colonnes finales dans l'ordre attendu par appliquer_corrections.py
        colonnes_sortie = ["interview__key", "fichier_source", "variable",
                           "ancienne_valeur", "nouvelle_valeur", "regle",
                           "commentaire", "roster__id", "roster_row"]
        corr_df[colonnes_sortie].to_csv(OUT_CSV, index=False, encoding="utf-8-sig")
        log(f"✓ {OUT_CSV} ({len(corr_df)} corrections)")

        # Synthèses
        print("\nRépartition par règle :")
        print(corr_df.groupby("regle").size().to_string())
        print("\nRépartition par variable :")
        print(corr_df.groupby("variable").size().to_string())
        print("\nRépartition par fichier source :")
        print(corr_df.groupby("fichier_source").size().to_string())

    if rejected:
        pd.DataFrame(rejected).to_csv(OUT_REJET_CSV, index=False,
                                        encoding="utf-8-sig")
        log(f"\n  → {len(rejected)} corrections écartées → {OUT_REJET_CSV}")


if __name__ == "__main__":
    main()
