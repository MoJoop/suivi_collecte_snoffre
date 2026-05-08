# Plan d'attaque — Gestion des 391 incohérences + unités de saisie

Document opérationnel pour traiter l'ensemble des anomalies détectées par le moteur CQ et aboutir à une base apurée prête pour les indicateurs BCEAO.

## 0. Constat de départ

### Inventaire des anomalies

| Catégorie | Source | Cas | Fichier |
|---|---|---:|---|
| **Incohérences de règles** | `Python/verifier_coherences.py` | **391** | `Dataout/incoherences.csv` |
| **Unités de saisie ambiguës** | `Python/detecter_unites.py` | **48** commentaires → **655** lignes à valider | `Dataout/unites_a_corriger.csv` |
| **Erreurs V1 Survey Solutions** | `interview__errors.dta` | **64** sur 16 interviews | variable `s02aq02_1f` dominante |
| **Interviews rejetées** | `interview__status == 100` | **20** | à réintégrer après correction |

### Typologie des erreurs par priorité

1. **Bloquantes à coup sûr (211 cas)** — sommes, doublons, régions > 14, banques/IMF à 0 dépôt : **doivent être corrigées avant tout calcul**.
2. **Importantes (86 cas)** — aberrations métier, outliers z-score, cohérence type/section : à juger cas par cas.
3. **Avertissements (141 cas)** — décroissance 2024<2023, outliers IQR, interviews sans commentaire : documenter avant de clore.
4. **Unités (655 lignes)** — transversal, priorité haute car fausse tous les montants.

---

## 1. Workflow en 5 étapes

```
  ┌───────────────────────────┐
  │ 1. TRIAGE (automatique)   │  déjà fait → incoherences.csv + unites.csv
  └────────────┬──────────────┘
               ▼
  ┌───────────────────────────┐
  │ 2. VALIDATION HUMAINE     │  Excel "decision_humaine" + "coef_valide"
  │    par règle et par       │  Vous + Superviseurs
  │    interview              │
  └────────────┬──────────────┘
               ▼
  ┌───────────────────────────┐
  │ 3. CATÉGORISATION         │  auto-corrigeable / retour terrain /
  │                           │  documenté / rejet
  └────────────┬──────────────┘
               ▼
  ┌───────────────────────────┐
  │ 4. APPLICATION            │  appliquer_corrections.py
  │    (nouvelle base)        │  → Dataout/base_corrigee_v<N>/
  └────────────┬──────────────┘
               ▼
  ┌───────────────────────────┐
  │ 5. BOUCLE DE VALIDATION   │  relancer verifier_coherences.py
  │                           │  sur la base corrigée, comparer
  └───────────────────────────┘
```

---

## 2. Étape 1 — Triage (déjà fait)

### Livrables déjà produits

- [Dataout/incoherences.csv](Dataout/incoherences.csv) : 391 lignes, 17 colonnes.
- [Dataout/incoherences_priorite_haute.csv](Dataout/incoherences_priorite_haute.csv) : 360 cas sans commentaire enquêteur.
- [Dataout/incoherences_priorite_basse.csv](Dataout/incoherences_priorite_basse.csv) : 31 cas déjà documentés.
- [Rapports/Retour_terrain/incoherences_*.xlsx](Rapports/Retour_terrain/) : tableau de bord 14 onglets.
- [Rapports/Retour_terrain/retour_*.docx](Rapports/Retour_terrain/) : 11 Word, un par responsable.
- [Dataout/unites_a_corriger.csv](Dataout/unites_a_corriger.csv) : 655 lignes (interview × variable).
- [Rapports/Retour_terrain/unites_a_corriger_*.xlsx](Rapports/Retour_terrain/) : à remplir colonnes `decision_humaine` + `coef_valide`.

---

## 3. Étape 2 — Validation humaine

### Pour les 391 incohérences (par règle)

Chaque règle fait l'objet d'une **revue globale** avant de traiter les cas individuels. Cela évite de corriger à la main 100 cas d'une règle mal paramétrée.

| Règle | Cas | Question à trancher |
|---|---:|---|
| **RG03** | 100 | Le total catégorie clients (`s01bq03ca`) **doit-il** = H + F ? Ou c'est un total de personnes et H/F est une sous-ventilation partielle ? |
| **RG03b** | 56 | La ventilation H/F est-elle obligatoire quand le total est renseigné ? Ou tolérée si `NA` ? |
| **RG30** | 75 | Décroissance 2024 < 2023 — gravité à maintenir à AVT (avertissement) ? Ou IMP ? |
| **RG41** | 61 | La « signature de section » (ex: `s02aq02_1f` pour les banques) est-elle un bon proxy ? Vaut-il mieux regarder plusieurs variables ? |
| **RG51** | 21 | Outliers IQR — seuil coef 1.5 trop strict ? Passer à 2 ou 3 ? |
| **RG65** | 18 | Les 9 doublons (IMPAXIS, BAOBAB, EVEREST, ASKIA, BGFIBANK, CBAO, BAOBAB sigle, ALIOS) — à fusionner ou à supprimer ? |
| **RG60** | 17 | Banque/IMF à 0 dépôt — vraiment improbable ou admissible (ex: institution en démarrage) ? |
| **RG71** | 16 | Absence totale de commentaire enquêteur — gravité AVT suffisante ? |
| **RG62** | 15 | Personnel total ≠ H+F : quelle tolérance d'arrondi (0, 1, 5) ? |
| **RG01** | 4 | Capital total ≠ Σ composantes — écart toléré ? |
| **RG61** | 4 | Capital déclaré sans répartition — BLQ ou IMP ? |
| **RG50** | 3 | Z-score > 3 — seuil OK ? |
| **RG63** | 1 | 1 institution > 14 régions — correction directe ou rejet interview ? |

**Action** : je produis un fichier `Rapports/Retour_terrain/revue_regles.xlsx` avec un résumé par règle + une colonne « decision » à remplir (KEEP / ADJUST / DROP / RECLASSIFY).

### Pour les 655 cas d'unités

Excel `unites_a_corriger_*.xlsx` — 3 onglets :

1. **Synthèse** : agrégat par (variable, unité détectée).
2. **À valider** : une ligne par (interview, roster ligne, variable). Colonnes **à remplir** :
   - `decision_humaine` : {`brute_ok`, `corriger`, `ignorer`, `retour_terrain`}
   - `coef_valide` : {1, 1000, 1000000, 1000000000}
3. **Commentaires sans valeur** : commentaires mentionnant une unité mais sans valeur associée (diagnostic).

**Priorité** : commencer par les **4 variables les plus touchées**, par ordre d'impact monétaire :

| Variable | Lignes | Impact |
|---|---:|---|
| `s02aq03_9a` (Total crédits 2023) | 348 (340 milliard + 8 million) | Fausse les crédits totaux et tous les croisements par secteur |
| `s02aq03_9b` (Total crédits 2024) | 273 (265 milliard + 8 million) | Idem 2024 |
| `s05bq01_5ba` (Portefeuille par secteur) | 21 | Fausse le PAR |
| `s02bq02b` (Encours 2024) | 4 | Portefeuille |

**Règle de priorité** : si une variable est mentionnée à **plus de 50 %** dans une unité donnée, alors **toute la variable** est probablement en cette unité. Sinon, traitement ligne par ligne.

---

## 4. Étape 3 — Catégorisation corrective

Chaque incohérence est classée dans l'une des 4 catégories :

| Catégorie | Code | Traitement |
|---|---|---|
| **Auto-corrigeable** | AC | Pattern d'erreur mécanique (unité, arrondi, virgule/point, 0 initial) → corrigé par script |
| **Retour terrain** | RT | Valeur à revérifier avec l'enquêteur / l'institution |
| **Documenté** | DC | Déjà expliquée par commentaire ou note — on garde la valeur et on ajoute une note dans la base |
| **Rejet** | RJ | Doublon de saisie ou interview à écarter complètement |

**Mapping proposé par règle** :

| Règle | AC possible | RT typique | DC si | RJ si |
|---|---|---|---|---|
| RG01 capital ≠ Σ | écart < 5 % (arrondi) | écart > 5 % | commentaire explique | — |
| RG02 dépôts ≠ Σ | écart < 5 % | écart > 5 % | commentaire | — |
| RG03 clients ≠ H+F | H+F > total : saisie 3e catégorie? | toujours si total>0 et H/F=0 | — | — |
| RG04 EME | écart == 0 ou coquille | sinon | — | — |
| RG20 effectif > 10k | si > 100k alors unité M | — | Poste avec 3 557 | — |
| RG21 tél | saisie à reformuler (95, etc.) | — | étranger = intl. | — |
| RG30 2024 < 2023 | — | toujours | commentaire « nettoyage portefeuille » | — |
| RG41 type/section | — | banque sans dépôts = terrain | — | — |
| RG50 z-score | si unité | — | confirmée | — |
| RG51 IQR | si unité | — | — | — |
| RG60 0 dépôts | si unité cachée | — | institution nouvelle | — |
| RG61 capital vide | — | toujours | — | — |
| RG62 personnel | ≤ 5 d'écart | > 5 | — | — |
| RG63 régions > 14 | saisie → régions couvertes | — | — | — |
| RG65 doublons | — | à fusionner / choisir le meilleur | — | une des 2 |
| RG71 0 comments | — | — | toujours (pas de correction) | — |

---

## 5. Étape 4 — Application des corrections (infrastructure)

### Nouveau script `Python/appliquer_corrections.py`

Principes :
- **Immutabilité** : les `.dta` originaux ne sont **jamais** modifiés.
- **Version** : chaque run écrit `Dataout/base_corrigee_v<N>/` avec les `.dta` corrigés + un journal `corrections_log.csv`.
- **Traçabilité** : chaque cellule modifiée est tracée (interview__key, variable, ancienne valeur, nouvelle valeur, règle, date, auteur).
- **Reproductibilité** : le script lit un fichier CSV de corrections validées et peut être rejoué à l'identique.

### Format du CSV de corrections

```csv
interview__key,variable,fichier_source,ancienne_valeur,nouvelle_valeur,source_correction,commentaire
10-67-43-00,s02aq03_9a,s02aq03_9_R.dta,2966533115,2966533115000,unite_x1000,"Comment enquêteur indiquait millions"
32-98-46-31,s02aq03_9b,s02aq03_9_R.dta,13502078575,13502078575000000,unite_x1000000,"Comment indique milliards; valeur brute implausible"
07-05-13-85,s01bq03ca,categoriesClients.dta,727,690,rg03_ventilation_conforme,"H+F = 690, correction total"
```

### Cycle de vie

1. Utilisateur valide le Excel → exporte en `corrections_<date>.csv`.
2. `appliquer_corrections.py --input corrections_<date>.csv --output base_corrigee_v1/`.
3. Le script :
   - Copie les `.dta` originaux dans `base_corrigee_v1/`.
   - Applique les modifications ligne par ligne.
   - Produit `corrections_log.csv` (audit).
   - Produit `corrections_diff.md` (résumé lisible).
4. Lance automatiquement `verifier_coherences.py` sur `base_corrigee_v1/`.
5. Compare `incoherences.csv` v0 vs v1 → **delta** des anomalies résolues.

---

## 6. Étape 5 — Boucle de validation

Chaque itération (v1, v2, v3…) produit un rapport de progression :

| Itération | Incohérences | Dont BLQ | Dont résolues | Dont nouvelles |
|---|---:|---:|---:|---:|
| v0 (baseline) | 391 | 211 | — | — |
| v1 (après unités + doublons) | 200 ?? | 30 ?? | 170 ?? | 9 (effet de bord) |
| v2 (après RG62/RG03) | 100 | 10 | 100 | 10 |
| v3 (final) | ~20 | 0 | 90 | 10 |

**Critère d'arrêt** : 0 incohérence BLQ non documentée → base validée, passage aux indicateurs + rapports.

---

## 7. Ordre d'exécution proposé (prochaine étape)

### Semaine 1 — Fondations

1. **Jour 1 (aujourd'hui)** :
   - [x] Détecteur d'unités produit
   - [x] Plan d'attaque rédigé
   - [ ] Vous validez ce plan et commencez le remplissage de `unites_a_corriger.xlsx`

2. **Jour 2-3** :
   - Je construis `appliquer_corrections.py` + tests sur un sous-ensemble
   - Je construis `Python/revue_regles.py` qui produit l'Excel de décision par règle

3. **Jour 4** :
   - Batch 1 : unités validées → application → base_corrigee_v1
   - Relance du moteur → nouveau rapport

### Semaine 2 — Itérations

4. Batch 2 : doublons (RG65, ~9 paires) → fusion / suppression
5. Batch 3 : sommes (RG01, RG02, RG62) auto-corrigeables
6. Batch 4 : cas restants retour terrain

### Semaine 3 — Validation finale + indicateurs

7. Relance `calculer_indicateurs.py` sur base_corrigee_vN
8. Comparaison avant/après (impact apurement)
9. Phase 7 : rapports analytiques Word

---

## 8. Décisions qui m'ont manquées

Pour finaliser :

1. **Responsable de la validation** : c'est vous ? une équipe CQ ? les superviseurs eux-mêmes pour leurs interviews ?
2. **Format de retour des enquêteurs** : Word marqué, Excel, ou reconnexion Survey Solutions (code SuSo à renvoyer) ?
3. **Tolérance** : écart acceptable sur les sommes (0 FCFA ? 1 FCFA ? 0,1 % ?).
4. **Doublons** : fusion automatique des valeurs (max, moy) ou choix manuel ?
5. **Unités ambiguës** : si le commentaire dit « millions » mais la valeur brute est déjà plausible, on fait confiance à la valeur brute (défaut actuel) ou on force la conversion ?

Dès que vous cadrez ces 5 points, j'enchaîne l'infrastructure complète.
