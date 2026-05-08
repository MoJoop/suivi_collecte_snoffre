#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""appliquer_corrections.py — Infrastructure générique d'application de corrections.

Principe : on ne modifie JAMAIS les .dta originaux. Chaque itération de
correction produit un dossier `Dataout/base_corrigee_v<N>/` contenant :
  - Les .dta originaux copiés ET modifiés selon le CSV d'entrée
  - `corrections_log.csv` — une ligne par cellule modifiée (audit)
  - `corrections_diff.md` — résumé lisible des changements

Format du CSV de corrections (entrée) :

    interview__key,fichier_source,variable,ancienne_valeur,nouvelle_valeur,regle,commentaire,roster__id,roster_row
    10-67-43-00,s02aq03_9_R.dta,s02aq03_9a,2966533,2966533000000,unite_x1M,"Commentaire x1M",,
    07-05-13-85,categoriesClients.dta,s01bq03ca,727,690,rg03_corrige,"H+F=690",2,

`roster__id` et `roster_row` sont optionnels et permettent de cibler une
ligne précise d'un roster (quand plusieurs lignes partagent la même
interview__key + variable).

Usage :
    python appliquer_corrections.py --input Dataout/corrections_v1.csv --version v1
"""
from __future__ import annotations

import argparse
import shutil
import sys
from datetime import datetime
from pathlib import Path

import numpy as np
import pandas as pd

try:
    sys.stdout.reconfigure(encoding="utf-8")
except Exception:
    pass

import os

ROOT = Path(__file__).resolve().parent.parent
ORIG_DIR = Path(os.environ.get(
    "GDI_DATA_DIR",
    str(ROOT / "OffreServiceFinSN2_3_STATA_All_20260419T1615Z")))
OUT_PARENT = ROOT / "Dataout"
LOG_DIR = ROOT / "Log"
LOG_DIR.mkdir(exist_ok=True)


def log(m: str = "") -> None:
    print(f"[{datetime.now().strftime('%H:%M:%S')}] {m}")


def copier_base(dest: Path) -> None:
    """Copie toute la base originale dans `dest/`."""
    dest.mkdir(parents=True, exist_ok=True)
    for p in ORIG_DIR.iterdir():
        if p.is_file():
            shutil.copy2(p, dest / p.name)
    log(f"  ✓ Base copiée : {len(list(dest.glob('*')))} fichiers")


def _applique_cellule(df: pd.DataFrame, interview__key: str, variable: str,
                       ancienne: object, nouvelle: object,
                       roster_id: object | None = None) -> tuple[bool, str]:
    """Applique une correction à une (ou plusieurs) cellule(s) du DataFrame.
    Renvoie (succès, message)."""
    if variable not in df.columns:
        return False, f"variable {variable} absente"
    # Lignes candidates
    mask = df["interview__key"] == interview__key
    if roster_id is not None and not (pd.isna(roster_id) or str(roster_id).strip() == ""):
        # Chercher une colonne __id pour le roster
        id_cols = [c for c in df.columns
                    if c.endswith("__id") and c not in ("interview__id",)]
        if id_cols:
            try:
                rid_val = int(float(roster_id))
                mask = mask & (df[id_cols[0]] == rid_val)
            except (ValueError, TypeError):
                pass
    if not mask.any():
        return False, "aucune ligne correspondante"
    # Filtrage par ancienne valeur si fournie (sécurité)
    if ancienne is not None and not pd.isna(ancienne) and str(ancienne).strip() != "":
        try:
            anc = float(ancienne)
            mask_val = mask & (pd.to_numeric(df[variable], errors="coerce") == anc)
        except (ValueError, TypeError):
            mask_val = mask & (df[variable].astype(str) == str(ancienne))
        if not mask_val.any():
            return False, f"valeur actuelle ne correspond pas à ancienne={ancienne}"
        mask = mask_val
    # Application
    idx = df.index[mask]
    try:
        new_val = float(nouvelle)
        df.loc[idx, variable] = new_val
    except (ValueError, TypeError):
        df.loc[idx, variable] = nouvelle
    return True, f"{len(idx)} ligne(s) modifiée(s)"


def supprimer_interviews(dest: Path, cles: list[str]) -> None:
    """Supprime toutes les lignes concernant les interview__key données,
    dans CHAQUE .dta du dossier `dest` (main + rosters + diag + comments + errors + actions)."""
    if not cles:
        return
    log(f"→ Suppression de {len(cles)} interviews dans tous les .dta")
    for p in dest.glob("*.dta"):
        try:
            df = pd.read_stata(p, convert_categoricals=False)
        except Exception as e:
            log(f"  ! {p.name} illisible : {e!r}")
            continue
        if "interview__key" not in df.columns:
            continue
        avant = len(df)
        df = df[~df["interview__key"].isin(cles)]
        supp = avant - len(df)
        if supp > 0:
            try:
                df.to_stata(p, write_index=False, version=118)
                log(f"  - {p.name} : {supp} ligne(s) retirée(s) ({len(df)} restantes)")
            except Exception as e:
                log(f"  ! Écriture {p.name} échouée : {e!r}")


def appliquer(corrections: pd.DataFrame, version: str,
               interviews_a_supprimer: list[str] | None = None) -> Path:
    """Applique toutes les corrections du DataFrame, produit base_corrigee_v<version>/."""
    dest = OUT_PARENT / f"base_corrigee_{version}"
    if dest.exists():
        log(f"  ! Suppression de l'ancienne version {dest}")
        shutil.rmtree(dest)
    log(f"→ Copie vers {dest}")
    copier_base(dest)

    # Grouper par fichier_source pour ne charger chaque .dta qu'une fois
    journal = []
    for fichier, grp in corrections.groupby("fichier_source"):
        path = dest / fichier
        if not path.exists():
            log(f"  ! {fichier} absent → {len(grp)} corrections ignorées")
            for _, r in grp.iterrows():
                journal.append({**r.to_dict(), "statut": "fichier_absent",
                                 "message": ""})
            continue
        df = pd.read_stata(path, convert_categoricals=False)
        log(f"  → {fichier} : {len(grp)} corrections à appliquer")
        n_ok, n_ko = 0, 0
        for _, r in grp.iterrows():
            ok, msg = _applique_cellule(
                df,
                r["interview__key"],
                r["variable"],
                r.get("ancienne_valeur"),
                r["nouvelle_valeur"],
                r.get("roster__id"),
            )
            if ok:
                n_ok += 1
            else:
                n_ko += 1
            journal.append({**r.to_dict(),
                             "statut": "ok" if ok else "ko",
                             "message": msg})
        # Écrire le .dta mis à jour
        try:
            df.to_stata(path, write_index=False, version=118)
        except Exception as e:
            log(f"  ! Écriture {fichier} échouée : {e!r}")
        log(f"    ok={n_ok}, ko={n_ko}")

    # Suppressions d'interviews (doublons)
    if interviews_a_supprimer:
        supprimer_interviews(dest, interviews_a_supprimer)

    # Journal CSV
    jdf = pd.DataFrame(journal)
    jpath = dest / "corrections_log.csv"
    jdf.to_csv(jpath, index=False, encoding="utf-8-sig")
    log(f"✓ Journal : {jpath}")

    # Résumé Markdown
    md = dest / "corrections_diff.md"
    with md.open("w", encoding="utf-8") as f:
        f.write(f"# Corrections appliquées — version {version}\n\n")
        f.write(f"- Date : {datetime.now().isoformat(timespec='seconds')}\n")
        f.write(f"- Source : `{ORIG_DIR}`\n")
        f.write(f"- Total corrections tentées : {len(jdf)}\n")
        if "statut" in jdf.columns:
            f.write(f"- Appliquées : {int((jdf['statut'] == 'ok').sum())}\n")
            f.write(f"- Échouées : {int((jdf['statut'] == 'ko').sum())}\n\n")
        if "regle" in jdf.columns:
            f.write("## Par règle\n\n| Règle | Tentées | OK |\n|---|---:|---:|\n")
            for regle, g in jdf.groupby("regle"):
                f.write(f"| {regle} | {len(g)} | "
                         f"{int((g['statut']=='ok').sum())} |\n")
        f.write("\n## 20 premières corrections\n\n")
        for _, r in jdf.head(20).iterrows():
            f.write(f"- `{r.get('interview__key','?')}` · "
                    f"`{r.get('variable','?')}` : "
                    f"{r.get('ancienne_valeur','?')} → {r.get('nouvelle_valeur','?')} "
                    f"({r.get('regle','?')}) — **{r.get('statut','?')}**\n")
    log(f"✓ Diff markdown : {md}")
    return dest


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--input", required=True, type=Path,
                     help="CSV des corrections à appliquer (colonnes : "
                          "interview__key, fichier_source, variable, "
                          "ancienne_valeur, nouvelle_valeur, regle, ...)")
    ap.add_argument("--supprimer", type=Path, default=None,
                     help="CSV des interview__key à supprimer de TOUS les .dta")
    ap.add_argument("--version", required=True, type=str,
                     help="Version (ex. v1, v2, unites, etc.)")
    args = ap.parse_args()

    if not args.input.exists():
        sys.exit(f"⛔ Fichier absent : {args.input}")
    corrections = pd.read_csv(args.input, encoding="utf-8-sig")
    log(f"Lu {len(corrections)} corrections depuis {args.input}")

    required = {"interview__key", "fichier_source", "variable", "nouvelle_valeur"}
    missing = required - set(corrections.columns)
    if missing:
        sys.exit(f"⛔ Colonnes manquantes : {missing}")

    supp = []
    if args.supprimer and args.supprimer.exists():
        supp_df = pd.read_csv(args.supprimer, encoding="utf-8-sig")
        col = supp_df.columns[0]
        supp = supp_df[col].dropna().astype(str).tolist()
        log(f"Lu {len(supp)} interviews à supprimer depuis {args.supprimer}")

    dest = appliquer(corrections, args.version, interviews_a_supprimer=supp)
    log(f"\n✓ Base corrigée prête : {dest}")


if __name__ == "__main__":
    main()
