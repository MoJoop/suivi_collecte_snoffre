---
name: semantic-comment-extraction
description: Classifie sémantiquement les commentaires d'enquête CAPI non parsés par regex (catégorie « autres »), pour récupérer du signal métier (redirection vers une autre institution, refus, données partielles, délégation au siège, problème technique, etc.). Tourne 100% en local — aucune donnée envoyée hors Claude. Invoquer avec `/semantic-comment-extraction` (pas d'arguments) ou `/semantic-comment-extraction <chemin_json>` pour cibler un autre fichier source.
---

# Skill : Apurement sémantique des commentaires non classés

## Contexte

Le pipeline d'apurement regex (`tools/parse_comments.py`) classifie les 2 610
commentaires en 10 catégories (milliards, millions, taux %, non disponible, …),
mais laisse **~1 197 commentaires (45 %) en catégorie « autres / non parsable »**.
Ces commentaires contiennent souvent des **signaux métier** non capturés par regex :

- redirection vers une autre institution (« voir avec SONAM »)
- refus explicite (« confidentiel », « ne souhaite pas communiquer »)
- données partielles temporellement (« uniquement T1-T2 2024 »)
- délégation au siège (« géré par la maison-mère à Paris »)
- problème technique d'extraction (« base de données indisponible »)
- non-applicabilité métier (« pas de PME dans notre portefeuille »)

Ce skill demande à Claude de classifier ces commentaires un par un, produit
une catégorie sémantique avec score de confiance, et propose une action
(routage vers une autre institution, marquage missing, conversion FCFA partiel…).

## Entrées

- **Fichier source** : `tools/comment_patterns_data.json` (par défaut), section
  `samples_by_category.autres` qui liste les commentaires non classés.
- **Référence** : `tools/comment_patterns_data.json` section `samples_by_category`
  pour comprendre les autres catégories déjà couvertes par regex.

## Sortie

- **`tools/semantic_extractions.csv`** — table enrichie au format :

  | colonne | description |
  |---|---|
  | `interview__id` | identifiant de l'enquête |
  | `interview_key` | clé (XX-XX-XX-XX) |
  | `roster` | roster contenant la variable |
  | `variable` | variable Stata commentée |
  | `comment` | texte brut |
  | `semantic_category` | une des 9 catégories ci-dessous |
  | `redirected_to` | nom de l'institution cible (si `redirect`), sinon `""` |
  | `confidence` | score 0-1 |
  | `action_suggested` | code d'action (cf. plus bas) |
  | `reasoning` | 1-2 phrases d'explication |

- **`Log/skill_semantic_<timestamp>.log`** — audit complet (timestamp,
  paramètres, statistiques de classification).

## Taxonomie sémantique (9 catégories)

| Code | Description | Exemple type | Action recommandée |
|---|---|---|---|
| `redirect` | Redirection vers une autre institution / partenaire | « Voir avec SONAM », « Demander à la maison-mère » | `route_to:<institution>` |
| `refusal` | Refus explicite de communiquer | « Confidentiel », « Ne souhaite pas répondre » | `mark_missing_a` (refus) |
| `partial_temporal` | Données disponibles uniquement pour une période | « Uniquement 2024 », « Manque T3-T4 » | `flag_partial:<periode>` |
| `partial_segment` | Données disponibles pour certains segments seulement | « Pas de segmentation Hommes/Femmes », « Total uniquement » | `flag_segment_incomplete` |
| `delegated` | Activité déléguée à un tiers | « Géré par le siège à Paris », « Partenariat avec Wari » | `route_to:<tiers>` |
| `not_collected` | L'institution ne tient pas cette donnée | « Notre SI ne traque pas cette info », « Ne fait pas l'objet de suivi » | `mark_missing_b` (sans objet) |
| `technical_issue` | Problème d'extraction, donnée temporairement indisponible | « Bug d'extraction », « Système en maintenance » | `flag_for_recall` |
| `business_context` | Annotation métier sans valeur numérique mais utile à conserver | « SGI ne fait pas d'IPO au Sénégal » | `keep_as_note` |
| `noise` | Bruit pur, aucun signal exploitable | « ok », « rien », « ça » | `ignore` |

## Règles de décision

1. **Lire chaque commentaire intégralement** — ne pas se baser sur les premiers
   mots, certaines redirections sont en fin de phrase.
2. **Identifier les noms propres d'institutions** (SONAM, Wari, BiCIS, BCEAO, etc.)
   pour catégoriser en `redirect` / `delegated`. Si trouvé, remplir `redirected_to`.
3. **Détecter les périodes** (« 2023 », « T1 », « depuis 2022 ») → `partial_temporal`.
4. **Vocabulaire de refus** : « confidentiel », « secret », « interne », « ne peut pas »,
   « refusons », « non communicable » → `refusal`.
5. **Vocabulaire de non-collecte** : « pas de suivi », « ne tient pas »,
   « pas dans notre SI », « non disponible chez nous » → `not_collected`.
6. **Confidence** :
   - `0.90+` : signal clair, vocabulaire explicite → action automatique possible
   - `0.70-0.89` : signal probable mais ambigu → revue humaine légère recommandée
   - `0.50-0.69` : interprétation faible → revue humaine obligatoire
   - `< 0.50` : préférer `noise` ou demander revue manuelle
7. **Si plusieurs signaux dans le même commentaire** : prendre le plus fort, mentionner
   les autres dans `reasoning`.

## Workflow d'exécution

1. **Charger les commentaires non classés** :
   ```bash
   PYTHONIOENCODING=utf-8 \
     python ".claude/skills/semantic-comment-extraction/scripts/load_unparsed.py" \
     --input "tools/comment_patterns_data.json" \
     --output ".claude/skills/semantic-comment-extraction/data/_pending.jsonl"
   ```
   Si l'utilisateur a passé un autre chemin en argument du slash command, le
   substituer à `--input`.

2. **Lire le fichier `_pending.jsonl`** (un objet JSON par ligne) avec le tool `Read`.

3. **Classifier chaque commentaire** en suivant la taxonomie et les règles ci-dessus.
   Construire mentalement un dictionnaire `{interview_id+variable: classification}`.
   Pour faciliter la traçabilité, traiter par lots de 50 commentaires.

4. **Écrire le CSV final** via le script :
   ```bash
   PYTHONIOENCODING=utf-8 \
     python ".claude/skills/semantic-comment-extraction/scripts/export_results.py" \
     --classifications-jsonl ".claude/skills/semantic-comment-extraction/data/_results.jsonl" \
     --output "tools/semantic_extractions.csv" \
     --log-dir "Log/"
   ```

5. **Avant l'écriture, persister le résultat** dans `_results.jsonl` (un objet
   JSON par ligne : `{"interview__id": "...", "variable": "...", "semantic_category": "...", ...}`).
   Utiliser le tool `Write` pour produire ce fichier.

6. **Reporter** un résumé court à l'utilisateur : nombre par catégorie,
   top redirections détectées, cas de confiance < 0.7 à revoir.

## Exemples de classification

```json
{
  "comment": "Tout passe par la SONAM, nous sommes juste intermédiaires",
  "variable": "s03aq01_1a",
  "semantic_category": "redirect",
  "redirected_to": "SONAM",
  "confidence": 0.95,
  "action_suggested": "route_to:SONAM",
  "reasoning": "Redirection explicite vers SONAM avec mention 'tout passe par'."
}

{
  "comment": "Données 2023 partielles, manque T3-T4",
  "variable": "s02aq03_9a",
  "semantic_category": "partial_temporal",
  "redirected_to": "",
  "confidence": 0.92,
  "action_suggested": "flag_partial:T1-T2_2023",
  "reasoning": "Période identifiée explicitement (T3-T4 2023 manquant)."
}

{
  "comment": "ça",
  "variable": "s02aq03_01b",
  "semantic_category": "noise",
  "redirected_to": "",
  "confidence": 0.95,
  "action_suggested": "ignore",
  "reasoning": "Texte non significatif, aucun signal exploitable."
}
```

## Garanties opérationnelles

- **Exécution 100% locale** : aucune donnée envoyée à une API externe ;
  Claude (modèle hôte de Claude Code) traite les comments en lecture-écriture
  fichier locale.
- **Idempotent** : relancer le skill écrase les fichiers `_pending.jsonl` et
  `_results.jsonl` (pas de drift).
- **Auditable** : chaque exécution produit un log horodaté dans `Log/`.
- **Réversible** : la sortie est un CSV séparé (`semantic_extractions.csv`),
  pas une modification directe de la base — l'humain valide avant d'injecter
  dans `tools/corrections.csv`.

## Limitations connues

- Le skill ne lit **qu'un commentaire à la fois** : pas de cohérence
  cross-commentaires sur la même institution (ex. si 3 comments cohérents
  signalent la même redirection, ils ne sont pas regroupés).
- L'effet « interpretation par Claude » fait que deux runs successifs peuvent
  produire des classifications légèrement différentes sur les cas ambigus.
  Pour la reproductibilité stricte, garder le `_results.jsonl` archivé.
- Couvre uniquement la catégorie `autres` du parser regex — les autres
  catégories (milliards, taux %, non disponible) restent traitées par
  `tools/parse_comments.py`.
