#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""cartographier_base.py — Inventaire exhaustif variable -> fichier.

Parcourt tous les .dta d'un dossier Survey Solutions et produit :
    - Dataout/cartographie_variables.json   { variable: [fichier, ...] }
    - Dataout/cartographie_variables.md     rapport lisible (par fichier et par section)

Usage :
    python cartographier_base.py
"""
from __future__ import annotations

import json
import re
import sys
from collections import defaultdict
from pathlib import Path
from io import StringIO

import pandas as pd

DATA_DIR = Path(r"d:/gdi_traitement/OffreServiceFinSN2_3_STATA_All_20260419T1615Z")
OUT_DIR = Path(r"d:/gdi_traitement/Dataout")
OUT_JSON = OUT_DIR / "cartographie_variables.json"
OUT_MD = OUT_DIR / "cartographie_variables.md"

SYSTEM_FILES = {
    "interview__diagnostics.dta", "interview__comments.dta",
    "interview__actions.dta", "interview__errors.dta",
    "assignment__actions.dta",
}
REF_FILES = {"categoriesClients.dta", "categoriesComptes.dta",
             "localites.dta", "typesProdDepots.dta"}

SYSTEM_COLS = {"interview__id", "interview__key", "has__errors", "assignment__id",
               "sssys_irnd", "interview__status"}

SECTION_RE = re.compile(r"^(s\d{2}[a-z]?)")


def detect_section(varname: str) -> str:
    m = SECTION_RE.match(varname)
    return m.group(1).upper() if m else "SYS"


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    files = sorted(p for p in DATA_DIR.glob("*.dta"))
    if not files:
        sys.exit(f"Aucun .dta dans {DATA_DIR}")

    var_to_files: dict[str, list[str]] = defaultdict(list)
    file_to_vars: dict[str, list[str]] = {}
    file_meta: dict[str, dict] = {}

    for p in files:
        try:
            df = pd.read_stata(p, convert_categoricals=False)
        except Exception as exc:
            print(f"! lecture {p.name}: {exc!r}", file=sys.stderr)
            continue
        cols = list(df.columns)
        file_to_vars[p.name] = cols
        file_meta[p.name] = {"lignes": len(df), "colonnes": len(cols)}
        for c in cols:
            var_to_files[c].append(p.name)

    # JSON
    with OUT_JSON.open("w", encoding="utf-8") as f:
        json.dump({
            "fichiers": file_meta,
            "fichier_vers_variables": file_to_vars,
            "variable_vers_fichiers": var_to_files,
        }, f, ensure_ascii=False, indent=2)

    # Markdown
    buf = StringIO()
    buf.write("# Cartographie des variables — QnrOffreSF SN2\n\n")
    buf.write(f"- Source : `{DATA_DIR}`\n")
    buf.write(f"- Nombre de fichiers `.dta` : **{len(files)}**\n")
    buf.write(f"- Nombre de variables distinctes : **{len(var_to_files)}**\n\n")

    # 1. Fichiers
    buf.write("## 1. Fichiers (triés par type)\n\n")
    main_files = sorted([p.name for p in files
                         if p.name not in SYSTEM_FILES and p.name not in REF_FILES])
    sys_files = sorted([p.name for p in files if p.name in SYSTEM_FILES])
    ref_files = sorted([p.name for p in files if p.name in REF_FILES])

    buf.write("### 1.1 Fichiers de données métier\n\n")
    buf.write("| Fichier | Lignes | Colonnes |\n|---|---:|---:|\n")
    for name in main_files:
        m = file_meta.get(name, {})
        buf.write(f"| `{name}` | {m.get('lignes', '?')} | {m.get('colonnes', '?')} |\n")
    buf.write("\n")

    buf.write("### 1.2 Tables de référence\n\n")
    buf.write("| Fichier | Lignes | Colonnes |\n|---|---:|---:|\n")
    for name in ref_files:
        m = file_meta.get(name, {})
        buf.write(f"| `{name}` | {m.get('lignes', '?')} | {m.get('colonnes', '?')} |\n")
    buf.write("\n")

    buf.write("### 1.3 Métadonnées Survey Solutions\n\n")
    buf.write("| Fichier | Lignes | Colonnes |\n|---|---:|---:|\n")
    for name in sys_files:
        m = file_meta.get(name, {})
        buf.write(f"| `{name}` | {m.get('lignes', '?')} | {m.get('colonnes', '?')} |\n")
    buf.write("\n")

    # 2. Cartographie par section
    buf.write("## 2. Cartographie par section (variables -> fichier)\n\n")
    by_section: dict[str, dict[str, list[str]]] = defaultdict(lambda: defaultdict(list))
    for var, fnames in var_to_files.items():
        sec = detect_section(var)
        for fn in fnames:
            by_section[sec][fn].append(var)

    for sec in sorted(by_section.keys()):
        buf.write(f"### Section `{sec}`\n\n")
        for fn in sorted(by_section[sec].keys()):
            varlist = sorted(by_section[sec][fn])
            buf.write(f"- **`{fn}`** ({len(varlist)} var.) : "
                      f"{', '.join('`' + v + '`' for v in varlist[:30])}"
                      f"{' …' if len(varlist) > 30 else ''}\n")
        buf.write("\n")

    # 3. Variables présentes dans plusieurs fichiers (attention aux merges)
    buf.write("## 3. Variables présentes dans plusieurs fichiers\n\n")
    buf.write("_Ces variables sont identifiants/clés de jointure. "
              "Utiliser `interview__id` + `interview__key` pour les merges._\n\n")
    buf.write("| Variable | Nb fichiers | Fichiers (top 10) |\n|---|---:|---|\n")
    multi = [(v, fs) for v, fs in var_to_files.items() if len(fs) > 1]
    multi.sort(key=lambda x: (-len(x[1]), x[0]))
    for v, fs in multi[:80]:
        sample = ", ".join(f"`{f}`" for f in fs[:10])
        buf.write(f"| `{v}` | {len(fs)} | {sample}{' …' if len(fs) > 10 else ''} |\n")
    buf.write("\n")

    # 4. Localisation rapide des variables critiques
    buf.write("## 4. Variables critiques (recherche rapide)\n\n")
    critiques = {
        "Identification institution": ["s01aq01", "s01aq02", "s01aq03", "s01aq17",
                                        "s01aq04", "s01aq05", "s01aq06", "s01aq07",
                                        "s01aq08"],
        "Capital": ["s01aq26a", "s01aq26b", "s01aq26c", "s01aq26d", "s01aq26e"],
        "Personnel I.A.27": [f"s01aq27{x}" for x in ("aa", "ab", "ac", "ba", "bb")],
        "Dépôts (Section II.A)": ["s02aq02_1a", "s02aq02_1b", "s02aq02_1c",
                                   "s02aq02_1d", "s02aq02_1e", "s02aq02_1f"],
        "EME (Section IV.C)": ["s04cq02a", "s04cq02b", "s04cq02c"],
        "Transferts (Section VII)": ["s07aq01ba", "s07aq01ca", "s07aq01da"],
    }
    buf.write("| Groupe | Variable | Fichier(s) |\n|---|---|---|\n")
    for grp, vs in critiques.items():
        for v in vs:
            loc = var_to_files.get(v, [])
            loc_str = ", ".join(f"`{f}`" for f in loc) if loc else "_absente_"
            buf.write(f"| {grp} | `{v}` | {loc_str} |\n")
    buf.write("\n")

    OUT_MD.write_text(buf.getvalue(), encoding="utf-8")
    print(f"Écrit : {OUT_JSON}")
    print(f"Écrit : {OUT_MD}")


if __name__ == "__main__":
    main()
