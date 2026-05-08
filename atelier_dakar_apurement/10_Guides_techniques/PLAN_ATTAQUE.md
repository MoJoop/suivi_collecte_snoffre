# Plan d'attaque — Traitement & Analyse QnrOffreSF (BCEAO / Sénégal)

_Base : `OffreServiceFinSN2_3_STATA_All_20260419T1615Z` · Livrables : do-files de rejet, rapports terrain, indicateurs, rapports analytiques._

## 0. Constats après inspection des guidelines, docs, questionnaire et base

**La base n'a pas le format attendu par les scripts du dossier `guideline/`.**

- Les scripts `explorer_base.py`, `verifier_totaux.py`, `detecter_outliers.py` cherchent des fichiers du type `s01a_SEN2025.dta`, `s02a_SEN2025.dta`, …
- Or l'export Survey Solutions livre :
  - un fichier principal large `OffreServiceFinSN2.dta` (contient la majorité des variables de section)
  - des **rosters** isolés : `s01bq01.dta`, `s02aq02_2.dta`, `s02aq03_01.dta`, `s02bq01a.dta`, … (≈ 70 rosters)
  - des tables de référence : `categoriesClients.dta`, `categoriesComptes.dta`, `localites.dta`, `typesProdDepots.dta`
  - les métadonnées Survey Solutions : `interview__diagnostics`, `interview__comments`, `interview__errors`, `interview__actions`, `assignment__actions`

**Conséquence** : avant d'écrire un seul do-file de règle, il faut **cartographier** quelle variable se trouve dans quel fichier — le `doTraitement&Analyse_EtudeSF-Offre_v3.do` commence déjà ce travail mais reste au niveau "load + save", sans règles.

**Les livrables attendus (extraits des docs)** se rangent en 3 étages :
1. **Apurement** : do-files de rejet, retours terrain par superviseur/responsable (cf. `DirectivesApurement_BCEAO`).
2. **Indicateurs** : catalogue d'indicateurs par thématique (Épargne, Crédit, Portefeuille, Digital, Assurance, EME, Qualité, Refinancement IMF, Transferts) détaillés dans `Description des indicateurs du plan d'analyse BCEAO`.
3. **Rapports analytiques** : gabarits `RAPPORT ... BANQUES` et `RAPPORT ... SFD` fournis, à répliquer pour EME/Assurances/Transferts/Autres IF.

## 1. Architecture cible du projet

```
D:\gdi_traitement\
├── Datain\                   (← lien vers OffreServiceFinSN2_3_STATA_All_...)
├── Dataout\                  fichiers Stata produits (rejets, bases nettoyées, bases d'indicateurs)
├── Log\                      logs des exécutions Stata + Python
├── Programmes\
│   ├── ProgPrincipal.do      orchestrateur Stata (globals + chaine d'appels)
│   ├── 00_cartographie.do    load principal + rosters, sauvegarde en DonneesProvisoires
│   ├── 10_rejet_s01.do       règles de section I.A / I.B
│   ├── 10_rejet_s02.do       règles II.A / II.B / II.C / II.D (banques / IMF / Poste / Trésor)
│   ├── 10_rejet_s03.do       règles III (assurances)
│   ├── 10_rejet_s04.do       règles IV (EME)
│   ├── 10_rejet_s05.do       règles V (qualité)
│   ├── 10_rejet_s06.do       règles VI (refinancement IMF)
│   ├── 10_rejet_s07.do       règles VII (transferts)
│   ├── 10_rejet_s08.do       règles VIII (autres IF : s08a à s08g)
│   ├── 10_rejet_s09.do       règles IX (conclusion)
│   ├── 20_compile_rejets.do  concaténation → All_incoherence.dta
│   ├── 30_indicateurs.do     calcul des indicateurs du Plan BCEAO
│   └── 40_analyse.do         tableaux analytiques standard
├── Python\
│   ├── cartographier_base.py   inventaire variable→fichier, génère le JSON des variables
│   ├── diagnostic_initial.py   rapport de structure, complétude, alertes
│   ├── verifier_coherences.py  applique toutes les règles V1+métier+outliers (Python)
│   ├── enrichir_comments.py    croise incohérences × interview__comments
│   ├── generer_do_rejet.py     produit les do-files à partir des règles
│   ├── rapport_excel.py        Excel consolidé filtrable
│   ├── rapport_word.py         un Word par superviseur
│   ├── rapport_html.py         tableau de bord HTML interactif
│   └── rapport_analyse.py      tableaux d'indicateurs (format rapports BCEAO)
├── Rapports\
│   ├── Retour_terrain\         Word par superviseur, Excel consolidé
│   ├── Indicateurs\            Excel + CSV par thème
│   └── Rapports_finaux\        Word "rapport Banques", "rapport SFD", …
├── env\                        venv Python (déjà présent)
└── PLAN_ATTAQUE.md             (ce document)
```

## 2. Phase par phase

### Phase 0 — Fondations (avant toute règle)

1. Créer l'arborescence ci-dessus (`Datain/Dataout/Log/Programmes/Python/Rapports`).
2. Mettre en place `ProgPrincipal.do` avec globals `$data`, `$datain`, `$dataout`, `$pays`.
3. Installer dépendances Python dans `env/` : `pandas`, `pyreadstat`, `openpyxl`, `python-docx`, `jinja2`, `numpy`.
4. **`cartographier_base.py`** (nouveau) — scanne les 100+ `.dta`, liste toutes les variables et produit `cartographie_variables.json` (var → fichier) et `cartographie_variables.md` (lisible). C'est le socle de toutes les règles : on saura toujours où chercher une variable.

### Phase 1 — Diagnostic automatique initial

- Adapter `explorer_base.py` au format réel (fichier principal large + rosters par question).
- Exécuter `diagnostic_initial.py` (déjà commencé dans `env/`). Sortie : `env/diagnostic_initial.md` contenant :
  1. Inventaire des fichiers
  2. Distribution `interview__status`, `s01aq01`, `s01aq17`, responsables
  3. Comments : top variables commentées
  4. Erreurs Survey Solutions par variable
  5. Taux de remplissage par section
  6. Valeurs clés (capital, personnel, dépôts)
  7. **Alertes automatiques** (doublons, consentements manquants, banques sans dépôts, valeurs négatives, rosters quasi-vides)

→ C'est ce rapport qui oriente la suite : pas de règle inutile sur des variables à 5 % de remplissage.

### Phase 2 — Règles de cohérence (Python = source de vérité)

Un moteur Python unique `verifier_coherences.py` applique **toutes** les règles et produit un CSV `incoherences.csv` au format standardisé (colonnes `interview__key`, `responsible`, `nom_institution`, `type_institution`, `section`, `regle_id`, `regle_libelle`, `gravite`, `valeur_declaree`, `valeur_attendue`, `message`).

**Familles (voir `regles_coherence.md`) :**

| Famille | Règles | Exemples |
|---|---|---|
| A — Sommes | RG01, RG02, RG03, RG04, RG62 | capital total = Σ composantes, dépôts total = Σ rubriques, ligne = Σ colonnes |
| B — Bornes | RG10, RG20 | pourcentage ∈ [0, 100], effectif ≤ 10 000 |
| C — Plafonds | RG21 | préfixe téléphone sénégalais |
| D — Antériorité | RG30 | valeur 2024 ≥ valeur 2023 (crédits par secteur) |
| E — Cohérence qualitative | RG40, RG41 | consentement refusé → sections vides, type institution ↔ sections attendues |
| F — Outliers | RG50, RG51, RG52 | z-score, IQR, top/bottom 1 % par type d'institution |
| G — Aberrations métier | RG60-65 | banque avec 0 dépôt, capital sans répartition, personnel 0 mais activité, doublon nom |
| H — Paradata | RG70-72 | durée < 15 min, aucun commentaire, modifs post-Completed |
| I — GPS | RG80-81 | hors bounding box SN, précision > 50 m |

À chaque règle : ID, condition, message français avec `interview__key` + `responsible` + `s01aq02`.

### Phase 3 — Croisement avec `interview__comments`

`enrichir_comments.py` joint chaque incohérence avec le dernier commentaire posé sur la variable principale. Deux catégories de sortie :

- **À traiter** (priorité haute) : incohérence sans commentaire → à renvoyer au terrain.
- **Déjà expliquée** (priorité basse) : incohérence avec commentaire → documenter, ne pas rejeter.

Principe : ne **jamais** harceler le terrain avec une incohérence qu'il a déjà expliquée.

### Phase 4 — Génération des do-files de rejet

`generer_do_rejet.py` prend le catalogue de règles (YAML ou JSON) et produit un `10_rejet_sXX.do` par section, conforme aux patterns de `patterns_stata.md` :
- Load + merge avec fichier principal pour récupérer `s01aq01`, `s01aq02`, `s01aq17`.
- Merge avec `interview__diagnostics` pour `responsible`, `supervisor`, `interview__status`.
- Filtre consentement en tête.
- Chaque règle = paire `rejetN` / `obsN` (numérotation séquentielle).
- Reshape long + save `Dataout/rejets_sXX_long.dta`.
- `20_compile_rejets.do` concatène tous les `_long` → `All_incoherence.dta`.

Les do-files générés sont **relus humainement** avant lancement sur la base (règle SKILL.md).

### Phase 5 — Livrables pour le terrain

À partir de `All_incoherence.dta` + `incoherences.csv` :

- **`rapport_excel.py`** → un seul `.xlsx` avec onglets : Synthèse, Règles, par Section, par Superviseur, par Institution. Filtres dans chaque onglet.
- **`rapport_word.py`** → un Word par superviseur listant ses institutions à problèmes, ses règles déclenchées, ses commentaires déjà présents. Permet au superviseur de renvoyer au terrain directement.
- **`rapport_html.py`** → dashboard HTML interactif (sort/filter/search) pour consultation rapide.

### Phase 6 — Calcul des indicateurs (Plan d'analyse BCEAO)

Une fois la base apurée (statut `ApprovedBySupervisor` ou équivalent), `30_indicateurs.do` + `rapport_analyse.py` produisent le catalogue du `Plan_analyse_BCEAO` :

- **Chap I/II — Caractéristiques institutionnelles** : répartition par type, moyenne de régions, zone d'intervention, forme juridique, profil personnel, profil clientèle.
- **Chap III — Offre/accessibilité** : comptes de monnaie par acteur, épargne (taux, durée, produits spécifiques), crédit (taux, plafond, garanties, durée, délai), portefeuille, digitalisation, assurance, EME.
- **Chap IV — Qualité/digitalisation/financement** : indicateurs EME (points de service, coût par corridor), indicateurs qualité (rapidité, transparence, protection, PAR30/PAR90, taux de perte), indicateurs refinancement IMF.
- **Chap V — Transferts / autres IF**.

**Gabarit récurrent** : tableaux `N | Min | Q25 | Mean | Std | Q75 | Max` par segment (PME / Particuliers / GE / Autres), par genre, âge, unité administrative, secteur, canal, corridor, années 2023/2024.

### Phase 7 — Rapports analytiques finaux

- Un Word "Rapport Banques" reproduisant le gabarit `RAPPORT ... LES BANQUES.docx`.
- Un Word "Rapport SFD" reproduisant `RAPPORT ... LES SFD.docx`.
- À leur image, produire : Rapport EME, Rapport Assurances, Rapport Transferts, Rapport Autres IF.

Pilotés par `rapport_analyse.py` avec templates Jinja2 + `python-docx`, consommant directement les bases d'indicateurs de la Phase 6.

## 3. Garde-fous transversaux

1. **Aucun `.dta` original n'est modifié.** Tout sort dans `Dataout/` ou `Rapports/`.
2. **Tout livrable de rejet mentionne `interview__key` + `responsible` + `s01aq02`.**
3. **Règles filtrées par consentement `s01aq17==1`** en tête de chaque do-file.
4. **Règles filtrées par type d'institution** (RG41) : on ne cherche pas des données de dépôt chez une Assurance.
5. **Seuils et paramètres** centralisés dans `config.json` (nb régions pays, seuils z-score, bornes GPS).
6. **Journalisation systématique** : chaque exécution Python écrit dans `Log/` (timestamp, règles lancées, nb violations).
7. **Ne jamais rejeter une incohérence déjà commentée par l'enquêteur** — priorité basse.
8. **Ne jamais exposer téléphone/email** dans les rapports diffusables.

## 4. Ordre d'exécution proposé (ce que je fais dès votre feu vert)

1. Créer l'arborescence et les globals.
2. Finaliser `cartographier_base.py` et produire `cartographie_variables.md`.
3. Lancer `diagnostic_initial.py` pour obtenir `diagnostic_initial.md` — vous présenter les chiffres avant d'écrire la moindre règle.
4. Confirmer avec vous les **priorités section-par-section** (ex : commencer par banques/IMF qui pèsent 80 % de l'enjeu ?).
5. Implémenter `verifier_coherences.py` famille par famille, en validant chaque batch avec vous.
6. Générer les do-files de rejet, les relire, les exécuter.
7. Produire les livrables terrain (Excel + Word par superviseur).
8. Boucle d'amendement jusqu'à ce que la base soit propre.
9. Calcul des indicateurs + rapports analytiques.

## 5. Questions qui vous sont posées

1. **Périmètre pilote** : on commence sur quelles institutions en priorité ? (Banques+IMF, ou toute la base d'un coup ?)
2. **Liste des superviseurs/responsables** : existe-t-il un mapping `responsible → superviseur → nom_long` ? Sinon on l'infère depuis `interview__diagnostics`.
3. **Nombre de régions du pays** : 14 (Sénégal) confirmé ?
4. **Nomenclature des rapports** : vous voulez les rapports Word en français uniquement ?
5. **Langue des messages de rejet** : français formel ou plus opérationnel/direct ?
6. **Seuil d'outlier** : défaut z-score > 3 + IQR × 1.5 — OK ou autre ?

---

_Plan rédigé après lecture de : `guideline/SKILL.md`, `structure_questionnaire.md`, `regles_coherence.md`, `metadonnees_ss.md`, `patterns_stata.md`, `template_rejet.do`, `explorer_base.py`, `verifier_totaux.py`, `detecter_outliers.py`, les 5 docs BCEAO (`Plan_analyse`, `Description des indicateurs`, `DirectivesApurement`, `RAPPORT ... BANQUES`, `RAPPORT ... SFD`), et inventaire complet du dossier `OffreServiceFinSN2_3_STATA_All_20260419T1615Z`._
