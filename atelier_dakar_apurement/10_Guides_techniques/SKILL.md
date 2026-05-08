---
name: qnr-offre-sf-cq
description: Contrôle qualité complet des bases de données de l'enquête QnrOffreSF (Étude sur l'Offre de Services Financiers UEMOA/BCEAO Sénégal — Banques, IMF, Poste, Trésor, Assurances, EME, transferts, autres IF). Utilisez ce skill DÈS QUE l'utilisateur parle de QnrOffreSF, étude BCEAO/UEMOA offre de services financiers, base Survey Solutions avec fichiers s01a/s02a/s03a.dta, interview__comments, diagnostics, contrôle qualité, détection d'incohérences, vérification des totaux, génération de do-files de rejet, rapports d'anomalies par institution. Le skill explore la base, produit des do-files Stata, des rapports Excel/Word/HTML, détecte les outliers sur les encours et dépôts, vérifie les sommes (total = composantes), les filtres du questionnaire (E …), les contrôles de validation (V1 …), les comments d'interview et la complétude par statut d'interview.
---

# QnrOffreSF — Contrôle Qualité des données BCEAO/UEMOA

Skill dédié au contrôle qualité de l'enquête **QnrOffreSF** (Étude de référence sur la demande et l'offre de services financiers dans l'UEMOA, BCEAO Sénégal 2025-2026). L'enquête compte 11 sections principales, 29 sous-sections, 705 questions et 90 tableaux, couvrant banques, IMF, Poste, Trésor, assurances, EME, transferts d'argent et autres institutions financières (fonds de garantie, crédit-bail, caisses de retraite, capital-risque).

Le skill a été conçu à partir du questionnaire officiel (`QnrOffreSF_EtudRefDemande_et_Offre_SF_Uemoa_BCEAO_SN_2.pdf`) et des programmes Stata de rejet existants (`RejetS2.do`, `RejetS3.do`, `ProgPrincipal.do`).

## Quand utiliser ce skill

Déclenchez-le automatiquement dès que l'utilisateur :
- Mentionne **QnrOffreSF**, **BCEAO**, **UEMOA**, **offre de services financiers**, **étude de référence BCEAO**.
- Demande un **contrôle qualité**, une **vérification d'incohérences**, une **détection d'outliers**, une **validation** sur une base Survey Solutions financière.
- Fait référence à des fichiers `s01a_*.dta`, `s02a_*.dta` … `s08g_*.dta`, à `interview__comments.dta`, `interview__diagnostics.dta`, aux paradata Survey Solutions de cette enquête.
- Veut **générer des do-files Stata** de rejet, des **rapports Excel/Word** de retour terrain, des **rapports HTML** interactifs.
- Demande à **simuler** des calculs de cohérence (totaux = sommes composantes, pourcentages 0-100, plafonds, antériorité 2023 ≤ 2024).
- Veut **explorer** ou **inventorier** la base (complétude par section, statut d'interview, distribution des responsables, carte des rejets).

## Principes directeurs

1. **Toujours commencer par explorer avant de juger.** Sur une base que le skill n'a pas encore vue, lancez d'abord `scripts/explorer_base.py` qui produit un inventaire : fichiers présents, nombre d'observations par section, taux de remplissage par variable, distribution des `interview__status`. Cela évite les erreurs liées à une version incomplète ou mal filtrée de la base.

2. **Ne jamais rejeter sans message clair.** Tout test de cohérence doit produire deux variables : `rejetN` (0/1) ET `obsN` (texte explicite en français, destiné au retour terrain). Le texte doit citer l'identifiant de l'institution (`s01aq02` — Nom institution) et la valeur problématique pour que le superviseur puisse agir sans ouvrir le questionnaire.

3. **Respecter les filtres d'activation.** Le questionnaire utilise des conditions `E …` (enable). Exemple : `E s01aq17==1` signifie que la question n'existe que si le consentement est donné. Un NA dans ce cas n'est pas une incohérence. Le skill charge `references/structure_questionnaire.md` qui liste tous les filtres.

4. **Survey Solutions = données multi-fichiers.** La base n'est jamais un seul `.dta`. Il faut toujours fusionner les fichiers par `interview__key` et `interview__id`, et croiser avec `interview__comments.dta` (comments des enquêteurs) et `interview__diagnostics.dta` (responsable, statut, durée).

5. **Livrer pour le terrain, pas seulement pour l'analyste.** Le but final est que les équipes de supervision puissent corriger. Les livrables sont donc des rapports Word par responsable (un fichier par superviseur, ses équipes à l'intérieur) et un Excel consolidé, pas juste un tableau.

## Workflow standard

Quand l'utilisateur demande un CQ sur la base QnrOffreSF, suivez cet ordre :

### Étape 1 — Explorer
Lancez `scripts/explorer_base.py` en pointant vers le dossier contenant les `.dta`. Il produit un rapport markdown listant :
- Nombre d'interviews, répartition par `interview__status` (InterviewerAssigned, Completed, ApprovedBySupervisor, Rejected…)
- Taux de remplissage par section (s01a à s08g)
- Nombre de comments d'enquêteur par interview (via `interview__comments.dta`)
- Responsables distincts, nombre d'interviews par responsable
- Distribution du type d'institution (`s01aq01` : 1=Banque, 2=IMF, 3=Poste, 4=Trésor, 5=Assurance, 6=EME, 7-12=autres IF)

Présentez ce rapport à l'utilisateur avant de générer des do-files : les règles de cohérence n'ont pas de sens si 80 % des interviews sont vides.

### Étape 2 — Classer la demande
Trois types de demandes :
- **Exploration ciblée** (« regarde la section II dépôts »): passez directement à `scripts/explorer_base.py --section s02a` puis répondez en Python.
- **Génération de do-files** (« génère les do-files de rejet »): utilisez `scripts/generer_do_rejet.py` qui produit un `RejetSXX.do` par section, en s'appuyant sur `references/regles_coherence.md` et `assets/template_rejet.do`.
- **Rapport complet** (« fais-moi un CQ complet »): enchaînez exploration → génération do-files → simulation en Python → rapports Word/Excel/HTML.

### Étape 3 — Détecter les incohérences
Deux familles de règles, documentées dans `references/regles_coherence.md` :

**Règles arithmétiques (issues du questionnaire)** — règles `V1` du PDF : total = somme des composantes, pourcentages ≤ 100, années successives (2024 > 2023), montants ≤ plafonds. Toutes sont mécaniques. Utilisez `scripts/verifier_totaux.py`.

**Règles statistiques** — pas dans le questionnaire, à inférer : outliers sur encours (z-score, IQR, winsorization), valeurs nulles suspectes (banque avec 0 dépôt), institutions en doublon, GPS hors du pays. Utilisez `scripts/detecter_outliers.py`.

### Étape 4 — Croiser avec les comments
Les enquêteurs laissent des commentaires dans `interview__comments.dta`. Chargez-les et joignez au rapport : un commentaire explique souvent pourquoi une valeur paraît incohérente (« le directeur a refusé de donner le chiffre exact »). Ne rejetez jamais une incohérence sans vérifier s'il y a déjà un comment qui l'explique.

### Étape 5 — Produire les livrables
- **`scripts/rapport_html.py`** → rapport interactif unique avec filtres par institution / responsable / gravité.
- **`scripts/rapport_word.py`** → un Word par superviseur, listant uniquement ses institutions à problèmes.
- **Excel consolidé** → réutiliser le pattern de `generer_qnr_a_rejeter.py` déjà présent dans le projet.

## Structure des fichiers Stata attendus

La base QnrOffreSF (exports Survey Solutions) contient typiquement :

| Fichier | Contenu | Niveau |
|---|---|---|
| `s01a_*.dta` | Identification institution (type, nom, adresse, capital, personnel) | 1 ligne par institution |
| `s01b_*.dta` | Réseaux de distribution, clientèle | 1 ligne par institution |
| `s02a_*.dta` | Offre de services (dépôts, crédits) | 1 ligne par institution |
| `s02b_*.dta` | Données au bilan (encours crédits, productions) | Roster par catégorie |
| `s02c_*.dta` | Données hors bilan | Roster |
| `s02d_*.dta` | Offre digitale | 1 ligne |
| `s03a-e_*.dta` | Assurances | Roster variable |
| `s04a-d_*.dta` | EME | Roster |
| `s05a-c_*.dta` | Qualité (banques, IMF, Poste, Trésor) | 1 ligne |
| `s06_*.dta` | Refinancements spécifiques IMF | 1 ligne si IMF |
| `s07a-b_*.dta` | Transferts | Roster |
| `s08a-g_*.dta` | Autres IF (intervenants AMF, fonds de garantie, crédit-bail, fonds nationaux, caisses de retraite, capital-risque) | 1 ligne par type |
| `s09_*.dta` | Conclusion entretien | 1 ligne |
| `interview__comments.dta` | Comments laissés par les enquêteurs | Multi-lignes par interview |
| `interview__diagnostics.dta` | Métadonnées (responsable, statut, durée) | 1 ligne par interview |
| `paradata.tab` | Actions horodatées (ouvertures, rejets, modifications) | Événementiel |

Clé de jointure : `interview__key` (recommandée) ou `interview__id`.

## Ressources chargées à la demande

Chargez ces fichiers de référence selon le besoin (ne les chargez pas en bloc, c'est inutile) :

- **`references/structure_questionnaire.md`** — à lire quand on génère des tests de cohérence ou qu'on a besoin des identifiants exacts de variables. Liste les 11 sections, les 29 sous-sections, les 705 questions regroupées par thème (dépôts, crédits, personnel, contrats assurance, transferts, etc.) avec leur identifiant `sXXqYY`, leur type (numérique/texte/choix unique/choix multiple/roster), et leur condition d'activation.

- **`references/regles_coherence.md`** — à lire dès qu'on veut implémenter ou enrichir des règles de cohérence. Organisé en deux tables : règles **V1** extraites du questionnaire (34 règles de validation explicites) et règles **statistiques** à appliquer (outliers, aberrations métier). Chaque règle porte un identifiant `RGXX`, son expression formelle, et le message d'observation à produire.

- **`references/metadonnees_ss.md`** — à lire quand on croise avec `interview__comments`, `interview__diagnostics`, paradata, ou quand on filtre sur le statut d'interview. Explique les valeurs possibles de `interview__status` (0–135), la structure des comments (1 ligne = 1 question commentée), le format des paradata (timestamp, action, roster_vector).

- **`references/patterns_stata.md`** — à lire quand on écrit ou modifie un do-file de rejet. Contient les patterns idiomatiques extraits de `RejetS2.do` et `RejetS3.do` : chargement + merge, création paires `rejetN`/`obsN`, construction de `string()`, gestion des rosters, concaténation finale dans `All_incoherence.dta`.

## Scripts disponibles

Tous dans `scripts/` et exécutables directement. Ils acceptent tous `--base-dir <chemin>` et `--pays <code>` (défaut `SEN2025`).

| Script | Usage |
|---|---|
| `explorer_base.py` | Rapport initial de structure et complétude. **Toujours en premier.** |
| `verifier_totaux.py` | Vérifie les règles arithmétiques V1 (total = somme, pourcentages, antériorité). Produit un CSV des violations. |
| `detecter_outliers.py` | Détection statistique (z-score, IQR) sur les montants. Options `--methode`, `--seuil`. |
| `generer_do_rejet.py` | Génère un `RejetSXX.do` par section. Sortie dans le dossier courant. |
| `rapport_html.py` | Rapport interactif HTML unique. Consomme la sortie des vérifications. |
| `rapport_word.py` | Un Word par superviseur (mapping dans `config.json` à fournir). |

Pour les détails et arguments de chaque script, lancez `python scripts/<script>.py --help`.

## Assets

- **`assets/template_rejet.do`** — squelette d'un do-file de rejet pour une section. Le générateur le remplit avec les règles de `references/regles_coherence.md`.
- **`assets/template_rapport.html`** — template HTML interactif (filtres, tri, export CSV).

## Règles de sécurité

- **Ne jamais modifier les `.dta` originaux.** Toutes les sorties vont dans un dossier `Dataout/` séparé.
- **Jamais d'email/téléphone exposé dans les rapports publics.** Le questionnaire contient des coordonnées (`s01aq06`, `s01aq07`) : anonymiser avant diffusion large.
- **Tout do-file généré doit être revu humainement avant d'être lancé sur la base de production.** Le skill produit du code, il ne l'exécute pas tout seul sur la vraie base.

## Pour aller plus loin

- Prochaine évolution prévue (hors périmètre actuel) : orchestration par plusieurs agents en parallèle, chaque agent traitant une section.
- Si l'utilisateur demande à couvrir l'EHCVM ménage, pointez-le vers un autre skill — celui-ci est spécifique QnrOffreSF.
