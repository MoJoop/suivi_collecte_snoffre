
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

// * programmes fonctions 
// global prog_dir "`workdir'/dofiles"
******************
set more 1

/*-----------------------------------------------------------------------------
Charger les programmes de service Conçu par Arthur pour l'ehcvm
-----------------------------------------------------------------------------*/
// include "$prog_dir\appendAll.do" 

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

// local dirs "DonneesProvisoires"
//
// foreach dir of local dirs {
//
//     // Résoudre le nom du global (ex : data_dir_temp → ${data_dir_temp})
//     local path "${`dir'}"
//
//     // Lister tous les fichiers .dta du répertoire
//     local files : dir "`path'" files "*.dta"
//
//     // Supprimer chaque fichier
//     foreach file of local files {
//         rm "`path'/`file'"
//     }
// }

/*=============================================================================
Fusionner les bases
=============================================================================*/

/*-----------------------------------------------------------------------------
Toutes les bases
-----------------------------------------------------------------------------*/

// * confirm that the download folder contains sub-folders
// local data_folders : dir "$Inputs" dirs "*", respectcase
//
// capture assert `"`data_folders'"' ! = ""
// if _rc != 0 {
//     di as error "Le répertoire /Inputs/ doit contenir des sous-répertoires qui, eux, contiennent des fichiers dta."
//     error 1
// }
//
// * append together same-named files from different template versions
// appendAll, 							    ///
// 	inputDir("$Inputs") 		    ///	où chercher les données téléchargées
// 	outputDir("$DonneesProvisoires")    /// où sauvegarder la concatination

	
	


// *Ajouter les variables d'identifications dans toutes les bases 
// local f "s01aq27a s01bq01 localites categoriesClients categoriesComptes s01bq04 typesProdDepots s02aq02_2 s02aq03_01 s02aq03_9_R s02bq01a s02bq01b s02bq01c s02bq02 s02bq03 s02bq04a s02bq04b s02bq04c s02bq04d s02cq01a s02cq01b s02cq01c s02cq02a s02cq03a s02cq03b s02cq03c s02cq03d s02dq05 s02dq06a s04aq06b s04aq06c s03aq01_1 s03aq02 s03aq02a s03aq03 s03aq04 s03aq05a s03aq05b s03aq05c s03aq05d s03cq01a s03cq01b s03dq01a s03dq01b s04aq01 s04aq02 s04bq01a s04bq01b s04cq01 s04cq02 s03eq01a s03eq01b s05bq01_1a s05bq01_2a s05bq01_3a s05bq01_4a s05bq01_5a_R s05bq01_1b s05bq01_2b s05bq01_3b s05bq01_4b s05bq01_5b_R s05cq02_4 s05cq02_5 s07aq01a s07aq01b s07aq01c s07aq01d s07bq01a s07bq02a s07bq02b s07bq02c s08aq02 s08aq03 s08aq04 s08aq05 s08aq06a s08aq06b s08aq07 s08bq05_R s08bq06 s08bq07 s08cq05_R s08cq06 s08cq07 s08dq01 s08dq02 s08eq01 s08eq02 s08eq03"
// foreach data of local f {
// use "$DonneesProvisoires/`data'.dta", clear 
// merge m:1 interview__key using "$DonneesProvisoires/${fichPrinc}.dta", keepusing(s01aq01 s01aq02 s01aq03 s01aq04)
// order s01aq01 s01aq02 s01aq03 s01aq04
// save "$DonneesProvisoires/`data'.dta", replace
//  }


/*=============================================================================
III.APUREMENT DES DONNEES
=============================================================================*/

/*===II.1.Les questions/variables du fichier principal===*/

*Le fichier OffreServiceFin
clear
use "$DonneesNettoyees/${fichPrinc}.dta"

order interview__key s01bq02_1*

// reshape des bases 
use "$DonneesNettoyees/s01aq27a.dta", replace 
drop s01aq01 s01aq02 s01aq03 s01aq04 _merge // deja dans la base principale
reshape wide s01aq27aa s01aq27ab s01aq27ac, i(interview__key) j(s01aq27a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3)

tabstat s01aq27aa1 s01aq27ab1 s01aq27ac1 , by(s01aq01) stat(sum)

save "$DonneesNettoyees/Base_Offre_merge.dta", replace 


use "$DonneesNettoyees/s01bq01.dta", replace 
drop s01aq01 s01aq02 s01aq03 s01aq04 _merge // deja dans la base principale
drop if s01bq01__id == .
reshape wide s01bq01__id s01bq01a__0 s01bq01a__0c  s01bq01a__1 s01bq01a__1c s01bq01a__2 s01bq01a__2c s01bq01a__3 s01bq01a__3c s01bq01a__4 s01bq01a__4c s01bq01a__5 s01bq01a__5c s01bq01a__6 s01bq01a__6c s01bq01a__7 s01bq01a__7c s01bq01a__8 s01bq01a__8c s01bq01a__9 s01bq01a__9c s01bq01a__10 s01bq01a__10c s01bq01a__11 s01bq01a__11c s01bq01a__12 s01bq01a__12c s01bq01a__13 s01bq01a__13c s01bq01a__14 s01bq01a__14c s01bq01a__15 s01bq01a__15c s01bq01a__16 s01bq01a__16c s01bq01a__17 s01bq01a__17c s01bq01a__18 s01bq01a__18c s01bq01a__19 s01bq01a__19c s01bq01a__20 s01bq01a__20c s01bq01a__21 s01bq01a__21c s01bq01a__22 s01bq01a__22c s01bq01a__23 s01bq01a__23c s01bq01a__24 s01bq01a__24c s01bq01a__25 s01bq01a__25c s01bq01a__26 s01bq01a__26c s01bq01a__27 s01bq01a__27c s01bq01a__28 s01bq01a__28c s01bq01a__29 s01bq01a__29c s01bq01a__30 s01bq01a__30c s01bq01a__31 s01bq01a__31c s01bq01a__32 s01bq01a__32c s01bq01a__33 s01bq01a__33c s01bq01a__34 s01bq01a__34c s01bq01a__35 s01bq01a__35c s01bq01a__36 s01bq01a__36c s01bq01a__37 s01bq01a__37c s01bq01a__38 s01bq01a__38c s01bq01a__39 s01bq01a__39c s01bq01a__40 s01bq01a__40c s01bq01a__41 s01bq01a__41c s01bq01a__42 s01bq01a__42c s01bq01a__43 s01bq01a__43c s01bq01a__44 s01bq01a__44c s01bq01a__45 s01bq01a__45c s01bq01a__46 s01bq01a__46c s01bq01a__47 s01bq01a__47c s01bq01a__48 s01bq01a__48c s01bq01a__49 s01bq01a__49c s01bq01a__50 s01bq01a__50c s01bq01a__51 s01bq01a__51c s01bq01a__52 s01bq01a__52c s01bq01a__53 s01bq01a__53c s01bq01a__54 s01bq01a__54c s01bq01a__55 s01bq01a__55c s01bq01a__56 s01bq01a__56c s01bq01a__57 s01bq01a__57c s01bq01a__58 s01bq01a__58c s01bq01a__59 s01bq01a__59c, i(interview__key) j(s01bq01__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3)

tabstat s01aq27aa1 s01aq27ab1 s01aq27ac1 , by(s01aq01) stat(sum)


            