# Structure du questionnaire QnrOffreSF

Extrait du PDF officiel `QnrOffreSF_EtudRefDemande_et_Offre_SF_Uemoa_BCEAO_SN_2.pdf` (144 pages, 11 sections, 29 sous-sections, 705 questions, 90 tableaux, 182 conditions d'activation, 34 règles de validation).

## Table des matières

1. [Convention de nommage](#convention-de-nommage)
2. [Section I — Présentation générale](#section-i)
3. [Section II — Banques / IMF / Poste / Trésor](#section-ii)
4. [Section III — Assurances](#section-iii)
5. [Section IV — Établissement de Monnaie Électronique (EME)](#section-iv)
6. [Section V — Qualité](#section-v)
7. [Section VI — Refinancements spécifiques IMF](#section-vi)
8. [Section VII — Transferts](#section-vii)
9. [Section VIII — Autres institutions financières](#section-viii)
10. [Section IX — Conclusion](#section-ix)
11. [Variables système Survey Solutions](#variables-systeme)

---

## Convention de nommage

Chaque question du questionnaire porte un identifiant de variable qui suit le schéma :

```
sXX{a|b|c…}qYY{_Z|__k|_autre}
```

- `sXX` : section principale (01 à 09)
- `a/b/c…` : sous-section (optionnel)
- `qYY` : numéro de question
- `_Z` : sous-partie lettrée (A, B, C…)
- `__k` : indice de choix multiple (`__1`, `__2`, …)
- `_autre` : champ libre associé à une modalité « Autre »

**Exemples :**
- `s01aq01` = Section I, sous-section A, question 1 (type d'institution)
- `s02aq02_1f` = Section II, sous-section A, question 2, sous-partie 1, lettre F
- `s01aq14__3` = choix multiple, modalité 3 cochée
- `s01aq14_autre` = texte saisi si « Autre » choisi en question 14

## Conditions d'activation (filtres)

Le PDF indique `E <condition>` sous chaque question conditionnelle.

**Condition la plus fréquente** : `E s01aq17==1` (consentement donné). Elle conditionne la quasi-totalité des questions après le consentement.

**Autres conditions** typiques :
- `E s01aq01==1` : apparaît uniquement pour les banques
- `E s01aq01==2` : uniquement pour les IMF
- `E IsAnswered(s02aq02_1e)` : texte « Autre » visible si la modalité E est renseignée
- `E s01aq25==1` : question de capital, visible si oui à la question précédente

**Règle de CQ** : un `NA` sur une question dont la condition d'activation n'est pas satisfaite n'est **pas** une incohérence. Toute règle de rejet doit inclure le filtre d'activation dans sa condition.

---

## Section I — Présentation générale <a id="section-i"></a>

6 sous-sections, 6 tableaux, 86 questions.

### I.A — Identification et structuration (`s01aq…`)

| ID | Libellé | Type | Filtre |
|---|---|---|---|
| `s01aq01` | Type d'institution | Choix unique (1-12) | — |
| `s01aq02` | Nom institution | Texte | — |
| `s01aq03` | Sigle | Texte | — |
| `s01aq04` | Adresse | Texte | E `s01aq17==1` |
| `s01aq05` | Site web | Texte | E `s01aq17==1` |
| `s01aq06` | Numéro téléphone | Numérique entier | E `s01aq17==1` ; V1 `(self/10000000).InList(33,75,76,77,78,79,70,88,99,30,36)` |
| `s01aq07` | Email | Texte | E `s01aq17==1` |
| `s01aq08` | Nombre de régions d'intervention | Numérique entier | E `s01aq17==1` |
| `s01aq09` | Zone d'intervention principale | Choix multiple (01 urbaine, 02 rurale) | E `s01aq17==1` |
| `s01aq10` | Vision | Texte | — |
| `s01aq11` | Mission | Texte | — |
| `s01aq12` | Objectifs | Texte | — |
| `s01aq13` | Secteur d'activité | Texte | — |
| `s01aq17` | **Consentement du répondant** | Choix unique (1 Oui, 2 Non) | — |
| `s01aq26a` | Capital total | Numérique décimal | E `s01aq25==1` |
| `s01aq26b` | Capital — Nationaux État | Numérique décimal | — |
| `s01aq26c` | Capital — Nationaux Privés | Numérique décimal | — |
| `s01aq26d` | Capital — Non nationaux État | Numérique décimal | — |
| `s01aq26e` | Capital — Non nationaux Privés | Numérique décimal | V1 `s01aq26a == s01aq26b+s01aq26c+s01aq26d+s01aq26e` |

**Tableau I.A.27 — Personnel** (roster sur catégorie : Cadre, Non cadre, <35 ans ×2) :
- `s01aq27aa` Homme, `s01aq27ab` Femme, `s01aq27ac` Total effectif
- `s01aq27ba` Nationaux, `s01aq27bb` Non nationaux
- Contrôles : `self <= 10000` sur toutes

### I.A.14 — Produits/services offerts (choix multiple à 12 modalités)

`s01aq14__1` Compte d'épargne, `s01aq14__2` Compte courant/chèque, `s01aq14__3` Crédit, `s01aq14__4` Assurance, `s01aq14__5` EME, `s01aq14__6` Transferts, `s01aq14__7` Capital-risque, `s01aq14__8` Crédit-bail, `s01aq14__9` Fonds de garantie, `s01aq14__10` Retraite, `s01aq14__11` Fonds nationaux, `s01aq14__12` Autre, `s01aq14_autre` précisez.

### I.B — Réseaux de distribution et clientèle (`s01bq…`)

Questions sur nombre d'agences, nombre de guichets, points de services mobiles, relations correspondants, nombre de clients (particuliers / entreprises / institutions), typologie clientèle.

---

## Section II — Banques / IMF / Poste / Trésor <a id="section-ii"></a>

20 sous-sections, 25 tableaux, **222 questions** (la plus dense).

### II.A — Offre de services

**II.A.1 Dépôts** (`s02aq01…`) — Questions préliminaires sur types de comptes offerts.

**II.A.2 Dépôts par catégorie** (`s02aq02_1a` à `s02aq02_1f`) :
- `_1a` Épargne, `_1b` Courant, `_1c` Terme, `_1d` Autre type 1, `_1e` Autre type 2, `_1f` TOTAL
- V1 : `s02aq02_1f == s02aq02_1a + s02aq02_1b + s02aq02_1c + s02aq02_1d + s02aq02_1e`

**II.A.2 Dépôts par région, genre, âge** (roster `s02aq02_2`, 4 niveaux : Région 1, 2, 3, Total) :
- `s02aq02_2a` Total dépôts, puis ventilation par genre (homme/femme) et âge (<18, 18-35, 35-60, >60)

**II.A.3 Crédits par secteur d'activité** (`s02aq03_XXa/b/c/d/e/f` en roster) — 2023 et 2024 séparément :
- V1 récurrent : `self > s02aq03_12a` etc. → les valeurs de 2024 doivent être > celles de 2023 (antériorité)

**II.A.3.1 à II.A.3.5 Crédits spécifiques** : rural, femmes, jeunes, PME.

### II.B — Données au bilan

Encours par catégorie, par unité administrative, nombre de détenteurs de comptes, productions nouvelles (par genre, âge, unité admin), motifs de rejet des crédits.

### II.C — Données hors bilan

Structure similaire à II.B mais pour les engagements hors bilan.

### II.D — Offre digitale

Questions sur banque en ligne, mobile banking, niveau de digitalisation, barrières.

---

## Section III — Assurances <a id="section-iii"></a>

14 sous-sections, 13 tableaux, 76 questions (`s03aq…` à `s03eq…`).

### III.A — Contrats d'assurance en cours

- **III.A.1** Contrats par segments de clientèle (particuliers, entreprises, institutions)
- **III.A.2** Contrats par unités administratives (rosters par région)
- **III.A.3** Encours par taille d'entreprise (TPE, PME, GE)
- **III.A.4** Répartition types de contrats par âge
- **III.A.5** Approbations et rejets
- **III.A.6** Motifs de rejet des contrats d'assurance

Types de contrats typiques : vie, IARD, santé, agricole, automobile, habitation.

### III.B — Offre digitale assurance

Niveau de digitalisation, barrières liées à la digitalisation.

---

## Section IV — Établissement de Monnaie Électronique (EME) <a id="section-iv"></a>

5 sous-sections, 8 tableaux, 40 questions (`s04aq…` à `s04dq…`).

- **IV.A** Répartition par segments de marché (clients, transactions, volumes)
- **IV.B** Transferts numériques (volumes entrants, sortants, par nature)
- **IV.C** — Qualité service EME
- **IV.D** Obstacles à l'accès/utilisation (choix multiple ordonné, max 3 réponses)

**Contrôle clé** : V1 `s04cq02a + s04cq02b == s04cq02c` (exclusifs + non exclusifs = total).

---

## Section V — Qualité : Banques, IMF, Poste, Trésor <a id="section-v"></a>

5 sous-sections, 12 tableaux, 77 questions (`s05aq…` à `s05cq…`).

- **V.A** Rapidité, transparence, protection
- **V.B** Qualité du portefeuille (PAR30, PAR90, taux de perte)
- **V.C** Respect de la réglementation, obstacles et difficultés

Beaucoup de questions sur des **pourcentages** (V1 `self >= 0 && self <= 100`).

---

## Section VI — Refinancements spécifiques IMF <a id="section-vi"></a>

Pas de sous-sections, 11 questions (`s06q…`). Visible uniquement si `s01aq01==2` (IMF).

---

## Section VII — Transferts <a id="section-vii"></a>

2 sous-sections, 8 tableaux, 48 questions (`s07aq…`, `s07bq…`).

- **VII.A** Volumes cumulés transferts au 31/12/2024 (nombre, montant, reçus/envoyés)
- **VII.B** Motifs des transferts (1. reçus, 2. envoyés)

---

## Section VIII — Autres institutions financières <a id="section-viii"></a>

7 sous-sections, 18 tableaux, 140 questions (`s08aq…` à `s08gq…`).

- **VIII.A** Intervenants commerciaux AMF-UEMOA (`s08aq…`)
- **VIII.B** Fonds de garantie (`s08bq…`)
- **VIII.C** Crédit-bail (`s08cq…`)
- **VIII.D** Fonds nationaux (`s08dq…`)
- **VIII.E** Caisses de retraites privé et public (`s08eq…`)
- **VIII.F** Entreprises de capital-risque et capital-investissement (`s08fq…`)
- **VIII.G** (autre sous-catégorie, voir PDF p. 140+)

Chaque sous-section n'est activée que pour le type d'institution correspondant (`s01aq01` entre 7 et 12).

---

## Section IX — Conclusion entretien <a id="section-ix"></a>

5 questions (`s09q…`) : durée, qualité de l'entretien, coordonnées complémentaires, date de relance.

---

## Variables système Survey Solutions <a id="variables-systeme"></a>

Présentes dans tous les fichiers exports Survey Solutions :

| Variable | Type | Contenu |
|---|---|---|
| `interview__id` | GUID | ID interne Survey Solutions |
| `interview__key` | String (XX-XX-XX-XX) | Clé lisible human |
| `interview__status` | Numérique (0-135) | Statut (voir `metadonnees_ss.md`) |
| `sssys_irnd` | Numérique | Random ID (pas utile en CQ) |
| `has__errors` | 0/1 | Flag Survey Solutions d'erreurs de validation |

**Dans les rosters** : `@rowcode` identifie la ligne (ex. `1` pour Région 1, `99` pour Total).

## Rosters à connaître

Les tableaux `%ROSTERTITLE%` génèrent des fichiers séparés ou des colonnes numérotées. Liste des principaux rosters à ne pas oublier :

- **Personnel** (`s01aq27`) : 4 catégories × (homme, femme, total) × (nationaux, non-nationaux) = matrice
- **Dépôts par catégorie** (`s02aq02_1`) : 6 rubriques (5 + total)
- **Dépôts par région** (`s02aq02_2`) : N régions + total
- **Crédits par secteur** (`s02aq03`) : ~12 secteurs × 2 années
- **Contrats assurance par segment** : 3-4 segments × types de contrats
- **EME transferts** : segments marché
