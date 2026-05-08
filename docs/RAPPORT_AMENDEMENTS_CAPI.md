# Rapport — Amendements à apporter au questionnaire CAPI

**Étude** : Référence sur la demande de services financiers dans l'UEMOA — Enquête sur l'Offre (Sénégal)
**Auteur** : Adama TIENDREBEOGO, Expert Statisticien
**Date** : 2026-05-01
**Source** : Apurement automatique de `interview__comments.dta` (2 610 commentaires sur 122 institutions)

---

## 1. Constat — pourquoi des amendements sont nécessaires

Le questionnaire Survey Solutions imposait des contraintes de saisie qui ont conduit les enquêteurs à **contourner l'application** en mettant les vraies valeurs dans le champ **commentaire** plutôt que dans la cellule de réponse. La base `interview__comments.dta` contient ainsi **2 610 commentaires**, dont **~17 % portent une valeur numérique exploitable** qui devait normalement aller dans la cellule.

Sans intégration de ces commentaires, des indicateurs critiques (encours de crédit par secteur, taux de rémunération, qualité de portefeuille) sont **massivement sous-estimés**.

---

## 2. Variables qui posent problème — diagnostic chiffré

### 2.1 Top 10 variables impactées

| Rang | Variable | Section | Label | n_comments | Type de problème |
|---:|---|---|---|---:|---|
| 1 | `s02aq03_9b` | II.A.3.9 | Encours crédit 2024 / secteur | **152** | Plafond CAPI (milliards saisis hors champ) |
| 2 | `s02aq03_9a` | II.A.3.9 | Encours crédit 2023 / secteur | **143** | Plafond CAPI |
| 3 | `s05bq01_5ba` | V.B.1.5 | Créances saines au 31/12/2024 | **109** | Format % vs FCFA hybride |
| 4 | `s02aq01_2a` | II.A.1.2.A | Durée des produits de dépôts (catégorielle) | **75** | "Pas de durée" non prévu |
| 5 | `s05bq01_5aa` | V.B.1.5 | PAR > 30 jours au 31/12/2024 | **73** | Format % vs FCFA |
| 6 | `s05bq01_5ac` | V.B.1.5 | PAR > 180 jours au 31/12/2024 | **70** | Format % vs FCFA |
| 7 | `s09q02a` | IX.2 | (non labellisé) | **68** | Variable hors roster |
| 8 | `s05bq01_4aa` | V.B.1.4 | Qualité portefeuille / âge | **64** | Format % vs FCFA |
| 9 | `s09q02b` | IX.2 | (non labellisé) | **62** | Variable hors roster |
| 10 | `s05bq01_4ba` | V.B.1.4 | Qualité portefeuille / région | **57** | Format % vs FCFA |

### 2.2 Distribution par catégorie de problème

| Catégorie | n | % | Diagnostic |
|---|---:|---:|---|
| **Valeurs en milliards** (`"26,836 milliards"`) | 95 | 3.6 % | Plafond de saisie CAPI atteint |
| **Valeurs brutes longues** (`"5324799392"`) | 347 | 13.3 % | Champ trop court, contournement |
| **Taux %** (`"2,7%"`, `"5,31%"`) | 229 | 8.8 % | Var. mixte FCFA/% non distinguée par CAPI |
| **Non-disponible** (`"non disponible"`, `"ND"`) | 221 | 8.5 % | Pas de bouton "ND" / "refus" |
| **Non-applicable** (`"il n'y a pas de durée"`) | 7 | 0.3 % | Modalité "sans objet" manquante |
| **Plages** (`"entre 1,5% et 2,75%"`) | 15 | 0.6 % | Pas de saisie d'intervalle |
| **Annotations qualitatives** | 499 | 19.1 % | Information de contexte |
| **Autres / non parsable** | 1 197 | 45.8 % | Bruit (souvent vide ou hors-sujet) |

---

## 3. Solutions techniques apportées

### 3.1 Pipeline d'apurement automatique (livré)

```
DonneesProvisoires/                  ──┐
  <roster>.dta                         │
                                       ├──► [Python : parser regex + NLP]
DonneesProvisoires/                    │     │
  interview__comments.dta  ────────────┘     ▼
                                      corrections.csv  (529 cas auto)
                                      review_manuel.csv (599 cas à valider)
                                             │
                                             ▼
                                      [Stata : do/comment_dta.do]
                                             │
                                             ▼
                                      DonneesProvisoires_apuree/   (96 .dta)
                                      Log/corrections_applied_*.log (audit)
```

| Composant | Rôle | Localisation |
|---|---|---|
| `tools/profile_magnitudes.py` | Cartographie des ordres de grandeur attendus | 94 vars profilées |
| `tools/parse_comments.py` | Classifie chaque commentaire avec scoring de confidence | 11 patterns regex |
| `tools/apply_corrections.py` | Applique non-destructivement (copie + replace) | Audit log complet |
| `do/comment_dta.do` | Orchestre les 3 scripts via `shell` Stata | Re-jouable à chaque import |

### 3.2 Volumétrie — itération finale

| Métrique | Valeur |
|---|---:|
| Commentaires totaux | 2 610 |
| Auto-applicables (conf ≥ 0.85) | **530** |
| Revue manuelle (0.50 ≤ conf < 0.85) | **599** |
| À mettre en missing (`.a` / `.b`) | 228 |
| Ignorables (qualitatif / vide) | 1 253 |
| **Corrections effectivement appliquées** | **529** sur 36 fichiers |

### 3.3 Cas concrets résolus

**Encours de crédit (s02aq03_9_R)** — interview `eb9d1944…` :

| Secteur | Avant | Après | Source comment |
|---:|---:|---:|---|
| 1 (Agriculture) | 26 | 26 836 000 000 | `"26,836 milliards"` |
| 3 (Activités fabrication) | 138 | 73 804 000 000 | `"73,804 milliards"` |
| 4 (Production électricité) | 16 | 16 503 000 000 | `"16,503 milliards"` |
| 6 (Construction) | 138 | 57 868 000 000 | `"57,868 milliards"` |

**Qualité du portefeuille (s05bq01_4b — par région)** :

| Région | Avant | Après | Source comment |
|---:|---:|---:|---|
| 1 Dakar (créances en souffrance) | 26 | 26.4336 | `"26,4336%"` |
| 2 Ziguinchor | 0 | 3.9 | `"3,9%"` |
| 3 Diourbel | 0 | 0.04 | `"0,04%"` |

---

## 4. Amendements recommandés au questionnaire CAPI

### 4.1 Plafonds de saisie

**Problème** : champs de saisie limités à ~10 chiffres, refus des montants > 1 milliard.
**Solutions** :
- **Augmenter à 15 chiffres** pour toutes les variables FCFA (encours, montants, transferts).
- **Ajouter un champ "Unité" en accompagnement** (boutons radio : FCFA, milliers, millions, milliards) pour permettre la saisie d'agrégats avec multiplicateur.

### 4.2 Bouton "Non disponible / Refus"

**Problème** : 228 commentaires `"non disponible"`, `"information non disponible"`, `"pas de donnée"`.
**Solutions** :
- Ajouter à chaque champ numérique une **case à cocher "Données non disponibles"** qui marque la cellule en missing étendu (`.a` = refus, `.b` = ne sait pas).
- Distinguer **refus** (refus de l'enquêté de communiquer) vs **inexistence** (l'institution ne tient pas la donnée).

### 4.3 Distinguer % et FCFA dans les variables hybrides

**Problème** : les vars `s05bq01_*` (créances saines/souffrance/irrécouvrables) ont reçu tantôt des **%** (0-100) tantôt des **montants en FCFA** (> 1e6) → médiane à 1 387 = mélange ininterprétable.
**Solutions** :
- **Séparer en deux questions distinctes** : "Volume en FCFA" + "Pourcentage du portefeuille".
- Ou : ajouter un toggle "Cette valeur est : ☐ un montant FCFA ☐ un pourcentage".

### 4.4 Modalités "Pas de durée" / "Sans objet"

**Problème** : `s02aq01_2a` (durée des dépôts) — 75 commentaires `"il n'y a pas de durée"`, modalité non prévue dans le CAPI.
**Solutions** :
- Ajouter une **5ème modalité "Pas de durée fixée / À vue"** dans la liste catégorielle.

### 4.5 Saisie d'intervalles

**Problème** : 15 commentaires `"entre X% et Y%"` pour des taux qui varient selon la sous-catégorie.
**Solutions** :
- Permettre la saisie de **deux valeurs (min / max)** pour les taux d'intérêt et de rémunération, accompagnées d'un commentaire facultatif.

### 4.6 Numéros de téléphone (faux positifs apurement)

**Problème** : `s01aq06` (numéro de téléphone) contient des chaînes comme `"338496262"` que le parser numérique a failli traiter comme valeurs FCFA.
**Solutions** :
- **Forcer le format texte** sur les numéros de téléphone (impossible de saisir comme nombre).

### 4.7 Catégorie "Total = 99" redondante

**Problème** : pour les rosters par catégorie/région, la modalité 99 ("TOTAL") est calculable à partir des autres lignes mais double-comptée dans les agrégats.
**Solutions** :
- **Auto-calculer le total** à partir des lignes individuelles, ne pas le faire saisir (réduit les incohérences et le travail enquêteur).

---

## 5. L'apurement n'est pas un processus simple — c'est itératif

L'expérience de cet apurement automatisé montre que **le travail n'est jamais "fini" en un seul passage** :

### 5.1 Pourquoi c'est itératif

1. **Les patterns émergent à l'usage** : la première version de notre regex (catalogue de 11 patterns) a manqué les orthographes approximatives (`"milkiards"`, `"lilliards"`, `"milliatds"`, `"milliadrs"`, `"miliars"`). Il a fallu une 2ème itération pour les capturer. Une 3ème itération a été nécessaire pour les variables hybrides %.
2. **Les confidences évoluent avec le contexte** : un commentaire `"5,31"` n'est pas interprétable seul ; il prend sens en croisant avec le **profil de magnitudes attendu** de la variable (médiane, range) et avec la **valeur Stata courante**.
3. **La revue humaine reste indispensable** : 599 cas tombent en `review_manuel.csv` (0.5 ≤ conf < 0.85) — orthographes ambiguës, plages, nombres nus sans unité. Ces cas requièrent un œil expert.
4. **De nouveaux imports apportent de nouveaux patterns** : à chaque vague de collecte, des enquêteurs nouveaux introduisent des formulations inédites. Le parser doit s'adapter.

### 5.2 Cycle de vie type

```
Import brut  ───►  comment_dta.do  ───►  529 corrections auto
                       │                          │
                       ▼                          ▼
                 review_manuel.csv          DonneesProvisoires_apuree
                       │
                       ▼
              Validation experte (5-10 % du total)
                       │
                       ▼
              Re-injection dans corrections.csv
                       │
                       ▼
              Relance comment_dta.do  →  N+50 corrections
                       │
                       ▼
              Pipeline analyse aval (reshap_global.do, exports)
                       │
                       ▼
              Détection de nouvelles incohérences au tabstat/tabxlab
                       │
                       ▼
              Retour à l'étape 1 avec patterns enrichis
```

### 5.3 Bonnes pratiques retenues

- **Non-destructif** : `apply_corrections.py` travaille sur une **copie** (`DonneesProvisoires_apuree/`), jamais sur l'original.
- **Audit log systématique** : chaque correction tracée dans `Log/corrections_applied_<timestamp>.log` (avant / après / source comment / confidence).
- **Re-jouable** : le pipeline est idempotent — supprime/recrée la base apurée, pas d'accumulation de drift.
- **Seuils ajustables** : confidence minimum auto = 0.85 (modifiable selon le risque acceptable).
- **Versioning** : chaque vague d'import garde son `corrections.csv` archivé pour traçabilité longitudinale.

### 5.4 Limites résiduelles connues

- **Commentaires qualitatifs** (~ 50 % du total) : richesse d'information non exploitée par le parser actuel — un futur module **NLP plus avancé** (modèle de langue) pourrait extraire des signaux supplémentaires.
- **Valeurs nues sans unité** (`"77,304"`, `"2,769"`) : ambigus — peuvent être en milliards, en millions, ou directs selon le contexte du rosters. Demande un calibrage par variable.
- **Cohérence inter-variables** : si l'enquêteur corrige une valeur via commentaire, les **agrégats dérivés** (totaux pré-calculés dans Stata) ne le sont pas. Il faut recomputer.

---

## 6. Conclusion

Le pipeline livré (`tools/*.py` + `do/comment_dta.do`) **récupère 17 % des commentaires** automatiquement (~ 530 corrections), **identifie 23 % de cas pour revue humaine**, et marque **9 % comme missing**. Le reste (~ 50 %) est du bruit qualitatif sans valeur exploitable.

**Sans cet apurement, les indicateurs sectoriels seraient sous-estimés de plusieurs ordres de grandeur** (ex. encours crédit Agriculture : 7 FCFA stocké vs 26.8 milliards FCFA réel).

Pour les prochaines enquêtes, **les amendements §4 du questionnaire CAPI** doivent être prioritaires — ils éviteront ~80 % des contournements observés. Le pipeline d'apurement reste néanmoins utile en filet de sécurité pour les cas non anticipables.
