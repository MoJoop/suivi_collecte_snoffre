# Atelier de Dakar — Apurement des données de l'enquête Offre de Services Financiers

**Étude de référence BCEAO/UEMOA — Sénégal · Avril 2026**

## Plan du dossier

| Dossier | Contenu | Usage |
|---|---|---|
| `01_Base_de_donnees/` | Base apurée v2 (106 institutions, 99 .dta) + base brute originale | Point de départ des travaux |
| `02_Outils_de_collecte/` | Questionnaire CAPI — PDF Survey Solutions (9 parties) | Référence pour chaque variable |
| `03_Repertoire_apurement/` | Répertoire de travail Stata structuré (Dofiles, Inputs, DonneesProvisoires, DonneesNettoyees, Outputs, Log, AutresInputs) | Environnement d'exécution |
| `04_Presentations_atelier/` | Les 2 PPTX BCEAO : principes d'apurement + ressources/répertoires | Support de la formation |
| `05_Rapport_supervision_BCEAO/` | Rapport de supervision de l'apurement pour le Sénégal | Contexte des ajustements à mener |
| `06_Statistiques_enquete/` | Diagnostic initial, cartographie 1 396 variables, incohérences v0/v2, biais détectés, comparaison, doublons | Vue d'ensemble quantitative |
| `07_Retour_terrain/` | 11 Word par responsable + tableau de bord Excel + fichier biais à corriger | À distribuer aux équipes |
| `08_Indicateurs_calcules/` | 9 Excel Plan d'analyse BCEAO + 32 Excel requêtes R01→R34 + 6 rapports Word par type d'institution | Livrables analytiques |
| `09_TDR_Agenda/` | TDR officiel BCEAO + agenda détaillé jour-par-jour | Cadrage mission |
| `10_Guides_techniques/` | Structure questionnaire, règles de cohérence, patterns Stata, plan d'attaque, checklist | Manuels de référence |

## Chiffres clés de la base

- **113 interviews** brutes collectées (Sénégal), **106 après apurement v2** (7 doublons retirés)
- **99 fichiers .dta** (1 principal + 90 rosters + 5 Survey Solutions + 4 tables de référence)
- **1 396 variables distinctes**
- **10 types d'institutions** : 28 banques, 23 IMF, 30 assurances, 6 EME, 1 Poste, 18 autres IF
- **370 incohérences** restantes après v2 (−39 vs baseline) : 124 BLQ, 108 IMP, 138 AVT

## Pipeline d'apurement

```
v0 (brute, 409 anomalies)
  │
  ├─ v1 : corrections unités (47) + fusion doublons (7 interviews)
  │      → 372 anomalies
  │
  └─ v2 : homogénéisation unités intra-roster s02bq02 (104) +
          recalcul totaux (1) + capital (1) + cap régions (1)
         → 370 anomalies
```

## Démarrage rapide

1. Ouvrir `03_Repertoire_apurement/Dofiles/ProgPrincipal.do` dans Stata.
2. Exécuter pour reproduire l'apurement.
3. Les do-files `requete2.do` à `requete34.do` couvrent l'ensemble du cahier de requêtes.
4. Les 32 `.xlsx` finaux sont dans `08_Indicateurs_calcules/Requetes_R01_R34/`.

## Équipe mission (27 avril – 1er mai 2026)

- Consultant National (CN) + équipe
- Cabinet International (CI) : statisticien, homologue pays, experts financiers
- 12 collègues supplémentaires (accès en consultation au questionnaire CAPI)

## Contacts

Voir TDR dans `09_TDR_Agenda/tdr_missionsApurementEnqueteOffre.docx`.
