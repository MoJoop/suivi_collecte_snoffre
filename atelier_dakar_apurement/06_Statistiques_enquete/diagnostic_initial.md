# Diagnostic initial — Enquête BCEAO Offre Services Financiers Sénégal

- Dossier source: `d:\gdi_traitement\OffreServiceFinSN2_3_STATA_All_20260419T1615Z`
- Date de génération: 2026-04-19
- Mode lecture: pandas `read_stata(convert_categoricals=False)` — aucune modification des `.dta`.

## 1. Inventaire des fichiers

| Fichier | Lignes | Colonnes |
|---|---:|---:|
| assignment__actions.dta | 84 | 11 |
| categoriesClients.dta | 678 | 6 |
| categoriesComptes.dta | 678 | 6 |
| interview__actions.dta | 944 | 9 |
| interview__comments.dta | 2293 | 12 |
| interview__diagnostics.dta | 113 | 11 |
| interview__errors.dta | 64 | 9 |
| localites.dta | 512 | 17 |
| OffreServiceFinSN2.dta | 113 | 773 |
| s01aq27a.dta | 452 | 6 |
| s01bq01.dta | 460 | 123 |
| s01bq04.dta | 1695 | 22 |
| s02aq02_2.dta | 220 | 8 |
| s02aq03_01.dta | 440 | 6 |
| s02aq03_9_R.dta | 486 | 5 |
| s02bq01a.dta | 385 | 6 |
| s02bq01b.dta | 165 | 5 |
| s02bq01c.dta | 165 | 5 |
| s02bq02.dta | 220 | 5 |
| s02bq03.dta | 110 | 5 |
| s02bq04a.dta | 275 | 8 |
| s02bq04b.dta | 165 | 7 |
| s02bq04c.dta | 165 | 7 |
| s02bq04d.dta | 825 | 7 |
| s02cq01a.dta | 275 | 6 |
| s02cq01b.dta | 165 | 5 |
| s02cq01c.dta | 165 | 5 |
| s02cq02a.dta | 165 | 5 |
| s02cq03a.dta | 275 | 8 |
| s02cq03b.dta | 165 | 7 |
| s02cq03c.dta | 165 | 7 |
| s02cq03d.dta | 825 | 7 |
| s02dq05.dta | 550 | 12 |
| s02dq06a.dta | 330 | 8 |
| s03aq01_1.dta | 465 | 12 |
| s03aq02.dta | 465 | 3 |
| s03aq02a.dta | 6045 | 6 |
| s03aq03.dta | 155 | 6 |
| s03aq04.dta | 434 | 12 |
| s03aq05a.dta | 155 | 8 |
| s03aq05b.dta | 93 | 7 |
| s03aq05c.dta | 93 | 7 |
| s03aq05d.dta | 124 | 7 |
| s03cq01a.dta | 403 | 5 |
| s03cq01b.dta | 248 | 5 |
| s03dq01a.dta | 217 | 7 |
| s03dq01b.dta | 124 | 7 |
| s03eq01a.dta | 35 | 7 |
| s03eq01b.dta | 28 | 7 |
| s04aq01.dta | 42 | 8 |
| s04aq02.dta | 42 | 8 |
| s04aq06b.dta | 330 | 8 |
| s04aq06c.dta | 385 | 8 |
| s04bq01a.dta | 49 | 8 |
| s04bq01b.dta | 49 | 8 |
| s04cq01.dta | 28 | 10 |
| s04cq02.dta | 21 | 6 |
| s05bq01_1a.dta | 120 | 7 |
| s05bq01_1b.dta | 155 | 7 |
| s05bq01_2a.dta | 72 | 6 |
| s05bq01_2b.dta | 93 | 6 |
| s05bq01_3a.dta | 72 | 6 |
| s05bq01_3b.dta | 93 | 6 |
| s05bq01_4a.dta | 96 | 6 |
| s05bq01_4b.dta | 465 | 6 |
| s05bq01_5a_R.dta | 121 | 6 |
| s05bq01_5b_R.dta | 243 | 6 |
| s05cq02_4.dta | 385 | 7 |
| s05cq02_5.dta | 220 | 7 |
| s07aq01a.dta | 220 | 7 |
| s07aq01b.dta | 275 | 8 |
| s07aq01c.dta | 275 | 8 |
| s07aq01d.dta | 275 | 8 |
| s07bq01a.dta | 220 | 14 |
| s07bq02a.dta | 220 | 14 |
| s07bq02b.dta | 330 | 7 |
| s07bq02c.dta | 330 | 6 |
| s08aq02.dta | 112 | 8 |
| s08aq03.dta | 24 | 8 |
| s08aq04.dta | 120 | 5 |
| s08aq05.dta | 48 | 6 |
| s08aq06a.dta | 96 | 5 |
| s08aq06b.dta | 40 | 9 |
| s08aq07.dta | 48 | 5 |
| s08bq05_R.dta | 3 | 6 |
| s08bq06.dta | 12 | 8 |
| s08bq07.dta | 15 | 6 |
| s08cq05_R.dta | 0 | 5 |
| s08cq06.dta | 0 | 8 |
| s08cq07.dta | 0 | 7 |
| s08dq01.dta | 36 | 6 |
| s08dq02.dta | 24 | 8 |
| s08eq01.dta | 5 | 10 |
| s08eq02.dta | 7 | 10 |
| s08eq03.dta | 7 | 7 |
| typesProdDepots.dta | 181 | 10 |

## 2. Fichier principal `OffreServiceFinSN2.dta`

- **Interviews totales**: 113
- **Colonnes**: 773

### 2.1 Distribution par `interview__status`

| Valeur | Libellé | Effectif | % |
|---|---|---:|---:|
| 65 |  | 93 | 82.3 |
| 100 | RejectedBySupervisor | 20 | 17.7 |

### 2.2 Distribution par `s01aq01` (type institution)

| Valeur | Libellé | Effectif | % |
|---|---|---:|---:|
| 5 | Assurance | 31 | 27.4 |
| 1 | Banque | 30 | 26.5 |
| 2 | IMF | 24 | 21.2 |
| 7 | Autre_7 | 8 | 7.1 |
| 6 | EME | 7 | 6.2 |
| 10 | Autre_10 | 6 | 5.3 |
| 8 | Autre_8 | 3 | 2.7 |
| 12 | Autre_12 | 2 | 1.8 |
| 3 | Poste | 1 | 0.9 |
| 11 | Autre_11 | 1 | 0.9 |

### 2.3 Distribution par `s01aq17` (consentement)

| Valeur | Libellé | Effectif | % |
|---|---|---:|---:|
| 1 |  | 113 | 100.0 |

### 2.4 Top 20 des `responsible`

_Colonne `responsible` absente._

### 2.5 Régions (`s01bq01__id`)

_Colonne `s01bq01__id` absente du fichier principal._

### 2.6 Doublons sur nom institution (`s01aq02`) et sigle (`s01aq03`)

- `s01aq02`: 8 lignes impliquées dans un doublon sur 113 valeurs non vides (4 valeurs dupliquées distinctes).
  - Top 10 valeurs dupliquées:

  | Valeur normalisée | Occurrences |
  |---|---:|
  | IMPAXIS SECURITIES | 2 |
  | BAOBAB SA | 2 |
  | EVEREST FINANCE | 2 |
  | ASKIA ASSURANCES | 2 |

- `s01aq03`: 10 lignes impliquées dans un doublon sur 113 valeurs non vides (5 valeurs dupliquées distinctes).
  - Top 10 valeurs dupliquées:

  | Valeur normalisée | Occurrences |
  |---|---:|
  | BGFIBANK | 2 |
  | CBAO | 2 |
  | BAOBAB | 2 |
  | ALIOS | 2 |
  | ASKIA ASSURANCES | 2 |


## 3. `interview__diagnostics.dta`

- Lignes: 113, colonnes: 11

### 3.3 Top 10 `responsible` par charge (nb interviews)

| responsible | Nb |
|---|---:|
| pape_mar | 28 |
| ndey_dome | 25 |
| ngone | 11 |
| cheikhouna | 11 |
| amadou_ba | 10 |
| tedy | 7 |
| souadou | 7 |
| omar | 6 |
| gdi_1 | 4 |
| gdi_2 | 3 |

## 4. `interview__comments.dta`

- Total commentaires: **2293**
- Interviews commentées: **97**

### 4.1 Top 20 variables les plus commentées (variable)

| Variable | Nb commentaires |
|---|---:|
| s02aq03_9b | 113 |
| s02aq03_9a | 104 |
| s05bq01_5aa | 73 |
| s05bq01_5ac | 70 |
| s02aq01_2a | 66 |
| s05bq01_4aa | 64 |
| s09q02a | 61 |
| s05bq01_5ba | 61 |
| s09q02b | 57 |
| s05bq01_1aa | 56 |
| s05bq01_4ac | 56 |
| s05bq01_1ac | 54 |
| @@Completed | 42 |
| s05bq01_2aa | 41 |
| s05bq01_4ba | 40 |
| s05bq01_2ac | 33 |
| s03aq02b | 27 |
| s05bq01_1ba | 26 |
| s02cq03dc | 26 |
| s01bq03aa | 23 |

### 4.2 Distribution par `role`

| Valeur | Libellé | Effectif | % |
|---|---|---:|---:|
| 1 | Interviewer | 2293 | 100.0 |

## 5. `interview__errors.dta`

- Total entrées: **64**
- Interviews affectées: **16**

### 5.1 Top 15 variables en erreur (variable)

| Variable | Nb erreurs |
|---|---:|
| s02aq02_1f | 8 |
| s02aq03_13e | 7 |
| s02aq03_13f | 6 |
| s02aq03_13b | 5 |
| s02aq03_13c | 5 |
| s02aq03_13d | 5 |
| s01aq26e | 4 |
| s02aq03_13a | 3 |
| s02aq03_23a | 3 |
| s02aq03_23b | 3 |
| s02aq03_23c | 3 |
| s02aq03_23d | 3 |
| s02aq03_18a | 3 |
| s02aq03_18c | 3 |
| s02aq03_18d | 2 |

### 5.2 Distribution par `type` (error/warning)

| Valeur | Libellé | Effectif | % |
|---|---|---:|---:|
| 2 |  | 64 | 100.0 |

## 6. Taux de remplissage par fichier roster (`sXXqYY.dta`)

Calcul: pour chaque variable (hors identifiants système), taux = (nb non-manquants non-vides) / nb lignes. On reporte la **médiane** des taux des variables du fichier et le **nombre de variables sous 30 %**.

| Fichier | Lignes | Cols métier | Médiane TR (%) | N vars < 30 % | Min TR | Max TR |
|---|---:|---:|---:|---:|---:|---:|
| s01aq27a.dta | 452 | 3 | 85.6 | 0 | 85.6 | 85.6 |
| s01bq01.dta | 460 | 120 | 95.4 | 59 | 0.0 | 100.0 |
| s01bq04.dta | 1695 | 19 | 65.0 | 0 | 62.9 | 67.2 |
| s02aq02_2.dta | 220 | 5 | 66.4 | 0 | 63.6 | 70.0 |
| s02aq03_01.dta | 440 | 3 | 71.6 | 0 | 69.8 | 100.0 |
| s02aq03_9_R.dta | 486 | 2 | 90.0 | 0 | 88.1 | 92.0 |
| s02bq01a.dta | 385 | 3 | 67.0 | 0 | 66.5 | 100.0 |
| s02bq01b.dta | 165 | 2 | 70.9 | 0 | 70.9 | 70.9 |
| s02bq01c.dta | 165 | 2 | 58.8 | 0 | 58.8 | 58.8 |
| s02bq02.dta | 220 | 2 | 67.7 | 0 | 67.7 | 67.7 |
| s02bq03.dta | 110 | 2 | 72.3 | 0 | 70.9 | 73.6 |
| s02bq04a.dta | 275 | 5 | 60.0 | 0 | 54.2 | 100.0 |
| s02bq04b.dta | 165 | 4 | 63.0 | 0 | 58.2 | 66.1 |
| s02bq04c.dta | 165 | 4 | 56.4 | 0 | 54.5 | 58.2 |
| s02bq04d.dta | 825 | 4 | 53.9 | 0 | 52.4 | 55.4 |
| s02cq01a.dta | 275 | 3 | 63.3 | 0 | 61.8 | 100.0 |
| s02cq01b.dta | 165 | 2 | 62.4 | 0 | 61.8 | 63.0 |
| s02cq01c.dta | 165 | 2 | 58.2 | 0 | 57.6 | 58.8 |
| s02cq02a.dta | 165 | 2 | 59.7 | 0 | 58.8 | 60.6 |
| s02cq03a.dta | 275 | 5 | 57.1 | 0 | 54.2 | 100.0 |
| s02cq03b.dta | 165 | 4 | 53.3 | 0 | 51.5 | 55.2 |
| s02cq03c.dta | 165 | 4 | 51.5 | 0 | 50.9 | 52.1 |
| s02cq03d.dta | 825 | 4 | 56.4 | 0 | 55.4 | 57.6 |
| s02dq05.dta | 550 | 9 | 60.9 | 0 | 60.0 | 100.0 |
| s02dq06a.dta | 330 | 5 | 53.3 | 0 | 53.0 | 100.0 |
| s03aq01_1.dta | 465 | 9 | 65.8 | 0 | 64.5 | 100.0 |
| s03aq02.dta | 465 | 0 | - | - | - | - |
| s03aq02a.dta | 6045 | 2 | 82.5 | 0 | 65.1 | 100.0 |
| s03aq03.dta | 155 | 3 | 59.4 | 0 | 59.4 | 100.0 |
| s03aq04.dta | 434 | 9 | 60.1 | 0 | 59.9 | 100.0 |
| s03aq05a.dta | 155 | 5 | 56.1 | 0 | 55.5 | 100.0 |
| s03aq05b.dta | 93 | 4 | 54.8 | 0 | 51.6 | 54.8 |
| s03aq05c.dta | 93 | 4 | 51.6 | 0 | 51.6 | 51.6 |
| s03aq05d.dta | 124 | 4 | 58.9 | 0 | 58.9 | 58.9 |
| s03cq01a.dta | 403 | 2 | 82.3 | 0 | 64.5 | 100.0 |
| s03cq01b.dta | 248 | 2 | 81.2 | 0 | 62.5 | 100.0 |
| s03dq01a.dta | 217 | 4 | 60.8 | 0 | 60.8 | 100.0 |
| s03dq01b.dta | 124 | 4 | 58.9 | 0 | 58.9 | 100.0 |
| s03eq01a.dta | 35 | 4 | 71.4 | 0 | 71.4 | 100.0 |
| s03eq01b.dta | 28 | 4 | 60.7 | 0 | 60.7 | 100.0 |
| s04aq01.dta | 42 | 5 | 57.1 | 0 | 57.1 | 100.0 |
| s04aq02.dta | 42 | 5 | 57.1 | 0 | 57.1 | 100.0 |
| s04aq06b.dta | 330 | 5 | 53.6 | 0 | 53.6 | 100.0 |
| s04aq06c.dta | 385 | 5 | 59.5 | 0 | 59.5 | 100.0 |
| s04bq01a.dta | 49 | 5 | 63.3 | 0 | 63.3 | 100.0 |
| s04bq01b.dta | 49 | 5 | 63.3 | 0 | 63.3 | 100.0 |
| s04cq01.dta | 28 | 7 | 57.1 | 0 | 57.1 | 100.0 |
| s04cq02.dta | 21 | 3 | 61.9 | 0 | 61.9 | 61.9 |
| s05bq01_1a.dta | 120 | 4 | 69.2 | 0 | 68.3 | 100.0 |
| s05bq01_1b.dta | 155 | 4 | 56.5 | 0 | 54.2 | 100.0 |
| s05bq01_2a.dta | 72 | 3 | 59.7 | 0 | 59.7 | 59.7 |
| s05bq01_2b.dta | 93 | 3 | 54.8 | 0 | 53.8 | 55.9 |
| s05bq01_3a.dta | 72 | 3 | 54.2 | 0 | 54.2 | 54.2 |
| s05bq01_3b.dta | 93 | 3 | 58.1 | 0 | 54.8 | 58.1 |
| s05bq01_4a.dta | 96 | 3 | 72.9 | 0 | 71.9 | 72.9 |
| s05bq01_4b.dta | 465 | 3 | 55.3 | 0 | 52.0 | 56.1 |
| s05bq01_5a_R.dta | 121 | 3 | 96.7 | 0 | 96.7 | 96.7 |
| s05bq01_5b_R.dta | 243 | 3 | 89.7 | 0 | 78.6 | 91.4 |
| s05cq02_4.dta | 385 | 4 | 57.3 | 0 | 57.1 | 100.0 |
| s05cq02_5.dta | 220 | 4 | 55.9 | 0 | 55.9 | 100.0 |
| s07aq01a.dta | 220 | 4 | 67.7 | 0 | 67.7 | 67.7 |
| s07aq01b.dta | 275 | 5 | 64.0 | 0 | 61.5 | 100.0 |
| s07aq01c.dta | 275 | 5 | 63.3 | 0 | 60.7 | 100.0 |
| s07aq01d.dta | 275 | 5 | 63.6 | 0 | 61.5 | 100.0 |
| s07bq01a.dta | 220 | 11 | 63.6 | 0 | 62.3 | 100.0 |
| s07bq02a.dta | 220 | 11 | 64.1 | 0 | 61.8 | 100.0 |
| s07bq02b.dta | 330 | 4 | 68.8 | 0 | 68.5 | 69.1 |
| s07bq02c.dta | 330 | 3 | 67.0 | 0 | 64.8 | 67.0 |
| s08aq02.dta | 112 | 5 | 39.3 | 0 | 37.5 | 40.2 |
| s08aq03.dta | 24 | 5 | 45.8 | 0 | 37.5 | 50.0 |
| s08aq04.dta | 120 | 2 | 37.5 | 0 | 37.5 | 37.5 |
| s08aq05.dta | 48 | 3 | 54.2 | 0 | 54.2 | 100.0 |
| s08aq06a.dta | 96 | 2 | 43.8 | 0 | 42.7 | 44.8 |
| s08aq06b.dta | 40 | 6 | 45.0 | 0 | 37.5 | 100.0 |
| s08aq07.dta | 48 | 2 | 41.7 | 0 | 41.7 | 41.7 |
| s08bq05_R.dta | 3 | 3 | 100.0 | 0 | 100.0 | 100.0 |
| s08bq06.dta | 12 | 5 | 50.0 | 0 | 50.0 | 100.0 |
| s08bq07.dta | 15 | 3 | 33.3 | 0 | 33.3 | 66.7 |
| s08cq05_R.dta | 0 | 2 | 0.0 | 2 | 0.0 | 0.0 |
| s08cq06.dta | 0 | 5 | 0.0 | 5 | 0.0 | 0.0 |
| s08cq07.dta | 0 | 4 | 0.0 | 4 | 0.0 | 0.0 |
| s08dq01.dta | 36 | 3 | 66.7 | 0 | 66.7 | 100.0 |
| s08dq02.dta | 24 | 5 | 62.5 | 0 | 50.0 | 83.3 |
| s08eq01.dta | 5 | 7 | 100.0 | 0 | 100.0 | 100.0 |
| s08eq02.dta | 7 | 7 | 100.0 | 0 | 100.0 | 100.0 |
| s08eq03.dta | 7 | 4 | 100.0 | 0 | 100.0 | 100.0 |

## 7. Aperçu des variables clés du fichier principal

### 7.1 Variables simples

| Variable | Type | Taux remplissage (%) | Résumé |
|---|---|---:|---|
| s01aq01 | catégoriel | 100.0 | 5=Assurance: 31; 1=Banque: 30; 2=IMF: 24; 7=Autre_7: 8; 6=EME: 7 |
| s01aq02 | texte | 100.0 | top5: IMPAXIS SECURITIES (2); BAOBAB SA (2); EVEREST FINANCE (2); ASKIA ASSURANCES (2); Banque Régionale de Marchés (1) |
| s01aq17 | catégoriel | 100.0 | 1: 113 |
| s01aq08 | catégoriel | 99.1 | 1: 37; 14: 24; 3: 12; 2: 7; 8: 6 |

### 7.2 Personnel (`s01aq26*`, `s01aq27*`)

| Variable | Taux remplissage (%) | Min | Médiane | Max |
|---|---:|---:|---:|---:|
| s01aq26a | 85.0 | 20000 | 3000000000 | 106821800000 |
| s01aq26b | 74.3 | 0 | 0 | 67586152860 |
| s01aq26c | 78.8 | 0 | 224594000 | 27000000000 |
| s01aq26d | 74.3 | 0 | 0 | 62000000000 |
| s01aq26e | 77.0 | 0 | 0 | 105268300000 |
| s01aq27ba | 89.4 | 0 | 33 | 3143 |
| s01aq27bb | 87.6 | 0 | 1 | 99 |

### 7.3 Total dépôts (`s02aq02_1a` à `s02aq02_1f`)

| Variable | Taux remplissage (%) | Min | Médiane | Max | Nb >0 |
|---|---:|---:|---:|---:|---:|
| s02aq02_1a | 38.9 | 0 | 1,440,099,736.50 | 483193193353 | 38 |
| s02aq02_1b | 36.3 | 0 | 267446533 | 310611076480 | 29 |
| s02aq02_1c | 32.7 | 0 | 0 | 21123253920 | 9 |
| s02aq02_1d | 35.4 | 0 | 0 | 461132289325 | 19 |
| s02aq02_1e | 32.7 | 0 | 0 | 305260203241 | 17 |
| s02aq02_1f | 37.2 | 0 | 3,266,367,466.50 | 1345464398755 | 38 |

## 8. Alertes à faire remonter immédiatement

- **Doublons nom institution (`s01aq02`)**: 8 lignes impliquées / 109 valeurs uniques. Top: IMPAXIS SECURITIES, BAOBAB SA, EVEREST FINANCE, ASKIA ASSURANCES
- **Doublons sigle institution (`s01aq03`)**: 10 lignes impliquées / 108 valeurs uniques. Top: BGFIBANK, CBAO, BAOBAB, ALIOS, ASKIA ASSURANCES
- **20 interviews rejetées** (statut 100/125) à traiter.
- **11 banques** (s01aq01=1) avec **aucune donnée dépôts** (s02aq02_1a–f) sur 30 banques.

