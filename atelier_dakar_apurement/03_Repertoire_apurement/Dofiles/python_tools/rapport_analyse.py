#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""rapport_analyse.py — Générateur de rapports analytiques Word par type de
fournisseur de services financiers, d'après les gabarits BCEAO.

Gabarits répliqués :
    RAPPORT PAR TYPE DE FOURNISSEURS DE SERVICES FINANCIERS — LES BANQUES
    RAPPORT PAR TYPE DE FOURNISSEURS DE SERVICES FINANCIERS — LES SFD
    + déclinaisons EME / ASSURANCES / TRANSFERTS / AUTRES IF

Principes qualité ("données de qualité") :
  - Chaque table indique N (répondants) et % couverture.
  - Un avertissement "Attention N faible" est inséré si N < 5.
  - La note de bas de page indique l'apurement (base_corrigee_v1, total
    interviews retenues, doublons retirés).
  - Les taux de non-réponse sont signalés dans le paragraphe de chapitre.

Usage :
    python rapport_analyse.py                      # 6 rapports d'un coup
    python rapport_analyse.py --type banque        # uniquement Banques
    python rapport_analyse.py --data-dir Dataout/base_corrigee_v1
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sys
from datetime import datetime
from pathlib import Path

import numpy as np
import pandas as pd
from docx import Document
from docx.enum.table import WD_ALIGN_VERTICAL
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor, Inches

try:
    sys.stdout.reconfigure(encoding="utf-8")
except Exception:
    pass

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_DATA_DIR = ROOT / "Dataout" / "base_corrigee_v1"
CFG_PATH = ROOT / "Programmes" / "config.json"
OUT_DIR = ROOT / "Rapports" / "Rapports_finaux"
OUT_DIR.mkdir(parents=True, exist_ok=True)

with CFG_PATH.open(encoding="utf-8") as f:
    CFG = json.load(f)
INST_LABELS = {int(k): v for k, v in CFG["libelles_type_institution"].items()}


# ─────────────────────────────────────────────────────────────────────
# Helpers — statistiques & formatage
# ─────────────────────────────────────────────────────────────────────
def log(m: str) -> None:
    print(f"[{datetime.now().strftime('%H:%M:%S')}] {m}")


def fmt_fcfa(v: float | int | None) -> str:
    if v is None or (isinstance(v, float) and pd.isna(v)):
        return "—"
    if abs(v) >= 1e12:
        return f"{v/1e12:.2f} 10¹² FCFA"
    if abs(v) >= 1e9:
        return f"{v/1e9:.2f} Mds FCFA"
    if abs(v) >= 1e6:
        return f"{v/1e6:.2f} M FCFA"
    if abs(v) >= 1e3:
        return f"{v/1e3:.2f} k FCFA"
    return f"{v:.0f} FCFA"


def fmt_num(v: float | int | None, dec: int = 0) -> str:
    if v is None or (isinstance(v, float) and pd.isna(v)):
        return "—"
    return f"{v:,.{dec}f}".replace(",", " ")


def fmt_pct(v: float | int | None, dec: int = 1) -> str:
    if v is None or (isinstance(v, float) and pd.isna(v)):
        return "—"
    return f"{v:.{dec}f} %"


def stat_7(series: pd.Series) -> dict:
    s = pd.to_numeric(series, errors="coerce").dropna()
    if len(s) == 0:
        return {"N": 0, "Min": None, "Q25": None, "Moy": None,
                "ÉType": None, "Q75": None, "Max": None}
    return {
        "N": int(len(s)),
        "Min": float(s.min()),
        "Q25": float(s.quantile(0.25)),
        "Moy": float(s.mean()),
        "ÉType": float(s.std(ddof=0)),
        "Q75": float(s.quantile(0.75)),
        "Max": float(s.max()),
    }


def taux_couverture(series: pd.Series, n_total: int) -> float:
    n_rep = int(series.notna().sum())
    return 100.0 * n_rep / n_total if n_total else 0.0


# ─────────────────────────────────────────────────────────────────────
# Style docx
# ─────────────────────────────────────────────────────────────────────
COULEUR_TITRE = RGBColor(0x00, 0x2D, 0x72)
COULEUR_ACCENT = RGBColor(0x30, 0x54, 0x96)
COULEUR_AVERT = RGBColor(0xC0, 0x00, 0x00)


def add_heading(doc: Document, text: str, level: int = 1) -> None:
    h = doc.add_heading(text, level=level)
    for run in h.runs:
        run.font.color.rgb = COULEUR_TITRE


def add_para(doc: Document, text: str, bold=False, italic=False,
              size: int | None = None, color: RGBColor | None = None) -> None:
    p = doc.add_paragraph()
    run = p.add_run(text)
    run.bold = bold
    run.italic = italic
    if size:
        run.font.size = Pt(size)
    if color:
        run.font.color.rgb = color


def add_note_avert(doc: Document, text: str) -> None:
    p = doc.add_paragraph()
    run = p.add_run(f"⚠ {text}")
    run.italic = True
    run.font.size = Pt(9)
    run.font.color.rgb = COULEUR_AVERT


def add_source(doc: Document, text: str) -> None:
    p = doc.add_paragraph()
    run = p.add_run(f"Source : {text}")
    run.italic = True
    run.font.size = Pt(9)


def ajouter_table(doc: Document, headers: list[str], rows: list[list[str]],
                   title: str | None = None, n_repondants: int | None = None,
                   n_total: int | None = None) -> None:
    if title:
        p = doc.add_paragraph()
        run = p.add_run(title)
        run.bold = True
        run.font.size = Pt(10.5)
    if n_repondants is not None and n_total is not None:
        couv = 100.0 * n_repondants / n_total if n_total else 0.0
        p = doc.add_paragraph()
        run = p.add_run(f"(N répondants = {n_repondants} / {n_total}, "
                         f"couverture {couv:.1f} %)")
        run.italic = True
        run.font.size = Pt(9)
        if n_repondants < 5:
            add_note_avert(doc, f"N faible ({n_repondants}) : tendances à interpréter avec prudence.")

    if not rows:
        p = doc.add_paragraph("(aucune donnée exploitable)")
        p.runs[0].italic = True
        return

    tbl = doc.add_table(rows=1, cols=len(headers))
    tbl.style = "Light Grid Accent 1"
    tbl.alignment = WD_ALIGN_PARAGRAPH.CENTER
    for i, h in enumerate(headers):
        cell = tbl.rows[0].cells[i]
        cell.text = h
        for run in cell.paragraphs[0].runs:
            run.bold = True
        cell.paragraphs[0].alignment = WD_ALIGN_PARAGRAPH.CENTER
    for row in rows:
        tr = tbl.add_row()
        for i, val in enumerate(row):
            tr.cells[i].text = "" if val is None else str(val)
            if i > 0:  # aligner les valeurs à droite sauf 1re colonne
                tr.cells[i].paragraphs[0].alignment = WD_ALIGN_PARAGRAPH.RIGHT


def table_stat_7(doc: Document, titre: str, df: pd.DataFrame, cols: dict,
                  n_total: int) -> None:
    """Affiche une table N/Min/Q25/Moy/ÉType/Q75/Max pour plusieurs variables.

    cols : {'nom affiché': 'nom_variable_dans_df', ...}
    """
    rows = []
    repondants_max = 0
    for label, var in cols.items():
        if var not in df.columns:
            rows.append([label, "—"] * 1 + ["—"] * 6)
            continue
        s = stat_7(df[var])
        repondants_max = max(repondants_max, s["N"])
        rows.append([
            label,
            str(s["N"]),
            fmt_num(s["Min"]),
            fmt_num(s["Q25"]),
            fmt_num(s["Moy"], 0),
            fmt_num(s["ÉType"], 0),
            fmt_num(s["Q75"]),
            fmt_num(s["Max"]),
        ])
    ajouter_table(doc,
                   ["Indicateur", "N", "Min", "Q25", "Moy", "ÉType", "Q75", "Max"],
                   rows, titre, n_repondants=repondants_max, n_total=n_total)


def table_repartition(doc: Document, titre: str, series: pd.Series,
                        labels: dict | None = None,
                        n_total: int | None = None) -> None:
    """Table de distribution d'une variable catégorielle."""
    s = series.dropna()
    n_rep = len(s)
    vc = s.value_counts().sort_index()
    rows = []
    for k, n in vc.items():
        try:
            ki = int(k) if float(k).is_integer() else k
        except Exception:
            ki = k
        lbl = labels.get(ki, str(ki)) if labels and isinstance(ki, int) else str(ki)
        rows.append([lbl, str(n), fmt_pct(100.0 * n / n_rep) if n_rep else "—"])
    ajouter_table(doc, ["Modalité", "Effectif", "%"],
                   rows, titre, n_repondants=n_rep, n_total=n_total)


def table_choix_multiple(doc: Document, titre: str, df: pd.DataFrame,
                           pattern: str, labels: dict | None = None,
                           n_total: int | None = None) -> None:
    """Table des modalités cochées pour une question choix multiple."""
    cols = [c for c in df.columns if re.fullmatch(pattern, c)]
    if not cols:
        ajouter_table(doc, ["Modalité", "Effectif", "%"], [], titre,
                       n_repondants=0, n_total=n_total or 0)
        return
    rows = []
    n_tot = n_total or len(df)
    for c in cols:
        m = re.search(r"__(\d+|99)$", c)
        k = m.group(1) if m else c
        try:
            ki = int(k)
        except Exception:
            ki = k
        lbl = labels.get(ki, f"Code {k}") if labels and isinstance(ki, int) else f"Code {k}"
        s = pd.to_numeric(df[c], errors="coerce")
        cocher = int((s == 1).sum())
        rows.append([lbl, str(cocher), fmt_pct(100.0 * cocher / n_tot) if n_tot else "—"])
    rows.sort(key=lambda r: -int(r[1]))
    ajouter_table(doc, ["Modalité", "Effectif", "%"],
                   rows, titre, n_repondants=n_tot, n_total=n_tot)


# ─────────────────────────────────────────────────────────────────────
# Classe de base du constructeur de rapport
# ─────────────────────────────────────────────────────────────────────
class RapportConstructeur:
    """Base commune de tous les rapports.
    Les sous-classes surchargent `chap_specifique()` et `_titre()`."""

    # à surcharger
    type_code: int = 0
    type_label: str = ""
    nom_fichier: str = "rapport.docx"
    code_section: str = "?"

    def __init__(self, data_dir: Path, main_df: pd.DataFrame,
                  rosters: dict[str, pd.DataFrame], diag: pd.DataFrame,
                  n_total_base: int, version: str = "v1"):
        self.data_dir = data_dir
        self.version = version
        self.diag = diag
        self.rosters = rosters
        self.n_total_base = n_total_base
        # Filtrer par type d'institution
        self.df = main_df[main_df["s01aq01"] == self.type_code].copy()
        self.n_total = len(self.df)

    # ─── titre & métadonnées ──────────────────────────────────────
    def _titre(self) -> str:
        return f"Rapport par type de fournisseurs de services financiers — {self.type_label}"

    def _bloc_titre(self, doc: Document) -> None:
        h = doc.add_heading(self._titre(), level=0)
        for r in h.runs:
            r.font.color.rgb = COULEUR_TITRE
        p = doc.add_paragraph()
        r = p.add_run("Étude de référence sur la demande et l'offre de services "
                       "financiers dans l'UEMOA — BCEAO · Sénégal 2026")
        r.italic = True
        p = doc.add_paragraph()
        p.add_run(f"Date : {datetime.now():%d/%m/%Y} · "
                   f"Base : apurée version {self.version} · "
                   f"{self.n_total} {self.type_label.lower()} analysées sur "
                   f"{self.n_total_base} institutions totales.")

    # ─── sections ────────────────────────────────────────────────
    def sommaire(self, doc: Document) -> None:
        add_heading(doc, "Sommaire", 1)
        for n in ["A. Introduction et méthodologie",
                   "I. Écosystème et réseaux de distribution",
                   "II. Produits et services offerts",
                   "III. Accès (ménages et PME)",
                   "IV. Utilisation",
                   "V. Qualité des services",
                   f"VI. Spécificités {self.type_label}",
                   "VII. Recommandations"]:
            p = doc.add_paragraph(n, style="List Bullet")

    def intro(self, doc: Document) -> None:
        add_heading(doc, "A. Introduction et méthodologie", 1)
        add_heading(doc, "A.1 Contexte et objectifs", 2)
        doc.add_paragraph(
            f"Ce rapport présente les résultats de l'enquête offre sur la "
            f"catégorie {self.type_label}. Il s'inscrit dans l'étude de "
            f"référence BCEAO 2026 sur la demande et l'offre de services "
            f"financiers dans l'UEMOA. L'objectif est de dresser un "
            f"panorama quantitatif et qualitatif du secteur pour éclairer "
            f"les politiques publiques d'inclusion financière et le pilotage "
            f"sectoriel."
        )
        add_heading(doc, "A.2 Méthodologie", 2)
        doc.add_paragraph(
            f"Collecte CAPI via Survey Solutions, avec un questionnaire "
            f"structuré en 11 sections (705 questions, 90 tableaux). "
            f"{self.n_total} institutions de type « {self.type_label} » ont "
            f"répondu. Les données ont fait l'objet d'un apurement {self.version} "
            f"(corrections d'unités et traitement des doublons)."
        )
        add_heading(doc, "A.3 Limites et difficultés", 2)
        # Compute basic NR rate
        vars_cles = [c for c in ("s01aq26a", "s02aq02_1f", "s01aq08", "s01aq27aa")
                      if c in self.df.columns]
        if vars_cles:
            tx = np.mean([100 * self.df[v].notna().mean() for v in vars_cles])
            doc.add_paragraph(
                f"Taux de couverture moyen sur les variables clés : "
                f"{tx:.1f} %. Les taux de non-réponse spécifiques sont rappelés "
                f"dans chaque tableau. Les institutions en doublon ont été "
                f"fusionnées selon un score composite (complétude + statut + "
                f"erreurs) avant ce rapport."
            )

    def chap_ecosysteme(self, doc: Document) -> None:
        add_heading(doc, f"I. Écosystème {self.type_label}", 1)

        add_heading(doc, "I.1 Types et nombre", 2)
        doc.add_paragraph(
            f"Les données portent sur {self.n_total} institutions "
            f"{self.type_label.lower()} collectées."
        )

        add_heading(doc, "I.2 Capital et structure financière", 2)
        table_stat_7(doc, "Capital total et composantes",
                      self.df, {
                          "Capital total": "s01aq26a",
                          "Nationaux État": "s01aq26b",
                          "Nationaux Privés": "s01aq26c",
                          "Non nat. État": "s01aq26d",
                          "Non nat. Privés": "s01aq26e",
                      }, self.n_total)
        add_source(doc, "Enquête BCEAO · Offre SF · 2026 (questions s01aq26)")

        add_heading(doc, "I.3 Effectifs et ressources humaines", 2)
        # Depuis le roster s01aq27a, agréger par interview
        ros = self.rosters.get("s01aq27a.dta")
        if ros is not None and "interview__key" in ros.columns:
            ros_sub = ros[ros["interview__key"].isin(self.df["interview__key"])]
            agg = ros_sub.groupby("interview__key")[["s01aq27aa", "s01aq27ab", "s01aq27ac"]]\
                          .sum(min_count=1).reset_index()
            if not agg.empty:
                table_stat_7(doc, "Effectif total agrégé (toutes catégories)",
                              agg, {
                                  "Hommes": "s01aq27aa",
                                  "Femmes": "s01aq27ab",
                                  "Total": "s01aq27ac",
                              }, self.n_total)
                add_source(doc, "Enquête BCEAO · Offre SF · 2026 (s01aq27a roster)")

        add_heading(doc, "I.4 Couverture géographique", 2)
        if "s01aq08" in self.df.columns:
            s = stat_7(self.df["s01aq08"])
            table_stat_7(doc, "Nombre de régions d'intervention",
                          self.df, {"Nb régions": "s01aq08"}, self.n_total)
            add_source(doc, "Enquête BCEAO · s01aq08")

        add_heading(doc, "I.5 Produits et services offerts", 2)
        labels_prod = {
            1: "Épargne", 2: "Compte courant/chèque", 3: "Crédit",
            4: "Assurance", 5: "EME", 6: "Transferts", 7: "Capital-risque",
            8: "Crédit-bail", 9: "Fonds de garantie", 10: "Retraite",
            11: "Fonds nationaux", 12: "Autre",
        }
        table_choix_multiple(doc, "Portefeuille d'offre (choix multiple)",
                               self.df, r"s01aq14__(\d+|99)", labels_prod,
                               n_total=self.n_total)
        add_source(doc, "Enquête BCEAO · s01aq14")

    def chap_produits(self, doc: Document) -> None:
        add_heading(doc, f"II. Produits et services de {self.type_label}", 1)

        # II.1 Épargne / Dépôts
        add_heading(doc, "II.1 Mobilisation de l'épargne", 2)
        if "s02aq02_1f" in self.df.columns:
            table_stat_7(doc, "Dépôts mobilisés (FCFA)",
                          self.df, {
                              "Épargne": "s02aq02_1a",
                              "Courant/chèque": "s02aq02_1b",
                              "Terme": "s02aq02_1c",
                              "Autre 1": "s02aq02_1d",
                              "Autre 2": "s02aq02_1e",
                              "TOTAL": "s02aq02_1f",
                          }, self.n_total)
            add_source(doc, "Enquête BCEAO · s02aq02_1")

        # II.2 Crédit
        add_heading(doc, "II.2 Offre de crédit", 2)
        ros = self.rosters.get("s02aq03_9_R.dta")
        if ros is not None:
            sub = ros[ros["interview__key"].isin(self.df["interview__key"])]
            if not sub.empty:
                agg = sub.groupby("interview__key")[["s02aq03_9a", "s02aq03_9b"]]\
                          .sum(min_count=1).reset_index()
                table_stat_7(doc, "Crédits totaux agrégés (par institution, FCFA)",
                              agg, {
                                  "Total crédits 2023": "s02aq03_9a",
                                  "Total crédits 2024": "s02aq03_9b",
                              }, self.n_total)
                add_source(doc, "Enquête BCEAO · s02aq03_9_R (roster secteurs)")

        # II.3 Digitalisation
        add_heading(doc, "II.3 Offre digitale", 2)
        if "s02dq01" in self.df.columns:
            table_repartition(doc, "Disponibilité de la banque en ligne",
                                 self.df["s02dq01"], {1: "Oui", 2: "Non"},
                                 n_total=self.n_total)
            add_source(doc, "s02dq01")
        if "s02dq03" in self.df.columns:
            table_stat_7(doc, "Degré de digitalisation des processus (%)",
                          self.df, {"Digitalisation %": "s02dq03"}, self.n_total)
        labels_serv = {1: "Consultation", 2: "Virement", 3: "Paiement",
                        4: "Épargne", 5: "Crédit"}
        table_choix_multiple(doc, "Services digitaux disponibles",
                               self.df, r"s02dq02__(\d+|99)", labels_serv,
                               n_total=self.n_total)
        labels_obst = {1: "Coût", 2: "Internet", 3: "Sécurité",
                        4: "Compétences", 5: "Réglementation",
                        6: "Autre", 7: "Acceptation clients"}
        table_choix_multiple(doc, "Obstacles à la digitalisation",
                               self.df, r"s02dq04__(\d+|99)", labels_obst,
                               n_total=self.n_total)

    def chap_acces(self, doc: Document) -> None:
        add_heading(doc, "III. Accès (ménages et PME)", 1)
        doc.add_paragraph(
            "Cette section décrit la proximité et la pénétration géographique "
            "et démographique des services. Les points d'accès sont agrégés "
            "depuis le roster `s01bq04`, qui recense les différentes "
            "catégories d'accès (agences, guichets, GAB/DAB, TPE, etc.)."
        )

        ros = self.rosters.get("s01bq04.dta")
        if ros is not None:
            sub = ros[ros["interview__key"].isin(self.df["interview__key"])]
            if not sub.empty:
                num_cols = [c for c in sub.columns
                            if pd.api.types.is_numeric_dtype(sub[c])
                            and not c.endswith("__id")
                            and c.startswith("s01bq04")]
                if num_cols:
                    # Agréger par interview
                    agg = sub.groupby("interview__key")[num_cols]\
                              .sum(min_count=1).reset_index()
                    # Limiter aux 10 principales colonnes
                    pertinentes = num_cols[:10]
                    cols_dict = {c.replace("s01bq04", "Pt accès").title(): c
                                  for c in pertinentes}
                    table_stat_7(doc, "Points d'accès (agrégé par institution)",
                                  agg, cols_dict, self.n_total)
                    add_source(doc, "s01bq04 roster")

    def chap_utilisation(self, doc: Document) -> None:
        add_heading(doc, "IV. Utilisation des services", 1)
        # Clientèle par catégorie (roster categoriesClients)
        ros = self.rosters.get("categoriesClients.dta")
        if ros is not None:
            sub = ros[ros["interview__key"].isin(self.df["interview__key"])]
            if not sub.empty:
                labels = {1: "Particuliers", 2: "PME", 3: "Grandes entr.",
                          4: "Institutions", 5: "Autre", 99: "TOTAL"}
                rows = []
                for cat_id, grp in sub.groupby("categoriesClients__id"):
                    lbl = labels.get(int(cat_id), f"Cat. {int(cat_id)}")
                    h = stat_7(grp["s01bq03aa"])
                    f = stat_7(grp["s01bq03ba"])
                    t = stat_7(grp["s01bq03ca"])
                    rows.append([lbl, str(t["N"]),
                                 fmt_num(t["Moy"]), fmt_num(t["Max"]),
                                 fmt_num(h["Moy"]), fmt_num(f["Moy"])])
                ajouter_table(doc,
                               ["Catégorie", "N", "Moyenne total",
                                "Max", "Moy H", "Moy F"], rows,
                               "Nombre de clients par catégorie (moyenne/institution)",
                               n_repondants=len(sub["interview__key"].unique()),
                               n_total=self.n_total)
                add_source(doc, "categoriesClients roster")

    def chap_qualite(self, doc: Document) -> None:
        add_heading(doc, "V. Qualité des services", 1)
        add_heading(doc, "V.1 Rapidité et transparence", 2)
        # Variables numériques s05aq
        vars_qlt = {c: c for c in self.df.columns
                    if re.match(r"^s05aq(06|07|08|09|11|12|13)", c)
                    and pd.api.types.is_numeric_dtype(self.df[c])}
        if vars_qlt:
            table_stat_7(doc, "Indicateurs de rapidité / transparence",
                          self.df, vars_qlt, self.n_total)
            add_source(doc, "s05aq")

        add_heading(doc, "V.2 Qualité du portefeuille (PAR, pertes)", 2)
        # Roster s05bq01_1a : portefeuille particulier, etc.
        for ros_name, lbl in [
            ("s05bq01_1a.dta", "Particuliers"),
            ("s05bq01_1b.dta", "PME"),
            ("s05bq01_2a.dta", "Grandes entreprises"),
        ]:
            ros = self.rosters.get(ros_name)
            if ros is None:
                continue
            sub = ros[ros["interview__key"].isin(self.df["interview__key"])]
            if sub.empty:
                continue
            num = [c for c in sub.columns
                   if pd.api.types.is_numeric_dtype(sub[c])
                   and not c.endswith("__id")]
            if not num:
                continue
            cols = {c.split("_")[-1].upper(): c for c in num[:4]}
            table_stat_7(doc, f"Portefeuille {lbl}", sub, cols, self.n_total)

    # À surcharger dans chaque sous-classe
    def chap_specifique(self, doc: Document) -> None:
        pass

    def chap_recommandations(self, doc: Document) -> None:
        add_heading(doc, "VII. Recommandations", 1)
        doc.add_paragraph(
            f"Sur la base des indicateurs produits et des incohérences résolues "
            f"lors de l'apurement {self.version}, les recommandations suivantes "
            f"émergent :"
        )
        lignes = [
            f"Renforcer la collecte ventilée par segment (PME, Particuliers, "
            f"GE, Autres) lorsqu'elle est incomplète.",
            "Systématiser la saisie des montants en FCFA bruts (plutôt qu'en "
            "milliers ou millions) pour éviter les conversions post-collecte.",
            "Standardiser les commentaires enquêteur lorsqu'une valeur est "
            "documentée hors du format numérique direct.",
            f"Pour les {self.type_label.lower()}, cibler des collectes "
            f"supplémentaires sur la couverture géographique (régions, "
            f"points d'accès) pour améliorer la finesse territoriale.",
        ]
        for l in lignes:
            doc.add_paragraph(l, style="List Bullet")

    # ─── Pied de page qualité ────────────────────────────────────
    def bloc_qualite(self, doc: Document) -> None:
        add_heading(doc, "Annexe qualité des données", 1)
        doc.add_paragraph(
            f"Version de la base : {self.version}. {self.n_total} "
            f"institutions {self.type_label.lower()} analysées. "
            f"Les incohérences restantes (règles RG01–RG81) sont "
            f"documentées dans Dataout/incoherences_{self.version}.csv."
        )

    # ─── Orchestration ────────────────────────────────────────────
    def produire(self, out_path: Path) -> None:
        doc = Document()
        self._bloc_titre(doc)
        self.sommaire(doc)
        doc.add_page_break()
        self.intro(doc)
        self.chap_ecosysteme(doc)
        self.chap_produits(doc)
        self.chap_acces(doc)
        self.chap_utilisation(doc)
        self.chap_qualite(doc)
        self.chap_specifique(doc)
        self.chap_recommandations(doc)
        self.bloc_qualite(doc)
        doc.save(out_path)


# ─────────────────────────────────────────────────────────────────────
# Sous-classes par type de fournisseur
# ─────────────────────────────────────────────────────────────────────
class RapportBanque(RapportConstructeur):
    type_code = 1
    type_label = "BANQUES"
    nom_fichier = "Rapport_Banques"
    code_section = "II"

    def chap_specifique(self, doc: Document) -> None:
        add_heading(doc, "VI. Spécificités du secteur bancaire", 1)
        # Cartes de crédit (roster s02dq05)
        ros = self.rosters.get("s02dq05.dta")
        if ros is not None:
            sub = ros[ros["interview__key"].isin(self.df["interview__key"])]
            if not sub.empty:
                num = [c for c in sub.columns
                       if pd.api.types.is_numeric_dtype(sub[c])
                       and not c.endswith("__id")]
                if num:
                    cols = {c.upper(): c for c in num[:6]}
                    table_stat_7(doc, "Cartes de crédit (roster)",
                                  sub, cols, self.n_total)


class RapportSFD(RapportConstructeur):
    type_code = 2
    type_label = "SFD / IMF"
    nom_fichier = "Rapport_SFD_IMF"

    def chap_specifique(self, doc: Document) -> None:
        add_heading(doc, "VI. Refinancement des IMF", 1)
        # Variables s06q*
        vars_ref = [c for c in self.df.columns if re.match(r"s06q\d+$", c)]
        if vars_ref:
            cols = {c.upper(): c for c in vars_ref}
            table_stat_7(doc, "Caractéristiques du refinancement",
                          self.df, cols, self.n_total)
        labels_types = {1: "Banques commerciales", 2: "Institutions spécialisées",
                         3: "Marchés financiers", 4: "Bailleurs de fonds",
                         99: "Autre"}
        table_choix_multiple(doc, "Types de refinancement utilisés",
                               self.df, r"s06q01__(\d+|99)", labels_types,
                               n_total=self.n_total)


class RapportEME(RapportConstructeur):
    type_code = 6
    type_label = "EME"
    nom_fichier = "Rapport_EME"

    def chap_specifique(self, doc: Document) -> None:
        add_heading(doc, "VI. Spécificités EME", 1)
        add_heading(doc, "VI.1 Comptes EME et transactions", 2)
        for ros_name, lbl in [
            ("s04aq01.dta", "Comptes EME ouverts"),
            ("s04aq02.dta", "Comptes EME actifs"),
            ("s04aq06b.dta", "Dépôts EME 2023"),
            ("s04aq06c.dta", "Dépôts EME 2024"),
            ("s04bq01a.dta", "Transferts numériques émis"),
            ("s04bq01b.dta", "Transferts numériques reçus"),
        ]:
            ros = self.rosters.get(ros_name)
            if ros is None:
                continue
            sub = ros[ros["interview__key"].isin(self.df["interview__key"])]
            if sub.empty:
                continue
            num = [c for c in sub.columns
                   if pd.api.types.is_numeric_dtype(sub[c])
                   and not c.endswith("__id")]
            if not num:
                continue
            cols = {c.upper(): c for c in num[:6]}
            table_stat_7(doc, lbl, sub, cols, self.n_total)

        add_heading(doc, "VI.2 Obstacles à l'utilisation", 2)
        labels_obst = {1: "Coût", 2: "Infrastructure", 3: "Internet",
                        4: "Réglementation", 5: "Sécurité",
                        6: "Faible demande", 7: "Concurrence informelle",
                        8: "Autre"}
        table_choix_multiple(doc, "Obstacles EME",
                               self.df, r"s04dq01__(\d+|99)", labels_obst,
                               n_total=self.n_total)


class RapportAssurance(RapportConstructeur):
    type_code = 5
    type_label = "ASSURANCES"
    nom_fichier = "Rapport_Assurances"

    def chap_specifique(self, doc: Document) -> None:
        add_heading(doc, "VI. Spécificités de l'assurance", 1)
        add_heading(doc, "VI.1 Contrats par type", 2)
        for ros_name, lbl in [
            ("s03aq01_1.dta", "Contrats par type"),
            ("s03aq03.dta", "Contrats par segment de clientèle"),
            ("s03aq04.dta", "Contrats par unité administrative"),
            ("s03aq05a.dta", "Primes par taille entreprise"),
            ("s03aq05b.dta", "Primes par genre"),
            ("s03aq05c.dta", "Primes par âge"),
        ]:
            ros = self.rosters.get(ros_name)
            if ros is None:
                continue
            sub = ros[ros["interview__key"].isin(self.df["interview__key"])]
            if sub.empty:
                continue
            num = [c for c in sub.columns
                   if pd.api.types.is_numeric_dtype(sub[c])
                   and not c.endswith("__id")]
            if not num:
                continue
            cols = {c.upper(): c for c in num[:6]}
            table_stat_7(doc, lbl, sub, cols, self.n_total)

        add_heading(doc, "VI.2 Nouveaux contrats et rejets", 2)
        for ros_name, lbl in [
            ("s03dq01a.dta", "Nouveaux contrats"),
            ("s03dq01b.dta", "Contrats rejetés"),
        ]:
            ros = self.rosters.get(ros_name)
            if ros is None:
                continue
            sub = ros[ros["interview__key"].isin(self.df["interview__key"])]
            if sub.empty:
                continue
            num = [c for c in sub.columns
                   if pd.api.types.is_numeric_dtype(sub[c])
                   and not c.endswith("__id")]
            if not num:
                continue
            cols = {c.upper(): c for c in num[:6]}
            table_stat_7(doc, lbl, sub, cols, self.n_total)


class RapportTransferts(RapportConstructeur):
    type_code = 0  # Spécial : inclut toutes les institutions faisant du transfert
    type_label = "TRANSFERTS"
    nom_fichier = "Rapport_Transferts"

    def __init__(self, data_dir, main_df, rosters, diag, n_total_base, version="v1"):
        # Pour transferts, on garde toutes les institutions qui ont s07aq01*
        self.data_dir = data_dir
        self.version = version
        self.diag = diag
        self.rosters = rosters
        self.n_total_base = n_total_base
        # Filtrer sur les institutions ayant au moins une trace transfert
        keys_transf = set()
        for r in ("s07aq01a.dta", "s07aq01b.dta", "s07aq01c.dta", "s07aq01d.dta",
                   "s07bq01a.dta", "s07bq02a.dta"):
            ros = rosters.get(r)
            if ros is not None and "interview__key" in ros.columns:
                keys_transf.update(ros["interview__key"].dropna().tolist())
        self.df = main_df[main_df["interview__key"].isin(keys_transf)].copy()
        self.n_total = len(self.df)

    def chap_specifique(self, doc: Document) -> None:
        add_heading(doc, "VI. Volumes et motifs de transferts", 1)
        add_heading(doc, "VI.1 Volumes par corridor", 2)
        for ros_name, lbl in [
            ("s07aq01a.dta", "Transferts nationaux"),
            ("s07aq01b.dta", "Transferts régionaux (UEMOA)"),
            ("s07aq01c.dta", "Transferts internationaux — entrants"),
            ("s07aq01d.dta", "Transferts internationaux — sortants"),
        ]:
            ros = self.rosters.get(ros_name)
            if ros is None:
                continue
            sub = ros[ros["interview__key"].isin(self.df["interview__key"])]
            if sub.empty:
                continue
            num = [c for c in sub.columns
                   if pd.api.types.is_numeric_dtype(sub[c])
                   and not c.endswith("__id")]
            if not num:
                continue
            cols = {c.upper(): c for c in num[:6]}
            table_stat_7(doc, lbl, sub, cols, self.n_total)

        add_heading(doc, "VI.2 Sociétés de transfert et motifs", 2)
        for ros_name, lbl in [
            ("s07bq01a.dta", "Motifs des transferts reçus"),
            ("s07bq02a.dta", "Motifs des transferts envoyés"),
            ("s07bq02b.dta", "Sociétés de transfert (national)"),
            ("s07bq02c.dta", "Sociétés de transfert (international)"),
        ]:
            ros = self.rosters.get(ros_name)
            if ros is None:
                continue
            sub = ros[ros["interview__key"].isin(self.df["interview__key"])]
            if sub.empty:
                continue
            num = [c for c in sub.columns
                   if pd.api.types.is_numeric_dtype(sub[c])
                   and not c.endswith("__id")]
            if not num:
                continue
            cols = {c.upper(): c for c in num[:8]}
            table_stat_7(doc, lbl, sub, cols, self.n_total)


class RapportAutresIF(RapportConstructeur):
    type_code = 0  # placeholder, on filtre sur 7-12
    type_label = "AUTRES INSTITUTIONS FINANCIÈRES"
    nom_fichier = "Rapport_Autres_IF"

    def __init__(self, data_dir, main_df, rosters, diag, n_total_base, version="v1"):
        self.data_dir = data_dir
        self.version = version
        self.diag = diag
        self.rosters = rosters
        self.n_total_base = n_total_base
        self.df = main_df[main_df["s01aq01"].isin([7, 8, 9, 10, 11, 12])].copy()
        self.n_total = len(self.df)

    def chap_specifique(self, doc: Document) -> None:
        add_heading(doc, "VI. Sous-secteurs des autres IF", 1)
        sous_sections = {
            7: ("VIII.A Intervenants AMF-UEMOA", "s08aq"),
            8: ("VIII.B Fonds de garantie", "s08bq"),
            9: ("VIII.C Crédit-bail", "s08cq"),
            10: ("VIII.D Fonds nationaux", "s08dq"),
            11: ("VIII.E Caisses de retraite", "s08eq"),
            12: ("VIII.F Capital-risque / investissement", "s08fq"),
        }
        for code, (lbl, prefix) in sous_sections.items():
            sub = self.df[self.df["s01aq01"] == code]
            n_sub = len(sub)
            if n_sub == 0:
                continue
            add_heading(doc, f"{lbl} ({n_sub} institutions)", 2)
            vars_ = [c for c in sub.columns
                     if c.startswith(prefix)
                     and pd.api.types.is_numeric_dtype(sub[c])][:8]
            if vars_:
                cols = {c.upper(): c for c in vars_}
                table_stat_7(doc, f"Variables de section {lbl}",
                              sub, cols, n_sub)


# ─────────────────────────────────────────────────────────────────────
# Chargement & exécution
# ─────────────────────────────────────────────────────────────────────
def charger_base(data_dir: Path) -> tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame, dict]:
    main = pd.read_stata(data_dir / "OffreServiceFinSN2.dta",
                          convert_categoricals=False)
    diag = pd.read_stata(data_dir / "interview__diagnostics.dta",
                          convert_categoricals=False)
    com = pd.read_stata(data_dir / "interview__comments.dta",
                         convert_categoricals=False)
    rosters = {}
    for p in data_dir.glob("*.dta"):
        if p.name in ("OffreServiceFinSN2.dta", "interview__diagnostics.dta",
                       "interview__comments.dta", "interview__actions.dta",
                       "interview__errors.dta", "assignment__actions.dta"):
            continue
        try:
            rosters[p.name] = pd.read_stata(p, convert_categoricals=False)
        except Exception:
            continue
    return main, diag, com, rosters


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--data-dir", type=Path, default=DEFAULT_DATA_DIR,
                     help=f"Dossier de la base (défaut {DEFAULT_DATA_DIR})")
    ap.add_argument("--type", default="all",
                     choices=["all", "banque", "sfd", "eme", "assurance",
                              "transfert", "autres"],
                     help="Type de rapport à produire")
    ap.add_argument("--version", default="v1")
    args = ap.parse_args()

    if not args.data_dir.exists():
        sys.exit(f"⛔ Dossier absent : {args.data_dir}")

    log(f"Chargement de {args.data_dir}")
    main_df, diag, comments, rosters = charger_base(args.data_dir)
    log(f"  main {main_df.shape}, diag {diag.shape}, comments {comments.shape}, "
        f"rosters {len(rosters)}")

    n_total_base = len(main_df)

    classes = {
        "banque": RapportBanque,
        "sfd": RapportSFD,
        "eme": RapportEME,
        "assurance": RapportAssurance,
        "transfert": RapportTransferts,
        "autres": RapportAutresIF,
    }
    if args.type == "all":
        a_produire = classes
    else:
        a_produire = {args.type: classes[args.type]}

    for key, cls in a_produire.items():
        log(f"→ Construction {cls.type_label}")
        r = cls(args.data_dir, main_df, rosters, diag, n_total_base, args.version)
        if r.n_total == 0:
            log(f"  (0 institution ciblée — rapport non généré)")
            continue
        out = OUT_DIR / f"{cls.nom_fichier}_{args.version}.docx"
        r.produire(out)
        log(f"  ✓ {out} ({r.n_total} institutions)")


if __name__ == "__main__":
    main()
