
/*======================================================================
ETUDES DE REFERENCE SUR LA DEMANDE DE SERVICES FINANCIERS DANS L'UEMOA
                         ENQUETE SUR L'OFFRE
						 
         Programme pour le traitement et l'analyse des données
Programme rédigé par Adama TIENDREBEOGO, Expert Statisticien du Consortium
En cas de besoin de précision, Email: tabz822@yahoo.fr
======================================================================*/

clear
clear matrix
set mem 300m
set more off
set seed 19850829

/*=============================================================================
I.PARAMETRES DU PROGRAMMME
=============================================================================*/

**Date de telechargement des données et du controle qualité 

/*Repertoires*/ 
local workdir		"D:\gdi_traitement\Programmes\v5\programme_Offre_travail_SN\programme_Offre"
global Inputs			"`workdir'/Inputs"
global AutresInputs			"`workdir'/AutresInputs"
global DonneesProvisoires "`workdir'/DonneesProvisoires"
global DonneesNettoyees "`workdir'/DonneesNettoyees"
global Outputs		"`workdir'/Outputs"
global Log		"`workdir'/Log"

*Fichier Log
*log using "$Log/EtudeSF_Offre.log",replace

/*Fixation des macros*/ 
*Dossier principal 
*global dossPrinc "OffreServiceFinSN2_3_STATA_All_20260427T1112Z"

*Fichier principal 
global fichPrinc "OffreServiceFinSN2"



*Population adultes
global popAdultes 7000000

* Format reutilisable pour les montants FCFA
global FMT_FCFA  "%20.0fc"
global FMT_PCT   "%5.1f"

* programmes fonctions 
global prog_dir "`workdir'/dofiles"
******************
set more 1

/*-----------------------------------------------------------------------------
Charger les programmes de service Conçu par Arthur pour l'ehcvm
-----------------------------------------------------------------------------*/
include "$prog_dir\appendAll.do" 

/*=============================================================================
II.PREPARATION ET GESTION DES DONNEES
=============================================================================*/

*Deziper le dossier principal et ranger les fichiers dans le dossier Provisoire
/*clear 
cd  "$DonneesProvisoires"
unzipfile  "`workdir'/Inputs/${dossPrinc}.zip", replace 
*/
/*-----------------------------------------------------------------------------
Répertoires avec des fichiers Stata à la racine
-----------------------------------------------------------------------------*/

local dirs "DonneesProvisoires"

foreach dir of local dirs {

    // Résoudre le nom du global (ex : data_dir_temp → ${data_dir_temp})
    local path "${`dir'}"

    // Lister tous les fichiers .dta du répertoire
    local files : dir "`path'" files "*.dta"

    // Supprimer chaque fichier
    foreach file of local files {
        rm "`path'/`file'"
    }
}

/*=============================================================================
Fusionner les bases
=============================================================================*/

/*-----------------------------------------------------------------------------
Toutes les bases
-----------------------------------------------------------------------------*/

* confirm that the download folder contains sub-folders
local data_folders : dir "$Inputs" dirs "*", respectcase

capture assert `"`data_folders'"' ! = ""
if _rc != 0 {
    di as error "Le répertoire /Inputs/ doit contenir des sous-répertoires qui, eux, contiennent des fichiers dta."
    error 1
}

* append together same-named files from different template versions
appendAll, 							    ///
	inputDir("$Inputs") 		    ///	où chercher les données téléchargées
	outputDir("$DonneesProvisoires")    /// où sauvegarder la concatination

	
	


*Ajouter les variables d'identifications dans toutes les bases 
local f "s01aq27a s01bq01 localites categoriesClients categoriesComptes s01bq04 typesProdDepots s02aq02_2 s02aq03_01 s02aq03_9_R s02bq01a s02bq01b s02bq01c s02bq02 s02bq03 s02bq04a s02bq04b s02bq04c s02bq04d s02cq01a s02cq01b s02cq01c s02cq02a s02cq03a s02cq03b s02cq03c s02cq03d s02dq05 s02dq06a s04aq06b s04aq06c s03aq01_1 s03aq02 s03aq02a s03aq03 s03aq04 s03aq05a s03aq05b s03aq05c s03aq05d s03cq01a s03cq01b s03dq01a s03dq01b s04aq01 s04aq02 s04bq01a s04bq01b s04cq01 s04cq02 s03eq01a s03eq01b s05bq01_1a s05bq01_2a s05bq01_3a s05bq01_4a s05bq01_5a_R s05bq01_1b s05bq01_2b s05bq01_3b s05bq01_4b s05bq01_5b_R s05cq02_4 s05cq02_5 s07aq01a s07aq01b s07aq01c s07aq01d s07bq01a s07bq02a s07bq02b s07bq02c s08aq02 s08aq03 s08aq04 s08aq05 s08aq06a s08aq06b s08aq07 s08bq05_R s08bq06 s08bq07 s08cq05_R s08cq06 s08cq07 s08dq01 s08dq02 s08eq01 s08eq02 s08eq03"
foreach data of local f {
use "$DonneesProvisoires/`data'.dta", clear 
merge m:1 interview__key using "$DonneesProvisoires/${fichPrinc}.dta", keepusing(s01aq01 s01aq02 s01aq03 s01aq04)
order s01aq01 s01aq02 s01aq03 s01aq04
save "$DonneesProvisoires/`data'.dta", replace
 }


/*=============================================================================
III.APUREMENT DES DONNEES
=============================================================================*/

/*===II.1.Les questions/variables du fichier principal===*/

*Le fichier OffreServiceFin
clear
use "$DonneesProvisoires/${fichPrinc}.dta"

order s01bq02_1*

ta s01aq01, mi
// br if s01aq01 > 100
drop if s01aq01 == .
tab s01aq08, mi


//  1 Banque
// finao --> Banque
replace s01aq01 = 1 if regexm(s01aq03, "FINAO")
replace s01aq03 = "BBGSN" if s01aq03 == "BBSM"
//  BSiC Holding a supprimer 
drop if interview__key == "98-95-55-22"
drop if interview__key =="41-60-08-74"
// wafa cash --> Banque
replace s01aq01 = 1 if regexm(s01aq03, "WAFA")
// CISA --> CI
replace s01aq03 = "CI" if s01aq03 == "CISA"
// corriger doublons BAOBAB
drop if interview__key=="55-28-99-17"
// ASKIA UNE LIGNE S DROPER
drop if interview__key=="64-86-43-84"
// IMPAXIS ET EVEREST A SUPPRIMER 
drop if interview__key=="80-64-46-72"
// CBAO
drop if interview__key=="36-02-32-49"
// sunu bank
replace s01aq02 = "SUNU Bank" if s01aq03 == "BiCIS"
// Credit du Senegal
drop if interview__key=="41-60-08-74"
// Banque islamique 
drop if interview__key=="11-44-01-82"


tab s01aq02 if s01aq01 == 1


//  2 IMF
tab s01aq02 if s01aq01 == 2


//  3 Poste
tab s01aq02 if s01aq01 == 3

//  4 Trésor (pas encore collecté)


//  5 Assurance
tab s01aq02 if s01aq01 == 5
drop if interview__key=="53-49-22-74"

//  6 EME
tab s01aq02 if s01aq01 == 6
// Alios finance 
drop if interview__key=="62-71-06-00"

//  7 Intervenants commerciaux de l'AMF – UEMOA
tab s01aq02 if s01aq01 == 7
drop if interview__key=="91-67-01-93"

//  8 Fonds de garantie
tab s01aq02 if s01aq01 == 8
replace s01aq01 = 10 if (interview__key=="06-60-99-04")

//  9 Entreprise exerçant des activités de crédit-bail 
tab s01aq03 if s01aq01 == 9
replace s01aq01 = 9 if interview__key == "40-40-63-48"
replace s01aq01 = 9 if interview__key == "88-44-10-57"
replace s01aq01 = 9 if interview__key == "24-80-54-59"
drop if interview__key == "06-95-39-28" // a regarder 

// 10 Fonds nationaux
tab s01aq02 if s01aq01 == 10
drop if interview__key=="95-79-62-42"

// 11 Caisse de retraites (prive et publique)
tab s01aq02 if s01aq01 == 11
// IPRESS
// SONAM


// 12 Entreprise exerçant des activités de capital-risque et de capital investissement
tab s01aq02 if s01aq01 == 12
// 44-94-93-79 a regarder Partech


// CONTROLE DE COHERENCE 
// secteurs d'activités
drop if interview__key=="08-64-95-14"
ta s01aq13, mi //  trouver comment harmoniser

tab1 s01aq14__*, mi
tab s01aq21, mi
tab s01aq22, mi // .a a regarder
tab s01aq23, mi // .a a regarder (prendre la liste des systemique)
tab s01aq24, mi // .a a regarder
tab s01aq25, mi
tab s01aq26a, mi
tab s01aq26b, mi
tab s01aq26c, mi


save "`workdir'/DonneesNettoyees/${fichPrinc}.dta", replace 




/*===II.2.Les autres questions par section===*/

/*I.PRESENTATION GENERALE*/

*Le fichier s01aq27a
clear
use "$DonneesProvisoires/s01aq27a.dta"
// s01aq27a regarder les modalités 3 et 4
// supprimer les lignes deja supprimées dans la base principal



stop
save "`workdir'/DonneesNettoyees/s01aq27a.dta", replace 



*Le fichier s01bq01
clear
use "$DonneesProvisoires/s01bq01.dta"

*Verifier la liste des regions 
ta s01bq01__id //

*verification des localités 
list  s01aq03 s01bq01a__0  // harmoniser la liste des localités


save "$DonneesNettoyees/s01bq01.dta", replace 

*Le fichier localites


clear
use "$DonneesProvisoires/localites.dta"
// Nombre d'agences
tab s01bq01b, mi // regarder les .a et les 0

// Nombre de points express
tab s01bq01c, mi // regarder les .a et les 0

// Nombre de caisse
tab s01bq01d, mi // regarder les .a (36) et les 0

total s01bq01b 
total s01bq01c

// les autres indicateurs

total s01bq01e 
total s01bq01f 
total s01bq01g 
total s01bq01h 
total s01bq01i 
total s01bq01j 
total s01bq01k


save "$DonneesNettoyees/localites.dta", replace 

*Le fichier categoriesClients
clear
use "$DonneesProvisoires/categoriesClients.dta"

*Une erreur detecté (diff total=10). L'institution confirme une erreur au niveau du total. A corriger
replace s01bq03ca=77 if interview__key=="07-05-13-85" & categoriesClients__id==2

*Verifions les totaux en ligne
gen Somme_catClien_TL=s01bq03aa+ s01bq03ba
gen diff_catClien_TL=Somme_catClien_TL-s01bq03ca
ta diff_catClien_TL

// on statue sur la methode d'imputation

*Verifions les totaux en Collone
*bys interview__key: egen Somme_catClien_TCH=total(s01bq03aa) if categoriesClients__id!=

save "$DonneesNettoyees/categoriesClients.dta", replace 



*Le fichier categoriesComptes
clear
use "$DonneesProvisoires/categoriesComptes.dta"
total s01bq03ab 
total s01bq03bb 
total s01bq03cb

// convenir de la methode d'imputation

save "$DonneesNettoyees/categoriesComptes.dta", replace 

*Le fichier s01bq04
clear
use "$DonneesProvisoires/s01bq04.dta"

total s01bq04aa 
total s01bq04ab 
total s01bq04ac 
total s01bq04ad 
total s01bq04ae 
total s01bq04af

total s01bq04ba 
total s01bq04bb 
total s01bq04bc 
total s01bq04bd 
total s01bq04be 
total s01bq04bf


save "$DonneesNettoyees/s01bq04.dta", replace 



/*II. BANQUES-IMF-POSTE-TRESORS*/

*Le fichier typesProdDepots
clear
use "$DonneesProvisoires/typesProdDepots.dta"

tab typesProdDepots__id, mi
drop if typesProdDepots == .
tab s02aq01_2a, mi 
tab s02aq01_2b, mi 
tab s02aq01_3a, mi 
tab s02aq01_3b, mi 
tab s02aq01_3c, mi 
tab s02aq01_3d, mi



save "$DonneesNettoyees/typesProdDepots.dta", replace 

*Le fichier s02aq02_2
clear
use "$DonneesProvisoires/s02aq02_2.dta"


// open_roster, file(s02aq02_2) regtot(s02aq02_2__id) money(s02aq02_2a)

* Distribution effectifs par region
tab s02aq02_2__id, mi

* Statistiques montants par region
tabstat_money s02aq02_2a, by(s02aq02_2__id)

* Tableau croise type institution x region
table s02aq02_2__id s01aq01, ///
    statistic(sum s02aq02_2a) ///
    nformat($FMT_FCFA)


tab s02aq02_2__id, mi
fmt_fcfa s02aq02_2a
sum s02aq02_2a, detail


save "$DonneesNettoyees/s02aq02_2.dta", replace 

*Le fichier s02aq03_01
clear
use "$DonneesProvisoires/s02aq03_01.dta"

tab s02aq03_01__id, mi
tab s01aq01 if s02aq03_01__id == . // mettre non applicable
tab s01aq01 if s02aq03_01a == . 
tab s02aq03_01_autre 
tabstat s02aq03_01a , by(s02aq03_01__id) stat(mean N) 
tabstat s02aq03_01b, by(s02aq03_01__id) stat(mean N) 
 


save "$DonneesNettoyees/s02aq03_01.dta", replace 

*Le fichier s02aq03_9_R
clear
use "$DonneesProvisoires/s02aq03_9_R.dta"
tab s01aq01 if s02aq03_9_R__id == .
tabstat s02aq03_9a , by(s02aq03_9_R__id) stat(mean sum N) format($FMT_FCFA) // on s'attend a 6000 M
tabstat s02aq03_9b , by(s02aq03_9_R__id) stat(mean sum N) format($FMT_FCFA)
tab s02aq03_9a // regarder comment.dta




save "$DonneesNettoyees/s02aq03_9_R.dta", replace 

*Le fichier s02bq01a
clear
use "$DonneesProvisoires/s02bq01a.dta"
tabstat s02bq01aa , by(s02bq01a__id) stat(mean sum N) format($FMT_FCFA) mi
tabstat s02bq01ab , by(s02bq01a__id) stat(mean sum N) format($FMT_FCFA)
tab s02bq01aa, mi // supprimer les .

 

save "$DonneesNettoyees/s02bq01a.dta", replace 

*Le fichier s02bq01b
clear
use "$DonneesProvisoires/s02bq01b.dta"
  
tab s02bq01ba, mi // supprimer les .
tab s02bq01bb, mi // supprimer les .

tabstat s02bq01ba , by(s02bq01b__id) stat(mean sum N) format($FMT_FCFA) mi nototal
tabstat s02bq01bb , by(s02bq01b__id) stat(mean sum N) format($FMT_FCFA) mi nototal


save "$DonneesNettoyees/s02bq01b.dta", replace 

*Le fichier s02bq01c
clear
use "$DonneesProvisoires/s02bq01c.dta"
tab s02bq01c__id, mi // supprimer les .
tabstat s02bq01ca , by(s02bq01c__id) stat(mean sum N) format($FMT_FCFA) mi nototal
tabstat s02bq01cb , by(s02bq01c__id) stat(mean sum N) format($FMT_FCFA) mi nototal

  

save "$DonneesNettoyees/s02bq01c.dta", replace 

*Le fichier s02bq02
clear
use "`workdir'/DonneesProvisoires/s02bq02.dta"

save "`workdir'/DonneesNettoyees/s02bq02.dta", replace 

*Le fichier s02bq03
clear
use "`workdir'/DonneesProvisoires/s02bq03.dta"

save "`workdir'/DonneesNettoyees/s02bq03.dta", replace 

*Le fichier s02bq04a
clear
use "`workdir'/DonneesProvisoires/s02bq04a.dta"

save "`workdir'/DonneesNettoyees/s02bq04a.dta", replace 

*Le fichier s02bq04b
clear
use "`workdir'/DonneesProvisoires/s02bq04b.dta"

save "`workdir'/DonneesNettoyees/s02bq04b.dta", replace 

*Le fichier s02bq04c
clear
use "`workdir'/DonneesProvisoires/s02bq04c.dta"

save "`workdir'/DonneesNettoyees/s02bq04c.dta", replace 

*Le fichier s02bq04d
clear
use "`workdir'/DonneesProvisoires/s02bq04d.dta"

save "`workdir'/DonneesNettoyees/s02bq04d.dta", replace 

*Le fichier s02cq01a
clear
use "`workdir'/DonneesProvisoires/s02cq01a.dta"

save "`workdir'/DonneesNettoyees/s02cq01a.dta", replace 

*Le fichier s02cq01b
clear
use "`workdir'/DonneesProvisoires/s02cq01b.dta"

save "`workdir'/DonneesNettoyees/s02cq01b.dta", replace 

*Le fichier s02cq01c
clear
use "`workdir'/DonneesProvisoires/s02cq01c.dta"

save "`workdir'/DonneesNettoyees/s02cq01c.dta", replace 

*Le fichier s02cq02a
clear
use "`workdir'/DonneesProvisoires/s02cq02a.dta"

save "`workdir'/DonneesNettoyees/s02cq02a.dta", replace 

*Le fichier s02cq03a
clear
use "`workdir'/DonneesProvisoires/s02cq03a.dta"

save "`workdir'/DonneesNettoyees/s02cq03a.dta", replace 

*Le fichier s02cq03b
clear
use "`workdir'/DonneesProvisoires/s02cq03b.dta"

save "`workdir'/DonneesNettoyees/s02cq03b.dta", replace 

*Le fichier s02cq03c
clear
use "`workdir'/DonneesProvisoires/s02cq03c.dta"

save "`workdir'/DonneesNettoyees/s02cq03c.dta", replace
 
*Le fichier s02cq03d
clear
use "`workdir'/DonneesProvisoires/s02cq03d.dta"

save "`workdir'/DonneesNettoyees/s02cq03d.dta", replace 

*Le fichier s02dq05
clear
use "`workdir'/DonneesProvisoires/s02dq05.dta"

*Verifier les nombres et montants des cartes de credits pour clients- particuliers

*Nombre
ta s02dq05a if s02dq05__id==1
sum s02dq05a if s02dq05__id==1

ta s02dq05b if s02dq05__id==1
sum s02dq05b if s02dq05__id==1



save "`workdir'/DonneesNettoyees/s02dq05.dta", replace 

*Le fichier s02dq06a
clear
use "`workdir'/DonneesProvisoires/s02dq06a.dta"

save "`workdir'/DonneesNettoyees/s02dq06a.dta", replace 

*Le fichier s04aq06b
clear
use "`workdir'/DonneesProvisoires/s04aq06b.dta"

save "`workdir'/DonneesNettoyees/s04aq06b.dta", replace 

*Le fichier s04aq06c
clear
use "`workdir'/DonneesProvisoires/s04aq06c.dta"

save "`workdir'/DonneesNettoyees/s04aq06c.dta", replace 


/*III. ASSURANCES*/

*Le fichier s03aq01_1
clear
use "$DonneesProvisoires/s03aq01_1.dta"
keep if _merge == 3 // pour toutes les bases garder uniquement les matched

ds s03aq01_1*, has(type numeric)
tabstat s03aq01_1a s03aq01_1b s03aq01_1c s03aq01_1d, by(s03aq01_1__id) stat(sum) format($FMT_FCFA) mi nototal // les montants renseigné semblent peu

tabstat s03aq01_1e s03aq01_1f s03aq01_1g s03aq01_1h, by(s03aq01_1__id) stat(sum) format($FMT_FCFA) mi nototal 
// on peut integrer un poids d'ajustement
save "$DonneesNettoyees/s03aq01_1.dta", replace 

*Le fichier s03aq02
clear
use "$DonneesProvisoires/s03aq02.dta"


save "$DonneesNettoyees/s03aq02.dta", replace 

*Le fichier s03aq02a
clear
use "$DonneesProvisoires/s03aq02a.dta"
tab s03aq02__id 
// s03aq02a__id 
// s03aq02b


save "$DonneesNettoyees/s03aq02a.dta", replace 

*Le fichier s03aq03
clear
use "$DonneesProvisoires/s03aq03.dta"

save "$DonneesNettoyees/s03aq03.dta", replace 

*Le fichier s03aq04
clear
use "$DonneesProvisoires/s03aq04.dta"
keep if _merge == 3
tab s03aq04__id 
tabstat s03aq04a s03aq04b s03aq04c s03aq04d, by(s03aq04__id) stat(sum) format($FMT_FCFA) mi nototal

tabstat s03aq04e s03aq04f s03aq04g s03aq04h, by(s03aq04__id) stat(sum) format($FMT_FCFA) mi nototal

// revoir les montants et les valeurs dans cette base


save "$DonneesNettoyees/s03aq04.dta", replace 

*Le fichier s03aq05a
clear
use "$DonneesProvisoires/s03aq05a.dta"
keep if _merge == 3
tab s03aq05a__id 
tabstat s03aq05aa s03aq05ab, by(s03aq05a__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s03aq05ac s03aq05ad, by(s03aq05a__id) stat(sum) format($FMT_FCFA) mi nototal

save "$DonneesNettoyees/s03aq05a.dta", replace 

*Le fichier s03aq05b
clear
use "`workdir'/DonneesProvisoires/s03aq05b.dta"

save "`workdir'/DonneesNettoyees/s03aq05b.dta", replace 

*Le fichier s03aq05c
clear
use "`workdir'/DonneesProvisoires/s03aq05c.dta"

save "`workdir'/DonneesNettoyees/s03aq05c.dta", replace 

*Le fichier s03aq05d
clear
use "`workdir'/DonneesProvisoires/s03aq05d.dta"

save "`workdir'/DonneesNettoyees/s03aq05d.dta", replace 

*Le fichier s03cq01a
clear
use "`workdir'/DonneesProvisoires/s03cq01a.dta"

save "`workdir'/DonneesNettoyees/s03cq01a.dta", replace 

*Le fichier s03cq01b
clear
use "`workdir'/DonneesProvisoires/s03cq01b.dta"

save "`workdir'/DonneesNettoyees/s03cq01b.dta", replace 

*Le fichier s03dq01a
clear
use "$DonneesProvisoires/s03dq01a.dta"
keep if _merge == 3
// s03dq01a__id s03dq01aa s03dq01ab s03dq01ac

save "$DonneesNettoyees/s03dq01a.dta", replace 

*Le fichier s03dq01b
clear
use "`workdir'/DonneesProvisoires/s03dq01b.dta"

save "`workdir'/DonneesNettoyees/s03dq01b.dta", replace 



*Le fichier s03eq01a
clear
use "`workdir'/DonneesProvisoires/s03eq01a.dta"

save "`workdir'/DonneesNettoyees/s03eq01a.dta", replace 


*Le fichier s03eq01b
clear
use "`workdir'/DonneesProvisoires/s03eq01b.dta"

save "`workdir'/DonneesNettoyees/s03eq01b.dta", replace 



/*IV. ÉTABLISSEMENT DE MONNAIE ÉLECTRONIQUE (EME)*/


*Le fichier s04aq01
clear
use "$DonneesProvisoires/s04aq01.dta"
keep if _merge == 3
tabstat s04aq01a s04aq01b, by(s04aq01__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s04aq01c s04aq01d, by(s04aq01__id) stat(sum) format($FMT_FCFA) mi nototal

save "$DonneesNettoyees/s04aq01.dta", replace 


*Le fichier s04aq02
clear
use "$DonneesProvisoires/s04aq02.dta"
keep if _merge == 3
tabstat s04aq02a s04aq02b, by(s04aq02__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s04aq02c s04aq02d, by(s04aq02__id) stat(sum) format($FMT_FCFA) mi nototal




save "$DonneesNettoyees/s04aq02.dta", replace 


*Le fichier s04bq01a
clear
use "`workdir'/DonneesProvisoires/s04bq01a.dta"

save "`workdir'/DonneesNettoyees/s04bq01a.dta", replace 


*Le fichier s04bq01b
clear
use "`workdir'/DonneesProvisoires/s04bq01b.dta"

save "`workdir'/DonneesNettoyees/s04bq01b.dta", replace 


*Le fichier s04cq01
clear
use "`workdir'/DonneesProvisoires/s04cq01.dta"

save "`workdir'/DonneesNettoyees/s04cq01.dta", replace 


*Le fichier s04cq02
clear
use "`workdir'/DonneesProvisoires/s04cq02.dta"

save "`workdir'/DonneesNettoyees/s04cq02.dta", replace 

*Le fichier s03eq01a
clear
use "$DonneesProvisoires/s03eq01a.dta"
keep if _merge == 3
tabstat s03dq01ea s03dq01eb s03dq01ec, by(s03eq01a__id) stat(sum) format($FMT_FCFA) mi nototal

save "$DonneesNettoyees/s03eq01a.dta", replace 
 




/*V.QUALITÉ : BANQUES, IMF, POSTE, TRESOR*/

*Le fichier s05bq01_1a
clear
use "$DonneesProvisoires/s05bq01_1a.dta"
keep if _merge == 3
tabstat s05bq01_2aa s05bq01_2ab s05bq01_2ac, by(s05bq01_2a__id) stat(sum) format($FMT_FCFA) mi nototal




save "$DonneesNettoyees/s05bq01_1a.dta", replace 


*Le fichier s05bq01_2a
clear
use "$DonneesProvisoires/s05bq01_2a.dta"
keep if _merge == 3
tabstat s05bq01_1aa s05bq01_1ab s05bq01_1ac, by(s05bq01_1a__id) stat(sum) format($FMT_FCFA) mi nototal


save "$DonneesNettoyees/s05bq01_2a.dta", replace 


*Le fichier s05bq01_3a
clear
use "$DonneesProvisoires/s05bq01_3a.dta"
keep if _merge == 3
tabstat s05bq01_3aa s05bq01_3ab s05bq01_3ac, by(s05bq01_3a__id) stat(sum) format($FMT_FCFA) mi nototal

// calculer les differences et decider d'une méthode d'imputation
save "$DonneesNettoyees/s05bq01_3a.dta", replace 


*Le fichier s05bq01_4a
clear
use "`workdir'/DonneesProvisoires/s05bq01_4a.dta"
// faire le mapping
save "`workdir'/DonneesNettoyees/s05bq01_4a.dta", replace 


*Le fichier s05bq01_5a_R
clear
use "$DonneesProvisoires/s05bq01_5a_R.dta"
keep if _merge == 3
tabstat s05bq01_5aa s05bq01_5ab s05bq01_5ac, by(s05bq01_5a_R__id) stat(sum) format($FMT_FCFA) mi nototal

save "$DonneesNettoyees/s05bq01_5a_R.dta", replace 


*Le fichier s05bq01_1b
clear
use "$DonneesProvisoires/s05bq01_1b.dta"
keep if _merge == 3
tabstat s05bq01_5aa s05bq01_5ab s05bq01_5ac, by(s05bq01_5a_R__id) stat(sum) format($FMT_FCFA) mi nototal


save "$DonneesNettoyees/s05bq01_1b.dta", replace 


*Le fichier s05bq01_2b
clear
use "`workdir'/DonneesProvisoires/s05bq01_2b.dta"

save "`workdir'/DonneesNettoyees/s05bq01_2b.dta", replace 


*Le fichier s05bq01_3b
clear
use "`workdir'/DonneesProvisoires/s05bq01_3b.dta"

save "`workdir'/DonneesNettoyees/s05bq01_3b.dta", replace 


*Le fichier s05bq01_4b
clear
use "$DonneesProvisoires/s05bq01_4b.dta"
keep if _merge == 3
tabstat s05bq01_4ba s05bq01_4bb s05bq01_4bc, by(s05bq01_4b__id) stat(sum) format($FMT_FCFA) mi nototal
 

save "$DonneesNettoyees/s05bq01_4b.dta", replace 


*Le fichier s05bq01_5b_R
clear
use "$DonneesProvisoires/s05bq01_5b_R.dta"
keep if _merge == 3
la li s05bq01_1b__id
tabstat s05bq01_1ba s05bq01_1bb s05bq01_1bc, by(s05bq01_1b__id) stat(sum) format($FMT_FCFA) mi


save "$DonneesNettoyees/s05bq01_5b_R.dta", replace 


*Le fichier s05cq02_4
clear
use "$DonneesProvisoires/s05cq02_4.dta"
keep if _merge == 3
la li s05cq02_4__id
tabstat s05cq02_4a s05cq02_4b s05cq02_4c, by(s05cq02_4__id) stat(sum) format($FMT_FCFA) mi


save "$DonneesNettoyees/s05cq02_4.dta", replace 


*Le fichier s05cq02_5
clear
use "$DonneesProvisoires/s05cq02_5.dta"
keep if _merge == 3
la li s05cq02_5__id
tabstat s05cq02_5a s05cq02_5b s05cq02_5c, by(s05cq02_5__id) stat(sum) format($FMT_FCFA) mi
save "$DonneesNettoyees/s05cq02_5.dta", replace 



/*VI. OPERATIONS DE REFINANCEMENTS SPECIFIQUES AUX IMF*/


/*VII. TRANSFERTS : BANQUES, IMF, POSTE, TRESOR, SOCIETES DE TRANSFERTS D'ARGENT*/

*Le fichier s07aq01a
clear
use "$DonneesProvisoires/s07aq01a.dta"
keep if _merge == 3
la li 
tabstat s05bq01_5ba s05bq01_5bb s05bq01_5bc, by(s05bq01_5b_R__id) stat(sum) format($FMT_FCFA) mi


save "$DonneesNettoyees/s07aq01a.dta", replace 


*Le fichier s07aq01b
clear
use "$DonneesProvisoires/s07aq01b.dta"
keep if _merge == 3
la li s07aq01b__id
tabstat s07aq01ba s07aq01bb s07aq01bc s07aq01bd, by(s07aq01b__id) stat(sum) format($FMT_FCFA) mi


save "$DonneesNettoyees/s07aq01b.dta", replace 


*Le fichier s07aq01c
clear
use "$DonneesProvisoires/s07aq01c.dta"
keep if _merge == 3
la li s07aq01c__id
tabstat s07aq01ca s07aq01cb s07aq01cc s07aq01cd, by(s07aq01c__id) stat(sum) format($FMT_FCFA) mi
// regarder les 99


save "$DonneesNettoyees/s07aq01c.dta", replace 


*Le fichier s07aq01d
clear
use "$DonneesProvisoires/s07aq01d.dta"
keep if _merge == 3
la li s07aq01d__id
tabstat s07aq01da s07aq01db s07aq01dc s07aq01dd, by(s07aq01d__id) stat(sum) format($FMT_FCFA) mi not


save "$DonneesNettoyees/s07aq01d.dta", replace 


*Le fichier s07bq01a
clear
use "$DonneesProvisoires/s07bq01a.dta"
keep if _merge == 3
la li s07bq01a__id
tabstat s07bq01aa s07bq01ab s07bq01ac s07bq01ad s07bq01ae s07bq01af s07bq01ag s07bq01ah s07bq01ai s07bq01aj, by(s07bq01a__id) stat(sum) format($FMT_FCFA) mi not

save "$DonneesNettoyees/s07bq01a.dta", replace 


*Le fichier s07bq02a
clear
use "$DonneesProvisoires/s07bq02a.dta"
keep if _merge == 3
la li s07bq02a__id
tabstat s07bq02aa s07bq02ab s07bq02ac s07bq02ad s07bq02ae s07bq02af s07bq02ag s07bq02ah s07bq02ai s07bq02aj, by(s07bq02a__id) stat(sum) format($FMT_FCFA) mi not


save "$DonneesNettoyees/s07bq02a.dta", replace 


*Le fichier s07bq02b
clear
use "$DonneesProvisoires/s07bq02b.dta"
keep if _merge == 3
la li s07bq02b__id // regarder la liste
tabstat s07bq02ba s07bq02bb s07bq02bc s07bq02bd, by(s07bq02b__id) stat(sum) format($FMT_FCFA) mi not



save "$DonneesNettoyees/s07bq02b.dta", replace 


*Le fichier s07bq02c
clear
use "$DonneesProvisoires/s07bq02c.dta"

keep if _merge == 3
la li s07bq02c__id // regarder la liste base comment.dta
tabstat s07bq02ca s07bq02cb s07bq02cc, by(s07bq02c__id) stat(sum) format($FMT_FCFA) mi not

save "$DonneesNettoyees/s07bq02c.dta", replace 



/*VIII. AUTRES INSTITUTIONS FINANCIERES ET ASSIMILEES*/

*Le fichier s08aq02
clear
use "$DonneesProvisoires/s08aq02.dta"
keep if _merge == 3
la li s08aq02__id 
tabstat s08aq02a s08aq02b s08aq02c s08aq02d s08aq02e, by(s08aq02__id) stat(sum) format($FMT_FCFA) mi not

// mettre des filtres pour les régions non concernées

save "$DonneesNettoyees/s08aq02.dta", replace 


*Le fichier s08aq03
clear
use "$DonneesProvisoires/s08aq03.dta"
keep if _merge == 3
la li s08aq03__id 
tabstat s08aq03a s08aq03b s08aq03c s08aq03d s08aq03e, by(s08aq03__id) stat(sum) format($FMT_FCFA) mi not


save "$DonneesNettoyees/s08aq03.dta", replace 


*Le fichier s08aq04
clear
use "$DonneesProvisoires/s08aq04.dta"
keep if _merge == 3
la li s08aq04__id 
tabstat s08aq04a s08aq04b, by(s08aq04__id) stat(sum) format($FMT_FCFA) mi not


save "$DonneesNettoyees/s08aq04.dta", replace 


*Le fichier s08aq05
clear
use "$DonneesProvisoires/s08aq05.dta"
keep if _merge == 3
la li s08aq04__id 
tabstat s08aq04a s08aq04b, by(s08aq04__id) stat(sum) format($FMT_FCFA) mi not

save "$DonneesNettoyees/s08aq05.dta", replace 


*Le fichier s08aq06a
clear
use "$DonneesProvisoires/s08aq06a.dta"


save "$DonneesNettoyees/s08aq06a.dta", replace 


*Le fichier s08aq06b
clear
use "$DonneesProvisoires/s08aq06b.dta"

save "$DonneesNettoyees/s08aq06b.dta", replace 


*Le fichier s08aq07
clear
use "$DonneesProvisoires/s08aq07.dta"

save "$DonneesNettoyees/s08aq07.dta", replace 


*Le fichier s08bq05_R
clear
use "$DonneesProvisoires/s08bq05_R.dta"

save "$DonneesNettoyees/s08bq05_R.dta", replace

 
*Le fichier s08bq06
clear
use "$DonneesProvisoires/s08bq06.dta"

save "$DonneesNettoyees/s08bq06.dta", replace 


*Le fichier s08bq07
clear
use "$DonneesProvisoires/s08bq07.dta"

save "$DonneesNettoyees/s08bq07.dta", replace 


*Le fichier s08cq05_R
clear
use "$DonneesProvisoires/s08cq05_R.dta"

save "$DonneesNettoyees/s08cq05_R.dta", replace 


*Le fichier s08cq06
clear
use "$DonneesProvisoires/s08cq06.dta"

save "$DonneesNettoyees/s08cq06.dta", replace 


*Le fichier s08cq07
clear
use "$DonneesProvisoires/s08cq07.dta"

save "$DonneesNettoyees/s08cq07.dta", replace 


*Le fichier s08dq01
clear
use "$DonneesProvisoires/s08dq01.dta"

save "$DonneesNettoyees/s08dq01.dta", replace 


*Le fichier s08dq02
clear
use "$DonneesProvisoires/s08dq02.dta"

save "$DonneesNettoyees/s08dq02.dta", replace 


*Le fichier s08eq01
clear
use "$DonneesProvisoires/s08eq01.dta"

save "$DonneesNettoyees/s08eq01.dta", replace 


*Le fichier s08eq02
clear
use "$DonneesProvisoires/s08eq02.dta"

save "$DonneesNettoyees/s08eq02.dta", replace 


*Le fichier s08eq03
clear
use "$DonneesProvisoires/s08eq03.dta"

save "$DonneesNettoyees/s08eq03.dta", replace 





/*=============================================================================
IV.CALCUL DES INDICATEURS 
=============================================================================*/

*Indicateur1: Pourcentage de PME contraints de fournir des garanties pour tout prêt obtenu 
*Le fichier OffreServiceFin
clear
use "`workdir'/DonneesNettoyees/${fichPrinc}.dta"
ta s02aq05bb__10
gen Indicateur1=1 if  inlist(s02aq05bb__10,1,2,3)
replace Indicateur1=0 if Indicateur1!=1
lab var Indicateur1 "Pourcentage de PME contraints de fournir des garanties pour tout prêt obtenu"
ta Indicateur1


*Le fichier s07aq01b
clear
use "`workdir'/DonneesNettoyees/s07aq01b.dta"
*Indicateur3 - Fréquence de transfert de fonds (domestique, régional et international) reçus et envoyés 
keep if s07aq01b__id==99
gen ligne=_n
egen total_recus=total(s07aq01ba)
egen total_Env=total(s07aq01ba)
gen total_recusEnv=total_recus+total_Env
keep if ligne==1
save "`workdir'/DonneesNettoyees/total_recusEnvN.dta", replace
**

*Le fichier s07aq01c
clear
use "`workdir'/DonneesNettoyees/s07aq01c.dta"
*Indicateur3 - Fréquence de transfert de fonds (domestique, régional et international) reçus et envoyés 
keep if s07aq01c__id==99
gen ligne=_n
egen total_recus=total(s07aq01ca)
egen total_Env=total(s07aq01ca)
gen total_recusEnv=total_recus+total_Env
keep if ligne==1
save "`workdir'/DonneesNettoyees/total_recusEnvU.dta", replace

*Le fichier s07aq01d
clear
use "`workdir'/DonneesNettoyees/s07aq01d.dta"

*Indicateur3 - Fréquence de transfert de fonds (domestique, régional et international) reçus et envoyés 
keep if s07aq01d__id==99
gen ligne=_n
egen total_recus=total(s07aq01da)
egen total_Env=total(s07aq01da)
gen total_recusEnv=total_recus+total_Env
keep if ligne==1
save "`workdir'/DonneesNettoyees/total_recusEnvR.dta", replace

clear 
use "`workdir'/DonneesNettoyees/total_recusEnvN.dta"
append using "`workdir'/DonneesNettoyees/total_recusEnvU.dta"
append using "`workdir'/DonneesNettoyees/total_recusEnvR.dta"

egen Indicateur3=total(total_recusEnv)
format %20.0g Indicateur3
sum Indicateur3
ta Indicateur3







/*=============================================================================
V.ANALYSE DES DONNEES
=============================================================================*/






*log close
*translate "$Log/EtudeSF_Offre.log" "$Log/EtudeSF_Offre.pdf", replace
