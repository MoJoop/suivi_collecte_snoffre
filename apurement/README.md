# Apurement — pipeline Stata natif

Architecture isolée pour reprendre l'apurement de zéro avec une approche
**100 % Stata** (do-files), traitement ligne par ligne des commentaires
de `interview__comments.dta`.

## Arborescence

```
apurement/
├── data/                     # Données brutes (snapshot post-appendAll)
│   ├── interview__comments.dta
│   ├── OffreServiceFinSN2.dta  (fichier principal)
│   └── <roster>.dta            (96 fichiers)
├── DonneesProvisoires/       # Base de travail (recopie de data/ + enrichissement IDs)
├── DonneesNettoyees/         # Apurement classique (à venir)
├── Outputs/                  # Exports finaux (Excel, .dta agrégés)
├── Log/                      # Logs Stata + plan_corrections.csv + audit
└── do/
    ├── 00_setup.do           # Globals, paths, formats, log
    ├── 01_preparation.do     # data/ → DonneesProvisoires/ + ajout s01aq01-04
    ├── 02_apply_comments.do  # Traitement ligne par ligne + replace ciblé
    └── main.do               # Orchestrateur (00 → 01 → 02)
```

## Lancement

Depuis Stata :

```stata
do "d:/gdi_traitement__/apurement/do/main.do"
```

## Étape 02 — détail du traitement ligne par ligne

Le do-file `02_apply_comments.do` :

1. Charge `interview__comments.dta` (1 obs = 1 commentaire).
2. Normalise le texte (lowercase, strip guillemets, virgule → point).
3. Identifie le **pattern** via `regexm()` Stata, dans cet ordre de priorité :
   - `milliards` (variantes ortho : `millard`, `miliard`, `mlds`, `mds`)
   - `millions`
   - `taux_pct` (`X %`)
   - `valeur_brute` (≥ 7 chiffres)
   - `non_disponible` (`non/pas disponible`, `ND`, `n/a`, `n'existe pas`)
   - `non_applicable` (`il n'y a pas de`, `sans objet`)
4. Calcule la `new_val` numérique pour les patterns chiffrés.
5. Assigne une `action` : `replace`, `missing_a`, `missing_b`, `skip`.
6. **Exporte le plan** dans `Log/plan_corrections.csv` (audit + revue manuelle).
7. **Applique chaque correction** sur le `.dta` du roster cible :
   - mask = `interview__id == "..." & <roster>__id == id1` (+ id2 si imbriqué)
   - `replace var = new_val if <mask>` ou `replace var = .a / .b`
8. Logge chaque modification dans `Log/comments_applied_audit.log`.

## Patterns Stata utilisés (extrait)

```stata
* Milliards
regexm(cleaned, "([0-9]+(\.[0-9]+)?)\s*milliard\b") -> regexs(1) * 1e9

* Taux %
regexm(cleaned, "([0-9]+(\.[0-9]+)?)\s*%")           -> regexs(1)

* Non disponible (variantes nombreuses)
regexm(cleaned, "non.{0,3}(disponible|dispo|...)")
```

## Sorties

| Fichier | Contenu |
|---|---|
| `DonneesProvisoires/<roster>.dta` | Base de travail, **patchée** avec les corrections |
| `Log/plan_corrections.csv` | Plan complet des corrections (action, valeur, raison) |
| `Log/comments_applied_audit.log` | Audit avant/après par cellule, avec pattern source |
| `Log/apurement_<ts>.log` | Log Stata complet de la session |

## Étapes suivantes (à coder)

- `03_apurement_classique.do` — corrections par institution (III.1 du do_v29_04_26)
- `04_reshape_merge.do` — pivot par roster + cumulatif `Base_Offre_merge.dta`
- `05_indicateurs.do` — calcul des R03, R06, R07, R16, R27 + exports Excel

## Différence avec le pipeline `do/` racine

| | `do/do_v29_04_26.do` (racine) | `apurement/do/main.do` (ici) |
|---|---|---|
| Apurement comments | Python (regex + sanity check + magnitudes) | Stata pur (regex `regexm()`) |
| Données apurées | `DonneesProvisoires_apuree/` | `apurement/DonneesProvisoires/` |
| Audit | CSV via Python + Log/ | `Log/plan_corrections.csv` + audit text |
| Dépendances | venv Python + pyreadstat | Stata seul |
| Avantage | NLP, scoring confidence, taxonomie 9 cat. | Auto-suffisant, lisible par tout statisticien Stata |
