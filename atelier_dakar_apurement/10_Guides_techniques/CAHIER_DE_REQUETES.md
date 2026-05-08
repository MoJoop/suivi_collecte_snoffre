# CAHIER DE REQUETES — Etude Offre de Services Financiers BCEAO/UEMOA — Senegal

## Mode d'emploi
Chaque requete ci-dessous est un **prompt** a copier-coller dans Claude.
Claude generera le do-file Stata correspondant dans `requetes/requeteXX.do`.
Toutes les requetes suivent le meme patron que `requete1.do` :
- Reconciliation entre bases (s01bq04, categoriesClients, categoriesComptes)
- Colonnes : interview__key, Sigle (s01aq03), Institution (s01aq02), Responsable (responsible)
- PDM, Ranking, Cumul PDM quand applicable
- Format %20.0fc pour les grands nombres
- Export Excel avec un onglet par type d'institution (s01aq01)

---

## PARTIE I — ECOSYSTEME ET PRESENTATION GENERALE (Section I)

### Requete R01 — Nombre de comptes et clients par institution ✅ (FAIT)
> Genere requete1.do : tableau du nombre de comptes et de clients par institution,
> avec desagregation H/F. Sources : categoriesComptes, categoriesClients, s01bq04.
> Un onglet par type s01aq01. Colonnes : Interview_Key, Sigle, Institution, Responsable,
> Nombre/Hommes/Femmes, PDM, Ranking, Cumul_PDM.
> Fichiers : Nbre_de_cptes_Institutions_SN.xlsx, Nbre_de_clients_Institutions_SN.xlsx

### Requete R02 — Reseaux de distribution par institution et par region
> Genere requete2.do : tableau des points d'acces par institution et par region.
> Source : localites.dta (s01bq01b=agences, s01bq01c=points express, s01bq01d=caisses,
> s01bq01e=GAB, s01bq01f=TPE, s01bq01g a s01bq01l=autres points).
> Fusionner avec offreservicefinsn2.dta (s01aq01, s01aq02, s01aq03) et interview__diagnostics (responsible).
> Onglet 1 : Total par institution (somme toutes regions) avec colonnes Agences, Points_Express, Caisses, GAB, TPE, Total_Points.
> Onglet 2 : Detail par region (s01bq01__id = 1 a 14 = regions Senegal) croise avec type institution.
> Un fichier Excel : Reseaux_Distribution_SN.xlsx

### Requete R03 — Profil du personnel par institution
> Genere requete3.do : tableau du personnel par institution.
> Source : s01aq27a.dta (s01aq27a__id: 1=Cadre, 2=Non cadre, 3=dont<35ans cadre, 4=dont<35ans non cadre).
> Variables : s01aq27aa (Hommes), s01aq27ab (Femmes), s01aq27ac (Total).
> Fusionner avec offreservicefinsn2 (nom, type, sigle, interview__key) et interview__diagnostics (responsible).
> Calculer : taux_feminisation = Femmes/Total*100, part_cadres, part_jeunes.
> Plus : s01aq27ba (Nationaux), s01aq27bb (Non nationaux) depuis offreservicefinsn2.
> Un onglet par type s01aq01. Fichier : Profil_Personnel_SN.xlsx

### Requete R04 — Repartition par forme juridique et appartenance a un groupe
> Genere requete4.do : tableau croise type institution x forme juridique (s01aq21).
> Variables : s01aq21 (1=Cooperative, 2=SARL, 3=SA, 4=Association, 99=Autres), s01aq21_autre.
> s01aq22 (appartenance groupe), s01aq22_oui (1=Sous-regional, 2=International, 3=Union locale).
> s01aq23 (importance systemique), s01aq24 (conseil administration), s01aq25 (capital social).
> Un onglet par tableau croise. Fichier : Caracteristiques_Institutions_SN.xlsx

### Requete R05 — Structure du capital par institution
> Genere requete5.do : tableau du capital et sa repartition.
> Source : offreservicefinsn2.dta — s01aq26a (Total), s01aq26b (Nationaux-Etat),
> s01aq26c (Nationaux-Prives), s01aq26d (Non Nationaux-Etat), s01aq26e (Non Nationaux-Prives).
> Calculer parts (%) de chaque composante. Verifier coherence total = somme composantes.
> Un onglet par type s01aq01. Fichier : Structure_Capital_SN.xlsx

---

## PARTIE II — OFFRE DE SERVICES FINANCIERS : BANQUES, IMF, POSTE, TRESOR (Section II)

### Requete R06 — Types de depots proposes et taux de remuneration
> Genere requete6.do : tableau des produits d'epargne et depots.
> Filtre : s01aq01 in (1,2,3,4) — Banques, IMF, Poste, Tresor.
> Source : typesProdDepots.dta (s02aq01_2a=duree min mois, s02aq01_2b=duree max mois,
> s02aq01_3a/3b/3c/3d=taux remuneration par segment).
> Plus : offreservicefinsn2 — s02aq01_1 (types depots proposes, choix multiple),
> s02aq01_4 (types credits proposes), s02aq01_5 (difficultes mobilisation epargne).
> Onglet 1 : Frequence types depots offerts par type institution.
> Onglet 2 : Taux remuneration moyens (min, max, mean, median) par type institution.
> Onglet 3 : Duree moyenne depots par type institution.
> Fichier : Produits_Epargne_Depots_SN.xlsx

### Requete R07 — Offre de credit : types, taux et conditions
> Genere requete7.do : tableau de l'offre de credit.
> Filtre : s01aq01 in (1,2,3,4).
> Source offreservicefinsn2 : s02aq03_0 (offre credit O/N), s02aq03_0a/0b/0c (taux interet par segment),
> s02aq03_27/28 (duree min/max credits), s02aq03_1 a s02aq03_31 (types credits proposes).
> Source s02aq03_01.dta : repartition credits par secteur activite (s02aq03_01__id),
> s02aq03_01a (2023), s02aq03_01b (2024).
> Source s02aq03_9_r.dta : repartition credits par secteur (s02aq03_9a, s02aq03_9b).
> Onglet 1 : Taux interet moyens par type institution (Particuliers, PME, GE).
> Onglet 2 : Duree moyenne credits par type institution.
> Onglet 3 : Frequence types de credits offerts.
> Onglet 4 : Repartition credits par secteur activite 2023 vs 2024.
> Fichier : Offre_Credit_SN.xlsx

### Requete R08 — Credits specifiques (Femmes, Jeunes, PME, Verts)
> Genere requete8.do : tableau des credits cibles.
> Filtre : s01aq01 in (1,2,3,4).
> Source offreservicefinsn2 : s02aq03_12* (credits femmes), s02aq03_15* (credits jeunes),
> s02aq03_17* (credits PME), s02aq03_29 (financements verts).
> Pour chaque type : existence (O/N), plafond, plancher, garanties, duree.
> Onglet par type de credit specifique (Femmes, Jeunes, PME, Verts).
> Fichier : Credits_Specifiques_SN.xlsx

### Requete R09 — Encours de credits au bilan par categorie de clientele
> Genere requete9.do : encours credits au bilan.
> Source : s02bq01a.dta (encours par categorie: s02bq01a__id, s02bq01aa=2023, s02bq01ab=2024).
> s02bq01b.dta (encours par genre: s02bq01ba=2023, s02bq01bb=2024).
> s02bq01c.dta (encours par age: s02bq01ca=2023, s02bq01cb=2024).
> Fusionner avec offreservicefinsn2 (type, nom, sigle) et interview__diagnostics (responsible).
> Onglet 1 : Encours par categorie clientele (Particuliers, PME, GE, etc.) 2023 vs 2024.
> Onglet 2 : Encours par genre 2023 vs 2024.
> Onglet 3 : Encours par age 2023 vs 2024.
> Calculer : croissance annuelle (%), PDM par institution.
> Fichier : Encours_Credits_Bilan_SN.xlsx

### Requete R10 — Encours de credits par unite administrative (region)
> Genere requete10.do : repartition geographique des encours.
> Source : s02bq02.dta (s02bq02__id=region, s02bq02a=2023, s02bq02b=2024).
> Fusionner avec offreservicefinsn2 pour type institution.
> Tableau croise : Region x Type institution, avec totaux 2023 et 2024.
> Fichier : Encours_Credits_Region_SN.xlsx

### Requete R11 — Nombre de personnes ayant un compte (depot ou credit)
> Genere requete11.do : nombre de titulaires de comptes.
> Source : s02bq03.dta (s02bq03__id: 1=comptes depots, 2=comptes credit; s02bq03a=2023, s02bq03b=2024).
> Fusionner avec offreservicefinsn2.
> Onglet 1 : Titulaires comptes depots par institution 2023 vs 2024.
> Onglet 2 : Titulaires comptes credit par institution 2023 vs 2024.
> Calculer : taux de croissance, PDM.
> Fichier : Titulaires_Comptes_SN.xlsx

### Requete R12 — Productions nouvelles de credits (accords et rejets)
> Genere requete12.do : nouveaux credits accordes et rejetes.
> Source : s02bq04a.dta (par categorie: s02bq04aa=nbre accorde, s02bq04ab=montant accorde,
> s02bq04ac=nbre rejete, s02bq04ad=montant rejete).
> s02bq04b.dta (par genre), s02bq04c.dta (par age), s02bq04d.dta (par unite administrative).
> Onglet 1 : Productions par categorie clientele (accorde vs rejete).
> Onglet 2 : Productions par genre.
> Onglet 3 : Productions par tranche d'age.
> Onglet 4 : Productions par region.
> Calculer : taux de rejet = rejete/(accorde+rejete)*100.
> Fichier : Productions_Nouvelles_Credits_SN.xlsx

### Requete R13 — Motifs de rejet du credit
> Genere requete13.do : motifs de rejet des demandes de credit.
> Source : offreservicefinsn2 — s02bq05 (choix multiple: motifs de rejet).
> Frequence de chaque motif par type institution.
> Fichier : Motifs_Rejet_Credit_SN.xlsx

### Requete R14 — Donnees hors bilan
> Genere requete14.do : encours hors bilan.
> Source : s02cq01a.dta (par categorie), s02cq01b.dta (par genre), s02cq01c.dta (par age).
> s02cq02a.dta (par unite administrative).
> s02cq03a.dta (productions nouvelles par categorie), s02cq03b.dta (par genre),
> s02cq03c.dta (par age), s02cq03d.dta (par unite administrative).
> Meme structure que R09/R12 mais pour le hors bilan.
> Fichier : Hors_Bilan_SN.xlsx

### Requete R15 — Offre digitale (Banques, IMF, Poste, Tresor)
> Genere requete15.do : niveau de digitalisation.
> Source offreservicefinsn2 : s02dq01 (services digitaux O/N), s02dq02 (types services),
> s02dq03 (degre digitalisation %), s02dq04 (difficultes digitalisation).
> Source : s02dq05.dta (volume/valeur transactions numeriques par type),
> s02dq06a.dta (paiements numeriques par canal).
> Onglet 1 : Frequence services digitaux proposes.
> Onglet 2 : Degre moyen digitalisation par type institution.
> Onglet 3 : Volume et valeur transactions numeriques 2023 vs 2024.
> Onglet 4 : Barrieres a la digitalisation (frequences).
> Fichier : Offre_Digitale_SN.xlsx

---

## PARTIE III — ASSURANCES (Section III)

### Requete R16 — Contrats d'assurance par segment de clientele
> Genere requete16.do : contrats d'assurance en cours.
> Filtre : s01aq01 == 5.
> Source : s03aq01_1.dta (s03aq01_1__id=segment; s03aq01_1a=nbre contrats 2023,
> s03aq01_1b=montant 2023, s03aq01_1c=nbre 2024, s03aq01_1d=montant 2024,
> s03aq01_1e/1f/1g/1h=details supplementaires).
> Onglet 1 : Nombre de contrats par segment 2023 vs 2024.
> Onglet 2 : Montant contrats par segment 2023 vs 2024.
> Fichier : Contrats_Assurance_SN.xlsx

### Requete R17 — Contrats d'assurance par unite administrative et par age
> Genere requete17.do : repartition geographique et par age des contrats.
> Source : s03aq03.dta (par unite administrative: s03aq03a, s03aq03b).
> s03aq04.dta (par age: s03aq04a a s03aq04f).
> Fichier : Contrats_Assurance_Region_Age_SN.xlsx

### Requete R18 — Approbations et rejets dossiers d'assurance
> Genere requete18.do : dossiers approuves/rejetes.
> Source : s03aq05a.dta (par categorie: approuves/rejetes),
> s03aq05b.dta (par genre), s03aq05c.dta (par age), s03aq05d.dta (par region).
> Calculer : taux de rejet par categorie, genre, age, region.
> Fichier : Approbations_Rejets_Assurance_SN.xlsx

### Requete R19 — Motifs de rejet et digitalisation des assurances
> Genere requete19.do : motifs rejet + offre digitale assurances.
> Source offreservicefinsn2 : s03bq01 (digitalisation O/N), s03bq02 (barrieres).
> s03cq01a.dta, s03cq01b.dta (motifs rejet contrats).
> s03dq01a.dta, s03dq01b.dta (motifs rejet sinistres).
> s03eq01a.dta, s03eq01b.dta (obstacles acces assurances).
> Fichier : Motifs_Digitalisation_Assurance_SN.xlsx

---

## PARTIE IV — ETABLISSEMENTS DE MONNAIE ELECTRONIQUE - EME (Section IV)

### Requete R20 — Comptes EME par segment de marche
> Genere requete20.do : comptes ouverts et actifs EME.
> Filtre : s01aq01 == 6.
> Source : s04aq01.dta (s04aq01__id=segment; s04aq01a=ouverts 2023, s04aq01b=actifs 2023,
> s04aq01c=ouverts 2024, s04aq01d=actifs 2024).
> s04aq02.dta (meme structure, autre indicateur).
> Verifier : actifs <= ouverts.
> Onglet 1 : Comptes ouverts par segment 2023 vs 2024.
> Onglet 2 : Comptes actifs par segment 2023 vs 2024.
> Onglet 3 : Taux d'activite (actifs/ouverts*100).
> Fichier : Comptes_EME_SN.xlsx

### Requete R21 — Transferts numeriques EME
> Genere requete21.do : transferts numeriques.
> Source : s04bq01a.dta (transferts envoyes: s04bq01aa=nbre 2023, ab=montant 2023, ac=nbre 2024, ad=montant 2024).
> s04bq01b.dta (transferts recus: meme structure).
> Onglet 1 : Volume transferts envoyes par EME 2023 vs 2024.
> Onglet 2 : Volume transferts recus par EME 2023 vs 2024.
> Onglet 3 : Flux nets (recus - envoyes).
> Fichier : Transferts_EME_SN.xlsx

### Requete R22 — Couts et obstacles EME
> Genere requete22.do : couts moyens et obstacles.
> Source : s04cq01.dta (couts par type prestation: depot, envoi, retrait).
> s04cq02.dta (obstacles acces/utilisation EME).
> Source offreservicefinsn2 : s04aq06* (points de service EME).
> s04aq06b.dta, s04aq06c.dta (detail points de service par type).
> Fichier : Couts_Obstacles_EME_SN.xlsx

---

## PARTIE V — QUALITE DES SERVICES (Section V)

### Requete R23 — Rapidite, transparence et protection
> Genere requete23.do : indicateurs qualite.
> Filtre : s01aq01 in (1,2,3,4).
> Source offreservicefinsn2 : s05aq01 (temps deblocage pret par clientele),
> s05aq02 (temps attente guichets), s05aq03/04 (transparence/protection).
> Onglet 1 : Temps moyen deblocage par type institution et clientele.
> Onglet 2 : Temps attente moyen par type institution.
> Onglet 3 : Indicateurs transparence et protection (frequences).
> Fichier : Qualite_Rapidite_Protection_SN.xlsx

### Requete R24 — Qualite du portefeuille de credit
> Genere requete24.do : PAR30, PAR90, creances douteuses.
> Source : s05bq01_1a.dta (par segment marche: s05bq01_1aa=encours risque, 1ab=encours total, 1ac=PAR).
> s05bq01_1b.dta (idem autre detail).
> s05bq01_2a/2b.dta (par genre), s05bq01_3a/3b.dta (par age),
> s05bq01_4a/4b.dta (par region), s05bq01_5a_r/5b_r.dta (par secteur activite).
> Onglet 1 : PAR par segment marche (Particuliers, PME, GE).
> Onglet 2 : PAR par genre.
> Onglet 3 : PAR par tranche d'age.
> Onglet 4 : PAR par region.
> Onglet 5 : PAR par secteur activite.
> Fichier : Qualite_Portefeuille_SN.xlsx

### Requete R25 — Reglementation, reclamations et obstacles
> Genere requete25.do : conformite et difficultes.
> Source offreservicefinsn2 : s05cq01* (respect reglementation),
> s05cq02* (reclamations, traitement).
> s05cq02_4.dta (obstacles par type), s05cq02_5.dta (difficultes offre).
> Onglet 1 : Respect reglementation par type institution (frequences).
> Onglet 2 : Reclamations (nombre, taux resolution).
> Onglet 3 : Obstacles a l'offre (frequences).
> Fichier : Reglementation_Obstacles_SN.xlsx

---

## PARTIE VI — REFINANCEMENT DES IMF (Section VI)

### Requete R26 — Sources et conditions de refinancement des IMF
> Genere requete26.do : refinancement specifique aux IMF.
> Filtre : s01aq01 == 2.
> Source offreservicefinsn2 : s06aq01 a s06aq11 (sources, montants, conditions, taux, obstacles).
> Onglet 1 : Sources de refinancement (frequences).
> Onglet 2 : Montants et conditions (taux, duree, garanties).
> Onglet 3 : Obstacles au refinancement.
> Fichier : Refinancement_IMF_SN.xlsx

---

## PARTIE VII — TRANSFERTS (Section VII)

### Requete R27 — Volume cumule des transferts
> Genere requete27.do : transferts par institution.
> Filtre : s01aq01 in (1,2,3,4,6).
> Source : s07aq01a.dta (par devise: s07aq01aa=nbre recus, ab=montant recus, ac=nbre envoyes, ad=montant envoyes).
> s07aq01b.dta (par corridor), s07aq01c.dta (par zone geographique), s07aq01d.dta (autre detail).
> Onglet 1 : Volume transferts recus/envoyes par institution.
> Onglet 2 : Transferts par devise (FCFA, EUR, USD, etc.).
> Onglet 3 : Transferts par corridor (national, regional UEMOA, international).
> Fichier : Transferts_Volume_SN.xlsx

### Requete R28 — Motifs des transferts
> Genere requete28.do : motifs transferts recus et envoyes.
> Source : s07bq01a.dta (motifs transferts recus: s07bq01aa a af par motif).
> s07bq02a.dta (motifs transferts envoyes).
> s07bq02b.dta (detail par type), s07bq02c.dta (detail supplementaire).
> Onglet 1 : Repartition motifs transferts recus par type institution.
> Onglet 2 : Repartition motifs transferts envoyes par type institution.
> Fichier : Motifs_Transferts_SN.xlsx

---

## PARTIE VIII — AUTRES INSTITUTIONS FINANCIERES (Section VIII)

### Requete R29 — Intervenants AMF-UEMOA
> Genere requete29.do : activites des intervenants AMF.
> Filtre : s01aq01 == 7.
> Source : s08aq02.dta (actifs geres), s08aq03.dta (detail),
> s08aq04.dta (repartition), s08aq05.dta (produits), s08aq06a/b.dta, s08aq07.dta.
> Fichier : Intervenants_AMF_SN.xlsx

### Requete R30 — Fonds de garantie
> Genere requete30.do : activites fonds de garantie.
> Filtre : s01aq01 == 8.
> Source : s08bq05_r.dta, s08bq06.dta, s08bq07.dta.
> Fichier : Fonds_Garantie_SN.xlsx

### Requete R31 — Fonds nationaux, Caisses de retraite, Capital-risque
> Genere requete31.do : autres institutions (types 10, 11, 12).
> Source : s08dq01.dta, s08dq02.dta (fonds nationaux).
> s08eq01.dta, s08eq02.dta, s08eq03.dta (caisses retraite / capital-risque).
> Fichier : Autres_Institutions_SN.xlsx

---

## INDICATEURS TRANSVERSAUX

### Requete R32 — Taux de bancarisation
> Genere requete32.do : taux de bancarisation global et par type.
> Formule : Total comptes uniques / Population adulte ($popAdultes).
> Source : reconciliation categoriesComptes + s01bq04 (meme logique requete1).
> Par type institution, global, et par genre.
> Fichier : Taux_Bancarisation_SN.xlsx

### Requete R33 — Indicateurs de penetration demographique et geographique
> Genere requete33.do : indicateurs d'acces.
> Formules :
> - Points acces / 10 000 adultes (penetration demographique)
> - Points acces / 1 000 km2 (penetration geographique)
> Source : localites.dta (total points par region), s01bq04 (population servie).
> Global et par region. Par type institution.
> Fichier : Penetration_Acces_SN.xlsx

### Requete R34 — Tableau de synthese par type d'institution
> Genere requete34.do : tableau recapitulatif consolide.
> Pour chaque type s01aq01 : nombre institutions, total comptes, total clients,
> total agences, total GAB, total personnel, taux feminisation personnel,
> taux feminisation clientele, capital moyen.
> Un seul tableau synthetique (1 ligne = 1 type institution).
> Fichier : Synthese_Institutions_SN.xlsx

---

## NOTES TECHNIQUES

### Fichiers .dta sources disponibles (97 fichiers)
- **Fichier principal** : offreservicefinsn2.dta (106 obs, ~770 variables)
- **Rosters Section I** : s01aq27a, s01bq01, s01bq04, categoriesClients, categoriesComptes, localites
- **Rosters Section II** : typesProdDepots, s02aq02_2, s02aq03_01, s02aq03_9_r, s02bq01a/b/c, s02bq02, s02bq03, s02bq04a/b/c/d, s02cq01a/b/c, s02cq02a, s02cq03a/b/c/d, s02dq05, s02dq06a
- **Rosters Section III** : s03aq01_1, s03aq02, s03aq02a, s03aq03, s03aq04, s03aq05a/b/c/d, s03cq01a/b, s03dq01a/b, s03eq01a/b
- **Rosters Section IV** : s04aq01, s04aq02, s04aq06b/c, s04bq01a/b, s04cq01, s04cq02
- **Rosters Section V** : s05bq01_1a/1b/2a/2b/3a/3b/4a/4b/5a_r/5b_r, s05cq02_4/5
- **Rosters Section VII** : s07aq01a/b/c/d, s07bq01a, s07bq02a/b/c
- **Rosters Section VIII** : s08aq02/03/04/05/06a/06b/07, s08bq05_r/06/07, s08cq05_r/06/07, s08dq01/02, s08eq01/02/03

### Types d'institution (s01aq01)
| Code | Label | N |
|------|-------|---|
| 1 | Banque | 29 |
| 2 | IMF | 22 |
| 3 | Poste | 1 |
| 5 | Assurance | 30 |
| 6 | EME | 7 |
| 7 | AMF-UEMOA | 7 |
| 8 | Fonds de garantie | 3 |
| 10 | Fonds nationaux | 5 |
| 11 | Caisse de retraites | 1 |
| 12 | Capital-risque | 1 |

### Sections du questionnaire et filtres
| Section | Institutions concernees | Filtre Stata |
|---------|------------------------|-------------|
| I | Toutes | (aucun) |
| II | Banques, IMF, Poste, Tresor | `inlist(s01aq01, 1, 2, 3, 4)` |
| III | Assurances | `s01aq01 == 5` |
| IV | EME | `s01aq01 == 6` |
| V | Banques, IMF, Poste, Tresor | `inlist(s01aq01, 1, 2, 3, 4)` |
| VI | IMF uniquement | `s01aq01 == 2` |
| VII | Banques, IMF, Poste, Tresor, EME | `inlist(s01aq01, 1, 2, 3, 4, 6)` |
| VIII | Autres (7-12) | `inrange(s01aq01, 7, 12)` |
