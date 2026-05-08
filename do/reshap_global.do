/*=============================================================================
PROGRAMME : reshap_global.do
OBJET     : Reshape wide chaque roster pivotable et MERGE PROGRESSIF
            dans une base unique : $DonneesNettoyees/Base_Offre_merge.dta

LOGIQUE   : 1) s01aq27a : reshape + merge avec ${fichPrinc}
                          -> initialise Base_Offre_merge.dta
            2) Chaque roster suivant : reshape + merge 1:1 avec
                Base_Offre_merge.dta
                          -> ecrase Base_Offre_merge.dta avec le resultat
                            enrichi
            3) En sortie : une seule base contenant toutes les variables
                          des rosters pivotes (cumulatif).

PRE-REQUIS: $DonneesNettoyees, ${fichPrinc}, $FMT_FCFA et tous les .dta
            de rosters doivent exister (Section II du do_v29_04_26.do).

USAGE     : do "$workdir/do/reshap_global.do"
=============================================================================*/


/*=============================================================================
I. PRESENTATION GENERALE
=============================================================================*/

*--- Reshape s01aq27a (initialisation Base_Offre_merge) ---
use "$DonneesNettoyees/s01aq27a.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s01aq27a__id)
keep interview__key s01aq27a__id s01aq27aa s01aq27ab s01aq27ac
reshape wide s01aq27aa s01aq27ab s01aq27ac, i(interview__key) j(s01aq27a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s01aq27aa* s01aq27ab* s01aq27ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- s01bq01 (Reseau de Distribution) : SKIP du reshape ---
// Les 120 variables s01bq01a__0..59 et s01bq01a__0c..59c sont des CHAINES
// (noms de villes saisis libres) -- pas des compteurs numeriques.
// Reshape wide donnerait 14 regions x 120 cols de texte = 1680 colonnes
// inexploitables pour tabstat. On preserve uniquement un compteur du
// nombre de localites saisies par institution (avant tout reshape).
use "$DonneesNettoyees/s01bq01.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s01bq01__id)
// Compter le nombre de noms de localites non-vides par (institution, region)
egen n_localites_saisies = rownonmiss(s01bq01a__0-s01bq01a__59), strok
collapse (sum) n_localites_saisies, by(interview__key s01bq01__id)
reshape wide n_localites_saisies, i(interview__key) j(s01bq01__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat n_localites_saisies*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- localites : agrege par region puis pivote sur s01bq01__id (14 regions) ---
// Les deux ID (s01bq01__id region, localites__id rang) sont imbriques
// mais le couple (region=R, locality=L) n'est pas un mapping geographique
// stable : localites__id=2 dans Dakar n'a pas de lien avec localites__id=2
// dans Kaolack. On agrege donc par region (collapse sum) AVANT reshape,
// pour obtenir des totaux numeriques par region.
//   s01bq01b = nb agences ; s01bq01c = pts cash ; s01bq01d = caisses ;
//   s01bq01e = GAB ; s01bq01f = TPE ; s01bq01g = cartes ;
//   s01bq01h = monnaie elec. ; s01bq01i = maison PME ;
//   s01bq01j = mobile accept. ; s01bq01k = internet accept. ;
//   s01bq01l = autres
use "$DonneesNettoyees/localites.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s01bq01__id)
keep interview__key s01bq01__id s01bq01b s01bq01c s01bq01d s01bq01e s01bq01f s01bq01g s01bq01h s01bq01i s01bq01j s01bq01k s01bq01l
collapse (sum) s01bq01b s01bq01c s01bq01d s01bq01e s01bq01f s01bq01g s01bq01h s01bq01i s01bq01j s01bq01k s01bq01l, by(interview__key s01bq01__id)
reshape wide s01bq01b s01bq01c s01bq01d s01bq01e s01bq01f s01bq01g s01bq01h s01bq01i s01bq01j s01bq01k s01bq01l, i(interview__key) j(s01bq01__id)
// Apres reshape : sNNbX1=Dakar, X2=Ziguinchor, X3=Diourbel, ..., X14=Sedhiou
// Indicateurs de synthese national = somme des 14 regions
egen nb_agences_total      = rsum(s01bq01b1-s01bq01b14)
egen nb_points_cash_total  = rsum(s01bq01c1-s01bq01c14)
egen nb_caisses_total      = rsum(s01bq01d1-s01bq01d14)
egen nb_gab_total          = rsum(s01bq01e1-s01bq01e14)
egen nb_tpe_total          = rsum(s01bq01f1-s01bq01f14)
label var nb_agences_total     "Nombre total d'agences (toutes regions)"
label var nb_points_cash_total "Nombre total de points cash"
label var nb_caisses_total     "Nombre total de caisses"
label var nb_gab_total         "Nombre total de GAB"
label var nb_tpe_total         "Nombre total de TPE"
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat nb_agences_total nb_points_cash_total nb_caisses_total nb_gab_total nb_tpe_total, by(s01aq01) stat(sum) format($FMT_FCFA)
// Detail par region pour les agences (ex)
tabstat s01bq01b1 s01bq01b2 s01bq01b3 s01bq01b4 s01bq01b5, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- categoriesClients : 5 categories (1-5), modalite 99=TOTAL est filtree ---
// Vars : s01bq03aa=Hommes, s01bq03ba=Femmes, s01bq03ca=TOTAL (=Hommes+Femmes)
// ATTENTION : ne PAS faire rsum(aa+ba+ca) -> double comptage. La var ca est
// deja le total. On garde aa, ba, ca par categorie post-reshape.
use "$DonneesNettoyees/categoriesClients.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(categoriesClients__id)
drop if categoriesClients__id == 99   // TOTAL pre-calcule, redondant
keep interview__key categoriesClients__id s01bq03aa s01bq03ba s01bq03ca
reshape wide s01bq03aa s01bq03ba s01bq03ca, i(interview__key) j(categoriesClients__id)
// Renommage explicite pour lisibilite (categories 1-5)
//   1=Particuliers, 2=PME, 3=PME Producteurs, 4=Gdes Entreprises, 5=Autres
foreach k of numlist 1/5 {
    capture confirm variable s01bq03aa`k'
    if _rc == 0 label var s01bq03aa`k' "Clients Hommes - cat`k'"
    capture confirm variable s01bq03ba`k'
    if _rc == 0 label var s01bq03ba`k' "Clients Femmes - cat`k'"
    capture confirm variable s01bq03ca`k'
    if _rc == 0 label var s01bq03ca`k' "Clients TOTAL  - cat`k'"
}
// Indicateurs de synthese : on prend la colonne TOTAL (ca) car c'est la
// somme deja calculee au niveau institution (Hommes+Femmes).
gen client_particulier        = s01bq03ca1
gen client_pme                = s01bq03ca2
gen client_pme_producteur     = s01bq03ca3
gen client_grande_entreprise  = s01bq03ca4
gen client_autres             = s01bq03ca5
label var client_particulier       "Nb clients particuliers"
label var client_pme               "Nb clients PME"
label var client_pme_producteur    "Nb clients PME Producteurs (sous-ens. PME)"
label var client_grande_entreprise "Nb clients Grandes Entreprises"
label var client_autres            "Nb clients Autres"
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat client_particulier client_pme client_pme_producteur client_grande_entreprise client_autres, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- categoriesComptes : meme structure que categoriesClients ---
// Vars : s01bq03ab=Hommes, s01bq03bb=Femmes, s01bq03cb=TOTAL
use "$DonneesNettoyees/categoriesComptes.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(categoriesComptes__id)
drop if categoriesComptes__id == 99   // TOTAL pre-calcule
keep interview__key categoriesComptes__id s01bq03ab s01bq03bb s01bq03cb
reshape wide s01bq03ab s01bq03bb s01bq03cb, i(interview__key) j(categoriesComptes__id)
foreach k of numlist 1/5 {
    capture confirm variable s01bq03ab`k'
    if _rc == 0 label var s01bq03ab`k' "Comptes Hommes - cat`k'"
    capture confirm variable s01bq03bb`k'
    if _rc == 0 label var s01bq03bb`k' "Comptes Femmes - cat`k'"
    capture confirm variable s01bq03cb`k'
    if _rc == 0 label var s01bq03cb`k' "Comptes TOTAL  - cat`k'"
}
gen nbr_compte_particulier        = s01bq03cb1
gen nbr_compte_pme                = s01bq03cb2
gen nbr_compte_pme_producteur     = s01bq03cb3
gen nbr_compte_grande_entreprise  = s01bq03cb4
gen nbr_compte_autres             = s01bq03cb5
label var nbr_compte_particulier       "Nb comptes particuliers"
label var nbr_compte_pme               "Nb comptes PME"
label var nbr_compte_pme_producteur    "Nb comptes PME Producteurs"
label var nbr_compte_grande_entreprise "Nb comptes Grandes Entreprises"
label var nbr_compte_autres            "Nb comptes Autres"
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat nbr_compte_particulier nbr_compte_pme nbr_compte_pme_producteur nbr_compte_grande_entreprise nbr_compte_autres, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- s01bq04 : 14 regions + 99=TOTAL national. Filtrer 99 avant reshape ---
// Vars (19) :
//   aa..af = Clients (a=Particuliers, b=PME, c=PME Prod (sous-ens. PME),
//            d=Gdes Entr., e=Autres, f=TOTAL)
//   ba..bf = Comptes (meme decoupage)
//   ca..cg = Particuliers par tranche d'age (a=15-17, b=18-25, c=26-34,
//            d=35-45, e=46-55, f=>55, g=TOTAL)
// ATTENTION : ne PAS faire rsum(aa+ab+ac+ad+ae) -> double comptage car
// ac (PME Prod) est sous-ensemble de ab (PME). Utiliser af pour le total
// par region, OU rsum(aa,ab,ad,ae) si on veut reconstituer hors PME-Prod.
use "$DonneesNettoyees/s01bq04.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s01bq04__id)
drop if s01bq04__id == 99   // TOTAL national, redondant
keep interview__key s01bq04__id s01bq04aa s01bq04ab s01bq04ac s01bq04ad s01bq04ae s01bq04af s01bq04ba s01bq04bb s01bq04bc s01bq04bd s01bq04be s01bq04bf s01bq04ca s01bq04cb s01bq04cc s01bq04cd s01bq04ce s01bq04cf s01bq04cg
reshape wide s01bq04aa s01bq04ab s01bq04ac s01bq04ad s01bq04ae s01bq04af ///
    s01bq04ba s01bq04bb s01bq04bc s01bq04bd s01bq04be s01bq04bf ///
    s01bq04ca s01bq04cb s01bq04cc s01bq04cd s01bq04ce s01bq04cf ///
    s01bq04cg, i(interview__key) j(s01bq04__id)
// Total Clients par region : utiliser directement la colonne af (deja totalisee)
//   1=DAKAR, 2=ZIG, 3=DBL, 4=STL, 5=TBC, 6=KAO, 7=THIES, 8=LOUGA,
//   9=FATICK, 10=KOLDA, 11=MATAM, 12=KAFFRINE, 13=KEDOUGOU, 14=SEDHIOU
gen client_dakar       = s01bq04af1
gen client_ziguinchor  = s01bq04af2
gen client_diourbel    = s01bq04af3
gen client_saintlouis  = s01bq04af4
gen client_thies       = s01bq04af7
// Total national reconstitue : somme des 14 regions
egen client_total_natl = rsum(s01bq04af1-s01bq04af14)
label var client_total_natl "Total clients national (somme des 14 regions)"
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat client_dakar client_ziguinchor client_diourbel client_saintlouis client_thies, by(s01aq01) stat(sum) format($FMT_FCFA)
tabstat client_total_natl, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace


/*=============================================================================
II. BANQUES-IMF-POSTE-TRESORS
=============================================================================*/

*--- typesProdDepots : produits de depot (categoriel duree + taux numeriques) ---
// Vars (apres l'ID-roster typesProdDepots__id) :
//   s02aq01_2a : DUREE du produit (categoriel, 4 modalites)
//                1=0-12 mois, 2=12-24 mois, 3=24-60 mois, 4=>5 ans
//   s02aq01_2b : Taux moyen de remuneration, % numerique [0-35]
//   s02aq01_3a..3d : Taux annuels par segment client
//                a=Particuliers, b=PME, c=Gdes Entreprises, d=Autres
// typesProdDepots__id : 1=DAV, 2=DAT, 3=DepGar, 4=PortefElec, 5=Epargne, 99=Autres
//
// REGLES :
//   - filtrer __id == 99 (n=10, "Autres" bruyant pour la synthese)
//   - les TAUX ne se somment PAS : tabstat avec stat(mean p50), pas sum
//   - duree categorielle -> dummies (court/moyen/long) avant reshape pour
//     pouvoir compter le mix de durees du portefeuille de l'institution
capture global FMT_PCT "%5.1f"   // fallback si reshap_global tourne seul

use "$DonneesNettoyees/typesProdDepots.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(typesProdDepots__id)
drop if typesProdDepots__id == 99

keep interview__key typesProdDepots__id s02aq01_2a s02aq01_2b s02aq01_3a s02aq01_3b s02aq01_3c s02aq01_3d

// Dummies de duree (avant reshape : 1 ligne = 1 produit pour cette institution)
gen byte dur_court = inlist(s02aq01_2a, 1, 2)
gen byte dur_moyen = (s02aq01_2a == 3)
gen byte dur_long  = (s02aq01_2a == 4)

reshape wide s02aq01_2a s02aq01_2b s02aq01_3a s02aq01_3b s02aq01_3c s02aq01_3d ///
    dur_court dur_moyen dur_long, i(interview__key) j(typesProdDepots__id)

// Etiquetage post-reshape (1=DAV, 2=DAT, 3=DepGar, 4=PortefElec, 5=Epargne)
local plabels DAV DAT DepGar PortefElec Epargne
forvalues k = 1/5 {
    local plab : word `k' of `plabels'
    capture confirm variable s02aq01_2a`k'
    if _rc == 0 label var s02aq01_2a`k' "Duree (categ.) `plab'"
    capture confirm variable s02aq01_2b`k'
    if _rc == 0 label var s02aq01_2b`k' "Taux remuneration `plab' (%)"
    capture confirm variable s02aq01_3a`k'
    if _rc == 0 label var s02aq01_3a`k' "Taux annuel `plab' / Particuliers (%)"
    capture confirm variable s02aq01_3b`k'
    if _rc == 0 label var s02aq01_3b`k' "Taux annuel `plab' / PME (%)"
    capture confirm variable s02aq01_3c`k'
    if _rc == 0 label var s02aq01_3c`k' "Taux annuel `plab' / Gdes Entreprises (%)"
    capture confirm variable s02aq01_3d`k'
    if _rc == 0 label var s02aq01_3d`k' "Taux annuel `plab' / Autres (%)"
    capture confirm variable dur_court`k'
    if _rc == 0 label var dur_court`k' "Duree courte `plab' (<=24 mois) [0/1]"
    capture confirm variable dur_moyen`k'
    if _rc == 0 label var dur_moyen`k' "Duree moyenne `plab' (24-60 mois) [0/1]"
    capture confirm variable dur_long`k'
    if _rc == 0 label var dur_long`k' "Duree longue `plab' (>5 ans) [0/1]"
}

// Mix de durees du portefeuille de l'institution (tous produits confondus)
egen nb_prod_courts = rsum(dur_court1-dur_court5)
egen nb_prod_moyens = rsum(dur_moyen1-dur_moyen5)
egen nb_prod_longs  = rsum(dur_long1-dur_long5)
label var nb_prod_courts "Nb produits depot a duree courte (<=24 mois)"
label var nb_prod_moyens "Nb produits depot a duree moyenne (24-60 mois)"
label var nb_prod_longs  "Nb produits depot a duree longue (>5 ans)"

merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen

// === DIAGNOSTICS ===
// 1. Croisement duree x type de produit (depuis la base brute, plus parlant)
preserve
    use "$DonneesNettoyees/typesProdDepots.dta", clear
    drop if missing(typesProdDepots__id) | typesProdDepots__id == 99
    di _newline as txt "===== Effectifs : duree x type de produit ====="
    tab s02aq01_2a typesProdDepots__id, missing
restore

// 2. Taux de remuneration MOYEN par institution x produit (mean + mediane)
di _newline as txt "===== Taux remuneration moyen (s02aq01_2b) par institution x produit ====="
tabstat s02aq01_2b1 s02aq01_2b2 s02aq01_2b3 s02aq01_2b4 s02aq01_2b5, ///
    by(s01aq01) stat(mean p50 N) format($FMT_PCT) nototal

// 3. Taux annuels par segment client (DAV et Epargne en focus)
di _newline as txt "===== DAV : taux annuels par segment client (mean) ====="
tabstat s02aq01_3a1 s02aq01_3b1 s02aq01_3c1 s02aq01_3d1, ///
    by(s01aq01) stat(mean) format($FMT_PCT) nototal
di _newline as txt "===== Epargne : taux annuels par segment client (mean) ====="
tabstat s02aq01_3a5 s02aq01_3b5 s02aq01_3c5 s02aq01_3d5, ///
    by(s01aq01) stat(mean) format($FMT_PCT) nototal

// 4. Mix de durees du portefeuille (count agrege par institution)
di _newline as txt "===== Mix de durees du portefeuille ====="
tabstat nb_prod_courts nb_prod_moyens nb_prod_longs, ///
    by(s01aq01) stat(sum mean) format(%6.2f)

save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s02aq02_2 ---
use "$DonneesNettoyees/s02aq02_2.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02aq02_2__id)
keep interview__key s02aq02_2__id s02aq02_2a s02aq02_2b s02aq02_2c s02aq02_2d s02aq02_2e
reshape wide s02aq02_2a s02aq02_2b s02aq02_2c s02aq02_2d s02aq02_2e, i(interview__key) j(s02aq02_2__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s02aq02_2a* s02aq02_2b* s02aq02_2c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s02aq03_01 ---
use "$DonneesNettoyees/s02aq03_01.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02aq03_01__id)
keep interview__key s02aq03_01__id s02aq03_01a s02aq03_01b
reshape wide s02aq03_01a s02aq03_01b, i(interview__key) j(s02aq03_01__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s02aq03_01a* s02aq03_01b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s02aq03_9_R ---
use "$DonneesNettoyees/s02aq03_9_R.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02aq03_9_R__id)
keep interview__key s02aq03_9_R__id s02aq03_9a s02aq03_9b
reshape wide s02aq03_9a s02aq03_9b, i(interview__key) j(s02aq03_9_R__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s02aq03_9a* s02aq03_9b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s02bq01a ---
use "$DonneesNettoyees/s02bq01a.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq01a__id)
keep interview__key s02bq01a__id s02bq01aa s02bq01ab
reshape wide s02bq01aa s02bq01ab, i(interview__key) j(s02bq01a__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s02bq01aa* s02bq01ab*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s02bq01b ---
use "$DonneesNettoyees/s02bq01b.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq01b__id)
keep interview__key s02bq01b__id s02bq01ba s02bq01bb
reshape wide s02bq01ba s02bq01bb, i(interview__key) j(s02bq01b__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s02bq01ba* s02bq01bb*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s02bq01c ---
use "$DonneesNettoyees/s02bq01c.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq01c__id)
keep interview__key s02bq01c__id s02bq01ca s02bq01cb
reshape wide s02bq01ca s02bq01cb, i(interview__key) j(s02bq01c__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s02bq01ca* s02bq01cb*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s02bq02 ---
use "$DonneesNettoyees/s02bq02.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq02__id)
keep interview__key s02bq02__id s02bq02a s02bq02b
reshape wide s02bq02a s02bq02b, i(interview__key) j(s02bq02__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s02bq02a* s02bq02b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s02bq03 ---
use "$DonneesNettoyees/s02bq03.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq03__id)
keep interview__key s02bq03__id s02bq03a s02bq03b
reshape wide s02bq03a s02bq03b, i(interview__key) j(s02bq03__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s02bq03a* s02bq03b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s02bq04a ---
use "$DonneesNettoyees/s02bq04a.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq04a__id)
keep interview__key s02bq04a__id s02bq04aa s02bq04ab s02bq04ac s02bq04ad
reshape wide s02bq04aa s02bq04ab s02bq04ac s02bq04ad, i(interview__key) j(s02bq04a__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s02bq04aa* s02bq04ab* s02bq04ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s02bq04b ---
use "$DonneesNettoyees/s02bq04b.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq04b__id)
keep interview__key s02bq04b__id s02bq04ba s02bq04bb s02bq04bc s02bq04bd
reshape wide s02bq04ba s02bq04bb s02bq04bc s02bq04bd, i(interview__key) j(s02bq04b__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s02bq04ba* s02bq04bb* s02bq04bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s02bq04c ---
use "$DonneesNettoyees/s02bq04c.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq04c__id)
keep interview__key s02bq04c__id s02bq04ca s02bq04cb s02bq04cc s02bq04cd
reshape wide s02bq04ca s02bq04cb s02bq04cc s02bq04cd, i(interview__key) j(s02bq04c__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s02bq04ca* s02bq04cb* s02bq04cc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s02bq04d ---
use "$DonneesNettoyees/s02bq04d.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq04d__id)
keep interview__key s02bq04d__id s02bq04da s02bq04db s02bq04dc s02bq04dd
reshape wide s02bq04da s02bq04db s02bq04dc s02bq04dd, i(interview__key) j(s02bq04d__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s02bq04da* s02bq04db* s02bq04dc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s02cq01a ---
use "$DonneesNettoyees/s02cq01a.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02cq01a__id)
keep interview__key s02cq01a__id s02cq01aa s02cq01ab
reshape wide s02cq01aa s02cq01ab, i(interview__key) j(s02cq01a__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s02cq01aa* s02cq01ab*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s02cq01b ---
use "$DonneesNettoyees/s02cq01b.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02cq01b__id)
keep interview__key s02cq01b__id s02cq01ba s02cq01bb
reshape wide s02cq01ba s02cq01bb, i(interview__key) j(s02cq01b__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s02cq01ba* s02cq01bb*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s02cq01c ---
use "$DonneesNettoyees/s02cq01c.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02cq01c__id)
keep interview__key s02cq01c__id s02cq01ca s02cq01cb
reshape wide s02cq01ca s02cq01cb, i(interview__key) j(s02cq01c__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s02cq01ca* s02cq01cb*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s02cq02a ---
use "$DonneesNettoyees/s02cq02a.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02cq02a__id)
keep interview__key s02cq02a__id s02cq02aa s02cq02ab
reshape wide s02cq02aa s02cq02ab, i(interview__key) j(s02cq02a__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s02cq02aa* s02cq02ab*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s02cq03a ---
use "$DonneesNettoyees/s02cq03a.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02cq03a__id)
keep interview__key s02cq03a__id s02cq03aa s02cq03ab s02cq03ac s02cq03ad
reshape wide s02cq03aa s02cq03ab s02cq03ac s02cq03ad, i(interview__key) j(s02cq03a__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s02cq03aa* s02cq03ab* s02cq03ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s02cq03b ---
use "$DonneesNettoyees/s02cq03b.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02cq03b__id)
keep interview__key s02cq03b__id s02cq03ba s02cq03bb s02cq03bc s02cq03bd
reshape wide s02cq03ba s02cq03bb s02cq03bc s02cq03bd, i(interview__key) j(s02cq03b__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s02cq03ba* s02cq03bb* s02cq03bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s02cq03c ---
use "$DonneesNettoyees/s02cq03c.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02cq03c__id)
keep interview__key s02cq03c__id s02cq03ca s02cq03cb s02cq03cc s02cq03cd
reshape wide s02cq03ca s02cq03cb s02cq03cc s02cq03cd, i(interview__key) j(s02cq03c__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s02cq03ca* s02cq03cb* s02cq03cc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s02cq03d ---
use "$DonneesNettoyees/s02cq03d.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02cq03d__id)
keep interview__key s02cq03d__id s02cq03da s02cq03db s02cq03dc s02cq03dd
reshape wide s02cq03da s02cq03db s02cq03dc s02cq03dd, i(interview__key) j(s02cq03d__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s02cq03da* s02cq03db* s02cq03dc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s02dq05 ---
use "$DonneesNettoyees/s02dq05.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02dq05__id)
keep interview__key s02dq05__id s02dq05a s02dq05b s02dq05c s02dq05d s02dq05e s02dq05f s02dq05g s02dq05h
reshape wide s02dq05a s02dq05b s02dq05c s02dq05d s02dq05e s02dq05f ///
    s02dq05g s02dq05h, i(interview__key) j(s02dq05__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s02dq05a* s02dq05b* s02dq05c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s02dq06a ---
use "$DonneesNettoyees/s02dq06a.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02dq06a__id)
keep interview__key s02dq06a__id s02dq06aa s02dq06ab s02dq06ac s02dq06ad
reshape wide s02dq06aa s02dq06ab s02dq06ac s02dq06ad, i(interview__key) j(s02dq06a__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s02dq06aa* s02dq06ab* s02dq06ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s04aq06b ---
use "$DonneesNettoyees/s04aq06b.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s04aq06b__id)
keep interview__key s04aq06b__id s04aq06ba s04aq06bb s04aq06bc s04aq06bd
reshape wide s04aq06ba s04aq06bb s04aq06bc s04aq06bd, i(interview__key) j(s04aq06b__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s04aq06ba* s04aq06bb* s04aq06bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s04aq06c ---
use "$DonneesNettoyees/s04aq06c.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s04aq06c__id)
keep interview__key s04aq06c__id s04aq06ca s04aq06cb s04aq06cc s04aq06cd
reshape wide s04aq06ca s04aq06cb s04aq06cc s04aq06cd, i(interview__key) j(s04aq06c__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s04aq06ca* s04aq06cb* s04aq06cc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace


/*=============================================================================
III. ASSURANCES
=============================================================================*/

*--- Reshape s03aq01_1 ---
use "$DonneesNettoyees/s03aq01_1.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03aq01_1__id)
keep interview__key s03aq01_1__id s03aq01_1a s03aq01_1b s03aq01_1c s03aq01_1d s03aq01_1e s03aq01_1f s03aq01_1g s03aq01_1h
reshape wide s03aq01_1a s03aq01_1b s03aq01_1c s03aq01_1d s03aq01_1e s03aq01_1f ///
    s03aq01_1g s03aq01_1h, i(interview__key) j(s03aq01_1__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s03aq01_1a* s03aq01_1b* s03aq01_1c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s03aq02 (presence regionale, sub-roster squelette) ---
use "$DonneesNettoyees/s03aq02.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03aq02__id)
gen byte s03aq02_present = 1
keep interview__key s03aq02__id s03aq02_present
reshape wide s03aq02_present, i(interview__key) j(s03aq02__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s03aq02_present*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s03aq02a (sub-roster region x produit, agrege par produit) ---
use "$DonneesNettoyees/s03aq02a.dta", clear
foreach v in s01aq01 s01aq02 s01aq03 s01aq04 _merge {
    capture drop `v'
}
drop if missing(s03aq02a__id)
// Ne garder que les variables NUMERIQUES + exclure les ID/fixes
local fixed "interview__key s03aq02__id s03aq02a__id s01aq01 s01aq02 s01aq03 s01aq04"
qui ds, has(type numeric)
local allvars `r(varlist)'
local pivotvars : list allvars - fixed
if "`pivotvars'" != "" {
    collapse (sum) `pivotvars', by(interview__key s03aq02a__id)
    reshape wide `pivotvars', i(interview__key) j(s03aq02a__id)
    merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
    save "$DonneesNettoyees/Base_Offre_merge.dta", replace
}

*--- Reshape s03aq03 ---
use "$DonneesNettoyees/s03aq03.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03aq03__id)
keep interview__key s03aq03__id s03aq03a s03aq03b
reshape wide s03aq03a s03aq03b, i(interview__key) j(s03aq03__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s03aq03a* s03aq03b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s03aq04 ---
use "$DonneesNettoyees/s03aq04.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03aq04__id)
keep interview__key s03aq04__id s03aq04a s03aq04b s03aq04c s03aq04d s03aq04e s03aq04f s03aq04g s03aq04h
reshape wide s03aq04a s03aq04b s03aq04c s03aq04d s03aq04e s03aq04f ///
    s03aq04g s03aq04h, i(interview__key) j(s03aq04__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s03aq04a* s03aq04b* s03aq04c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s03aq05a ---
use "$DonneesNettoyees/s03aq05a.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03aq05a__id)
keep interview__key s03aq05a__id s03aq05aa s03aq05ab s03aq05ac s03aq05ad
reshape wide s03aq05aa s03aq05ab s03aq05ac s03aq05ad, i(interview__key) j(s03aq05a__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s03aq05aa* s03aq05ab* s03aq05ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s03aq05b ---
use "$DonneesNettoyees/s03aq05b.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03aq05b__id)
keep interview__key s03aq05b__id s03aq05ba s03aq05bb s03aq05bc s03aq05bd
reshape wide s03aq05ba s03aq05bb s03aq05bc s03aq05bd, i(interview__key) j(s03aq05b__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s03aq05ba* s03aq05bb* s03aq05bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s03aq05c ---
use "$DonneesNettoyees/s03aq05c.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03aq05c__id)
keep interview__key s03aq05c__id s03aq05ca s03aq05cb s03aq05cc s03aq05cd
reshape wide s03aq05ca s03aq05cb s03aq05cc s03aq05cd, i(interview__key) j(s03aq05c__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s03aq05ca* s03aq05cb* s03aq05cc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s03aq05d ---
use "$DonneesNettoyees/s03aq05d.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03aq05d__id)
keep interview__key s03aq05d__id s03aq05da s03aq05db s03aq05dc s03aq05dd
reshape wide s03aq05da s03aq05db s03aq05dc s03aq05dd, i(interview__key) j(s03aq05d__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s03aq05da* s03aq05db* s03aq05dc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s03cq01a ---
use "$DonneesNettoyees/s03cq01a.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03cq01a__id)
keep interview__key s03cq01a__id s03cq01aa
reshape wide s03cq01aa, i(interview__key) j(s03cq01a__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s03cq01aa*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s03cq01b ---
use "$DonneesNettoyees/s03cq01b.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03cq01b__id)
keep interview__key s03cq01b__id s03cq01ba
reshape wide s03cq01ba, i(interview__key) j(s03cq01b__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s03cq01ba*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s03dq01a ---
use "$DonneesNettoyees/s03dq01a.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03dq01a__id)
keep interview__key s03dq01a__id s03dq01aa s03dq01ab s03dq01ac
reshape wide s03dq01aa s03dq01ab s03dq01ac, i(interview__key) j(s03dq01a__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s03dq01aa* s03dq01ab* s03dq01ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s03dq01b ---
use "$DonneesNettoyees/s03dq01b.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03dq01b__id)
keep interview__key s03dq01b__id s03dq01ba s03dq01bb s03dq01bc
reshape wide s03dq01ba s03dq01bb s03dq01bc, i(interview__key) j(s03dq01b__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s03dq01ba* s03dq01bb* s03dq01bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s03eq01a ---
use "$DonneesNettoyees/s03eq01a.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03eq01a__id)
keep interview__key s03eq01a__id s03dq01ea s03dq01eb s03dq01ec
reshape wide s03dq01ea s03dq01eb s03dq01ec, i(interview__key) j(s03eq01a__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s03dq01ea* s03dq01eb* s03dq01ec*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s03eq01b ---
use "$DonneesNettoyees/s03eq01b.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03eq01b__id)
keep interview__key s03eq01b__id s03eq01ba s03eq01bb s03eq01bc
reshape wide s03eq01ba s03eq01bb s03eq01bc, i(interview__key) j(s03eq01b__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s03eq01ba* s03eq01bb* s03eq01bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace


/*=============================================================================
IV. EME
=============================================================================*/

*--- Reshape s04aq01 ---
use "$DonneesNettoyees/s04aq01.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s04aq01__id)
keep interview__key s04aq01__id s04aq01a s04aq01b s04aq01c s04aq01d
reshape wide s04aq01a s04aq01b s04aq01c s04aq01d, i(interview__key) j(s04aq01__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s04aq01a* s04aq01b* s04aq01c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s04aq02 ---
use "$DonneesNettoyees/s04aq02.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s04aq02__id)
keep interview__key s04aq02__id s04aq02a s04aq02b s04aq02c s04aq02d
reshape wide s04aq02a s04aq02b s04aq02c s04aq02d, i(interview__key) j(s04aq02__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s04aq02a* s04aq02b* s04aq02c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s04bq01a ---
use "$DonneesNettoyees/s04bq01a.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s04bq01a__id)
keep interview__key s04bq01a__id s04bq01aa s04bq01ab s04bq01ac s04bq01ad
reshape wide s04bq01aa s04bq01ab s04bq01ac s04bq01ad, i(interview__key) j(s04bq01a__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s04bq01aa* s04bq01ab* s04bq01ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s04bq01b ---
use "$DonneesNettoyees/s04bq01b.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s04bq01b__id)
keep interview__key s04bq01b__id s04bq01ba s04bq01bb s04bq01bc s04bq01bd
reshape wide s04bq01ba s04bq01bb s04bq01bc s04bq01bd, i(interview__key) j(s04bq01b__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s04bq01ba* s04bq01bb* s04bq01bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s04cq01 ---
use "$DonneesNettoyees/s04cq01.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s04cq01__id)
keep interview__key s04cq01__id s04cq01a s04cq01b s04cq01c s04cq01d s04cq01e s04cq01f
reshape wide s04cq01a s04cq01b s04cq01c s04cq01d s04cq01e s04cq01f, i(interview__key) j(s04cq01__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s04cq01a* s04cq01b* s04cq01c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s04cq02 ---
use "$DonneesNettoyees/s04cq02.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s04cq02__id)
keep interview__key s04cq02__id s04cq02a s04cq02b s04cq02c
reshape wide s04cq02a s04cq02b s04cq02c, i(interview__key) j(s04cq02__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s04cq02a* s04cq02b* s04cq02c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace


/*=============================================================================
V. QUALITE
=============================================================================*/

*--- Reshape s05bq01_1a ---
use "$DonneesNettoyees/s05bq01_1a.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_1a__id)
keep interview__key s05bq01_1a__id s05bq01_1aa s05bq01_1ab s05bq01_1ac
reshape wide s05bq01_1aa s05bq01_1ab s05bq01_1ac, i(interview__key) j(s05bq01_1a__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s05bq01_1aa* s05bq01_1ab* s05bq01_1ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s05bq01_2a ---
use "$DonneesNettoyees/s05bq01_2a.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_2a__id)
keep interview__key s05bq01_2a__id s05bq01_2aa s05bq01_2ab s05bq01_2ac
reshape wide s05bq01_2aa s05bq01_2ab s05bq01_2ac, i(interview__key) j(s05bq01_2a__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s05bq01_2aa* s05bq01_2ab* s05bq01_2ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s05bq01_3a ---
use "$DonneesNettoyees/s05bq01_3a.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_3a__id)
keep interview__key s05bq01_3a__id s05bq01_3aa s05bq01_3ab s05bq01_3ac
reshape wide s05bq01_3aa s05bq01_3ab s05bq01_3ac, i(interview__key) j(s05bq01_3a__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s05bq01_3aa* s05bq01_3ab* s05bq01_3ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s05bq01_4a ---
use "$DonneesNettoyees/s05bq01_4a.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_4a__id)
keep interview__key s05bq01_4a__id s05bq01_4aa s05bq01_4ab s05bq01_4ac
reshape wide s05bq01_4aa s05bq01_4ab s05bq01_4ac, i(interview__key) j(s05bq01_4a__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s05bq01_4aa* s05bq01_4ab* s05bq01_4ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s05bq01_5a_R ---
use "$DonneesNettoyees/s05bq01_5a_R.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_5a_R__id)
keep interview__key s05bq01_5a_R__id s05bq01_5aa s05bq01_5ab s05bq01_5ac
reshape wide s05bq01_5aa s05bq01_5ab s05bq01_5ac, i(interview__key) j(s05bq01_5a_R__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s05bq01_5aa* s05bq01_5ab* s05bq01_5ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s05bq01_1b ---
use "$DonneesNettoyees/s05bq01_1b.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_1b__id)
keep interview__key s05bq01_1b__id s05bq01_1ba s05bq01_1bb s05bq01_1bc
reshape wide s05bq01_1ba s05bq01_1bb s05bq01_1bc, i(interview__key) j(s05bq01_1b__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s05bq01_1ba* s05bq01_1bb* s05bq01_1bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s05bq01_2b ---
use "$DonneesNettoyees/s05bq01_2b.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_2b__id)
keep interview__key s05bq01_2b__id s05bq01_2ba s05bq01_2bb s05bq01_2bc
reshape wide s05bq01_2ba s05bq01_2bb s05bq01_2bc, i(interview__key) j(s05bq01_2b__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s05bq01_2ba* s05bq01_2bb* s05bq01_2bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s05bq01_3b ---
use "$DonneesNettoyees/s05bq01_3b.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_3b__id)
keep interview__key s05bq01_3b__id s05bq01_3ba s05bq01_3bb s05bq01_3bc
reshape wide s05bq01_3ba s05bq01_3bb s05bq01_3bc, i(interview__key) j(s05bq01_3b__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s05bq01_3ba* s05bq01_3bb* s05bq01_3bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s05bq01_4b ---
use "$DonneesNettoyees/s05bq01_4b.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_4b__id)
keep interview__key s05bq01_4b__id s05bq01_4ba s05bq01_4bb s05bq01_4bc
reshape wide s05bq01_4ba s05bq01_4bb s05bq01_4bc, i(interview__key) j(s05bq01_4b__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s05bq01_4ba* s05bq01_4bb* s05bq01_4bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s05bq01_5b_R ---
use "$DonneesNettoyees/s05bq01_5b_R.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_5b_R__id)
keep interview__key s05bq01_5b_R__id s05bq01_5ba s05bq01_5bb s05bq01_5bc
reshape wide s05bq01_5ba s05bq01_5bb s05bq01_5bc, i(interview__key) j(s05bq01_5b_R__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s05bq01_5ba* s05bq01_5bb* s05bq01_5bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s05cq02_4 ---
use "$DonneesNettoyees/s05cq02_4.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05cq02_4__id)
keep interview__key s05cq02_4__id s05cq02_4a s05cq02_4b s05cq02_4c
reshape wide s05cq02_4a s05cq02_4b s05cq02_4c, i(interview__key) j(s05cq02_4__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s05cq02_4a* s05cq02_4b* s05cq02_4c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s05cq02_5 ---
use "$DonneesNettoyees/s05cq02_5.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05cq02_5__id)
keep interview__key s05cq02_5__id s05cq02_5a s05cq02_5b s05cq02_5c
reshape wide s05cq02_5a s05cq02_5b s05cq02_5c, i(interview__key) j(s05cq02_5__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s05cq02_5a* s05cq02_5b* s05cq02_5c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace


/*=============================================================================
VII. TRANSFERTS
=============================================================================*/

*--- Reshape s07aq01a ---
use "$DonneesNettoyees/s07aq01a.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s07aq01a__id)
keep interview__key s07aq01a__id s07aq01aa s07aq01ab s07aq01ac s07aq01ad
reshape wide s07aq01aa s07aq01ab s07aq01ac s07aq01ad, i(interview__key) j(s07aq01a__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s07aq01aa* s07aq01ab* s07aq01ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s07aq01b ---
use "$DonneesNettoyees/s07aq01b.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s07aq01b__id)
keep interview__key s07aq01b__id s07aq01ba s07aq01bb s07aq01bc s07aq01bd
reshape wide s07aq01ba s07aq01bb s07aq01bc s07aq01bd, i(interview__key) j(s07aq01b__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s07aq01ba* s07aq01bb* s07aq01bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s07aq01c ---
use "$DonneesNettoyees/s07aq01c.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s07aq01c__id)
keep interview__key s07aq01c__id s07aq01ca s07aq01cb s07aq01cc s07aq01cd
reshape wide s07aq01ca s07aq01cb s07aq01cc s07aq01cd, i(interview__key) j(s07aq01c__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s07aq01ca* s07aq01cb* s07aq01cc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s07aq01d ---
use "$DonneesNettoyees/s07aq01d.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s07aq01d__id)
keep interview__key s07aq01d__id s07aq01da s07aq01db s07aq01dc s07aq01dd
reshape wide s07aq01da s07aq01db s07aq01dc s07aq01dd, i(interview__key) j(s07aq01d__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s07aq01da* s07aq01db* s07aq01dc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s07bq01a ---
use "$DonneesNettoyees/s07bq01a.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s07bq01a__id)
keep interview__key s07bq01a__id s07bq01aa s07bq01ab s07bq01ac s07bq01ad s07bq01ae s07bq01af s07bq01ag s07bq01ah s07bq01ai s07bq01aj
reshape wide s07bq01aa s07bq01ab s07bq01ac s07bq01ad s07bq01ae s07bq01af ///
    s07bq01ag s07bq01ah s07bq01ai s07bq01aj, i(interview__key) j(s07bq01a__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s07bq01aa* s07bq01ab* s07bq01ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s07bq02a ---
use "$DonneesNettoyees/s07bq02a.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s07bq02a__id)
keep interview__key s07bq02a__id s07bq02aa s07bq02ab s07bq02ac s07bq02ad s07bq02ae s07bq02af s07bq02ag s07bq02ah s07bq02ai s07bq02aj
reshape wide s07bq02aa s07bq02ab s07bq02ac s07bq02ad s07bq02ae s07bq02af ///
    s07bq02ag s07bq02ah s07bq02ai s07bq02aj, i(interview__key) j(s07bq02a__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s07bq02aa* s07bq02ab* s07bq02ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s07bq02b ---
use "$DonneesNettoyees/s07bq02b.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s07bq02b__id)
keep interview__key s07bq02b__id s07bq02ba s07bq02bb s07bq02bc s07bq02bd
reshape wide s07bq02ba s07bq02bb s07bq02bc s07bq02bd, i(interview__key) j(s07bq02b__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s07bq02ba* s07bq02bb* s07bq02bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s07bq02c ---
use "$DonneesNettoyees/s07bq02c.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s07bq02c__id)
keep interview__key s07bq02c__id s07bq02ca s07bq02cb s07bq02cc
reshape wide s07bq02ca s07bq02cb s07bq02cc, i(interview__key) j(s07bq02c__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s07bq02ca* s07bq02cb* s07bq02cc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace


/*=============================================================================
VIII. AUTRES IF
=============================================================================*/

*--- Reshape s08aq02 ---
use "$DonneesNettoyees/s08aq02.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08aq02__id)
keep interview__key s08aq02__id s08aq02a s08aq02b s08aq02c s08aq02d s08aq02e
reshape wide s08aq02a s08aq02b s08aq02c s08aq02d s08aq02e, i(interview__key) j(s08aq02__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s08aq02a* s08aq02b* s08aq02c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s08aq03 ---
use "$DonneesNettoyees/s08aq03.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08aq03__id)
keep interview__key s08aq03__id s08aq03a s08aq03b s08aq03c s08aq03d s08aq03e
reshape wide s08aq03a s08aq03b s08aq03c s08aq03d s08aq03e, i(interview__key) j(s08aq03__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s08aq03a* s08aq03b* s08aq03c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s08aq04 ---
use "$DonneesNettoyees/s08aq04.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08aq04__id)
keep interview__key s08aq04__id s08aq04a s08aq04b
reshape wide s08aq04a s08aq04b, i(interview__key) j(s08aq04__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s08aq04a* s08aq04b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s08aq05 ---
use "$DonneesNettoyees/s08aq05.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08aq05__id)
keep interview__key s08aq05__id s08aq05a s08aq05b
reshape wide s08aq05a s08aq05b, i(interview__key) j(s08aq05__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s08aq05a* s08aq05b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s08aq06a ---
use "$DonneesNettoyees/s08aq06a.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08aq06a__id)
keep interview__key s08aq06a__id s08aq06aa s08aq06ab
reshape wide s08aq06aa s08aq06ab, i(interview__key) j(s08aq06a__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s08aq06aa* s08aq06ab*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s08aq06b ---
use "$DonneesNettoyees/s08aq06b.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08aq06b__id)
keep interview__key s08aq06b__id s08aq06ba s08aq06bb s08aq06bc s08aq06bd s08aq06be
reshape wide s08aq06ba s08aq06bb s08aq06bc s08aq06bd s08aq06be, i(interview__key) j(s08aq06b__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s08aq06ba* s08aq06bb* s08aq06bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s08aq07 ---
use "$DonneesNettoyees/s08aq07.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08aq07__id)
keep interview__key s08aq07__id s08aq07a s08aq07b
reshape wide s08aq07a s08aq07b, i(interview__key) j(s08aq07__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s08aq07a* s08aq07b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s08bq05_R ---
use "$DonneesNettoyees/s08bq05_R.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08bq05_R__id)
keep interview__key s08bq05_R__id s08bq05a s08bq05b
reshape wide s08bq05a s08bq05b, i(interview__key) j(s08bq05_R__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s08bq05a* s08bq05b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s08bq06 ---
use "$DonneesNettoyees/s08bq06.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08bq06__id)
keep interview__key s08bq06__id s08bq06a s08bq06b s08bq06c s08bq06d
reshape wide s08bq06a s08bq06b s08bq06c s08bq06d, i(interview__key) j(s08bq06__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s08bq06a* s08bq06b* s08bq06c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s08bq07 ---
use "$DonneesNettoyees/s08bq07.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08bq07__id)
keep interview__key s08bq07__id s08bq07a s08bq07b s08bq07d
reshape wide s08bq07a s08bq07b s08bq07d, i(interview__key) j(s08bq07__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s08bq07a* s08bq07b* s08bq07d*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s08cq06 ---
use "$DonneesNettoyees/s08cq06.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08cq06__id)
keep interview__key s08cq06__id s08cq06a s08cq06b s08cq06c s08cq06d
reshape wide s08cq06a s08cq06b s08cq06c s08cq06d, i(interview__key) j(s08cq06__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s08cq06a* s08cq06b* s08cq06c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s08cq07 ---
use "$DonneesNettoyees/s08cq07.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08cq07__id)
keep interview__key s08cq07__id s08cq07a s08cq07b s08cq07c s08cq07d
reshape wide s08cq07a s08cq07b s08cq07c s08cq07d, i(interview__key) j(s08cq07__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s08cq07a* s08cq07b* s08cq07c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s08dq01 ---
use "$DonneesNettoyees/s08dq01.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08dq01__id)
keep interview__key s08dq01__id s08dq01a s08dq01b
reshape wide s08dq01a s08dq01b, i(interview__key) j(s08dq01__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s08dq01a* s08dq01b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s08dq02 ---
use "$DonneesNettoyees/s08dq02.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08dq02__id)
keep interview__key s08dq02__id s08dq02a s08dq02b s08dq02c s08dq02d s08dq02e
reshape wide s08dq02a s08dq02b s08dq02c s08dq02d s08dq02e, i(interview__key) j(s08dq02__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s08dq02a* s08dq02b* s08dq02c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s08eq01 ---
use "$DonneesNettoyees/s08eq01.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08eq01__id)
keep interview__key s08eq01__id s08eq01a s08eq01b s08eq01c s08eq01d s08eq01e s08eq01f
reshape wide s08eq01a s08eq01b s08eq01c s08eq01d s08eq01e s08eq01f, i(interview__key) j(s08eq01__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s08eq01a* s08eq01b* s08eq01c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s08eq02 ---
use "$DonneesNettoyees/s08eq02.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08eq02__id)
keep interview__key s08eq02__id s08eq02a s08eq02b s08eq02c s08eq02d s08eq02e s08eq02f
reshape wide s08eq02a s08eq02b s08eq02c s08eq02d s08eq02e s08eq02f, i(interview__key) j(s08eq02__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s08eq02a* s08eq02b* s08eq02c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape s08eq03 ---
use "$DonneesNettoyees/s08eq03.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08eq03__id)
keep interview__key s08eq03__id s08eq03a s08eq03b s08eq03c s08eq03d
reshape wide s08eq03a s08eq03b s08eq03c s08eq03d, i(interview__key) j(s08eq03__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", nogen
tabstat s08eq03a* s08eq03b* s08eq03c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace


/*=============================================================================
FIN : Base_Offre_merge.dta contient maintenant toutes les variables des
      rosters en format wide, mergees sur interview__key.
=============================================================================*/
di as result _newline "===== reshap_global.do : termine ====="
di as result "Base finale : $DonneesNettoyees/Base_Offre_merge.dta"
