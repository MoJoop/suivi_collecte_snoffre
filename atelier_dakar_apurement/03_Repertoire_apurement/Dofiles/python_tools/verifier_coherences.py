#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""verifier_coherences.py — Moteur unifié de contrôle qualité QnrOffreSF.

Applique toutes les règles (Familles A à I) sur la base Survey Solutions,
enrichit chaque incohérence avec les commentaires de l'enquêteur, et
produit :
    - Dataout/incoherences.csv                (format long, une ligne = une violation)
    - Dataout/incoherences.dta                (idem, pour merges Stata)
    - Dataout/incoherences_priorite_haute.csv (sans commentaire explicatif)
    - Dataout/incoherences_priorite_basse.csv (déjà expliquées par l'enquêteur)
    - Log/verifier_coherences_<ts>.log

Le contrat de sortie est défini dans `guideline/regles_coherence.md` §
"Format de sortie standard". Aucune base n'est modifiée.
"""
from __future__ import annotations

import json
import re
import sys
from dataclasses import dataclass, field, asdict
from datetime import datetime
from pathlib import Path

import numpy as np
import pandas as pd

# Forcer UTF-8 pour les consoles Windows (sinon UnicodeEncodeError sur →, ×, etc.)
try:
    sys.stdout.reconfigure(encoding="utf-8")
    sys.stderr.reconfigure(encoding="utf-8")
except Exception:
    pass

import os

ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = Path(os.environ.get("GDI_DATA_DIR",
    str(ROOT / "OffreServiceFinSN2_3_STATA_All_20260419T1615Z")))
OUT_DIR = ROOT / "Dataout"
LOG_DIR = ROOT / "Log"
CONFIG = ROOT / "Programmes" / "config.json"
OUT_SUFFIX = os.environ.get("GDI_OUT_SUFFIX", "")  # ex. "_v1"

OUT_DIR.mkdir(parents=True, exist_ok=True)
LOG_DIR.mkdir(parents=True, exist_ok=True)

TS = datetime.now().strftime("%Y%m%d_%H%M%S")
LOG_PATH = LOG_DIR / f"verifier_coherences{OUT_SUFFIX}_{TS}.log"

# ─────────────────────────────────────────────────────────────────────
# Logging minimal (stdout + fichier)
# ─────────────────────────────────────────────────────────────────────
_log_handle = LOG_PATH.open("w", encoding="utf-8")


def log(msg: str = "") -> None:
    line = f"[{datetime.now().strftime('%H:%M:%S')}] {msg}"
    print(line)
    _log_handle.write(line + "\n")
    _log_handle.flush()


# ─────────────────────────────────────────────────────────────────────
# Config
# ─────────────────────────────────────────────────────────────────────
with CONFIG.open(encoding="utf-8") as f:
    CFG = json.load(f)

INST_LABELS: dict[int, str] = {int(k): v for k, v in CFG["libelles_type_institution"].items()}
STATUS_LABELS: dict[int, str] = {int(k): v for k, v in CFG["libelles_statut"].items()}
PREFIXES_TEL: set[int] = set(CFG["prefixes_telephone"])


# ─────────────────────────────────────────────────────────────────────
# Accumulateur de violations
# ─────────────────────────────────────────────────────────────────────
@dataclass
class Violation:
    interview__key: str
    interview__id: str
    responsible: str
    supervisor: str
    interview__status: int | None
    nom_institution: str
    type_institution: str
    section: str
    regle_id: str
    regle_libelle: str
    gravite: str  # BLQ / IMP / AVT
    variable_principale: str
    valeur_declaree: str
    valeur_attendue: str
    message: str
    # Rempli après enrichissement comments
    a_commentaire: bool = False
    dernier_commentaire: str = ""

    def as_row(self) -> dict:
        return asdict(self)


@dataclass
class Moteur:
    main: pd.DataFrame
    diag: pd.DataFrame
    comments: pd.DataFrame
    actions: pd.DataFrame
    errors: pd.DataFrame
    rosters: dict[str, pd.DataFrame]
    main_with_meta: pd.DataFrame = field(init=False)
    violations: list[Violation] = field(default_factory=list)

    def __post_init__(self) -> None:
        # Enrichir main avec diag (responsible, supervisor)
        keep = [c for c in ("interview__key", "responsible", "supervisor",
                             "interview__status") if c in self.diag.columns]
        merged = self.main.merge(
            self.diag[keep], on="interview__key", how="left",
            suffixes=("", "_diag"),
        )
        # Préférer le statut du main (sinon diag)
        if "interview__status_diag" in merged.columns:
            merged["interview__status"] = merged["interview__status"].fillna(
                merged["interview__status_diag"])
            merged = merged.drop(columns=["interview__status_diag"])
        # Garantir les colonnes métadonnées utiles
        for c in ("responsible", "supervisor", "interview__id"):
            if c not in merged.columns:
                merged[c] = ""
        self.main_with_meta = merged
        log(f"→ Base enrichie : {len(merged)} interviews, "
            f"{len(merged.columns)} colonnes (main+diag).")

    @property
    def _meta_cols(self) -> list[str]:
        """Colonnes d'identification à joindre aux rosters."""
        cols = ["interview__key", "s01aq01", "s01aq02",
                "interview__id", "responsible", "supervisor", "interview__status"]
        return [c for c in cols if c in self.main_with_meta.columns]

    # ──────────────────────────────────────────────────────────────────
    # Helpers
    # ──────────────────────────────────────────────────────────────────
    def _ctx(self, row) -> tuple[str, str, str, str, str, str]:
        """Renvoie (key, id, responsible, supervisor, nom, type_label)."""
        t = row.get("s01aq01")
        type_label = INST_LABELS.get(int(t), f"Type_{int(t)}") if pd.notna(t) else "Inconnu"
        return (
            str(row.get("interview__key") or ""),
            str(row.get("interview__id") or ""),
            str(row.get("responsible") or ""),
            str(row.get("supervisor") or ""),
            str(row.get("s01aq02") or "N/A"),
            type_label,
        )

    def _status(self, row) -> int | None:
        v = row.get("interview__status")
        if pd.isna(v):
            return None
        try:
            return int(v)
        except Exception:
            return None

    def add(self, row, regle_id: str, regle_libelle: str, gravite: str,
            section: str, variable: str, val_dec, val_att, message: str) -> None:
        key, iid, resp, sup, nom, typ = self._ctx(row)
        self.violations.append(Violation(
            interview__key=key,
            interview__id=iid,
            responsible=resp,
            supervisor=sup,
            interview__status=self._status(row),
            nom_institution=nom,
            type_institution=typ,
            section=section,
            regle_id=regle_id,
            regle_libelle=regle_libelle,
            gravite=gravite,
            variable_principale=variable,
            valeur_declaree=str(val_dec),
            valeur_attendue=str(val_att),
            message=f"[{regle_id}] {message}",
        ))

    # ──────────────────────────────────────────────────────────────────
    # Famille A — Sommes et totaux
    # ──────────────────────────────────────────────────────────────────
    def famille_a_sommes(self) -> None:
        log("=== Famille A — Sommes et totaux ===")
        df = self.main_with_meta
        tol = CFG["tolerance_somme_fcfa"]

        # RG01 — Capital total = Σ composantes (strict : toutes les composantes renseignées)
        cols = ["s01aq26a", "s01aq26b", "s01aq26c", "s01aq26d", "s01aq26e"]
        if all(c in df.columns for c in cols):
            n, n_incompl = 0, 0
            for _, row in df.iterrows():
                a = row["s01aq26a"]
                if pd.isna(a):
                    continue
                composantes = [row[c] for c in cols[1:]]
                n_na = sum(1 for v in composantes if pd.isna(v))
                if n_na > 0:
                    # Ventilation incomplète : on ne peut pas juger la somme,
                    # mais c'est une anomalie à signaler séparément (déjà RG61
                    # quand toutes sont NA).
                    if n_na < 4:  # RG61 gère le cas toutes NA
                        self.add(row, "RG01b",
                                 "Capital : ventilation partielle, somme non vérifiable",
                                 "IMP", "I.A", "s01aq26a", f"{a:,.0f}",
                                 "toutes composantes renseignées",
                                 f"Capital total {a:,.0f} FCFA déclaré mais "
                                 f"{n_na}/4 composantes manquantes. Somme non vérifiable.")
                        n_incompl += 1
                    continue
                somme = sum(composantes)
                if abs(a - somme) > tol:
                    self.add(row, "RG01",
                             "Capital total ≠ somme des composantes (nationaux/non-nationaux × État/privés)",
                             "BLQ", "I.A", "s01aq26a", f"{a:,.0f}", f"{somme:,.0f}",
                             f"Capital total déclaré {a:,.0f} FCFA ≠ somme des 4 composantes {somme:,.0f} FCFA. "
                             f"Écart : {a - somme:+,.0f} FCFA.")
                    n += 1
            log(f"  RG01  : {n} violations (somme stricte)")
            log(f"  RG01b : {n_incompl} violations (ventilation partielle)")

        # RG02 — Total dépôts = Σ rubriques (strict)
        cols = ["s02aq02_1a", "s02aq02_1b", "s02aq02_1c",
                "s02aq02_1d", "s02aq02_1e", "s02aq02_1f"]
        if all(c in df.columns for c in cols):
            n, n_incompl = 0, 0
            for _, row in df.iterrows():
                total = row["s02aq02_1f"]
                if pd.isna(total):
                    continue
                rubriques = [row[c] for c in cols[:-1]]
                n_na = sum(1 for v in rubriques if pd.isna(v))
                if n_na > 0:
                    if n_na < 5:
                        self.add(row, "RG02b",
                                 "Dépôts : ventilation partielle, somme non vérifiable",
                                 "IMP", "II.A", "s02aq02_1f", f"{total:,.0f}",
                                 "toutes les rubriques renseignées",
                                 f"Total dépôts {total:,.0f} FCFA mais {n_na}/5 rubriques "
                                 f"manquantes. Somme non vérifiable.")
                        n_incompl += 1
                    continue
                somme = sum(rubriques)
                if abs(total - somme) > tol:
                    self.add(row, "RG02",
                             "Total dépôts ≠ somme des 5 rubriques (épargne + courant + terme + autres)",
                             "BLQ", "II.A", "s02aq02_1f", f"{total:,.0f}", f"{somme:,.0f}",
                             f"Total dépôts {total:,.0f} FCFA ≠ somme des rubriques {somme:,.0f} FCFA. "
                             f"Écart : {total - somme:+,.0f} FCFA.")
                    n += 1
            log(f"  RG02  : {n} violations")
            log(f"  RG02b : {n_incompl} violations (ventilation partielle)")

        # RG04 — EME : exclusifs + non exclusifs = total (roster s04cq02)
        ros = self.rosters.get("s04cq02.dta")
        if ros is not None and all(c in ros.columns for c in ("s04cq02a", "s04cq02b", "s04cq02c")):
            merged = ros.merge(df[self._meta_cols], on="interview__key", how="left")
            n = 0
            for _, row in merged.iterrows():
                total = row["s04cq02c"]
                if pd.isna(total):
                    continue
                somme = (row["s04cq02a"] if pd.notna(row["s04cq02a"]) else 0) + \
                        (row["s04cq02b"] if pd.notna(row["s04cq02b"]) else 0)
                if abs(total - somme) > tol:
                    self.add(row, "RG04",
                             "EME : exclusifs + non exclusifs ≠ total",
                             "BLQ", "IV.C", "s04cq02c", f"{total:,.0f}", f"{somme:,.0f}",
                             f"Total clients EME {total:,.0f} ≠ exclusifs ({row['s04cq02a']:,.0f}) "
                             f"+ non exclusifs ({row['s04cq02b']:,.0f}).")
                    n += 1
            log(f"  RG04 : {n} violations")

        # RG62 — Personnel : total = H + F (strict : les 2 composantes renseignées)
        ros = self.rosters.get("s01aq27a.dta")
        if ros is not None and all(c in ros.columns for c in ("s01aq27aa", "s01aq27ab", "s01aq27ac")):
            merged = ros.merge(df[self._meta_cols], on="interview__key", how="left")
            n, n_incompl = 0, 0
            for _, row in merged.iterrows():
                ac = row["s01aq27ac"]
                aa = row["s01aq27aa"]
                ab = row["s01aq27ab"]
                if pd.isna(ac):
                    continue
                if pd.isna(aa) or pd.isna(ab):
                    # Ventilation incomplète
                    if pd.isna(aa) and pd.isna(ab):
                        # Les deux NA : on signale seulement si total > 0
                        if ac > 0:
                            rowid = row.get("s01aq27a__id", "?")
                            self.add(row, "RG62b",
                                     "Personnel : ventilation H/F absente",
                                     "IMP", "I.A", "s01aq27ac", f"{int(ac)}",
                                     "H et F renseignés",
                                     f"Personnel catégorie {rowid} : total {int(ac)} "
                                     f"renseigné mais H et F tous deux vides.")
                            n_incompl += 1
                    continue
                if abs(ac - (aa + ab)) > 0:
                    rowid = row.get("s01aq27a__id", "?")
                    self.add(row, "RG62",
                             "Personnel : total ≠ hommes + femmes",
                             "BLQ", "I.A", "s01aq27ac", f"{int(ac)}", f"{int(aa + ab)}",
                             f"Personnel catégorie {rowid} : total {int(ac)} ≠ "
                             f"H ({int(aa)}) + F ({int(ab)}). Écart : {int(ac - aa - ab):+d}.")
                    n += 1
            log(f"  RG62  : {n} violations (somme stricte)")
            log(f"  RG62b : {n_incompl} violations (ventilation absente)")

        # RG_CAT — catégoriesClients : total colonne = somme (doTraitement ligne 108)
        ros = self.rosters.get("categoriesClients.dta")
        if ros is not None and all(c in ros.columns for c in ("s01bq03aa", "s01bq03ba", "s01bq03ca")):
            merged = ros.merge(df[self._meta_cols], on="interview__key", how="left")
            n, n_ventil, n_partielle = 0, 0, 0
            for _, row in merged.iterrows():
                total = row["s01bq03ca"]
                aa = row["s01bq03aa"]
                ba = row["s01bq03ba"]
                if pd.isna(total):
                    continue
                cat = row.get("categoriesClients__id", "?")
                # Cas 1 : aa ET ba tous deux NA → ventilation absente
                if pd.isna(aa) and pd.isna(ba):
                    if total > 0:
                        self.add(row, "RG03b",
                                 "Clients : ventilation H/F non renseignée",
                                 "IMP", "I.B", "s01bq03ca", f"{int(total)}",
                                 "H et F renseignés",
                                 f"Catégorie clients {cat} : total {int(total)} renseigné "
                                 f"mais H et F tous deux vides.")
                        n_ventil += 1
                    continue
                # Cas 2 : un seul des deux NA → ventilation partielle
                if pd.isna(aa) or pd.isna(ba):
                    manquant = "H" if pd.isna(aa) else "F"
                    self.add(row, "RG03c",
                             "Clients : ventilation partielle H/F",
                             "IMP", "I.B", "s01bq03ca", f"{int(total)}",
                             f"{manquant} renseigné",
                             f"Catégorie clients {cat} : total {int(total)}, "
                             f"une seule composante renseignée (manque {manquant}).")
                    n_partielle += 1
                    continue
                # Cas 3 : les deux renseignées → somme stricte
                somme = aa + ba
                if abs(total - somme) > 0:
                    self.add(row, "RG03",
                             "Clients par catégorie : total ligne ≠ somme hommes + femmes",
                             "BLQ", "I.B", "s01bq03ca", f"{int(total)}", f"{int(somme)}",
                             f"Catégorie clients {cat} : total {int(total)} ≠ "
                             f"H ({int(aa)}) + F ({int(ba)}).")
                    n += 1
            log(f"  RG03  : {n} violations (somme stricte)")
            log(f"  RG03b : {n_ventil} violations (ventilation absente)")
            log(f"  RG03c : {n_partielle} violations (ventilation partielle)")

    # ──────────────────────────────────────────────────────────────────
    # Famille B — Bornes (pourcentages ∈ [0, 100])
    # ──────────────────────────────────────────────────────────────────
    def famille_b_bornes(self) -> None:
        log("=== Famille B — Bornes (pourcentages) ===")
        df = self.main_with_meta
        # Détecter les colonnes probablement en %
        candidates = [c for c in df.columns
                      if (c.startswith("s05") or "par" in c.lower() or "taux" in c.lower() or "pct" in c.lower())
                      and pd.api.types.is_numeric_dtype(df[c])]
        # filtrer celles dont la distribution est plausible en %
        cols_pct = []
        for c in candidates:
            s = pd.to_numeric(df[c], errors="coerce").dropna()
            if len(s) == 0:
                continue
            # Heuristique : max <= 100 et min >= 0 dans les valeurs valides, OU colonne dont le nom contient "par", "taux", "pct"
            if any(k in c.lower() for k in ("taux", "pct", "par30", "par90", "_par", "recouv")):
                cols_pct.append(c)
        n = 0
        for c in cols_pct:
            for _, row in df.iterrows():
                v = row[c]
                if pd.isna(v):
                    continue
                try:
                    vv = float(v)
                except Exception:
                    continue
                if vv < 0 or vv > 100:
                    self.add(row, "RG10",
                             "Pourcentage hors [0, 100]",
                             "IMP", "V", c, f"{vv:g}", "[0, 100]",
                             f"La variable {c} vaut {vv} % — hors de l'intervalle autorisé [0, 100].")
                    n += 1
        log(f"  RG10 : {n} violations (colonnes testées : {len(cols_pct)})")

    # ──────────────────────────────────────────────────────────────────
    # Famille C — Plafonds (téléphone, effectifs)
    # ──────────────────────────────────────────────────────────────────
    def famille_c_plafonds(self) -> None:
        log("=== Famille C — Plafonds (téléphone, effectifs) ===")
        df = self.main_with_meta

        # RG20 — Effectifs ≤ 10 000 (roster s01aq27a)
        ros = self.rosters.get("s01aq27a.dta")
        if ros is not None:
            merged = ros.merge(df[self._meta_cols], on="interview__key", how="left")
            cols = [c for c in ("s01aq27aa", "s01aq27ab", "s01aq27ac") if c in merged.columns]
            n = 0
            plafond = CFG["effectif_plafond"]
            for c in cols:
                for _, row in merged.iterrows():
                    v = row[c]
                    if pd.isna(v) or v <= plafond:
                        continue
                    cat = row.get("s01aq27a__id", "?")
                    self.add(row, "RG20",
                             f"Effectif {c} > {plafond} (invraisemblable pour une institution unique)",
                             "IMP", "I.A", c, f"{int(v):,}", f"≤ {plafond:,}",
                             f"Catégorie {cat}, effectif {c} déclaré {int(v):,} > plafond {plafond:,}.")
                    n += 1
            log(f"  RG20 : {n} violations")

        # RG21 — Préfixe téléphone sénégalais
        if "s01aq06" in df.columns:
            n = 0
            for _, row in df.iterrows():
                tel = row["s01aq06"]
                if pd.isna(tel):
                    continue
                try:
                    tel_int = int(tel)
                except Exception:
                    continue
                prefixe = tel_int // 10_000_000
                if prefixe not in PREFIXES_TEL:
                    self.add(row, "RG21",
                             "Préfixe téléphone hors préfixes sénégalais",
                             "IMP", "I.A", "s01aq06", str(tel_int),
                             f"préfixe ∈ {sorted(PREFIXES_TEL)}",
                             f"Téléphone {tel_int} : préfixe {prefixe} non sénégalais. "
                             f"Préfixes attendus : {sorted(PREFIXES_TEL)}.")
                    n += 1
            log(f"  RG21 : {n} violations")

    # ──────────────────────────────────────────────────────────────────
    # Famille D — Antériorité (2024 ≥ 2023)
    # ──────────────────────────────────────────────────────────────────
    def famille_d_anteriorite(self) -> None:
        log("=== Famille D — Antériorité (2024 ≥ 2023) ===")
        df = self.main_with_meta
        # Les crédits par secteur sont typiquement s02aq03_NNa (2023) vs s02aq03_NNb (2024)
        # On cherche les paires.
        pairs = []
        for c in df.columns:
            m = re.match(r"^(s02aq03_\d+)a$", c)
            if m:
                c2024 = m.group(1) + "b"
                if c2024 in df.columns:
                    pairs.append((m.group(1), c, c2024))
        # Nouveaux crédits aussi : s02bq04a/b/c/d → probablement 2023 vs 2024 par colonnes successives
        # Pour l'instant, on reste sur les paires s02aq03_*
        n = 0
        for tag, c23, c24 in pairs:
            for _, row in df.iterrows():
                v23 = row[c23]
                v24 = row[c24]
                if pd.isna(v23) or pd.isna(v24):
                    continue
                if v24 < v23:
                    self.add(row, "RG30",
                             f"Crédits {tag} : 2024 < 2023 (décroissance à documenter)",
                             "AVT", "II.A", c24, f"{v24:,.0f}", f"≥ {v23:,.0f}",
                             f"Crédit secteur {tag} : 2024 = {v24:,.0f} < 2023 = {v23:,.0f} FCFA. "
                             f"Décroissance à justifier (nettoyage portefeuille, cession, etc.).")
                    n += 1
        log(f"  RG30 : {n} violations ({len(pairs)} paires 2023/2024 testées)")

    # ──────────────────────────────────────────────────────────────────
    # Famille E — Cohérence type institution ↔ sections
    # ──────────────────────────────────────────────────────────────────
    def famille_e_coherence(self) -> None:
        log("=== Famille E — Type institution ↔ sections ===")
        df = self.main_with_meta
        # Table attendue : type d'institution -> variables "signature" attendues
        signatures = {
            1: [("s02aq02_1f", "II.A Total dépôts"),
                ("s02aq01_1__1", "II.A.1 Types de comptes offerts")],  # Banque
            2: [("s02aq02_1f", "II.A Total dépôts"),
                ("s06q01__1", "VI Refinancement IMF")],  # IMF
            3: [("s02aq02_1f", "II.A Total dépôts")],  # Poste
            4: [("s02aq02_1f", "II.A Total dépôts")],  # Trésor
            5: [("s03aq06a_1__1", "III.A Contrats assurance")],  # Assurance
            6: [("s04dq01__1", "IV.D Obstacles EME")],  # EME
            7: [("s08aq01", "VIII.A Intervenants AMF")],
            8: [("s08bq01", "VIII.B Fonds de garantie")],
            9: [("s08cq01", "VIII.C Crédit-bail")],
            10: [("s08dq03a", "VIII.D Fonds nationaux")],
            11: [("s08eq01", "VIII.E Caisses retraite")],
            12: [("s08aq01", "VIII Capital-risque")],
        }
        n = 0
        for _, row in df.iterrows():
            t = row.get("s01aq01")
            if pd.isna(t):
                continue
            t = int(t)
            sig = signatures.get(t, [])
            for var, section_label in sig:
                if var not in df.columns:
                    continue
                v = row[var]
                # Variable "signature" vide = section manquante
                is_empty = (pd.isna(v)) or (isinstance(v, str) and not v.strip()) or v == 0
                if is_empty and t in (1, 2, 3, 4):  # strict pour banque/IMF/Poste/Trésor
                    self.add(row, "RG41",
                             f"{INST_LABELS.get(t)} sans donnée section {section_label}",
                             "IMP", "I.A", var, "vide/0",
                             f"{section_label} renseignée",
                             f"Type d'institution '{INST_LABELS.get(t)}' mais variable signature "
                             f"`{var}` de la section {section_label} est vide/0.")
                    n += 1
                elif is_empty and t in (5, 6, 7, 8, 9, 10, 11, 12):
                    self.add(row, "RG41",
                             f"{INST_LABELS.get(t)} sans donnée section {section_label}",
                             "AVT", "I.A", var, "vide/0",
                             f"{section_label} renseignée",
                             f"Type d'institution '{INST_LABELS.get(t)}' : variable signature "
                             f"`{var}` vide/0, vérifier si section collectée.")
                    n += 1
        log(f"  RG41 : {n} violations")

    # ──────────────────────────────────────────────────────────────────
    # Famille F — Outliers statistiques
    # ──────────────────────────────────────────────────────────────────
    def famille_f_outliers(self) -> None:
        log("=== Famille F — Outliers (z-score + IQR) ===")
        df = self.main_with_meta
        variables = [
            ("s01aq26a", "Capital total"),
            ("s02aq02_1f", "Total dépôts"),
            ("s02aq02_1a", "Dépôts épargne"),
            ("s02aq02_1b", "Dépôts courants"),
            ("s02aq02_1c", "Dépôts à terme"),
        ]
        seuil_z = CFG["seuil_zscore"]
        coef_iqr = CFG["coef_iqr"]

        # RG50 — z-score par type institution
        n50 = 0
        for col, libelle in variables:
            if col not in df.columns:
                continue
            for t, grp in df.groupby("s01aq01"):
                vals = pd.to_numeric(grp[col], errors="coerce").dropna()
                vals = vals[vals > 0]
                if len(vals) < 5:
                    continue
                mean = vals.mean()
                std = vals.std(ddof=0)
                if std == 0 or pd.isna(std):
                    continue
                for _, row in grp.iterrows():
                    v = row[col]
                    if pd.isna(v) or v <= 0:
                        continue
                    z = (v - mean) / std
                    if abs(z) > seuil_z:
                        self.add(row, "RG50",
                                 f"Z-score |{z:.1f}| > {seuil_z} sur {libelle}",
                                 "IMP", "?", col, f"{v:,.0f}",
                                 f"moyenne {INST_LABELS.get(int(t), '?')} ≈ {mean:,.0f}",
                                 f"{libelle} = {v:,.0f} FCFA : z = {z:+.2f} parmi les "
                                 f"{INST_LABELS.get(int(t), '?')} (moyenne {mean:,.0f}, "
                                 f"écart-type {std:,.0f}).")
                        n50 += 1
        log(f"  RG50 (z-score) : {n50} violations")

        # RG51 — IQR (Tukey)
        n51 = 0
        for col, libelle in variables:
            if col not in df.columns:
                continue
            for t, grp in df.groupby("s01aq01"):
                vals = pd.to_numeric(grp[col], errors="coerce").dropna()
                vals = vals[vals > 0]
                if len(vals) < 5:
                    continue
                q1, q3 = vals.quantile(0.25), vals.quantile(0.75)
                iqr = q3 - q1
                if iqr == 0:
                    continue
                basse = q1 - coef_iqr * iqr
                haute = q3 + coef_iqr * iqr
                for _, row in grp.iterrows():
                    v = row[col]
                    if pd.isna(v) or v <= 0:
                        continue
                    if v < basse or v > haute:
                        direction = "supérieure" if v > haute else "inférieure"
                        self.add(row, "RG51",
                                 f"Hors bornes Tukey sur {libelle}",
                                 "AVT", "?", col, f"{v:,.0f}",
                                 f"[{max(0, basse):,.0f} ; {haute:,.0f}]",
                                 f"{libelle} = {v:,.0f} FCFA {direction} aux bornes "
                                 f"[Q1 − {coef_iqr}·IQR, Q3 + {coef_iqr}·IQR] pour les "
                                 f"{INST_LABELS.get(int(t), '?')}.")
                        n51 += 1
        log(f"  RG51 (IQR) : {n51} violations")

    # ──────────────────────────────────────────────────────────────────
    # Famille G — Aberrations métier
    # ──────────────────────────────────────────────────────────────────
    def famille_g_aberrations(self) -> None:
        log("=== Famille G — Aberrations métier ===")
        df = self.main_with_meta

        # RG60 — Banque/IMF avec 0 dépôt
        if "s01aq01" in df.columns and "s02aq02_1f" in df.columns:
            n = 0
            for _, row in df.iterrows():
                t = row["s01aq01"]
                dep = row["s02aq02_1f"]
                if pd.isna(t) or t not in (1, 2):
                    continue
                if pd.isna(dep) or dep == 0:
                    val_str = "vide" if pd.isna(dep) else "0"
                    self.add(row, "RG60",
                             f"{INST_LABELS.get(int(t))} avec 0 dépôt déclaré",
                             "BLQ", "II.A", "s02aq02_1f", val_str, "> 0",
                             f"{INST_LABELS.get(int(t))} déclarant {val_str} FCFA de dépôts totaux. "
                             f"Cas improbable — à vérifier auprès de l'institution.")
                    n += 1
            log(f"  RG60 : {n} violations")

        # RG61 — Capital sans répartition
        cols = ["s01aq26a", "s01aq26b", "s01aq26c", "s01aq26d", "s01aq26e"]
        if all(c in df.columns for c in cols):
            n = 0
            for _, row in df.iterrows():
                if pd.isna(row["s01aq26a"]):
                    continue
                composantes = [row[c] for c in cols[1:]]
                if all(pd.isna(v) or v == 0 for v in composantes):
                    self.add(row, "RG61",
                             "Capital déclaré sans répartition",
                             "IMP", "I.A", "s01aq26a",
                             f"{row['s01aq26a']:,.0f}",
                             "au moins une composante renseignée",
                             f"Capital total {row['s01aq26a']:,.0f} FCFA renseigné mais "
                             f"toutes les composantes (nationaux/non-nationaux × État/privés) "
                             f"sont vides ou à zéro.")
                    n += 1
            log(f"  RG61 : {n} violations")

        # RG63 — Nb régions > nb_regions_pays
        max_reg = CFG["nb_regions_pays"]
        if "s01aq08" in df.columns:
            n = 0
            for _, row in df.iterrows():
                nreg = row["s01aq08"]
                if pd.isna(nreg):
                    continue
                if nreg > max_reg:
                    self.add(row, "RG63",
                             f"Nombre de régions > {max_reg}",
                             "BLQ", "I.A", "s01aq08", str(int(nreg)), f"≤ {max_reg}",
                             f"Nombre de régions d'intervention déclaré {int(nreg)} > "
                             f"nombre de régions du pays ({max_reg}).")
                    n += 1
            log(f"  RG63 : {n} violations")

        # RG64 — Personnel 0 mais activité
        ros27 = self.rosters.get("s01aq27a.dta")
        if ros27 is not None and "s02aq02_1f" in df.columns:
            # Somme des effectifs par interview sur le roster
            tot_personnel = ros27.groupby("interview__key")["s01aq27ac"].sum(min_count=1)
            n = 0
            for _, row in df.iterrows():
                key = row.get("interview__key")
                pers = tot_personnel.get(key, np.nan)
                dep = row.get("s02aq02_1f")
                if pd.notna(pers) and pd.notna(dep) and pers == 0 and dep > 0:
                    self.add(row, "RG64",
                             "Personnel total = 0 mais activité > 0",
                             "IMP", "I.A/II.A", "s01aq27ac", "0", "> 0",
                             f"Effectif total (toutes catégories) = 0 mais dépôts = {dep:,.0f} FCFA. "
                             f"Incohérent.")
                    n += 1
            log(f"  RG64 : {n} violations")

        # RG65 — Doublons nom/sigle
        for col, lbl in [("s01aq02", "nom"), ("s01aq03", "sigle")]:
            if col not in df.columns:
                continue
            s = df[col].dropna().astype(str).str.strip().str.upper()
            s = s[s != ""]
            counts = s.value_counts()
            dups = counts[counts > 1]
            if dups.empty:
                continue
            n = 0
            masque = df[col].map(lambda x: str(x).strip().upper() if pd.notna(x) else "").isin(dups.index)
            for _, row in df[masque].iterrows():
                val_norm = str(row[col]).strip().upper()
                occ = int(dups.get(val_norm, 0))
                self.add(row, "RG65",
                         f"Doublon {lbl} d'institution",
                         "BLQ", "I.A", col, str(row[col]), f"{lbl} unique",
                         f"Le {lbl} « {row[col]} » apparaît dans {occ} interviews distinctes. "
                         f"Vérifier qu'il ne s'agit pas du même établissement interrogé plusieurs fois.")
                n += 1
            log(f"  RG65 ({lbl}) : {n} violations")

    # ──────────────────────────────────────────────────────────────────
    # Famille H — Paradata (durée, comments, modifs)
    # ──────────────────────────────────────────────────────────────────
    def famille_h_paradata(self) -> None:
        log("=== Famille H — Paradata ===")
        df = self.main_with_meta

        # RG71 — Aucun comment sur interview statut ≥ 80
        if not self.comments.empty and "interview__key" in self.comments.columns:
            comment_counts = self.comments.groupby("interview__key").size()
            n = 0
            for _, row in df.iterrows():
                key = row.get("interview__key")
                st = self._status(row)
                if st is None or st < 65:
                    continue
                cnt = int(comment_counts.get(key, 0))
                if cnt == 0:
                    self.add(row, "RG71",
                             "Aucun commentaire enquêteur sur interview terminée",
                             "AVT", "H", "interview__comments", "0", ">= 1",
                             f"Interview en statut {STATUS_LABELS.get(st, st)} sans aucun "
                             f"commentaire enquêteur sur 705 questions.")
                    n += 1
            log(f"  RG71 : {n} violations")

        # RG70/RG72 — durée/modifs : nécessite interview__actions avec timestamps
        # Analyse simplifiée de interview__actions si dispo
        if not self.actions.empty and "interview__key" in self.actions.columns:
            # On suppose colonne de temps : 'date' ou similaire
            ts_col = next((c for c in self.actions.columns
                           if "date" in c.lower() or "time" in c.lower()), None)
            action_col = next((c for c in self.actions.columns
                               if "action" in c.lower() or "event" in c.lower()), None)
            if ts_col and action_col:
                try:
                    ac = self.actions.copy()
                    ac[ts_col] = pd.to_datetime(ac[ts_col], errors="coerce")
                    # durée = max - min ts par interview
                    durees = ac.groupby("interview__key")[ts_col].agg(["min", "max"])
                    durees["minutes"] = (durees["max"] - durees["min"]).dt.total_seconds() / 60
                    seuil = CFG["duree_min_minutes"]
                    n = 0
                    for _, row in df.iterrows():
                        key = row.get("interview__key")
                        d = durees.loc[key, "minutes"] if key in durees.index else np.nan
                        if pd.isna(d) or d >= seuil:
                            continue
                        self.add(row, "RG70",
                                 f"Durée entretien < {seuil} minutes",
                                 "AVT", "H", "interview__actions",
                                 f"{d:.1f} min", f">= {seuil} min",
                                 f"Durée estimée entre premier et dernier événement = {d:.1f} min. "
                                 f"Peu vraisemblable pour 705 questions.")
                        n += 1
                    log(f"  RG70 : {n} violations")
                except Exception as exc:
                    log(f"  RG70 : non calculable ({exc!r})")

    # ──────────────────────────────────────────────────────────────────
    # Enrichissement par commentaires enquêteur
    # ──────────────────────────────────────────────────────────────────
    def enrichir_comments(self, df_viol: pd.DataFrame) -> pd.DataFrame:
        log("=== Enrichissement avec interview__comments ===")
        if self.comments.empty:
            df_viol["a_commentaire"] = False
            df_viol["dernier_commentaire"] = ""
            return df_viol

        # Dernier comment par (interview__key, variable)
        c = self.comments.copy()
        ts_col = next((x for x in c.columns if "date" in x.lower() or "time" in x.lower()), None)
        if ts_col:
            c[ts_col] = pd.to_datetime(c[ts_col], errors="coerce")
            c = c.sort_values(ts_col)

        var_col = next((x for x in c.columns
                        if x in ("variable", "variable_name", "question_variable")), None)
        com_col = next((x for x in c.columns if x in ("comment", "message", "text")), None)
        if not var_col or not com_col:
            log(f"  ! Colonnes variable/comment absentes : {list(c.columns)}")
            df_viol["a_commentaire"] = False
            df_viol["dernier_commentaire"] = ""
            return df_viol

        latest = (c.groupby(["interview__key", var_col])[com_col]
                  .last().reset_index()
                  .rename(columns={var_col: "variable_principale",
                                   com_col: "_dernier_commentaire"}))
        # Drop placeholders créés par la dataclass
        df_viol = df_viol.drop(columns=["a_commentaire", "dernier_commentaire"],
                                errors="ignore")
        merged = df_viol.merge(latest, on=["interview__key", "variable_principale"],
                                how="left")
        merged = merged.rename(columns={"_dernier_commentaire": "dernier_commentaire"})
        merged["a_commentaire"] = merged["dernier_commentaire"].notna()
        merged["dernier_commentaire"] = merged["dernier_commentaire"].fillna("")
        log(f"  → {int(merged['a_commentaire'].sum())} incohérences avec commentaire "
            f"enquêteur (priorité basse), "
            f"{int((~merged['a_commentaire']).sum())} sans commentaire (priorité haute).")
        return merged

    # ──────────────────────────────────────────────────────────────────
    # Run all
    # ──────────────────────────────────────────────────────────────────
    def run(self) -> pd.DataFrame:
        self.famille_a_sommes()
        self.famille_b_bornes()
        self.famille_c_plafonds()
        self.famille_d_anteriorite()
        self.famille_e_coherence()
        self.famille_f_outliers()
        self.famille_g_aberrations()
        self.famille_h_paradata()

        df_viol = pd.DataFrame([v.as_row() for v in self.violations])
        log(f"\n=== Total violations brutes : {len(df_viol)} ===")
        if df_viol.empty:
            return df_viol

        df_viol = self.enrichir_comments(df_viol)

        # Récap par règle
        recap = df_viol.groupby(["regle_id", "gravite"]).size().reset_index(name="n")
        log("\nRécapitulatif par règle et gravité :")
        for _, r in recap.iterrows():
            log(f"  {r['regle_id']:<6} [{r['gravite']}] : {r['n']} cas")
        return df_viol


# ─────────────────────────────────────────────────────────────────────
# Chargement et exécution
# ─────────────────────────────────────────────────────────────────────
def charger() -> Moteur:
    log(f"Chargement depuis {DATA_DIR}")
    main = pd.read_stata(DATA_DIR / "OffreServiceFinSN2.dta", convert_categoricals=False)
    diag = pd.read_stata(DATA_DIR / "interview__diagnostics.dta", convert_categoricals=False)
    comments = pd.read_stata(DATA_DIR / "interview__comments.dta", convert_categoricals=False)
    try:
        actions = pd.read_stata(DATA_DIR / "interview__actions.dta", convert_categoricals=False)
    except Exception as e:
        log(f"  ! actions absent : {e!r}")
        actions = pd.DataFrame()
    try:
        errors = pd.read_stata(DATA_DIR / "interview__errors.dta", convert_categoricals=False)
    except Exception:
        errors = pd.DataFrame()
    log(f"  main {main.shape}, diag {diag.shape}, comments {comments.shape}, "
        f"actions {actions.shape}, errors {errors.shape}")

    rosters: dict[str, pd.DataFrame] = {}
    skip = {"OffreServiceFinSN2.dta", "interview__diagnostics.dta",
            "interview__comments.dta", "interview__actions.dta",
            "interview__errors.dta", "assignment__actions.dta"}
    for p in sorted(DATA_DIR.glob("*.dta")):
        if p.name in skip:
            continue
        try:
            rosters[p.name] = pd.read_stata(p, convert_categoricals=False)
        except Exception as e:
            log(f"  ! {p.name} non lisible : {e!r}")
    log(f"  rosters chargés : {len(rosters)}")
    return Moteur(main=main, diag=diag, comments=comments,
                  actions=actions, errors=errors, rosters=rosters)


def main() -> None:
    moteur = charger()
    df_viol = moteur.run()
    if df_viol.empty:
        log("✓ Aucune violation détectée.")
        return

    # Tri : gravité BLQ > IMP > AVT, puis par responsable, puis par institution
    ordre_grav = {"BLQ": 0, "IMP": 1, "AVT": 2}
    df_viol["_g"] = df_viol["gravite"].map(ordre_grav).fillna(3)
    df_viol = df_viol.sort_values(["_g", "responsible", "nom_institution", "regle_id"])
    df_viol = df_viol.drop(columns=["_g"])

    out_csv = OUT_DIR / f"incoherences{OUT_SUFFIX}.csv"
    df_viol.to_csv(out_csv, index=False, encoding="utf-8-sig")
    log(f"\n✓ Fichier complet : {out_csv} ({len(df_viol)} lignes)")

    out_dta = OUT_DIR / f"incoherences{OUT_SUFFIX}.dta"
    try:
        # Stata n'accepte pas les noms de colonnes avec double underscore — renommer
        df_stata = df_viol.rename(columns={
            "interview__key": "interview_key",
            "interview__id": "interview_id",
            "interview__status": "interview_status",
        })
        df_stata.to_stata(out_dta, write_index=False, version=118)
        log(f"✓ Stata   : {out_dta}")
    except Exception as e:
        log(f"  ! Écriture .dta impossible : {e!r}")

    # Split priorité haute / basse
    haute = df_viol[~df_viol["a_commentaire"]]
    basse = df_viol[df_viol["a_commentaire"]]
    haute.to_csv(OUT_DIR / f"incoherences_priorite_haute{OUT_SUFFIX}.csv",
                  index=False, encoding="utf-8-sig")
    basse.to_csv(OUT_DIR / f"incoherences_priorite_basse{OUT_SUFFIX}.csv",
                  index=False, encoding="utf-8-sig")
    log(f"✓ Priorité haute : {len(haute)} (à renvoyer au terrain)")
    log(f"✓ Priorité basse : {len(basse)} (déjà documentées par l'enquêteur)")


if __name__ == "__main__":
    try:
        main()
    finally:
        _log_handle.close()
