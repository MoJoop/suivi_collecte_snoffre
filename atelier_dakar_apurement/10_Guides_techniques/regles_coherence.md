# Règles de cohérence — QnrOffreSF

Recueil exhaustif des règles de cohérence applicables aux données collectées, organisé en deux familles :

- **Règles V1** — règles de validation explicites extraites directement du questionnaire (34 règles mécaniques).
- **Règles statistiques et métier** — règles additionnelles à appliquer pour détecter les anomalies subtiles.

Chaque règle porte un identifiant `RGXX`, une expression formelle Stata/pandas, un message d'observation à produire en cas de rejet, et la section concernée.

---

## Partie 1 — Règles V1 (extraites du questionnaire)

### Famille A — Sommes et totaux

Ces règles vérifient que le TOTAL annoncé est bien égal à la somme des composantes.

#### RG01 — Répartition du capital
**Section** : I.A
**Règle** : `s01aq26a == s01aq26b + s01aq26c + s01aq26d + s01aq26e`
**Message** : « Attention ! La somme des montants répartis (nationaux État + nationaux privés + non nationaux État + non nationaux privés) doit être égale au montant total du capital. Institution : {nom}. Total déclaré : {s01aq26a}, somme calculée : {somme}. »
**Stata** :
```stata
gen rg01 = (!missing(s01aq26a) & s01aq26a != s01aq26b + s01aq26c + s01aq26d + s01aq26e)
gen obs_rg01 = "RG01 — Total capital ne correspond pas à la somme des composantes. Déclaré : " + string(s01aq26a) + ", calculé : " + string(s01aq26b + s01aq26c + s01aq26d + s01aq26e) + "." if rg01 == 1
```

#### RG02 — Total dépôts par catégorie
**Section** : II.A
**Règle** : `s02aq02_1f == s02aq02_1a + s02aq02_1b + s02aq02_1c + s02aq02_1d + s02aq02_1e`
**Message** : « Attention ! Le grand TOTAL des dépôts ne correspond pas à la somme des dépôts par rubrique (épargne + courant + terme + autre 1 + autre 2). »

#### RG03 — Dépôts par région (génère une règle par roster de région)
**Section** : II.A
**Règle** : `sum_{r=1..N} depot_region_r == depot_region_total` où `_99` est la ligne Total.
**Message** : « La somme des dépôts régionaux ne correspond pas au total déclaré. »

#### RG04 — Exclusifs + non exclusifs = Total (EME)
**Section** : IV.C
**Règle** : `s04cq02a + s04cq02b == s04cq02c`
**Message** : « Attention ! Le total de clients EME n'est pas conforme à la somme des clients exclusifs et non exclusifs. »

### Famille B — Pourcentages (0 à 100)

Environ 15 règles de ce type dans la section V (qualité).

#### RG10 — Pourcentages dans l'intervalle [0, 100]
**Règle générique** : `self >= 0 && self <= 100`
**Variables concernées** : `s02aq03_XX` (plusieurs), `s05a…`, `s05b…`, PAR30, PAR90, taux de transformation, taux de perte.
**Message** : « La valeur {val} % est hors de l'intervalle autorisé [0, 100] pour {variable}. »
**Stata** :
```stata
foreach v of varlist s05aq10 s05aq11 s05bq01 s05bq02 /* etc. */ {
    gen rg10_`v' = (!missing(`v') & (`v' < 0 | `v' > 100))
    gen obs_rg10_`v' = "RG10 — La valeur " + string(`v') + " % est hors [0, 100] pour `v'." if rg10_`v' == 1
}
```

### Famille C — Plafonds et bornes numériques

#### RG20 — Effectifs du personnel ≤ 10 000
**Section** : I.A.27
**Règle** : `self <= 10000` sur tout le tableau du personnel.
**Variables** : `s01aq27aa`, `s01aq27ab`, `s01aq27ac`, `s01aq27ba`, `s01aq27bb`, etc.
**Message** : « Attention ! La valeur {val} pour le personnel semble invraisemblable pour une seule institution. »

#### RG21 — Téléphone : préfixe sénégalais valide
**Section** : I.A.6
**Règle** : `(s01aq06 / 10000000).InList(33, 75, 76, 77, 78, 79, 70, 88, 99, 30, 36)`
**Message** : « Le numéro de téléphone {val} n'a pas un préfixe sénégalais valide (33, 70, 75, 76, 77, 78, 79, 88). »

### Famille D — Antériorité temporelle (2024 > 2023)

Environ 20 règles de ce type dans la section II.A.3 (crédits par secteur).

#### RG30 — Montants 2024 supérieurs ou égaux à 2023
**Règle générique** : `val_2024 > val_2023`
**Exemples de PDF** : `V1 self > s02aq03_12a` où `self` = variable 2024 et `s02aq03_12a` = variable 2023 correspondante.
**Message** : « Attention ! Le montant 2024 ({val24}) est inférieur au montant 2023 ({val23}), ce qui est peu probable dans un contexte de croissance. »

### Famille E — Cohérences qualitatives

#### RG40 — Consentement refusé → données attendues vides
**Section** : I.A.17
**Règle** : `s01aq17 == 2 → toutes les questions suivantes doivent être missing`
**Message** : « Consentement refusé mais certaines questions post-consentement sont renseignées. À vérifier. »

#### RG41 — Type institution incohérent avec les sections renseignées
**Règle** :
- Si `s01aq01 == 1` (Banque), les sections s02a-d doivent être renseignées
- Si `s01aq01 == 2` (IMF), s02a-d + s06 doivent être renseignées
- Si `s01aq01 == 5` (Assurance), s03 doit être renseignée et pas s02
- Si `s01aq01 == 6` (EME), s04 doit être renseignée

**Message** : « Incohérence : type d'institution {type} mais section {section} {présente|absente} alors qu'elle devrait être {attendu}. »

---

## Partie 2 — Règles statistiques et métier

Ces règles ne sont pas dans le questionnaire mais sont nécessaires pour une CQ sérieuse. Elles s'appuient sur la distribution observée dans la base.

### Famille F — Outliers statistiques sur les montants

#### RG50 — Outlier z-score sur les encours
**Règle** : pour chaque variable d'encours, calculer `z = (x - mean) / sd` au sein du même type d'institution (`s01aq01`). Marquer les interviews avec `|z| > 3`.
**Variables cibles** : `s02aq02_1f` (total dépôts), `s01aq26a` (capital), encours crédits.
**Message** : « Valeur extrême : {val} est {z}× écarts-types au-dessus/au-dessous de la moyenne des {type}. À vérifier. »
**Python** :
```python
from scipy import stats
import numpy as np

def z_score_outliers(df, col, group='s01aq01', seuil=3):
    df = df.copy()
    df[f'z_{col}'] = df.groupby(group)[col].transform(
        lambda x: (x - x.mean()) / x.std(ddof=0)
    )
    df[f'outlier_{col}'] = df[f'z_{col}'].abs() > seuil
    return df
```

#### RG51 — Outlier IQR (Tukey)
**Règle** : marquer les valeurs hors `[Q1 − 1.5·IQR, Q3 + 1.5·IQR]` par type d'institution.
**Avantage** : plus robuste que le z-score en présence d'outliers dans les données.

#### RG52 — Winsorisation et examen des top 1 % / bottom 1 %
**Règle** : extraire les 1 % des valeurs les plus extrêmes (haut et bas) pour revue manuelle, indépendamment de leur statut statistique.

### Famille G — Aberrations métier

#### RG60 — Banque ou IMF avec zéro dépôt déclaré
**Règle** : `s01aq01 in (1, 2) & s02aq02_1f == 0`
**Message** : « {Type} avec 0 FCFA de dépôts déclarés. Très peu probable. À vérifier. »

#### RG61 — Capital déclaré mais pas de répartition
**Règle** : `!missing(s01aq26a) & missing(s01aq26b, s01aq26c, s01aq26d, s01aq26e)`
**Message** : « Capital total renseigné mais répartition complètement vide. »

#### RG62 — Effectif total ≠ somme (H + F)
**Règle** : `s01aq27ac != s01aq27aa + s01aq27ab`
**Message** : « Total effectif ({ac}) ≠ Hommes ({aa}) + Femmes ({ab}). »

#### RG63 — Nombre de régions d'intervention > nombre de régions du pays
**Règle** : `s01aq08 > <nombreRegionsPays>` (variable système `nombreRegionsPays`)
**Message** : « Nombre de régions d'intervention déclaré ({n}) supérieur au nombre de régions du pays ({max}). »

#### RG64 — Institution avec personnel 0 mais encours > 0
**Règle** : `s01aq27ac == 0 & s02aq02_1f > 0`
**Message** : « Institution avec 0 employé mais {dep} FCFA de dépôts. Incohérent. »

#### RG65 — Doublon sur nom d'institution
**Règle** : mêmes `s01aq02` (Nom) ou `s01aq03` (Sigle) sur 2 interviews différentes.
**Message** : « Doublon détecté : l'institution "{nom}" apparaît dans {n} interviews distinctes. »

### Famille H — Paradata et comportement enquêteur

#### RG70 — Durée d'entretien anormalement courte
**Règle** : durée < 15 minutes pour un questionnaire de 705 questions.
**Source** : `interview__diagnostics.dta` → `duration` ou calcul à partir de paradata.
**Message** : « Entretien déclaré terminé en {dur} minutes, ce qui est trop court pour couvrir les 705 questions. »

#### RG71 — Pas de comments sur un questionnaire complet
**Règle** : 0 ligne dans `interview__comments.dta` ET interview complétée.
**Message** : « Aucun commentaire laissé par l'enquêteur. Vérifier que l'entretien s'est réellement déroulé. »

#### RG72 — Trop de modifications après soumission
**Règle** : > 10 événements de type `AnswerRemoved` ou `AnswerSet` après statut `Completed` dans paradata.
**Message** : « {n} modifications après soumission de l'interview. »

### Famille I — GPS et localisation

#### RG80 — Coordonnées GPS hors du pays
**Règle** : latitude/longitude hors bounding box du Sénégal (lat 12.3-16.7, lon -17.6 à -11.3).
**Message** : « Coordonnées GPS hors du territoire sénégalais. »

#### RG81 — Précision GPS insuffisante
**Règle** : `Accuracy > 50` mètres.
**Message** : « Précision GPS faible ({acc}m). L'enquêteur était-il réellement sur place ? »

---

## Priorités et gravité

Chaque règle est classée en 3 niveaux :

| Niveau | Code | Action attendue |
|---|---|---|
| **Bloquante** 🔴 | BLQ | L'interview doit être renvoyée au terrain pour correction. Toutes les règles V1 de la Famille A (sommes) et RG21 (téléphone invalide), RG65 (doublons). |
| **Importante** 🟠 | IMP | À corriger si possible, à défaut à documenter. Outliers RG50-52, aberrations métier RG60-64. |
| **Avertissement** 🟡 | AVT | À vérifier mais pas bloquant. Comments vides, GPS imprécis, durée suspecte. |

## Format de sortie standard

Tout script de vérification produit un CSV `incoherences.csv` avec la structure :

| Colonne | Type | Contenu |
|---|---|---|
| `interview__key` | str | Clé de l'interview |
| `interview__id` | str | ID GUID |
| `responsible` | str | Nom du responsable |
| `nom_institution` | str | `s01aq02` |
| `type_institution` | str | Libellé de `s01aq01` |
| `section` | str | Section concernée (I.A, II.A, etc.) |
| `regle_id` | str | Identifiant (RG01, RG50…) |
| `regle_libelle` | str | Libellé court |
| `gravite` | str | BLQ / IMP / AVT |
| `valeur_declaree` | str | La valeur problématique |
| `valeur_attendue` | str | Ce qu'on attendait (si calculable) |
| `message` | str | Message complet à envoyer au terrain |

Ce CSV est la matière première des rapports Word, Excel et HTML.
