# Métadonnées Survey Solutions — QnrOffreSF

Guide des fichiers auxiliaires produits par Survey Solutions (plateforme de la Banque Mondiale utilisée par la BCEAO/UEMOA). Ces fichiers sont **essentiels** au contrôle qualité : ils contextualisent chaque anomalie détectée dans les données substantives.

## Table des matières

1. [interview__diagnostics.dta](#diagnostics)
2. [interview__comments.dta](#comments)
3. [paradata.tab](#paradata)
4. [interview__errors.dta](#errors)
5. [Valeurs de interview__status](#status)
6. [Croisement avec les données substantives](#croisement)

---

## `interview__diagnostics.dta` <a id="diagnostics"></a>

Un fichier exporté automatiquement par Survey Solutions. 1 ligne = 1 interview.

### Colonnes typiques

| Colonne | Type | Contenu |
|---|---|---|
| `interview__id` | GUID | Identifiant interne |
| `interview__key` | string | Clé lisible (XX-XX-XX-XX) |
| `responsible` | string | Enquêteur qui a saisi |
| `supervisor` | string | Superviseur affecté |
| `interview__status` | int | Statut actuel (voir plus bas) |
| `interviewers` | string | Liste des enquêteurs ayant touché l'interview |
| `supervisors` | string | Liste des superviseurs |
| `interview__duration` | string | Durée cumulée au format `HH:MM:SS` |
| `number_of_answers` | int | Nombre de réponses enregistrées |
| `number_of_unanswered` | int | Nombre de questions non répondues |
| `number_of_errors` | int | Nombre d'erreurs de validation V1 |
| `number_of_invalid_answers` | int | Nombre de réponses invalides |
| `questions_commented` | int | Nombre de questions avec comment |
| `rejections_count_in_time` | int | Nombre de rejets par le superviseur |
| `number_of_rej_by_hq` | int | Nombre de rejets par le HQ |

### Utilisation

```stata
use "$datain/interview__diagnostics.dta", clear
// Identifier les interviews avec trop d'erreurs non résolues
list interview__key responsible number_of_errors ///
     if number_of_errors > 5 & interview__status == 100
```

```python
import pandas as pd
diag = pd.read_stata('interview__diagnostics.dta')
# Interviews les plus longues à saisir
diag.nlargest(20, 'interview__duration_minutes')[
    ['interview__key', 'responsible', 'interview__duration']
]
```

---

## `interview__comments.dta` <a id="comments"></a>

Fichier critique pour le CQ. 1 ligne = 1 commentaire laissé par un utilisateur (enquêteur, superviseur, approbateur) sur une question spécifique.

### Colonnes

| Colonne | Type | Contenu |
|---|---|---|
| `interview__id` | GUID | Interview commentée |
| `interview__key` | string | Clé lisible |
| `order` | int | Ordre du commentaire dans l'interview |
| `originator` | string | Rôle de l'auteur (Interviewer, Supervisor, Headquarter) |
| `role` | int | Code numérique du rôle (1=Interviewer, 2=Supervisor, 3=HQ) |
| `user` | string | Login de la personne qui a commenté |
| `timestamp` | datetime | Date/heure du commentaire |
| `variable` | string | **Nom de la variable commentée** (`s01aq02`, `s02aq02_1f`…) |
| `roster_vector` | string | Si variable dans un roster, vecteur d'identification (ex. `[1]` pour roster row 1) |
| `comment` | string | Texte libre du commentaire |

### Pourquoi c'est critique pour le CQ

Beaucoup de « valeurs aberrantes » ont une explication légitime déjà saisie en commentaire. Exemples typiques sur QnrOffreSF :

> *"Le directeur a refusé de donner le chiffre exact du capital, seule une fourchette est fournie."*

> *"Encours crédit 2024 inférieur à 2023 : l'institution a subi un redressement et son portefeuille a été nettoyé."*

> *"Effectif 0 car l'institution est en cours de liquidation."*

**Règle d'or** : avant de rejeter une interview, **toujours** charger ses commentaires et les lier aux règles déclenchées. Un rejet sur une variable déjà commentée est inutile et frustrant pour le terrain.

### Patterns d'usage

**Stata** :
```stata
use "$datain/interview__comments.dta", clear
// Tous les comments sur la variable s02aq02_1f pour une interview
list comment originator timestamp ///
     if interview__key == "XX-YY-ZZ-WW" & variable == "s02aq02_1f"
```

**Python — jointure avec les incohérences détectées** :
```python
import pandas as pd

incoh = pd.read_csv('incoherences.csv')
comments = pd.read_stata('interview__comments.dta')

# Pour chaque (interview, variable) en incohérence, récupérer le comment le plus récent
# Note : le mapping règle -> variable principale est documenté dans regles_coherence.md
incoh_avec_comments = incoh.merge(
    comments.groupby(['interview__key', 'variable'])
            .agg({'comment': 'last', 'originator': 'last'})
            .reset_index(),
    left_on=['interview__key', 'variable_principale'],
    right_on=['interview__key', 'variable'],
    how='left',
)

# Les incohérences qui n'ont PAS encore de commentaire sont prioritaires
a_traiter = incoh_avec_comments[incoh_avec_comments['comment'].isna()]
```

---

## `paradata.tab` <a id="paradata"></a>

Export Survey Solutions des événements détaillés de chaque interview. Format TSV, potentiellement volumineux (plusieurs millions de lignes pour une enquête complète).

### Colonnes

| Colonne | Type | Contenu |
|---|---|---|
| `interview__id` | GUID | Interview |
| `order` | int | Ordre de l'événement dans l'interview |
| `event` | string | Type d'événement |
| `responsible` | string | Utilisateur |
| `role` | int | Rôle (1=Interviewer…) |
| `timestamp` | datetime | Date/heure UTC |
| `offset` | string | Offset time zone |
| `parameters` | string | Paramètres spécifiques à l'événement (format CSV interne) |

### Types d'événements importants

| Event | Signification |
|---|---|
| `InterviewCreated` | Création |
| `SupervisorAssigned` | Affectation superviseur |
| `InterviewerAssigned` | Affectation enquêteur |
| `AnswerSet` | Réponse enregistrée (parameters = variable\|valeur) |
| `AnswerRemoved` | Réponse effacée |
| `CommentSet` | Commentaire ajouté |
| `Completed` | Enquêteur marque comme terminé |
| `RejectedBySupervisor` | Rejet par superviseur |
| `ApprovedBySupervisor` | Approbation superviseur |
| `RejectedByHQ` | Rejet HQ |
| `ApprovedByHQ` | Approbation HQ |
| `InterviewPaused` | Pause interview |
| `InterviewResumed` | Reprise |
| `VariableSet` | Mise à jour d'une variable système |

### Calculs utiles

**Durée nette de saisie** (hors pauses) :
```python
import pandas as pd

pd.set_option('display.max_columns', None)
pd = pd.read_csv('paradata.tab', sep='\t')
pd['ts'] = pd.to_datetime(pd['timestamp'])

# Durée entre premier AnswerSet et Completed
def duree_saisie(df):
    answers = df[df['event'].isin(['AnswerSet', 'AnswerRemoved'])]
    if len(answers) == 0:
        return None
    complete = df[df['event'] == 'Completed']
    if len(complete) == 0:
        return None
    return (complete['ts'].max() - answers['ts'].min()).total_seconds() / 60

durees = pd.groupby('interview__id').apply(duree_saisie)
```

**Nombre de pauses** (indicateur de fiabilité) :
```python
pauses = pd[pd['event'] == 'InterviewPaused'].groupby('interview__id').size()
```

**Cadence de saisie** (réponses par minute — anormalement élevée = saisie fictive) :
```python
cadence = pd[pd['event'] == 'AnswerSet'].groupby('interview__id').size() / durees
```

**Modifications après Completed** :
```python
def mods_apres_completion(df):
    df = df.sort_values('ts')
    completed_ts = df[df['event'] == 'Completed']['ts'].min()
    if pd.isna(completed_ts):
        return 0
    return len(df[(df['ts'] > completed_ts) & (df['event'].isin(['AnswerSet', 'AnswerRemoved']))])
```

---

## `interview__errors.dta` <a id="errors"></a>

Fichier des erreurs de validation déclenchées par les règles V1 du questionnaire, telles que calculées par Survey Solutions lui-même.

| Colonne | Contenu |
|---|---|
| `interview__id`, `interview__key` | Identifiant |
| `variable` | Variable en erreur |
| `message` | Message V1 du questionnaire |
| `type` | Error / Warning |

**Note** : ces erreurs sont celles que Survey Solutions voit déjà. Le skill complète avec les règles **statistiques** et **métier** que Survey Solutions ne voit pas.

---

## Valeurs de `interview__status` <a id="status"></a>

Codes numériques utilisés dans Survey Solutions. Mémoriser les principaux :

| Code | Nom | Description |
|---|---|---|
| 0 | Restored | Interview restaurée |
| 20 | Created | Créée mais non assignée |
| 40 | SupervisorAssigned | Affectée à un superviseur |
| 60 | InterviewerAssigned | Affectée à un enquêteur (non commencée) |
| 80 | Completed | Terminée par l'enquêteur, pas encore validée |
| 95 | ApprovedByHeadquarters | Approuvée par le HQ |
| 100 | RejectedBySupervisor | Rejetée par le superviseur |
| 120 | ApprovedBySupervisor | Approuvée par le superviseur (en attente HQ) |
| 125 | RejectedByHeadquarters | Rejetée par le HQ |
| 130 | Deleted | Supprimée |
| 135 | Archived | Archivée |

**Pour le CQ, on travaille généralement sur** : `interview__status in (80, 100, 120, 125)` — celles qui ont été au moins terminées une fois.

**Stata** :
```stata
keep if inlist(interview__status, 80, 100, 120, 125)
```

---

## Croisement avec les données substantives <a id="croisement"></a>

Flux standard pour un rapport de CQ :

```
s01a_SEN2025.dta ─┐
s01b_SEN2025.dta ─┼─ merge sur interview__key ─► base_analytique.dta
s02a_SEN2025.dta ─┘                                    │
                                                       │
interview__diagnostics.dta ─► merge (responsible) ─────┤
                                                       │
interview__comments.dta ────► group_by key, variable ──┤
                                                       ▼
                                               rapport_final.csv
```

**Template de merge (Stata)** :
```stata
use "$datain/s01a_SEN2025.dta", clear
merge 1:1 interview__key using "$datain/s01b_SEN2025.dta"
keep if _merge == 3
drop _merge

merge 1:1 interview__key interview__id using "$datain/interview__diagnostics.dta", ///
    keepusing(responsible supervisor interview__status number_of_errors)
keep if _merge == 3
drop _merge

// Nombre de comments par interview
preserve
use "$datain/interview__comments.dta", clear
contract interview__key, freq(nb_comments)
tempfile comments_count
save `comments_count'
restore

merge 1:1 interview__key using `comments_count', keep(master match)
replace nb_comments = 0 if _merge == 1
drop _merge
```

**Template de merge (Python)** :
```python
import pandas as pd
from functools import reduce

dfs = [
    pd.read_stata(f'{path}/s01a_SEN2025.dta'),
    pd.read_stata(f'{path}/s01b_SEN2025.dta'),
]

base = reduce(
    lambda left, right: left.merge(right, on='interview__key', how='inner'),
    dfs,
)

diag = pd.read_stata(f'{path}/interview__diagnostics.dta')
base = base.merge(diag[['interview__key', 'responsible', 'supervisor',
                         'interview__status', 'number_of_errors']],
                   on='interview__key', how='left')

comments_count = (pd.read_stata(f'{path}/interview__comments.dta')
                    .groupby('interview__key').size()
                    .reset_index(name='nb_comments'))
base = base.merge(comments_count, on='interview__key', how='left')
base['nb_comments'] = base['nb_comments'].fillna(0).astype(int)
```

---

## Récapitulatif : 5 jointures de base à faire systématiquement

Pour tout rapport de CQ QnrOffreSF, charger et fusionner :

1. **Les sections s01a à s08g** pertinentes (selon le type d'institution traité).
2. **`interview__diagnostics.dta`** pour le responsible, le superviseur et le statut.
3. **Compteur de `interview__comments.dta`** pour savoir si l'enquêteur a commenté.
4. **Les comments détaillés sur les variables sensibles** (totaux, capital, encours) pour filtrer les vraies/fausses alertes.
5. **Paradata agrégées** (durée, pauses, modifs post-completion) pour la Famille H des règles.
