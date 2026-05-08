# Profiling des magnitudes attendues

Variables profilees : **94**

Rosters source : `s02aq03_9_R`, `s05bq01_5b_R`, `s05bq01_5a_R`, `s05bq01_4a`, `s05bq01_4b`, `s05bq01_1a`, `s05bq01_2a`, `s01bq04`, `typesProdDepots`, `s02cq03d`, `s03aq04`, `categoriesClients`, `categoriesComptes`, `s02bq04d`, `s02aq03_01`, `s03aq02a`, `s03aq02`, `s05bq01_3a`, `s05bq01_3b`, `s05bq01_2b`, `s05bq01_1b`, `s02bq01a`, `s02bq04c`

## 1. Top 30 variables avec valeurs SUSPECTES (potentielles cibles d'apurement)

| Variable | type | n_obs | median | n_suspect | comments | label |
|---|---|---:|---:|---:|---:|---|
| s02bq01ab | fcfa | 247 | 628,310,789 | 1 | 2 | Encours de prêts |
| s02aq03_9b | year_or_value | 491 | 7,688,065 | 0 | 152 | 2024 |
| s02aq03_9a | year_or_value | 455 | 2,670,240 | 0 | 143 | 2023 |
| s05bq01_5ba | count_or_unknown | 259 | 1,387 | 0 | 109 | Créances saines au 31/12/2024 |
| s02aq01_2a | pct | 181 | 3 | 0 | 75 | II.A.1.2.A.Pour %rostertitle%, Quelle est la durée de vos pr |
| s05bq01_5aa | count_or_unknown | 99 | 8 | 0 | 73 | PAR &gt;30 Jrs au 31/12/2024 |
| s05bq01_5ac | count_or_unknown | 95 | 4 | 0 | 70 | PAR&gt;180 jrs au 31/12/2024 |
| s05bq01_4aa | count_or_unknown | 70 | 7 | 0 | 64 | PAR &gt;30 Jrs au 31/12/2024 |
| s05bq01_4ba | count_or_unknown | 292 | 0 | 0 | 57 | Créances saines au 31/12/2024 |
| s05bq01_4ac | pct_or_count_small | 69 | 6 | 0 | 56 | PAR&gt;180 jrs au 31/12/2024 |
| s05bq01_1aa | count_or_unknown | 75 | 7 | 0 | 56 | PAR &gt;30 Jrs au 31/12/2024 |
| s05bq01_1ac | pct_or_count_small | 75 | 5 | 0 | 54 | PAR&gt;180 jrs au 31/12/2024 |
| s05bq01_2aa | count_or_unknown | 40 | 12 | 0 | 41 | PAR &gt;30 Jrs au 31/12/2024 |
| s05bq01_2ac | pct_or_count_small | 40 | 6 | 0 | 33 | PAR&gt;180 jrs au 31/12/2024 |
| s01bq03aa | count_or_unknown | 294 | 0 | 0 | 30 | Hommes |
| s05bq01_1ba | count_or_unknown | 101 | 42 | 0 | 30 | Créances saines au 31/12/2024 |
| s05bq01_4bb | count_or_unknown | 288 | 0 | 0 | 28 | Créances en souffrance au 31/12/2024 |
| s03aq02b | count | 1510 | 0 | 0 | 27 | Nombre de contrats par unités administratives |
| s05bq01_5bb | count_or_unknown | 252 | 12 | 0 | 26 | Créances en souffrance au 31/12/2024 |
| s02cq03dc | count | 396 | 0 | 0 | 26 | Crédits rejetés - Nombre |
| s05bq01_5bc | count_or_unknown | 217 | 0 | 0 | 25 | Créances irrécouvrables au 31/12/2024 |
| s02aq01_2b | pct | 146 | 4 | 0 | 24 | II.A.1.2.B.A. Pour %rostertitle%, Quel est le taux moyen de  |
| s01bq04ca | count | 787 | 0 | 0 | 23 | Clients Particuliers - [15- 17] |
| s02aq03_01a | pct | 305 | 9 | 0 | 22 | II.A.3.0.1.A. Taux nominal moyen |
| s02aq03_01b | pct | 265 | 10 | 0 | 21 | II.A.3.0.1.B. Taux (TEG moyen) |
| s05bq01_3aa | pct_or_count_small | 33 | 9 | 0 | 21 | PAR &gt;30 Jrs au 31/12/2024 |
| s01bq04aa | count | 886 | 0 | 0 | 20 | Client Particuliers |
| s01bq03ab | count_or_unknown | 291 | 0 | 0 | 20 | Hommes |
| s05bq01_3ac | pct_or_count_small | 33 | 7 | 0 | 20 | PAR&gt;180 jrs au 31/12/2024 |
| s01bq04ab | count | 822 | 0 | 0 | 19 | Clients PME |

## 2. Top 20 variables FCFA (median > 1e6)

| Variable | n_obs | min | median | p95 | max | label |
|---|---:|---:|---:|---:|---:|---|
| s02bq01ab | 247 | 0 | 628,310,789 | 270,328,756,972 | 943,135,069,485 | Encours de prêts |
| s02bq04cb | 93 | 0 | 401,570,000 | 93,561,648,768 | 895,927,889,161 | Crédits accordés - Montants |

## 3. Variables potentiellement % (range [0,100])

| Variable | n_obs | min | median | p95 | max | type | label |
|---|---:|---:|---:|---:|---:|---|---|
| s02aq01_2a | 181 | 1.00 | 3.00 | 4.00 | 4.00 | pct | II.A.1.2.A.Pour %rostertitle%, Quelle es |
| s05bq01_4ac | 69 | 0.00 | 6.00 | 24.20 | 74.00 | pct_or_count_small | PAR&gt;180 jrs au 31/12/2024 |
| s05bq01_1ac | 75 | 0.00 | 5.00 | 36.60 | 57.00 | pct_or_count_small | PAR&gt;180 jrs au 31/12/2024 |
| s05bq01_2ac | 40 | 0.00 | 6.50 | 63.20 | 92.00 | pct_or_count_small | PAR&gt;180 jrs au 31/12/2024 |
| s02cq03dc | 396 | 0.00 | 0.00 | 0.00 | 60.00 | count | Crédits rejetés - Nombre |
| s02aq01_2b | 146 | 0.00 | 3.50 | 6.38 | 35.00 | pct | II.A.1.2.B.A. Pour %rostertitle%, Quel e |
| s02aq03_01a | 305 | 0.00 | 8.75 | 18.00 | 24.00 | pct | II.A.3.0.1.A. Taux nominal moyen |
| s02aq03_01b | 265 | 0.00 | 9.60 | 24.00 | 24.40 | pct | II.A.3.0.1.B. Taux (TEG moyen) |
| s05bq01_3aa | 33 | 0.00 | 9.00 | 38.00 | 74.00 | pct_or_count_small | PAR &gt;30 Jrs au 31/12/2024 |
| s05bq01_3ac | 33 | 0.00 | 7.00 | 30.80 | 65.00 | pct_or_count_small | PAR&gt;180 jrs au 31/12/2024 |
| s02aq01_3a | 131 | 0.00 | 3.00 | 5.00 | 35.00 | pct | II.A.1.3.A. Quel est le taux moyen annue |
| s02aq01_3c | 117 | 0.00 | 2.75 | 6.50 | 35.00 | pct | II.A.1.3.C. Quel est le taux moyen annue |
| s02aq01_3b | 136 | 0.00 | 3.50 | 6.12 | 35.00 | pct | II.A.1.3.B. Quel est le taux moyen annue |
| s05bq01_1ab | 74 | 0.00 | 5.25 | 28.05 | 65.25 | pct_or_count_small | PAR&gt;90 jrs au 31/12/2024 |
| s05bq01_2ab | 40 | 0.00 | 8.95 | 64.58 | 92.60 | pct_or_count_small | PAR&gt;90 jrs au 31/12/2024 |
| s05bq01_3ab | 33 | 0.00 | 8.00 | 34.31 | 71.21 | pct_or_count_small | PAR&gt;90 jrs au 31/12/2024 |
| s02bq01a_autre | 4 | 0.00 | 14.00 | 42.45 | 45.00 | pct_or_count_small | autre. Précisez |
| s05bq01_4ab | 69 | 0.00 | 6.57 | 26.51 | 72.76 | pct_or_count_small | PAR&gt;90 jrs au 31/12/2024 |
| s02aq01_3d | 95 | 0.00 | 0.00 | 4.50 | 7.00 | pct | II.A.1.3.D. Quel est le taux moyen annue |
| s02aq01_3d_autre | 24 | 0.00 | 0.00 | 0.00 | 0.00 | pct_or_count_small | II.A.1.3.D.autre. Précisez |

## 4. Regles de typage par convention de nom (heuristique)

- Variables se terminant par `aa`, `ab`, `ac`, `ad`, `ae`, `af` avec median > 1e6 : `fcfa` (montants par categorie de client).
- Variables `*_2b`, `*_3a`, `*_3b`, `*_3c`, `*_3d` dans le roster `typesProdDepots` : `pct` (taux de remuneration).
- Variables `s05bq01_*aa`, `*ab`, `*ac`, `*ba`, `*bb`, `*bc` : montants en FCFA.
- Variables `s01bq04*` : nombres de clients (count) ou montants (FCFA) selon suffixe.
- Variables `s02aq03_9a`, `s02aq03_9b` : encours credits (FCFA, median attendu > 1e7).

## 5. Insights pour le sanity check du parser

- Si une cellule Stata vaut `[1, 999]` alors que la variable est `fcfa` avec median > 1e6 : declencher la recherche du commentaire associe.
- Si une cellule `pct` est hors [0, 100] : suspect, requiert verification.
- Si un commentaire dit `"X milliards"` et la cellule = X (sans multiplicateur) : tres forte presomption de correction par x1e9.
- Le ratio `commentaire_value / stata_value` proche de 1e6 ou 1e9 = signature claire.
