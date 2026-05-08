
/*======================================================================
ETUDES DE REFERENCE SUR LA DEMANDE DE SERVICES FINANCIERS DANS L'UEMOA
                         ENQUETE SUR L'OFFRE

         Programme pour le traitement et l'analyse des données
                  Version harmonisée — multi-pays UEMOA

Programme rédigé par Adama TIENDREBEOGO, Expert Statisticien du Consortium
Renforcement v5 (29-04-2026) : factorisation, correction bugs, extension
                               du pattern reshape/merge à toutes les rosters.
En cas de besoin de précision, Email: tabz822@yahoo.fr
======================================================================*/

clear
clear matrix
set mem 300m
set more off
set seed 19850829

/*=============================================================================
I. PARAMETRES DU PROGRAMME
=============================================================================*/

/*Repertoires*/
global workdir             "d:/gdi_traitement__"
global Inputs              "$workdir/Inputs"
global AutresInputs        "$workdir/AutresInputs"
global DonneesProvisoires  "$workdir/DonneesProvisoires"
global DonneesNettoyees    "$workdir/DonneesNettoyees"
global Outputs             "$workdir/Outputs"
global Log                 "$workdir/Log"

*Fichier Log
capture log close
log using "$workdir/Log/EtudeSF_Offre.log", replace text

/*Fixation des macros*/
*Fichier principal (à adapter par pays si nom diffère)
global fichPrinc "OffreServiceFinSN2"

*Population adultes (à adapter par pays)
global popAdultes 7000000

*Format réutilisable pour les montants FCFA
global FMT_FCFA  "%20.0fc"
global FMT_PCT   "%5.1f"

*Programmes de service
global prog_dir "$workdir/do/lib"
set more 1

/*-----------------------------------------------------------------------------
Charger les programmes de service
-----------------------------------------------------------------------------*/
include "$prog_dir/fmt_fcfa.do"
include "$prog_dir/tabstat_money.do"
include "$prog_dir/cleanRoster.do"
include "$prog_dir/reshapeAndMerge.do"
include "$prog_dir/reshapeMergeAuto.do"
include "$prog_dir/labelClean.do"
include "$prog_dir/mapRegions.do"
include "$prog_dir/inspectRosters.do"
include "$prog_dir/unzipInputs.do"
include "$prog_dir/checkRules.do"
include "$prog_dir/exportThematique.do"
include "$workdir/do/appendAll.do"

*Paramètre cohérence (à ajuster par pays)
global max_regions 14

/*-----------------------------------------------------------------------------
Définition du value label régions — À ADAPTER PAR PAYS
Sénégal : 14 régions administratives (codes Survey Solutions)
-----------------------------------------------------------------------------*/
global lbl_region_def `" 1 "DAKAR" 2 "ZIGUINCHOR" 3 "DIOURBEL" 4 "SAINT-LOUIS" 5 "TAMBACOUNDA" 6 "KAOLACK" 7 "THIES" 8 "LOUGA" 9 "FATICK" 10 "KOLDA" 11 "MATAM" 12 "KAFFRINE" 13 "KEDOUGOU" 14 "SEDHIOU" "'

/*=============================================================================
II. PREPARATION ET GESTION DES DONNEES
=============================================================================*/

/*-----------------------------------------------------------------------------
II.1 Décompression des archives Survey Solutions
     Chaque .zip de Inputs/ est décompressé dans son propre sous-dossier
     pour permettre l'appendAll par version de template.
-----------------------------------------------------------------------------*/
unzipInputs, inputdir("$Inputs")

/*-----------------------------------------------------------------------------
II.2 Vide DonneesProvisoires avant fusion (rejouabilité du pipeline)
-----------------------------------------------------------------------------*/
local files : dir "$DonneesProvisoires" files "*.dta"
foreach f of local files {
    capture rm "$DonneesProvisoires/`f'"
}

/*-----------------------------------------------------------------------------
II.3 Fusion des bases (append) — toutes versions confondues
-----------------------------------------------------------------------------*/
local data_folders : dir "$Inputs" dirs "*", respectcase
capture assert `"`data_folders'"' != ""
if _rc != 0 {
    di as error "Le répertoire /Inputs/ doit contenir des sous-répertoires (issus de la décompression)."
    error 1
}

appendAll,                              ///
    inputDir("$Inputs")                 ///  où chercher les .dta extraits
    outputDir("$DonneesProvisoires")    //   où sauvegarder la concaténation

/*-----------------------------------------------------------------------------
II.4 Liste des rosters à enrichir des identifiants institutionnels
     (Une seule source de vérité, réutilisée plus loin pour le reshape+merge)
-----------------------------------------------------------------------------*/
global rosters "s01aq27a s01bq01 localites categoriesClients categoriesComptes s01bq04 typesProdDepots s02aq02_2 s02aq03_01 s02aq03_9_R s02bq01a s02bq01b s02bq01c s02bq02 s02bq03 s02bq04a s02bq04b s02bq04c s02bq04d s02cq01a s02cq01b s02cq01c s02cq02a s02cq03a s02cq03b s02cq03c s02cq03d s02dq05 s02dq06a s04aq06b s04aq06c s03aq01_1 s03aq02 s03aq02a s03aq03 s03aq04 s03aq05a s03aq05b s03aq05c s03aq05d s03cq01a s03cq01b s03dq01a s03dq01b s04aq01 s04aq02 s04bq01a s04bq01b s04cq01 s04cq02 s03eq01a s03eq01b s05bq01_1a s05bq01_2a s05bq01_3a s05bq01_4a s05bq01_5a_R s05bq01_1b s05bq01_2b s05bq01_3b s05bq01_4b s05bq01_5b_R s05cq02_4 s05cq02_5 s07aq01a s07aq01b s07aq01c s07aq01d s07bq01a s07bq02a s07bq02b s07bq02c s08aq02 s08aq03 s08aq04 s08aq05 s08aq06a s08aq06b s08aq07 s08bq05_R s08bq06 s08bq07 s08cq05_R s08cq06 s08cq07 s08dq01 s08dq02 s08eq01 s08eq02 s08eq03"

/*-----------------------------------------------------------------------------
II.5 Ajout des variables d'identification (s01aq01-04) dans chaque roster
-----------------------------------------------------------------------------*/
foreach data of global rosters {
    capture confirm file "$DonneesProvisoires/`data'.dta"
    if _rc == 0 {
        use "$DonneesProvisoires/`data'.dta", clear
        capture drop _merge
        merge m:1 interview__key using "$DonneesProvisoires/${fichPrinc}.dta", ///
            keepusing(s01aq01 s01aq02 s01aq03 s01aq04) nogen keep(1 3)
        order s01aq01 s01aq02 s01aq03 s01aq04
        save "$DonneesProvisoires/`data'.dta", replace
    }
    else {
        di as error "Roster manquant : `data'.dta — ignoré."
    }
}


/*=============================================================================
II.6 APUREMENT VIA INTEGRATION DES COMMENTAIRES D'ENQUETE (CAPI)
     Le questionnaire Survey Solutions ne permettait pas de saisir certaines
     valeurs (milliards, pourcentages decimaux) -> les enqueteurs les ont
     mis en commentaire dans interview__comments.dta. On les reinjecte ici.

     Pipeline (orchestre via do/comment_dta.do, qui shell-out vers Python) :
       1) profile_magnitudes.py  -> tools/expected_magnitudes.json
       2) parse_comments.py      -> tools/corrections.csv (auto)
                                 -> tools/review_manuel.csv (a valider)
       3) apply_corrections.py   -> DonneesProvisoires_apuree/

     APUREE_AUTO_REDIRECT=1 redirige $DonneesProvisoires vers la base apuree
     pour que toutes les sections III.x suivantes lisent les donnees corrigees.
=============================================================================*/
global APUREE_AUTO_REDIRECT 1
do "$workdir/do/comment_dta.do"


/*=============================================================================
III. APUREMENT DES DONNEES
=============================================================================*/

/*-----------------------------------------------------------------------------
III.1 Fichier principal — corrections par type d'institution
      [À ADAPTER PAR PAYS — les corrections ci-dessous sont des canevas]
-----------------------------------------------------------------------------*/
clear
use "$DonneesProvisoires/${fichPrinc}.dta"

order interview__key s01bq02_1*

drop if s01aq01 == .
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

drop if interview__key=="08-64-95-14"

// 1 Banque — corrections sigles & doublons (à adapter par pays)
// replace s01aq01 = 1 if regexm(s01aq03, "FINAO")
// drop if interview__key == "98-95-55-22"

// 2 IMF
tab s01aq02 if s01aq01 == 2
// 3 Poste
tab s01aq02 if s01aq01 == 3
// 4 Trésor
// 5 Assurance
tab s01aq02 if s01aq01 == 5
// 6 EME
tab s01aq02 if s01aq01 == 6
// 7 Intervenants commerciaux AMF-UEMOA
tab s01aq02 if s01aq01 == 7
// 8 Fonds de garantie
tab s01aq02 if s01aq01 == 8
// 9 Crédit-bail
tab s01aq03 if s01aq01 == 9
// 10 Fonds nationaux
tab s01aq02 if s01aq01 == 10
// 11 Caisse de retraites
tab s01aq02 if s01aq01 == 11
// 12 Capital-risque / capital-investissement
tab s01aq02 if s01aq01 == 12

/*-----------------------------------------------------------------------------
III.2 Contrôles de cohérence — fichier principal
-----------------------------------------------------------------------------*/
ta s01aq13, mi
tab1 s01aq14__*, mi
tab s01aq21, mi
tab s01aq22, mi
tab s01aq23, mi
tab s01aq24, mi
tab s01aq25, mi
tab s01aq26a, mi
tab s01aq26b, mi
tab s01aq26c, mi

save "$DonneesNettoyees/${fichPrinc}.dta", replace

// stop 

/*=============================================================================
III.3 APUREMENT DES ROSTERS - section par section
       Pour chaque roster : tab __id + tabstat des variables data par __id
       (style monolithique j1, à partager).
=============================================================================*/

/*=== I. PRESENTATION GENERALE ===*/

*Le fichier s01aq27a
clear
use "$DonneesProvisoires/s01aq27a.dta"
tab s01aq27a__id, mi
tabstat s01aq27aa s01aq27ab s01aq27ac, by(s01aq27a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s01aq27a.dta", replace

*Le fichier s01bq01
clear
use "$DonneesProvisoires/s01bq01.dta"
tab s01bq01__id, mi
tabstat s01bq01a__0c s01bq01a__1c s01bq01a__2c s01bq01a__3c s01bq01a__4c s01bq01a__5c s01bq01a__6c s01bq01a__7c, by(s01bq01__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s01bq01a__8c s01bq01a__9c s01bq01a__10c s01bq01a__11c s01bq01a__12c s01bq01a__13c s01bq01a__14c s01bq01a__15c, by(s01bq01__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s01bq01a__16c s01bq01a__17c s01bq01a__18c s01bq01a__19c s01bq01a__20c s01bq01a__21c s01bq01a__22c s01bq01a__23c, by(s01bq01__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s01bq01a__24c s01bq01a__25c s01bq01a__26c s01bq01a__27c s01bq01a__28c s01bq01a__29c s01bq01a__30c s01bq01a__31c, by(s01bq01__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s01bq01a__32c s01bq01a__33c s01bq01a__34c s01bq01a__35c s01bq01a__36c s01bq01a__37c s01bq01a__38c s01bq01a__39c, by(s01bq01__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s01bq01a__40c s01bq01a__41c s01bq01a__42c s01bq01a__43c s01bq01a__44c s01bq01a__45c s01bq01a__46c s01bq01a__47c, by(s01bq01__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s01bq01a__48c s01bq01a__49c s01bq01a__50c s01bq01a__51c s01bq01a__52c s01bq01a__53c s01bq01a__54c s01bq01a__55c, by(s01bq01__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s01bq01a__56c s01bq01a__57c s01bq01a__58c s01bq01a__59c, by(s01bq01__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s01bq01.dta", replace

*Le fichier localites
clear
use "$DonneesProvisoires/localites.dta"
tab localites__id, mi
tabstat s01bq01b s01bq01c s01bq01d s01bq01e s01bq01f s01bq01g s01bq01h s01bq01i, by(localites__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s01bq01j s01bq01k s01bq01l, by(localites__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/localites.dta", replace

*Le fichier categoriesClients
clear
use "$DonneesProvisoires/categoriesClients.dta"
tab categoriesClients__id, mi
tabstat s01bq03aa s01bq03ba s01bq03ca, by(categoriesClients__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/categoriesClients.dta", replace

*Le fichier categoriesComptes
clear
use "$DonneesProvisoires/categoriesComptes.dta"
tab categoriesComptes__id, mi
tabstat s01bq03ab s01bq03bb s01bq03cb, by(categoriesComptes__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/categoriesComptes.dta", replace

*Le fichier s01bq04
clear
use "$DonneesProvisoires/s01bq04.dta"
tab s01bq04__id, mi
tabstat s01bq04aa s01bq04ab s01bq04ac s01bq04ad s01bq04ae s01bq04af s01bq04ba s01bq04bb, by(s01bq04__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s01bq04bc s01bq04bd s01bq04be s01bq04bf s01bq04ca s01bq04cb s01bq04cc s01bq04cd, by(s01bq04__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s01bq04ce s01bq04cf s01bq04cg, by(s01bq04__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s01bq04.dta", replace

/*=== II. BANQUES-IMF-POSTE-TRESORS ===*/

*Le fichier typesProdDepots
clear
use "$DonneesProvisoires/typesProdDepots.dta"
drop if missing(typesProdDepots__id)
tab typesProdDepots__id, mi
tabstat s02aq01_2a s02aq01_2b s02aq01_3a s02aq01_3b s02aq01_3c s02aq01_3d, by(typesProdDepots__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/typesProdDepots.dta", replace

*Le fichier s02aq02_2
clear
use "$DonneesProvisoires/s02aq02_2.dta"
tab s02aq02_2__id, mi
tabstat s02aq02_2a s02aq02_2b s02aq02_2c s02aq02_2d s02aq02_2e, by(s02aq02_2__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02aq02_2.dta", replace

*Le fichier s02aq03_01
clear
use "$DonneesProvisoires/s02aq03_01.dta"
tab s02aq03_01__id, mi
tabstat s02aq03_01a s02aq03_01b, by(s02aq03_01__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02aq03_01.dta", replace

*Le fichier s02aq03_9_R
clear
use "$DonneesProvisoires/s02aq03_9_R.dta"
tab s02aq03_9_R__id, mi
tabstat s02aq03_9a s02aq03_9b, by(s02aq03_9_R__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02aq03_9_R.dta", replace

*Le fichier s02bq01a
clear
use "$DonneesProvisoires/s02bq01a.dta"
tab s02bq01a__id, mi
tabstat s02bq01aa s02bq01ab, by(s02bq01a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02bq01a.dta", replace

*Le fichier s02bq01b
clear
use "$DonneesProvisoires/s02bq01b.dta"
tab s02bq01b__id, mi
tabstat s02bq01ba s02bq01bb, by(s02bq01b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02bq01b.dta", replace

*Le fichier s02bq01c
clear
use "$DonneesProvisoires/s02bq01c.dta"
tab s02bq01c__id, mi
tabstat s02bq01ca s02bq01cb, by(s02bq01c__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02bq01c.dta", replace

*Le fichier s02bq02
clear
use "$DonneesProvisoires/s02bq02.dta"
tab s02bq02__id, mi
tabstat s02bq02a s02bq02b, by(s02bq02__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02bq02.dta", replace

*Le fichier s02bq03
clear
use "$DonneesProvisoires/s02bq03.dta"
tab s02bq03__id, mi
tabstat s02bq03a s02bq03b, by(s02bq03__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02bq03.dta", replace

*Le fichier s02bq04a
clear
use "$DonneesProvisoires/s02bq04a.dta"
tab s02bq04a__id, mi
tabstat s02bq04aa s02bq04ab s02bq04ac s02bq04ad, by(s02bq04a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02bq04a.dta", replace

*Le fichier s02bq04b
clear
use "$DonneesProvisoires/s02bq04b.dta"
tab s02bq04b__id, mi
tabstat s02bq04ba s02bq04bb s02bq04bc s02bq04bd, by(s02bq04b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02bq04b.dta", replace

*Le fichier s02bq04c
clear
use "$DonneesProvisoires/s02bq04c.dta"
tab s02bq04c__id, mi
tabstat s02bq04ca s02bq04cb s02bq04cc s02bq04cd, by(s02bq04c__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02bq04c.dta", replace

*Le fichier s02bq04d
clear
use "$DonneesProvisoires/s02bq04d.dta"
tab s02bq04d__id, mi
tabstat s02bq04da s02bq04db s02bq04dc s02bq04dd, by(s02bq04d__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02bq04d.dta", replace

*Le fichier s02cq01a
clear
use "$DonneesProvisoires/s02cq01a.dta"
tab s02cq01a__id, mi
tabstat s02cq01aa s02cq01ab, by(s02cq01a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02cq01a.dta", replace

*Le fichier s02cq01b
clear
use "$DonneesProvisoires/s02cq01b.dta"
tab s02cq01b__id, mi
tabstat s02cq01ba s02cq01bb, by(s02cq01b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02cq01b.dta", replace

*Le fichier s02cq01c
clear
use "$DonneesProvisoires/s02cq01c.dta"
tab s02cq01c__id, mi
tabstat s02cq01ca s02cq01cb, by(s02cq01c__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02cq01c.dta", replace

*Le fichier s02cq02a
clear
use "$DonneesProvisoires/s02cq02a.dta"
tab s02cq02a__id, mi
tabstat s02cq02aa s02cq02ab, by(s02cq02a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02cq02a.dta", replace

*Le fichier s02cq03a
clear
use "$DonneesProvisoires/s02cq03a.dta"
tab s02cq03a__id, mi
tabstat s02cq03aa s02cq03ab s02cq03ac s02cq03ad, by(s02cq03a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02cq03a.dta", replace

*Le fichier s02cq03b
clear
use "$DonneesProvisoires/s02cq03b.dta"
tab s02cq03b__id, mi
tabstat s02cq03ba s02cq03bb s02cq03bc s02cq03bd, by(s02cq03b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02cq03b.dta", replace

*Le fichier s02cq03c
clear
use "$DonneesProvisoires/s02cq03c.dta"
tab s02cq03c__id, mi
tabstat s02cq03ca s02cq03cb s02cq03cc s02cq03cd, by(s02cq03c__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02cq03c.dta", replace

*Le fichier s02cq03d
clear
use "$DonneesProvisoires/s02cq03d.dta"
tab s02cq03d__id, mi
tabstat s02cq03da s02cq03db s02cq03dc s02cq03dd, by(s02cq03d__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02cq03d.dta", replace

*Le fichier s02dq05
clear
use "$DonneesProvisoires/s02dq05.dta"
tab s02dq05__id, mi
tabstat s02dq05a s02dq05b s02dq05c s02dq05d s02dq05e s02dq05f s02dq05g s02dq05h, by(s02dq05__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02dq05.dta", replace

*Le fichier s02dq06a
clear
use "$DonneesProvisoires/s02dq06a.dta"
tab s02dq06a__id, mi
tabstat s02dq06aa s02dq06ab s02dq06ac s02dq06ad, by(s02dq06a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02dq06a.dta", replace

*Le fichier s04aq06b
clear
use "$DonneesProvisoires/s04aq06b.dta"
tab s04aq06b__id, mi
tabstat s04aq06ba s04aq06bb s04aq06bc s04aq06bd, by(s04aq06b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s04aq06b.dta", replace

*Le fichier s04aq06c
clear
use "$DonneesProvisoires/s04aq06c.dta"
tab s04aq06c__id, mi
tabstat s04aq06ca s04aq06cb s04aq06cc s04aq06cd, by(s04aq06c__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s04aq06c.dta", replace

/*=== III. ASSURANCES ===*/

*Le fichier s03aq01_1
clear
use "$DonneesProvisoires/s03aq01_1.dta"
tab s03aq01_1__id, mi
tabstat s03aq01_1a s03aq01_1b s03aq01_1c s03aq01_1d s03aq01_1e s03aq01_1f s03aq01_1g s03aq01_1h, by(s03aq01_1__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03aq01_1.dta", replace

*Le fichier s03aq02
clear
use "$DonneesProvisoires/s03aq02.dta"
tab s03aq02__id, mi
// (aucune variable data numerique a tabuler)
save "$DonneesNettoyees/s03aq02.dta", replace

*Le fichier s03aq02a
clear
use "$DonneesProvisoires/s03aq02a.dta"
tab s03aq02a__id, mi
tabstat s03aq02b, by(s03aq02a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03aq02a.dta", replace

*Le fichier s03aq03
clear
use "$DonneesProvisoires/s03aq03.dta"
tab s03aq03__id, mi
tabstat s03aq03a s03aq03b, by(s03aq03__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03aq03.dta", replace

*Le fichier s03aq04
clear
use "$DonneesProvisoires/s03aq04.dta"
tab s03aq04__id, mi
tabstat s03aq04a s03aq04b s03aq04c s03aq04d s03aq04e s03aq04f s03aq04g s03aq04h, by(s03aq04__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03aq04.dta", replace

*Le fichier s03aq05a
clear
use "$DonneesProvisoires/s03aq05a.dta"
tab s03aq05a__id, mi
tabstat s03aq05aa s03aq05ab s03aq05ac s03aq05ad, by(s03aq05a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03aq05a.dta", replace

*Le fichier s03aq05b
clear
use "$DonneesProvisoires/s03aq05b.dta"
tab s03aq05b__id, mi
tabstat s03aq05ba s03aq05bb s03aq05bc s03aq05bd, by(s03aq05b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03aq05b.dta", replace

*Le fichier s03aq05c
clear
use "$DonneesProvisoires/s03aq05c.dta"
tab s03aq05c__id, mi
tabstat s03aq05ca s03aq05cb s03aq05cc s03aq05cd, by(s03aq05c__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03aq05c.dta", replace

*Le fichier s03aq05d
clear
use "$DonneesProvisoires/s03aq05d.dta"
tab s03aq05d__id, mi
tabstat s03aq05da s03aq05db s03aq05dc s03aq05dd, by(s03aq05d__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03aq05d.dta", replace

*Le fichier s03cq01a
clear
use "$DonneesProvisoires/s03cq01a.dta"
tab s03cq01a__id, mi
tabstat s03cq01aa, by(s03cq01a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03cq01a.dta", replace

*Le fichier s03cq01b
clear
use "$DonneesProvisoires/s03cq01b.dta"
tab s03cq01b__id, mi
tabstat s03cq01ba, by(s03cq01b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03cq01b.dta", replace

*Le fichier s03dq01a
clear
use "$DonneesProvisoires/s03dq01a.dta"
tab s03dq01a__id, mi
tabstat s03dq01aa s03dq01ab s03dq01ac, by(s03dq01a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03dq01a.dta", replace

*Le fichier s03dq01b
clear
use "$DonneesProvisoires/s03dq01b.dta"
tab s03dq01b__id, mi
tabstat s03dq01ba s03dq01bb s03dq01bc, by(s03dq01b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03dq01b.dta", replace

*Le fichier s03eq01a
clear
use "$DonneesProvisoires/s03eq01a.dta"
tab s03eq01a__id, mi
tabstat s03dq01ea s03dq01eb s03dq01ec, by(s03eq01a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03eq01a.dta", replace

*Le fichier s03eq01b
clear
use "$DonneesProvisoires/s03eq01b.dta"
tab s03eq01b__id, mi
tabstat s03eq01ba s03eq01bb s03eq01bc, by(s03eq01b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03eq01b.dta", replace

/*=== IV. ETABLISSEMENT DE MONNAIE ELECTRONIQUE (EME) ===*/

*Le fichier s04aq01
clear
use "$DonneesProvisoires/s04aq01.dta"
tab s04aq01__id, mi
tabstat s04aq01a s04aq01b s04aq01c s04aq01d, by(s04aq01__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s04aq01.dta", replace

*Le fichier s04aq02
clear
use "$DonneesProvisoires/s04aq02.dta"
tab s04aq02__id, mi
tabstat s04aq02a s04aq02b s04aq02c s04aq02d, by(s04aq02__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s04aq02.dta", replace

*Le fichier s04bq01a
clear
use "$DonneesProvisoires/s04bq01a.dta"
tab s04bq01a__id, mi
tabstat s04bq01aa s04bq01ab s04bq01ac s04bq01ad, by(s04bq01a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s04bq01a.dta", replace

*Le fichier s04bq01b
clear
use "$DonneesProvisoires/s04bq01b.dta"
tab s04bq01b__id, mi
tabstat s04bq01ba s04bq01bb s04bq01bc s04bq01bd, by(s04bq01b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s04bq01b.dta", replace

*Le fichier s04cq01
clear
use "$DonneesProvisoires/s04cq01.dta"
tab s04cq01__id, mi
tabstat s04cq01a s04cq01b s04cq01c s04cq01d s04cq01e s04cq01f, by(s04cq01__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s04cq01.dta", replace

*Le fichier s04cq02
clear
use "$DonneesProvisoires/s04cq02.dta"
tab s04cq02__id, mi
tabstat s04cq02a s04cq02b s04cq02c, by(s04cq02__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s04cq02.dta", replace

/*=== V. QUALITE : BANQUES, IMF, POSTE, TRESOR ===*/

*Le fichier s05bq01_1a
clear
use "$DonneesProvisoires/s05bq01_1a.dta"
tab s05bq01_1a__id, mi
tabstat s05bq01_1aa s05bq01_1ab s05bq01_1ac, by(s05bq01_1a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s05bq01_1a.dta", replace

*Le fichier s05bq01_2a
clear
use "$DonneesProvisoires/s05bq01_2a.dta"
tab s05bq01_2a__id, mi
tabstat s05bq01_2aa s05bq01_2ab s05bq01_2ac, by(s05bq01_2a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s05bq01_2a.dta", replace

*Le fichier s05bq01_3a
clear
use "$DonneesProvisoires/s05bq01_3a.dta"
tab s05bq01_3a__id, mi
tabstat s05bq01_3aa s05bq01_3ab s05bq01_3ac, by(s05bq01_3a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s05bq01_3a.dta", replace

*Le fichier s05bq01_4a
clear
use "$DonneesProvisoires/s05bq01_4a.dta"
tab s05bq01_4a__id, mi
tabstat s05bq01_4aa s05bq01_4ab s05bq01_4ac, by(s05bq01_4a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s05bq01_4a.dta", replace

*Le fichier s05bq01_5a_R
clear
use "$DonneesProvisoires/s05bq01_5a_R.dta"
tab s05bq01_5a_R__id, mi
tabstat s05bq01_5aa s05bq01_5ab s05bq01_5ac, by(s05bq01_5a_R__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s05bq01_5a_R.dta", replace

*Le fichier s05bq01_1b
clear
use "$DonneesProvisoires/s05bq01_1b.dta"
tab s05bq01_1b__id, mi
tabstat s05bq01_1ba s05bq01_1bb s05bq01_1bc, by(s05bq01_1b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s05bq01_1b.dta", replace

*Le fichier s05bq01_2b
clear
use "$DonneesProvisoires/s05bq01_2b.dta"
tab s05bq01_2b__id, mi
tabstat s05bq01_2ba s05bq01_2bb s05bq01_2bc, by(s05bq01_2b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s05bq01_2b.dta", replace

*Le fichier s05bq01_3b
clear
use "$DonneesProvisoires/s05bq01_3b.dta"
tab s05bq01_3b__id, mi
tabstat s05bq01_3ba s05bq01_3bb s05bq01_3bc, by(s05bq01_3b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s05bq01_3b.dta", replace

*Le fichier s05bq01_4b
clear
use "$DonneesProvisoires/s05bq01_4b.dta"
tab s05bq01_4b__id, mi
tabstat s05bq01_4ba s05bq01_4bb s05bq01_4bc, by(s05bq01_4b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s05bq01_4b.dta", replace

*Le fichier s05bq01_5b_R
clear
use "$DonneesProvisoires/s05bq01_5b_R.dta"
tab s05bq01_5b_R__id, mi
tabstat s05bq01_5ba s05bq01_5bb s05bq01_5bc, by(s05bq01_5b_R__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s05bq01_5b_R.dta", replace

*Le fichier s05cq02_4
clear
use "$DonneesProvisoires/s05cq02_4.dta"
tab s05cq02_4__id, mi
tabstat s05cq02_4a s05cq02_4b s05cq02_4c, by(s05cq02_4__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s05cq02_4.dta", replace

*Le fichier s05cq02_5
clear
use "$DonneesProvisoires/s05cq02_5.dta"
tab s05cq02_5__id, mi
tabstat s05cq02_5a s05cq02_5b s05cq02_5c, by(s05cq02_5__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s05cq02_5.dta", replace

/*=== VI. OPERATIONS DE REFINANCEMENT - SPECIFIQUES IMF ===*/

// (rosters a ajouter ici quand collectes)

/*=== VII. TRANSFERTS ===*/

*Le fichier s07aq01a
clear
use "$DonneesProvisoires/s07aq01a.dta"
tab s07aq01a__id, mi
tabstat s07aq01aa s07aq01ab s07aq01ac s07aq01ad, by(s07aq01a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s07aq01a.dta", replace

*Le fichier s07aq01b
clear
use "$DonneesProvisoires/s07aq01b.dta"
tab s07aq01b__id, mi
tabstat s07aq01ba s07aq01bb s07aq01bc s07aq01bd, by(s07aq01b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s07aq01b.dta", replace

*Le fichier s07aq01c
clear
use "$DonneesProvisoires/s07aq01c.dta"
tab s07aq01c__id, mi
tabstat s07aq01ca s07aq01cb s07aq01cc s07aq01cd, by(s07aq01c__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s07aq01c.dta", replace

*Le fichier s07aq01d
clear
use "$DonneesProvisoires/s07aq01d.dta"
tab s07aq01d__id, mi
tabstat s07aq01da s07aq01db s07aq01dc s07aq01dd, by(s07aq01d__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s07aq01d.dta", replace

*Le fichier s07bq01a
clear
use "$DonneesProvisoires/s07bq01a.dta"
tab s07bq01a__id, mi
tabstat s07bq01aa s07bq01ab s07bq01ac s07bq01ad s07bq01ae s07bq01af s07bq01ag s07bq01ah, by(s07bq01a__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s07bq01ai s07bq01aj, by(s07bq01a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s07bq01a.dta", replace

*Le fichier s07bq02a
clear
use "$DonneesProvisoires/s07bq02a.dta"
tab s07bq02a__id, mi
tabstat s07bq02aa s07bq02ab s07bq02ac s07bq02ad s07bq02ae s07bq02af s07bq02ag s07bq02ah, by(s07bq02a__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s07bq02ai s07bq02aj, by(s07bq02a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s07bq02a.dta", replace

*Le fichier s07bq02b
clear
use "$DonneesProvisoires/s07bq02b.dta"
tab s07bq02b__id, mi
tabstat s07bq02ba s07bq02bb s07bq02bc s07bq02bd, by(s07bq02b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s07bq02b.dta", replace

*Le fichier s07bq02c
clear
use "$DonneesProvisoires/s07bq02c.dta"
tab s07bq02c__id, mi
tabstat s07bq02ca s07bq02cb s07bq02cc, by(s07bq02c__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s07bq02c.dta", replace

/*=== VIII. AUTRES INSTITUTIONS FINANCIERES ET ASSIMILEES ===*/

*Le fichier s08aq02
clear
use "$DonneesProvisoires/s08aq02.dta"
tab s08aq02__id, mi
tabstat s08aq02a s08aq02b s08aq02c s08aq02d s08aq02e, by(s08aq02__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08aq02.dta", replace

*Le fichier s08aq03
clear
use "$DonneesProvisoires/s08aq03.dta"
tab s08aq03__id, mi
tabstat s08aq03a s08aq03b s08aq03c s08aq03d s08aq03e, by(s08aq03__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08aq03.dta", replace

*Le fichier s08aq04
clear
use "$DonneesProvisoires/s08aq04.dta"
tab s08aq04__id, mi
tabstat s08aq04a s08aq04b, by(s08aq04__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08aq04.dta", replace

*Le fichier s08aq05
clear
use "$DonneesProvisoires/s08aq05.dta"
tab s08aq05__id, mi
tabstat s08aq05a s08aq05b, by(s08aq05__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08aq05.dta", replace

*Le fichier s08aq06a
clear
use "$DonneesProvisoires/s08aq06a.dta"
tab s08aq06a__id, mi
tabstat s08aq06aa s08aq06ab, by(s08aq06a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08aq06a.dta", replace

*Le fichier s08aq06b
clear
use "$DonneesProvisoires/s08aq06b.dta"
tab s08aq06b__id, mi
tabstat s08aq06ba s08aq06bb s08aq06bc s08aq06bd s08aq06be, by(s08aq06b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08aq06b.dta", replace

*Le fichier s08aq07
clear
use "$DonneesProvisoires/s08aq07.dta"
tab s08aq07__id, mi
tabstat s08aq07a s08aq07b, by(s08aq07__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08aq07.dta", replace

*Le fichier s08bq05_R
clear
use "$DonneesProvisoires/s08bq05_R.dta"
tab s08bq05_R__id, mi
tabstat s08bq05a s08bq05b, by(s08bq05_R__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08bq05_R.dta", replace

*Le fichier s08bq06
clear
use "$DonneesProvisoires/s08bq06.dta"
tab s08bq06__id, mi
tabstat s08bq06a s08bq06b s08bq06c s08bq06d, by(s08bq06__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08bq06.dta", replace

*Le fichier s08bq07
clear
use "$DonneesProvisoires/s08bq07.dta"
tab s08bq07__id, mi
tabstat s08bq07a s08bq07b s08bq07d, by(s08bq07__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08bq07.dta", replace

*Le fichier s08cq05_R
clear
use "$DonneesProvisoires/s08cq05_R.dta"
capture tab s08cq05_R__id, mi
capture tabstat s08cq05a s08cq05b, by(s08cq05_R__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08cq05_R.dta", replace

*Le fichier s08cq06
clear
use "$DonneesProvisoires/s08cq06.dta"
tab s08cq06__id, mi
tabstat s08cq06a s08cq06b s08cq06c s08cq06d, by(s08cq06__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08cq06.dta", replace

*Le fichier s08cq07
clear
use "$DonneesProvisoires/s08cq07.dta"
tab s08cq07__id, mi
tabstat s08cq07a s08cq07b s08cq07c s08cq07d, by(s08cq07__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08cq07.dta", replace

*Le fichier s08dq01
clear
use "$DonneesProvisoires/s08dq01.dta"
tab s08dq01__id, mi
tabstat s08dq01a s08dq01b, by(s08dq01__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08dq01.dta", replace

*Le fichier s08dq02
clear
use "$DonneesProvisoires/s08dq02.dta"
tab s08dq02__id, mi
tabstat s08dq02a s08dq02b s08dq02c s08dq02d s08dq02e, by(s08dq02__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08dq02.dta", replace

*Le fichier s08eq01
clear
use "$DonneesProvisoires/s08eq01.dta"
tab s08eq01__id, mi
tabstat s08eq01a s08eq01b s08eq01c s08eq01d s08eq01e s08eq01f, by(s08eq01__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08eq01.dta", replace

*Le fichier s08eq02
clear
use "$DonneesProvisoires/s08eq02.dta"
tab s08eq02__id, mi
tabstat s08eq02a s08eq02b s08eq02c s08eq02d s08eq02e s08eq02f, by(s08eq02__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08eq02.dta", replace

*Le fichier s08eq03
clear
use "$DonneesProvisoires/s08eq03.dta"
tab s08eq03__id, mi
tabstat s08eq03a s08eq03b s08eq03c s08eq03d, by(s08eq03__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08eq03.dta", replace


/*=============================================================================
III.0  LABELLISATION & HARMONISATION DES VARIABLES RÉGIONS
=============================================================================*/

/*-----------------------------------------------------------------------------
III.0.a Labellisation : nettoyage des variable labels Survey Solutions
        (retrait des %rostertitle% et entités HTML) sur le fichier principal
        + chaque roster nettoyé.
-----------------------------------------------------------------------------*/
use "$DonneesNettoyees/${fichPrinc}.dta", clear
labelClean
save "$DonneesNettoyees/${fichPrinc}.dta", replace

foreach r of global rosters {
    capture confirm file "$DonneesNettoyees/`r'.dta"
    if _rc == 0 {
        use "$DonneesNettoyees/`r'.dta", clear
        labelClean
        save "$DonneesNettoyees/`r'.dta", replace
    }
}

/*-----------------------------------------------------------------------------
III.0.b Harmonisation des codes régions : applique le value label `lbl_region`
        à toutes les variables d'index __id qui codent des régions.
        Liste à enrichir au fil de la cartographie ; les variables absentes
        d'un roster sont silencieusement ignorées par mapRegions.
-----------------------------------------------------------------------------*/
* Section I — localisation
use "$DonneesNettoyees/s01bq01.dta", clear
capture mapRegions s01bq01__id
save "$DonneesNettoyees/s01bq01.dta", replace

use "$DonneesNettoyees/localites.dta", clear
capture mapRegions localites__id
save "$DonneesNettoyees/localites.dta", replace

* Section II — montants par région
use "$DonneesNettoyees/s02aq02_2.dta", clear
capture mapRegions s02aq02_2__id
save "$DonneesNettoyees/s02aq02_2.dta", replace

use "$DonneesNettoyees/s02aq03_01.dta", clear
capture mapRegions s02aq03_01__id
save "$DonneesNettoyees/s02aq03_01.dta", replace

use "$DonneesNettoyees/s02aq03_9_R.dta", clear
capture mapRegions s02aq03_9_R__id
save "$DonneesNettoyees/s02aq03_9_R.dta", replace

* Section V — qualité (rosters régionaux _R)
foreach r in s05bq01_5a_R s05bq01_5b_R s08bq05_R s08cq05_R {
    capture {
        use "$DonneesNettoyees/`r'.dta", clear
        mapRegions `r'__id
        save "$DonneesNettoyees/`r'.dta", replace
    }
}

// stop
/*=============================================================================
III.bis  RESHAPE WIDE + MERGE CUMULATIF -> Base_Offre_merge.dta
         Pipeline detaille (cas custom s01bq01/localites/s03aq02/s03aq02a
         inclus, indicateurs derives, tabstat/tabxlab) deplaces dans :
                 do/reshap_global.do
=============================================================================*/
do "$workdir/do/reshap_global.do"

/*===== Bloc III.bis original conserve en commentaire ci-dessous (legacy) =====*/
/*
*--- Reshape s01aq27a ---
use "$DonneesNettoyees/s01aq27a.dta", replace
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s01aq27a__id)
keep interview__key s01aq27a__id s01aq27aa s01aq27ab s01aq27ac
reshape wide s01aq27aa s01aq27ab s01aq27ac, i(interview__key) j(s01aq27a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s01aq27aa* s01aq27ab* s01aq27ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace


*--- Reshape réseau de Distribution ---
use "$DonneesNettoyees/s01bq01.dta", replace 
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop s01bq01a__10 s01bq01a__10c s01bq01a__11 s01bq01a__11c s01bq01a__12 s01bq01a__12c s01bq01a__13 s01bq01a__13c s01bq01a__14 s01bq01a__14c s01bq01a__15 s01bq01a__15c s01bq01a__16 s01bq01a__16c s01bq01a__17 s01bq01a__17c s01bq01a__18 s01bq01a__18c s01bq01a__19 s01bq01a__19c s01bq01a__20 s01bq01a__20c s01bq01a__21 s01bq01a__21c s01bq01a__22 s01bq01a__22c s01bq01a__23 s01bq01a__23c s01bq01a__24 s01bq01a__24c s01bq01a__25 s01bq01a__25c s01bq01a__26 s01bq01a__26c s01bq01a__27 s01bq01a__27c s01bq01a__28 s01bq01a__28c s01bq01a__29 s01bq01a__29c s01bq01a__30 s01bq01a__30c s01bq01a__31 s01bq01a__31c s01bq01a__32 s01bq01a__32c s01bq01a__33 s01bq01a__33c s01bq01a__34 s01bq01a__34c s01bq01a__35 s01bq01a__35c s01bq01a__36 s01bq01a__36c s01bq01a__37 s01bq01a__37c s01bq01a__38 s01bq01a__38c s01bq01a__39 s01bq01a__39c s01bq01a__40 s01bq01a__40c s01bq01a__41 s01bq01a__41c s01bq01a__42 s01bq01a__42c s01bq01a__43 s01bq01a__43c s01bq01a__44 s01bq01a__44c s01bq01a__45 s01bq01a__45c s01bq01a__46 s01bq01a__46c s01bq01a__47 s01bq01a__47c s01bq01a__48 s01bq01a__48c s01bq01a__49 s01bq01a__49c s01bq01a__50 s01bq01a__50c s01bq01a__51 s01bq01a__51c s01bq01a__52 s01bq01a__52c s01bq01a__53 s01bq01a__53c s01bq01a__54 s01bq01a__54c s01bq01a__55 s01bq01a__55c s01bq01a__56 s01bq01a__56c s01bq01a__57 s01bq01a__57c s01bq01a__58 s01bq01a__58c s01bq01a__59 s01bq01a__59c
drop if missing(s01bq01__id)
gen j = s01bq01__id
reshape wide s01bq01__id s01bq01a__*, i(interview__key) j(j)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", keep(3) nogen
tabstat s01bq01a__01, by(s01bq01__id) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace

*--- Reshape categoriesComptes ---
clear
use "$DonneesNettoyees/categoriesComptes.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(categoriesComptes__id)
keep interview__key categoriesComptes__id s01bq03ab s01bq03bb s01bq03cb
reshape wide s01bq03ab s01bq03bb s01bq03cb, i(interview__key) j(categoriesComptes__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s01bq03ab* s01bq03bb* s01bq03cb*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_categoriesComptes_merge.dta", replace


use "$DonneesNettoyees/localites.dta", replace 
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(localites__id)
keep interview__key s01bq01__id localites__id s01bq01*
gen j = string(s01bq01__id) + "_" + string(localites__id)
reshape wide localites__id s01bq01*, i(interview__key) j(j, string)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta"
drop if _merge == 1
egen nbr_agence_dakar = rsum(s01bq01b10_1 s01bq01b11_1 s01bq01b12_1 s01bq01b13_1 s01bq01b14_1 s01bq01b1_1 s01bq01b2_1 s01bq01b3_1 s01bq01b4_1 s01bq01b5_1 s01bq01b6_1 s01bq01b7_1 s01bq01b8_1 s01bq01b9_1)
tabstat nbr_agence_dakar, by(s01aq01) stat(sum) format($FMT_FCFA)

egen nbr_guichet_dakar = rsum(s01bq01d10_1 s01bq01d11_1 s01bq01d12_1 s01bq01d13_1 s01bq01d14_1 s01bq01d1_1 s01bq01d2_1 s01bq01d3_1 s01bq01d4_1 s01bq01d5_1 s01bq01d6_1 s01bq01d7_1 s01bq01d8_1 s01bq01d9_1)
tabstat nbr_guichet_dakar, by(s01aq01) stat(sum) format($FMT_FCFA)


save "$DonneesNettoyees/Base_Offre_merge.dta", replace

/*=== II. BANQUES-IMF-POSTE-TRESORS ===*/

*--- Reshape categoriesClients ---

use "$DonneesNettoyees/categoriesClients.dta", replace
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(categoriesClients__id)
keep interview__key categoriesClients__id s01bq03aa s01bq03ba s01bq03ca
gen j = categoriesClients__id
reshape wide categoriesClients__id s01bq03aa s01bq03ba s01bq03ca, i(interview__key) j(j)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", keep(3) nogen
egen client_particulier = rsum(s01bq03aa1 s01bq03ba1 s01bq03ca1)
tabstat client_particulier, by(s01aq01) stat(sum) format($FMT_FCFA)
egen client_PME = rsum(s01bq03aa2 s01bq03ba2 s01bq03ca2)
tabstat client_PME, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_typesProdDepots_merge.dta", replace

*--- Reshape categoriesComptes ---

use "$DonneesNettoyees/categoriesComptes.dta", replace
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(categoriesComptes__id)
keep interview__key categoriesComptes__id s01bq03ab s01bq03bb s01bq03cb
gen j = categoriesComptes__id
reshape wide categoriesComptes__id s01bq03ab s01bq03bb s01bq03cb, i(interview__key) j(j)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", keep(3) nogen
egen nbr_compte_particulier = rsum(s01bq03ab1 s01bq03bb1 s01bq03cb1)
tabstat nbr_compte_particulier, by(s01aq01) stat(sum) format($FMT_FCFA)
egen nbr_compte_PME = rsum(s01bq03ab2 s01bq03bb2 s01bq03cb2)
tabstat nbr_compte_PME, by(s01aq01) stat(sum) format($FMT_FCFA)

egen nbr_compte_total = rsum(s01bq03ab99 s01bq03bb99)
tabstat nbr_compte_total s01bq03cb99, by(s01aq01) stat(sum) format($FMT_FCFA)

egen nbr_compte_total_ = rsum(s01bq03cb99)
tabstat nbr_compte_total_, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_typesProdDepots_merge.dta", replace

*--- Reshape s01bq04 ---

use "$DonneesNettoyees/s01bq04.dta", replace
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s01bq04__id)
keep interview__key  s01aq01 s01bq04__id s01bq04aa s01bq04ab s01bq04ac s01bq04ad s01bq04ae s01bq04af s01bq04ba s01bq04bb s01bq04bc s01bq04bd s01bq04be s01bq04bf
gen j = s01bq04__id
reshape wide  s01bq04__id s01bq04aa s01bq04ab s01bq04ac s01bq04ad s01bq04ae s01bq04af s01bq04ba s01bq04bb s01bq04bc s01bq04bd s01bq04be s01bq04bf, i(interview__key) j(j)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", keep(3) nogen
egen client_Dakar = rsum(s01bq04aa1 s01bq04ab1 s01bq04ac1 s01bq04ad1 s01bq04ae1)
tabstat client_Dakar s01bq04af1, by(s01aq01) stat(sum) format($FMT_FCFA)
egen client_Ziguinchor = rsum(s01bq04aa2 s01bq04ab2 s01bq04ac2 s01bq04ad2 s01bq04ae2)
tabstat client_Ziguinchor s01bq04af2, by(s01aq01) stat(sum) format($FMT_FCFA)

egen compte_Dakar = rsum(s01bq04ba1 s01bq04bb1 s01bq04bc1 s01bq04bd1 s01bq04be1)
tabstat compte_Dakar s01bq04bf1, by(s01aq01) stat(sum) format($FMT_FCFA)


save "$DonneesNettoyees/Base_typesProdDepots_merge.dta", replace


*--- Reshape typesProdDepots ---

use "$DonneesNettoyees/typesProdDepots.dta", replace
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(typesProdDepots__id)
keep interview__key  s01aq01 typesProdDepots__id s02aq01_2a s02aq01_2b s02aq01_3a s02aq01_3b s02aq01_3c s02aq01_3d
gen j = typesProdDepots__id
reshape wide  typesProdDepots__id s02aq01_2a s02aq01_2b s02aq01_3a s02aq01_3b s02aq01_3c s02aq01_3d, i(interview__key) j(j)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", keep(3) nogen


// egen taux_depot_vue = rsum(s02aq01_2b1)
tabstat s02aq01_2b1, by(s01aq01) stat(mean) format($FMT_PCT) not
tabstat s02aq01_2b3, by(s01aq01) stat(mean) format($FMT_PCT) not
tabstat s02aq01_2b5, by(s01aq01) stat(mean) format($FMT_PCT) not

save "$DonneesNettoyees/Base_typesProdDepots_merge.dta", replace


*--- Reshape s02aq03_01 ---

use "$DonneesNettoyees\s02aq03_01.dta", replace
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02aq03_01__id)
keep interview__key  s01aq01 s02aq03_01__id s02aq03_01_autre s02aq03_01a s02aq03_01b
gen j = s02aq03_01__id
reshape wide  s02aq03_01__id s02aq03_01_autre s02aq03_01a s02aq03_01b, i(interview__key) j(j)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", keep(3) nogen

tabstat s02aq03_01a* , by(s01aq01) stat(sum) format($FMT_PCT)


save "$DonneesNettoyees/Base_typesProdDepots_merge.dta", replace


*--- Reshape s02aq03_9_R ---
use "$DonneesNettoyees/s02aq03_9_R.dta", clear
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02aq03_9_R__id)
keep interview__key s02aq03_9_R__id s02aq03_9a s02aq03_9b
reshape wide s02aq03_9a s02aq03_9b, i(interview__key) j(s02aq03_9_R__id)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", keep(3) nogen
tabstat s02aq03_9a1 s02aq03_9b1 if s01aq01 != 12, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace



use "$DonneesNettoyees\s02aq02_2.dta", replace
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02aq02_2__id)
keep interview__key  s01aq01 s02aq02_2__id s02aq02_2a s02aq02_2b s02aq02_2c s02aq02_2d s02aq02_2e
gen j = s02aq02_2__id
reshape wide  s02aq02_2__id s02aq02_2a s02aq02_2b s02aq02_2c s02aq02_2d s02aq02_2e, i(interview__key) j(j)
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", keep(3) nogen

tabstat s02aq02_2a* s02aq02_2b* s02aq02_2c*, by(s01aq01) stat(sum) format($FMT_FCFA)

// egen taux_depot_vue = rsum(s02aq01_2b1)
tabstat s02aq02_2a1 s02aq02_2b1 s02aq02_2c1, by(s01aq01) stat(mean) format($FMT_FCFA)


save "$DonneesNettoyees/Base_typesProdDepots_merge.dta", replace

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
merge 1:1 interview__key using "$DonneesNettoyees/Base_Offre_merge.dta", keep(3) nogen
tabstat s03aq01_1a* s03aq01_1b* s03aq01_1c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_Offre_merge.dta", replace


*--- Reshape s02aq03_01 ---
clear
use "$DonneesNettoyees/s02aq03_01.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02aq03_01__id)
keep interview__key s02aq03_01__id s02aq03_01a s02aq03_01b
reshape wide s02aq03_01a s02aq03_01b, i(interview__key) j(s02aq03_01__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02aq03_01a* s02aq03_01b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02aq03_01_merge.dta", replace

*--- Reshape s02aq03_9_R ---
clear
use "$DonneesNettoyees/s02aq03_9_R.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02aq03_9_R__id)
keep interview__key s02aq03_9_R__id s02aq03_9a s02aq03_9b
reshape wide s02aq03_9a s02aq03_9b, i(interview__key) j(s02aq03_9_R__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02aq03_9a* s02aq03_9b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02aq03_9_R_merge.dta", replace

*--- Reshape s02bq01a ---
clear
use "$DonneesNettoyees/s02bq01a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq01a__id)
keep interview__key s02bq01a__id s02bq01aa s02bq01ab
reshape wide s02bq01aa s02bq01ab, i(interview__key) j(s02bq01a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02bq01aa* s02bq01ab*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02bq01a_merge.dta", replace

*--- Reshape s02bq01b ---
clear
use "$DonneesNettoyees/s02bq01b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq01b__id)
keep interview__key s02bq01b__id s02bq01ba s02bq01bb
reshape wide s02bq01ba s02bq01bb, i(interview__key) j(s02bq01b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02bq01ba* s02bq01bb*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02bq01b_merge.dta", replace

*--- Reshape s02bq01c ---
clear
use "$DonneesNettoyees/s02bq01c.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq01c__id)
keep interview__key s02bq01c__id s02bq01ca s02bq01cb
reshape wide s02bq01ca s02bq01cb, i(interview__key) j(s02bq01c__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02bq01ca* s02bq01cb*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02bq01c_merge.dta", replace

*--- Reshape s02bq02 ---
clear
use "$DonneesNettoyees/s02bq02.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq02__id)
keep interview__key s02bq02__id s02bq02a s02bq02b
reshape wide s02bq02a s02bq02b, i(interview__key) j(s02bq02__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02bq02a* s02bq02b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02bq02_merge.dta", replace

*--- Reshape s02bq03 ---
clear
use "$DonneesNettoyees/s02bq03.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq03__id)
keep interview__key s02bq03__id s02bq03a s02bq03b
reshape wide s02bq03a s02bq03b, i(interview__key) j(s02bq03__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02bq03a* s02bq03b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02bq03_merge.dta", replace

*--- Reshape s02bq04a ---
clear
use "$DonneesNettoyees/s02bq04a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq04a__id)
keep interview__key s02bq04a__id s02bq04aa s02bq04ab s02bq04ac s02bq04ad
reshape wide s02bq04aa s02bq04ab s02bq04ac s02bq04ad, i(interview__key) j(s02bq04a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02bq04aa* s02bq04ab* s02bq04ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02bq04a_merge.dta", replace

*--- Reshape s02bq04b ---
clear
use "$DonneesNettoyees/s02bq04b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq04b__id)
keep interview__key s02bq04b__id s02bq04ba s02bq04bb s02bq04bc s02bq04bd
reshape wide s02bq04ba s02bq04bb s02bq04bc s02bq04bd, i(interview__key) j(s02bq04b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02bq04ba* s02bq04bb* s02bq04bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02bq04b_merge.dta", replace

*--- Reshape s02bq04c ---
clear
use "$DonneesNettoyees/s02bq04c.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq04c__id)
keep interview__key s02bq04c__id s02bq04ca s02bq04cb s02bq04cc s02bq04cd
reshape wide s02bq04ca s02bq04cb s02bq04cc s02bq04cd, i(interview__key) j(s02bq04c__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02bq04ca* s02bq04cb* s02bq04cc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02bq04c_merge.dta", replace

*--- Reshape s02bq04d ---
clear
use "$DonneesNettoyees/s02bq04d.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq04d__id)
keep interview__key s02bq04d__id s02bq04da s02bq04db s02bq04dc s02bq04dd
reshape wide s02bq04da s02bq04db s02bq04dc s02bq04dd, i(interview__key) j(s02bq04d__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02bq04da* s02bq04db* s02bq04dc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02bq04d_merge.dta", replace

*--- Reshape s02cq01a ---
clear
use "$DonneesNettoyees/s02cq01a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02cq01a__id)
keep interview__key s02cq01a__id s02cq01aa s02cq01ab
reshape wide s02cq01aa s02cq01ab, i(interview__key) j(s02cq01a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02cq01aa* s02cq01ab*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02cq01a_merge.dta", replace

*--- Reshape s02cq01b ---
clear
use "$DonneesNettoyees/s02cq01b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02cq01b__id)
keep interview__key s02cq01b__id s02cq01ba s02cq01bb
reshape wide s02cq01ba s02cq01bb, i(interview__key) j(s02cq01b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02cq01ba* s02cq01bb*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02cq01b_merge.dta", replace

*--- Reshape s02cq01c ---
clear
use "$DonneesNettoyees/s02cq01c.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02cq01c__id)
keep interview__key s02cq01c__id s02cq01ca s02cq01cb
reshape wide s02cq01ca s02cq01cb, i(interview__key) j(s02cq01c__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02cq01ca* s02cq01cb*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02cq01c_merge.dta", replace

*--- Reshape s02cq02a ---
clear
use "$DonneesNettoyees/s02cq02a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02cq02a__id)
keep interview__key s02cq02a__id s02cq02aa s02cq02ab
reshape wide s02cq02aa s02cq02ab, i(interview__key) j(s02cq02a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02cq02aa* s02cq02ab*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02cq02a_merge.dta", replace

*--- Reshape s02cq03a ---
clear
use "$DonneesNettoyees/s02cq03a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02cq03a__id)
keep interview__key s02cq03a__id s02cq03aa s02cq03ab s02cq03ac s02cq03ad
reshape wide s02cq03aa s02cq03ab s02cq03ac s02cq03ad, i(interview__key) j(s02cq03a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02cq03aa* s02cq03ab* s02cq03ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02cq03a_merge.dta", replace

*--- Reshape s02cq03b ---
clear
use "$DonneesNettoyees/s02cq03b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02cq03b__id)
keep interview__key s02cq03b__id s02cq03ba s02cq03bb s02cq03bc s02cq03bd
reshape wide s02cq03ba s02cq03bb s02cq03bc s02cq03bd, i(interview__key) j(s02cq03b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02cq03ba* s02cq03bb* s02cq03bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02cq03b_merge.dta", replace

*--- Reshape s02cq03c ---
clear
use "$DonneesNettoyees/s02cq03c.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02cq03c__id)
keep interview__key s02cq03c__id s02cq03ca s02cq03cb s02cq03cc s02cq03cd
reshape wide s02cq03ca s02cq03cb s02cq03cc s02cq03cd, i(interview__key) j(s02cq03c__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02cq03ca* s02cq03cb* s02cq03cc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02cq03c_merge.dta", replace

*--- Reshape s02cq03d ---
clear
use "$DonneesNettoyees/s02cq03d.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02cq03d__id)
keep interview__key s02cq03d__id s02cq03da s02cq03db s02cq03dc s02cq03dd
reshape wide s02cq03da s02cq03db s02cq03dc s02cq03dd, i(interview__key) j(s02cq03d__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02cq03da* s02cq03db* s02cq03dc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02cq03d_merge.dta", replace

*--- Reshape s02dq05 ---
clear
use "$DonneesNettoyees/s02dq05.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02dq05__id)
keep interview__key s02dq05__id s02dq05a s02dq05b s02dq05c s02dq05d s02dq05e s02dq05f  s02dq05g s02dq05h
reshape wide s02dq05a s02dq05b s02dq05c s02dq05d s02dq05e s02dq05f ///
    s02dq05g s02dq05h, i(interview__key) j(s02dq05__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02dq05a* s02dq05b* s02dq05c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02dq05_merge.dta", replace

*--- Reshape s02dq06a ---
clear
use "$DonneesNettoyees/s02dq06a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02dq06a__id)
keep interview__key s02dq06a__id s02dq06aa s02dq06ab s02dq06ac s02dq06ad
reshape wide s02dq06aa s02dq06ab s02dq06ac s02dq06ad, i(interview__key) j(s02dq06a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02dq06aa* s02dq06ab* s02dq06ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02dq06a_merge.dta", replace

*--- Reshape s04aq06b ---
clear
use "$DonneesNettoyees/s04aq06b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s04aq06b__id)
keep interview__key s04aq06b__id s04aq06ba s04aq06bb s04aq06bc s04aq06bd
reshape wide s04aq06ba s04aq06bb s04aq06bc s04aq06bd, i(interview__key) j(s04aq06b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s04aq06ba* s04aq06bb* s04aq06bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s04aq06b_merge.dta", replace

*--- Reshape s04aq06c ---
clear
use "$DonneesNettoyees/s04aq06c.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s04aq06c__id)
keep interview__key s04aq06c__id s04aq06ca s04aq06cb s04aq06cc s04aq06cd
reshape wide s04aq06ca s04aq06cb s04aq06cc s04aq06cd, i(interview__key) j(s04aq06c__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s04aq06ca* s04aq06cb* s04aq06cc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s04aq06c_merge.dta", replace

/*=== III. ASSURANCES ===*/

*--- Reshape s03aq01_1 ---
clear
use "$DonneesNettoyees/s03aq01_1.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03aq01_1__id)
keep interview__key s03aq01_1__id s03aq01_1a s03aq01_1b s03aq01_1c s03aq01_1d s03aq01_1e s03aq01_1f  s03aq01_1g s03aq01_1h
reshape wide s03aq01_1a s03aq01_1b s03aq01_1c s03aq01_1d s03aq01_1e s03aq01_1f ///
    s03aq01_1g s03aq01_1h, i(interview__key) j(s03aq01_1__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03aq01_1a* s03aq01_1b* s03aq01_1c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03aq01_1_merge.dta", replace

*--- Reshape s03aq03 ---
clear
use "$DonneesNettoyees/s03aq03.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03aq03__id)
keep interview__key s03aq03__id s03aq03a s03aq03b
reshape wide s03aq03a s03aq03b, i(interview__key) j(s03aq03__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03aq03a* s03aq03b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03aq03_merge.dta", replace

*--- Reshape s03aq04 ---
clear
use "$DonneesNettoyees/s03aq04.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03aq04__id)
keep interview__key s03aq04__id s03aq04a s03aq04b s03aq04c s03aq04d s03aq04e s03aq04f  s03aq04g s03aq04h
reshape wide s03aq04a s03aq04b s03aq04c s03aq04d s03aq04e s03aq04f ///
    s03aq04g s03aq04h, i(interview__key) j(s03aq04__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03aq04a* s03aq04b* s03aq04c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03aq04_merge.dta", replace

*--- Reshape s03aq05a ---
clear
use "$DonneesNettoyees/s03aq05a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03aq05a__id)
keep interview__key s03aq05a__id s03aq05aa s03aq05ab s03aq05ac s03aq05ad
reshape wide s03aq05aa s03aq05ab s03aq05ac s03aq05ad, i(interview__key) j(s03aq05a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03aq05aa* s03aq05ab* s03aq05ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03aq05a_merge.dta", replace

*--- Reshape s03aq05b ---
clear
use "$DonneesNettoyees/s03aq05b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03aq05b__id)
keep interview__key s03aq05b__id s03aq05ba s03aq05bb s03aq05bc s03aq05bd
reshape wide s03aq05ba s03aq05bb s03aq05bc s03aq05bd, i(interview__key) j(s03aq05b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03aq05ba* s03aq05bb* s03aq05bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03aq05b_merge.dta", replace

*--- Reshape s03aq05c ---
clear
use "$DonneesNettoyees/s03aq05c.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03aq05c__id)
keep interview__key s03aq05c__id s03aq05ca s03aq05cb s03aq05cc s03aq05cd
reshape wide s03aq05ca s03aq05cb s03aq05cc s03aq05cd, i(interview__key) j(s03aq05c__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03aq05ca* s03aq05cb* s03aq05cc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03aq05c_merge.dta", replace

*--- Reshape s03aq05d ---
clear
use "$DonneesNettoyees/s03aq05d.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03aq05d__id)
keep interview__key s03aq05d__id s03aq05da s03aq05db s03aq05dc s03aq05dd
reshape wide s03aq05da s03aq05db s03aq05dc s03aq05dd, i(interview__key) j(s03aq05d__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03aq05da* s03aq05db* s03aq05dc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03aq05d_merge.dta", replace

*--- Reshape s03cq01a ---
clear
use "$DonneesNettoyees/s03cq01a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03cq01a__id)
keep interview__key s03cq01a__id s03cq01aa
reshape wide s03cq01aa, i(interview__key) j(s03cq01a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03cq01aa*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03cq01a_merge.dta", replace

*--- Reshape s03cq01b ---
clear
use "$DonneesNettoyees/s03cq01b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03cq01b__id)
keep interview__key s03cq01b__id s03cq01ba
reshape wide s03cq01ba, i(interview__key) j(s03cq01b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03cq01ba*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03cq01b_merge.dta", replace

*--- Reshape s03dq01a ---
clear
use "$DonneesNettoyees/s03dq01a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03dq01a__id)
keep interview__key s03dq01a__id s03dq01aa s03dq01ab s03dq01ac
reshape wide s03dq01aa s03dq01ab s03dq01ac, i(interview__key) j(s03dq01a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03dq01aa* s03dq01ab* s03dq01ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03dq01a_merge.dta", replace

*--- Reshape s03dq01b ---
clear
use "$DonneesNettoyees/s03dq01b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03dq01b__id)
keep interview__key s03dq01b__id s03dq01ba s03dq01bb s03dq01bc
reshape wide s03dq01ba s03dq01bb s03dq01bc, i(interview__key) j(s03dq01b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03dq01ba* s03dq01bb* s03dq01bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03dq01b_merge.dta", replace

*--- Reshape s03eq01a ---
clear
use "$DonneesNettoyees/s03eq01a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03eq01a__id)
keep interview__key s03eq01a__id s03dq01ea s03dq01eb s03dq01ec
reshape wide s03dq01ea s03dq01eb s03dq01ec, i(interview__key) j(s03eq01a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03dq01ea* s03dq01eb* s03dq01ec*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03eq01a_merge.dta", replace

*--- Reshape s03eq01b ---
clear
use "$DonneesNettoyees/s03eq01b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03eq01b__id)
keep interview__key s03eq01b__id s03eq01ba s03eq01bb s03eq01bc
reshape wide s03eq01ba s03eq01bb s03eq01bc, i(interview__key) j(s03eq01b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03eq01ba* s03eq01bb* s03eq01bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03eq01b_merge.dta", replace

/*=== IV. EME ===*/

*--- Reshape s04aq01 ---
clear
use "$DonneesNettoyees/s04aq01.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s04aq01__id)
keep interview__key s04aq01__id s04aq01a s04aq01b s04aq01c s04aq01d
reshape wide s04aq01a s04aq01b s04aq01c s04aq01d, i(interview__key) j(s04aq01__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s04aq01a* s04aq01b* s04aq01c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s04aq01_merge.dta", replace

*--- Reshape s04aq02 ---
clear
use "$DonneesNettoyees/s04aq02.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s04aq02__id)
keep interview__key s04aq02__id s04aq02a s04aq02b s04aq02c s04aq02d
reshape wide s04aq02a s04aq02b s04aq02c s04aq02d, i(interview__key) j(s04aq02__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s04aq02a* s04aq02b* s04aq02c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s04aq02_merge.dta", replace

*--- Reshape s04bq01a ---
clear
use "$DonneesNettoyees/s04bq01a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s04bq01a__id)
keep interview__key s04bq01a__id s04bq01aa s04bq01ab s04bq01ac s04bq01ad
reshape wide s04bq01aa s04bq01ab s04bq01ac s04bq01ad, i(interview__key) j(s04bq01a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s04bq01aa* s04bq01ab* s04bq01ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s04bq01a_merge.dta", replace

*--- Reshape s04bq01b ---
clear
use "$DonneesNettoyees/s04bq01b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s04bq01b__id)
keep interview__key s04bq01b__id s04bq01ba s04bq01bb s04bq01bc s04bq01bd
reshape wide s04bq01ba s04bq01bb s04bq01bc s04bq01bd, i(interview__key) j(s04bq01b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s04bq01ba* s04bq01bb* s04bq01bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s04bq01b_merge.dta", replace

*--- Reshape s04cq01 ---
clear
use "$DonneesNettoyees/s04cq01.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s04cq01__id)
keep interview__key s04cq01__id s04cq01a s04cq01b s04cq01c s04cq01d s04cq01e s04cq01f
reshape wide s04cq01a s04cq01b s04cq01c s04cq01d s04cq01e s04cq01f, i(interview__key) j(s04cq01__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s04cq01a* s04cq01b* s04cq01c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s04cq01_merge.dta", replace

*--- Reshape s04cq02 ---
clear
use "$DonneesNettoyees/s04cq02.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s04cq02__id)
keep interview__key s04cq02__id s04cq02a s04cq02b s04cq02c
reshape wide s04cq02a s04cq02b s04cq02c, i(interview__key) j(s04cq02__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s04cq02a* s04cq02b* s04cq02c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s04cq02_merge.dta", replace

/*=== V. QUALITE ===*/

*--- Reshape s05bq01_1a ---
clear
use "$DonneesNettoyees/s05bq01_1a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_1a__id)
keep interview__key s05bq01_1a__id s05bq01_1aa s05bq01_1ab s05bq01_1ac
reshape wide s05bq01_1aa s05bq01_1ab s05bq01_1ac, i(interview__key) j(s05bq01_1a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s05bq01_1aa* s05bq01_1ab* s05bq01_1ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s05bq01_1a_merge.dta", replace

*--- Reshape s05bq01_2a ---
clear
use "$DonneesNettoyees/s05bq01_2a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_2a__id)
keep interview__key s05bq01_2a__id s05bq01_2aa s05bq01_2ab s05bq01_2ac
reshape wide s05bq01_2aa s05bq01_2ab s05bq01_2ac, i(interview__key) j(s05bq01_2a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s05bq01_2aa* s05bq01_2ab* s05bq01_2ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s05bq01_2a_merge.dta", replace

*--- Reshape s05bq01_3a ---
clear
use "$DonneesNettoyees/s05bq01_3a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_3a__id)
keep interview__key s05bq01_3a__id s05bq01_3aa s05bq01_3ab s05bq01_3ac
reshape wide s05bq01_3aa s05bq01_3ab s05bq01_3ac, i(interview__key) j(s05bq01_3a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s05bq01_3aa* s05bq01_3ab* s05bq01_3ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s05bq01_3a_merge.dta", replace

*--- Reshape s05bq01_4a ---
clear
use "$DonneesNettoyees/s05bq01_4a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_4a__id)
keep interview__key s05bq01_4a__id s05bq01_4aa s05bq01_4ab s05bq01_4ac
reshape wide s05bq01_4aa s05bq01_4ab s05bq01_4ac, i(interview__key) j(s05bq01_4a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s05bq01_4aa* s05bq01_4ab* s05bq01_4ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s05bq01_4a_merge.dta", replace

*--- Reshape s05bq01_5a_R ---
clear
use "$DonneesNettoyees/s05bq01_5a_R.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_5a_R__id)
keep interview__key s05bq01_5a_R__id s05bq01_5aa s05bq01_5ab s05bq01_5ac
reshape wide s05bq01_5aa s05bq01_5ab s05bq01_5ac, i(interview__key) j(s05bq01_5a_R__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s05bq01_5aa* s05bq01_5ab* s05bq01_5ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s05bq01_5a_R_merge.dta", replace

*--- Reshape s05bq01_1b ---
clear
use "$DonneesNettoyees/s05bq01_1b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_1b__id)
keep interview__key s05bq01_1b__id s05bq01_1ba s05bq01_1bb s05bq01_1bc
reshape wide s05bq01_1ba s05bq01_1bb s05bq01_1bc, i(interview__key) j(s05bq01_1b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s05bq01_1ba* s05bq01_1bb* s05bq01_1bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s05bq01_1b_merge.dta", replace

*--- Reshape s05bq01_2b ---
clear
use "$DonneesNettoyees/s05bq01_2b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_2b__id)
keep interview__key s05bq01_2b__id s05bq01_2ba s05bq01_2bb s05bq01_2bc
reshape wide s05bq01_2ba s05bq01_2bb s05bq01_2bc, i(interview__key) j(s05bq01_2b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s05bq01_2ba* s05bq01_2bb* s05bq01_2bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s05bq01_2b_merge.dta", replace

*--- Reshape s05bq01_3b ---
clear
use "$DonneesNettoyees/s05bq01_3b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_3b__id)
keep interview__key s05bq01_3b__id s05bq01_3ba s05bq01_3bb s05bq01_3bc
reshape wide s05bq01_3ba s05bq01_3bb s05bq01_3bc, i(interview__key) j(s05bq01_3b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s05bq01_3ba* s05bq01_3bb* s05bq01_3bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s05bq01_3b_merge.dta", replace

*--- Reshape s05bq01_4b ---
clear
use "$DonneesNettoyees/s05bq01_4b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_4b__id)
keep interview__key s05bq01_4b__id s05bq01_4ba s05bq01_4bb s05bq01_4bc
reshape wide s05bq01_4ba s05bq01_4bb s05bq01_4bc, i(interview__key) j(s05bq01_4b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s05bq01_4ba* s05bq01_4bb* s05bq01_4bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s05bq01_4b_merge.dta", replace

*--- Reshape s05bq01_5b_R ---
clear
use "$DonneesNettoyees/s05bq01_5b_R.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_5b_R__id)
keep interview__key s05bq01_5b_R__id s05bq01_5ba s05bq01_5bb s05bq01_5bc
reshape wide s05bq01_5ba s05bq01_5bb s05bq01_5bc, i(interview__key) j(s05bq01_5b_R__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s05bq01_5ba* s05bq01_5bb* s05bq01_5bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s05bq01_5b_R_merge.dta", replace

*--- Reshape s05cq02_4 ---
clear
use "$DonneesNettoyees/s05cq02_4.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05cq02_4__id)
keep interview__key s05cq02_4__id s05cq02_4a s05cq02_4b s05cq02_4c
reshape wide s05cq02_4a s05cq02_4b s05cq02_4c, i(interview__key) j(s05cq02_4__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s05cq02_4a* s05cq02_4b* s05cq02_4c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s05cq02_4_merge.dta", replace

*--- Reshape s05cq02_5 ---
clear
use "$DonneesNettoyees/s05cq02_5.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05cq02_5__id)
keep interview__key s05cq02_5__id s05cq02_5a s05cq02_5b s05cq02_5c
reshape wide s05cq02_5a s05cq02_5b s05cq02_5c, i(interview__key) j(s05cq02_5__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s05cq02_5a* s05cq02_5b* s05cq02_5c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s05cq02_5_merge.dta", replace

/*=== VII. TRANSFERTS ===*/

*--- Reshape s07aq01a ---
clear
use "$DonneesNettoyees/s07aq01a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s07aq01a__id)
keep interview__key s07aq01a__id s07aq01aa s07aq01ab s07aq01ac s07aq01ad
reshape wide s07aq01aa s07aq01ab s07aq01ac s07aq01ad, i(interview__key) j(s07aq01a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s07aq01aa* s07aq01ab* s07aq01ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s07aq01a_merge.dta", replace

*--- Reshape s07aq01b ---
clear
use "$DonneesNettoyees/s07aq01b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s07aq01b__id)
keep interview__key s07aq01b__id s07aq01ba s07aq01bb s07aq01bc s07aq01bd
reshape wide s07aq01ba s07aq01bb s07aq01bc s07aq01bd, i(interview__key) j(s07aq01b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s07aq01ba* s07aq01bb* s07aq01bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s07aq01b_merge.dta", replace

*--- Reshape s07aq01c ---
clear
use "$DonneesNettoyees/s07aq01c.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s07aq01c__id)
keep interview__key s07aq01c__id s07aq01ca s07aq01cb s07aq01cc s07aq01cd
reshape wide s07aq01ca s07aq01cb s07aq01cc s07aq01cd, i(interview__key) j(s07aq01c__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s07aq01ca* s07aq01cb* s07aq01cc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s07aq01c_merge.dta", replace

*--- Reshape s07aq01d ---
clear
use "$DonneesNettoyees/s07aq01d.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s07aq01d__id)
keep interview__key s07aq01d__id s07aq01da s07aq01db s07aq01dc s07aq01dd
reshape wide s07aq01da s07aq01db s07aq01dc s07aq01dd, i(interview__key) j(s07aq01d__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s07aq01da* s07aq01db* s07aq01dc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s07aq01d_merge.dta", replace

*--- Reshape s07bq01a ---
clear
use "$DonneesNettoyees/s07bq01a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s07bq01a__id)
keep interview__key s07bq01a__id s07bq01aa s07bq01ab s07bq01ac s07bq01ad s07bq01ae s07bq01af  s07bq01ag s07bq01ah s07bq01ai s07bq01aj
reshape wide s07bq01aa s07bq01ab s07bq01ac s07bq01ad s07bq01ae s07bq01af ///
    s07bq01ag s07bq01ah s07bq01ai s07bq01aj, i(interview__key) j(s07bq01a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s07bq01aa* s07bq01ab* s07bq01ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s07bq01a_merge.dta", replace

*--- Reshape s07bq02a ---
clear
use "$DonneesNettoyees/s07bq02a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s07bq02a__id)
keep interview__key s07bq02a__id s07bq02aa s07bq02ab s07bq02ac s07bq02ad s07bq02ae s07bq02af  s07bq02ag s07bq02ah s07bq02ai s07bq02aj
reshape wide s07bq02aa s07bq02ab s07bq02ac s07bq02ad s07bq02ae s07bq02af ///
    s07bq02ag s07bq02ah s07bq02ai s07bq02aj, i(interview__key) j(s07bq02a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s07bq02aa* s07bq02ab* s07bq02ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s07bq02a_merge.dta", replace

*--- Reshape s07bq02b ---
clear
use "$DonneesNettoyees/s07bq02b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s07bq02b__id)
keep interview__key s07bq02b__id s07bq02ba s07bq02bb s07bq02bc s07bq02bd
reshape wide s07bq02ba s07bq02bb s07bq02bc s07bq02bd, i(interview__key) j(s07bq02b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s07bq02ba* s07bq02bb* s07bq02bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s07bq02b_merge.dta", replace

*--- Reshape s07bq02c ---
clear
use "$DonneesNettoyees/s07bq02c.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s07bq02c__id)
keep interview__key s07bq02c__id s07bq02ca s07bq02cb s07bq02cc
reshape wide s07bq02ca s07bq02cb s07bq02cc, i(interview__key) j(s07bq02c__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s07bq02ca* s07bq02cb* s07bq02cc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s07bq02c_merge.dta", replace

/*=== VIII. AUTRES IF ===*/

*--- Reshape s08aq02 ---
clear
use "$DonneesNettoyees/s08aq02.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08aq02__id)
keep interview__key s08aq02__id s08aq02a s08aq02b s08aq02c s08aq02d s08aq02e
reshape wide s08aq02a s08aq02b s08aq02c s08aq02d s08aq02e, i(interview__key) j(s08aq02__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08aq02a* s08aq02b* s08aq02c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08aq02_merge.dta", replace

*--- Reshape s08aq03 ---
clear
use "$DonneesNettoyees/s08aq03.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08aq03__id)
keep interview__key s08aq03__id s08aq03a s08aq03b s08aq03c s08aq03d s08aq03e
reshape wide s08aq03a s08aq03b s08aq03c s08aq03d s08aq03e, i(interview__key) j(s08aq03__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08aq03a* s08aq03b* s08aq03c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08aq03_merge.dta", replace

*--- Reshape s08aq04 ---
clear
use "$DonneesNettoyees/s08aq04.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08aq04__id)
keep interview__key s08aq04__id s08aq04a s08aq04b
reshape wide s08aq04a s08aq04b, i(interview__key) j(s08aq04__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08aq04a* s08aq04b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08aq04_merge.dta", replace

*--- Reshape s08aq05 ---
clear
use "$DonneesNettoyees/s08aq05.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08aq05__id)
keep interview__key s08aq05__id s08aq05a s08aq05b
reshape wide s08aq05a s08aq05b, i(interview__key) j(s08aq05__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08aq05a* s08aq05b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08aq05_merge.dta", replace

*--- Reshape s08aq06a ---
clear
use "$DonneesNettoyees/s08aq06a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08aq06a__id)
keep interview__key s08aq06a__id s08aq06aa s08aq06ab
reshape wide s08aq06aa s08aq06ab, i(interview__key) j(s08aq06a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08aq06aa* s08aq06ab*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08aq06a_merge.dta", replace

*--- Reshape s08aq06b ---
clear
use "$DonneesNettoyees/s08aq06b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08aq06b__id)
keep interview__key s08aq06b__id s08aq06ba s08aq06bb s08aq06bc s08aq06bd s08aq06be
reshape wide s08aq06ba s08aq06bb s08aq06bc s08aq06bd s08aq06be, i(interview__key) j(s08aq06b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08aq06ba* s08aq06bb* s08aq06bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08aq06b_merge.dta", replace

*--- Reshape s08aq07 ---
clear
use "$DonneesNettoyees/s08aq07.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08aq07__id)
keep interview__key s08aq07__id s08aq07a s08aq07b
reshape wide s08aq07a s08aq07b, i(interview__key) j(s08aq07__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08aq07a* s08aq07b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08aq07_merge.dta", replace

*--- Reshape s08bq05_R ---
clear
use "$DonneesNettoyees/s08bq05_R.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08bq05_R__id)
keep interview__key s08bq05_R__id s08bq05a s08bq05b
reshape wide s08bq05a s08bq05b, i(interview__key) j(s08bq05_R__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08bq05a* s08bq05b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08bq05_R_merge.dta", replace

*--- Reshape s08bq06 ---
clear
use "$DonneesNettoyees/s08bq06.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08bq06__id)
keep interview__key s08bq06__id s08bq06a s08bq06b s08bq06c s08bq06d
reshape wide s08bq06a s08bq06b s08bq06c s08bq06d, i(interview__key) j(s08bq06__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08bq06a* s08bq06b* s08bq06c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08bq06_merge.dta", replace

*--- Reshape s08bq07 ---
clear
use "$DonneesNettoyees/s08bq07.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08bq07__id)
keep interview__key s08bq07__id s08bq07a s08bq07b s08bq07d
reshape wide s08bq07a s08bq07b s08bq07d, i(interview__key) j(s08bq07__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08bq07a* s08bq07b* s08bq07d*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08bq07_merge.dta", replace

*--- Reshape s08cq06 ---
clear
use "$DonneesNettoyees/s08cq06.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08cq06__id)
keep interview__key s08cq06__id s08cq06a s08cq06b s08cq06c s08cq06d
reshape wide s08cq06a s08cq06b s08cq06c s08cq06d, i(interview__key) j(s08cq06__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08cq06a* s08cq06b* s08cq06c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08cq06_merge.dta", replace

*--- Reshape s08cq07 ---
clear
use "$DonneesNettoyees/s08cq07.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08cq07__id)
keep interview__key s08cq07__id s08cq07a s08cq07b s08cq07c s08cq07d
reshape wide s08cq07a s08cq07b s08cq07c s08cq07d, i(interview__key) j(s08cq07__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08cq07a* s08cq07b* s08cq07c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08cq07_merge.dta", replace

*--- Reshape s08dq01 ---
clear
use "$DonneesNettoyees/s08dq01.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08dq01__id)
keep interview__key s08dq01__id s08dq01a s08dq01b
reshape wide s08dq01a s08dq01b, i(interview__key) j(s08dq01__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08dq01a* s08dq01b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08dq01_merge.dta", replace

*--- Reshape s08dq02 ---
clear
use "$DonneesNettoyees/s08dq02.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08dq02__id)
keep interview__key s08dq02__id s08dq02a s08dq02b s08dq02c s08dq02d s08dq02e
reshape wide s08dq02a s08dq02b s08dq02c s08dq02d s08dq02e, i(interview__key) j(s08dq02__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08dq02a* s08dq02b* s08dq02c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08dq02_merge.dta", replace

*--- Reshape s08eq01 ---
clear
use "$DonneesNettoyees/s08eq01.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08eq01__id)
keep interview__key s08eq01__id s08eq01a s08eq01b s08eq01c s08eq01d s08eq01e s08eq01f
reshape wide s08eq01a s08eq01b s08eq01c s08eq01d s08eq01e s08eq01f, i(interview__key) j(s08eq01__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08eq01a* s08eq01b* s08eq01c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08eq01_merge.dta", replace

*--- Reshape s08eq02 ---
clear
use "$DonneesNettoyees/s08eq02.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08eq02__id)
keep interview__key s08eq02__id s08eq02a s08eq02b s08eq02c s08eq02d s08eq02e s08eq02f
reshape wide s08eq02a s08eq02b s08eq02c s08eq02d s08eq02e s08eq02f, i(interview__key) j(s08eq02__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08eq02a* s08eq02b* s08eq02c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08eq02_merge.dta", replace

*--- Reshape s08eq03 ---
clear
use "$DonneesNettoyees/s08eq03.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08eq03__id)
keep interview__key s08eq03__id s08eq03a s08eq03b s08eq03c s08eq03d
reshape wide s08eq03a s08eq03b s08eq03c s08eq03d, i(interview__key) j(s08eq03__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08eq03a* s08eq03b* s08eq03c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08eq03_merge.dta", replace


/*-----------------------------------------------------------------------------
III.bis.custom : Traitement custom des rosters non-pivotables automatiquement
-----------------------------------------------------------------------------*/

/*===== s01bq01 — Conflit de noms : renommer s01bq01a__N -> s01bq01a_modN
        avant le reshape sur s01bq01__id (région)                        =====*/
capture {
    use "$DonneesNettoyees/s01bq01.dta", clear
    drop if missing(interview__key) | missing(s01bq01__id)
    capture drop _merge interview__id

    // Renommer pour éviter la collision avec les colonnes wide générées
    foreach i of numlist 0/59 {
        capture rename s01bq01a__`i'  s01bq01a_mod`i'
        capture rename s01bq01a__`i'c s01bq01a_mod`i'c
    }

    // Variables fixes à exclure du reshape
    local fixed "interview__key s01aq01 s01aq02 s01aq03 s01aq04 s01bq01__id"
    qui ds
    local allvars `r(varlist)'
    local pivotvars : list allvars - fixed

    capture noisily reshape wide `pivotvars', i(interview__key) j(s01bq01__id)
    if _rc == 0 {
        merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
        save "$DonneesNettoyees/Base_s01bq01_merge.dta", replace
        di as result "  -> sauvé : Base_s01bq01_merge.dta"
    }
    else {
        di as error "  s01bq01 custom : reshape encore en échec (rc=`_rc')."
    }
}

/*===== localites — Sub-roster : agréger par (interview__key, s01bq01__id)
        en sommant les indicateurs, puis reshape wide sur la région    =====*/
capture {
    use "$DonneesNettoyees/localites.dta", clear
    drop if missing(interview__key) | missing(s01bq01__id)
    capture drop _merge interview__id

    // Sommer les variables numériques sur (interview__key, region)
    qui ds s01bq01b s01bq01c s01bq01d s01bq01e s01bq01f s01bq01g ///
           s01bq01h s01bq01i s01bq01j s01bq01k s01bq01l, has(type numeric)
    local numvars `r(varlist)'

    if "`numvars'" != "" {
        collapse (sum) `numvars' (firstnm) s01aq01 s01aq02 s01aq03 s01aq04, ///
            by(interview__key s01bq01__id)

        capture noisily reshape wide `numvars', i(interview__key) j(s01bq01__id)
        if _rc == 0 {
            merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
            save "$DonneesNettoyees/Base_localites_merge.dta", replace
            di as result "  -> sauvé : Base_localites_merge.dta (agrégé par région)"
        }
        else {
            di as error "  localites custom : reshape échoué (rc=`_rc')."
        }
    }
}

/*===== s03aq02 — Roster squelette (0 var data) : MERGE direct sans reshape =====*/
capture {
    use "$DonneesNettoyees/s03aq02.dta", clear
    drop if missing(interview__key)
    capture drop _merge interview__id

    // Indicateur de présence par région
    gen byte s03aq02_present = 1
    keep interview__key s03aq02__id s03aq02_present
    drop if missing(s03aq02__id)

    capture noisily reshape wide s03aq02_present, i(interview__key) j(s03aq02__id)
    if _rc == 0 {
        merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
        save "$DonneesNettoyees/Base_s03aq02_merge.dta", replace
        di as result "  -> sauvé : Base_s03aq02_merge.dta (présence régionale)"
    }
}

/*===== s03aq02a — Sub-roster imbriqué (region x produit) :
        agrégation par produit puis reshape sur produit               =====*/
capture {
    use "$DonneesNettoyees/s03aq02a.dta", clear
    drop if missing(interview__key) | missing(s03aq02a__id)
    capture drop _merge interview__id

    // Identifier les variables data (numériques hors fixes/__id)
    local fixed "interview__key s01aq01 s01aq02 s01aq03 s01aq04 s03aq02__id s03aq02a__id"
    qui ds
    local allvars `r(varlist)'
    local pivotvars : list allvars - fixed

    // Première agrégation : sommer par (interview__key, s03aq02a__id)
    if "`pivotvars'" != "" {
        collapse (sum) `pivotvars' (firstnm) s01aq01 s01aq02 s01aq03 s01aq04, ///
            by(interview__key s03aq02a__id)

        capture noisily reshape wide `pivotvars', i(interview__key) j(s03aq02a__id)
        if _rc == 0 {
            merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
            save "$DonneesNettoyees/Base_s03aq02a_merge.dta", replace
            di as result "  -> sauvé : Base_s03aq02a_merge.dta (pivot produit)"
        }
        else {
            di as error "  s03aq02a custom : reshape échoué (rc=`_rc')."
        }
    }
}

/*===== s08cq05_R — vide (0 obs) : skip permanent =====*/
di as txt "  s08cq05_R : roster vide — skip permanent"
*/
/*===== Fin du bloc legacy (debut au /* apres "do reshap_global.do") =====*/


/*-----------------------------------------------------------------------------
III.bis.diag : Cartographie des rosters (pour audit / debug)
-----------------------------------------------------------------------------*/
inspectRosters $rosters



/*
/*=============================================================================
III.4 RÈGLES DE COHÉRENCE — Détection des incohérences
=============================================================================*/
initRules
runRules_s01a
runRules_s02
runRules_rosters
runRules_eme
compileRules
*/

/*=============================================================================
IV. CALCUL DES INDICATEURS
=============================================================================*/

/*-----------------------------------------------------------------------------
Indicateur 1 : % de PME contraints de fournir des garanties pour tout prêt
-----------------------------------------------------------------------------*/
clear
use "$DonneesNettoyees/${fichPrinc}.dta"
capture confirm variable s02aq05bb__10
if _rc == 0 {
    gen Indicateur1 = inlist(s02aq05bb__10, 1, 2, 3)
    lab var Indicateur1 "PME contraints de fournir des garanties pour tout prêt"
    ta Indicateur1
}

/*-----------------------------------------------------------------------------
Indicateur 3 : Fréquence de transfert de fonds (domestique, régional, intl)
              FIX : total_Env doit sommer la colonne 'envoyés' (b), pas 'reçus' (a).
-----------------------------------------------------------------------------*/
* National (s07aq01b)
use "$DonneesNettoyees/s07aq01b.dta", clear
keep if s07aq01b__id == 99
duplicates drop interview__key, force          // défensif : 1 ligne TOTAUX par institution
egen total_recus = total(s07aq01ba)
egen total_Env   = total(s07aq01bb)            // FIX : 'bb' au lieu de 'ba'
gen total_recusEnv = total_recus + total_Env
keep in 1
keep total_recus total_Env total_recusEnv
save "$DonneesNettoyees/total_recusEnvN.dta", replace

* UEMOA (s07aq01c)
use "$DonneesNettoyees/s07aq01c.dta", clear
keep if s07aq01c__id == 99
duplicates drop interview__key, force
egen total_recus = total(s07aq01ca)
egen total_Env   = total(s07aq01cb)            // FIX
gen total_recusEnv = total_recus + total_Env
keep in 1
keep total_recus total_Env total_recusEnv
save "$DonneesNettoyees/total_recusEnvU.dta", replace

* Reste du monde (s07aq01d)
use "$DonneesNettoyees/s07aq01d.dta", clear
keep if s07aq01d__id == 99
duplicates drop interview__key, force
egen total_recus = total(s07aq01da)
egen total_Env   = total(s07aq01db)            // FIX
gen total_recusEnv = total_recus + total_Env
keep in 1
keep total_recus total_Env total_recusEnv
save "$DonneesNettoyees/total_recusEnvR.dta", replace

clear
use "$DonneesNettoyees/total_recusEnvN.dta"
append using "$DonneesNettoyees/total_recusEnvU.dta"
append using "$DonneesNettoyees/total_recusEnvR.dta"
egen Indicateur3 = total(total_recusEnv)
fmt_fcfa Indicateur3
sum Indicateur3



/*=============================================================================
IV.bis  INDICATEURS THÉMATIQUES (R03, R06, R07, R16, R27)
        Exports Excel multi-onglets vers $Outputs
=============================================================================*/

/*-----------------------------------------------------------------------------
R03 — Profil du personnel par institution (taux de féminisation, total)
-----------------------------------------------------------------------------*/
use "$DonneesNettoyees/s01aq27a.dta", clear
capture drop _merge
merge m:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", ///
    keepusing(s01aq01 s01aq02 s01aq03) keep(3) nogen
collapse (sum) s01aq27aa s01aq27ab s01aq27ac, ///
    by(interview__key s01aq01 s01aq02 s01aq03)
gen Taux_Feminisation = 100 * s01aq27ab / s01aq27ac if s01aq27ac > 0 & !missing(s01aq27ac)
format Taux_Feminisation $FMT_PCT
fmt_fcfa s01aq27aa s01aq27ab s01aq27ac
label var s01aq27aa "Hommes"
label var s01aq27ab "Femmes"
label var s01aq27ac "Total personnel"
exportThematique, file("R03_Profil_Personnel.xlsx") sheet("Personnel") byvar(s01aq01)

/*-----------------------------------------------------------------------------
R06 — Offre dépôts : durée et taux moyen par institution (Banques, IMF, Poste, Trésor)
-----------------------------------------------------------------------------*/
use "$DonneesNettoyees/typesProdDepots.dta", clear
capture drop _merge
merge m:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", ///
    keepusing(s01aq01 s01aq02 s01aq03) keep(3) nogen
keep if inlist(s01aq01, 1, 2, 3, 4)
collapse (mean) s02aq01_2a s02aq01_2b s02aq01_3a s02aq01_3b s02aq01_3c s02aq01_3d, ///
    by(interview__key s01aq01 s01aq02 s01aq03)
label var s02aq01_2a "Duree moyenne (mois)"
label var s02aq01_3a "Taux particuliers (%)"
label var s02aq01_3b "Taux PME (%)"
label var s02aq01_3c "Taux GE (%)"
label var s02aq01_3d "Taux autres (%)"
format s02aq01_3* %5.2f
exportThematique, file("R06_Offre_Depots.xlsx") sheet("Depots") byvar(s01aq01)

/*-----------------------------------------------------------------------------
R07 — Offre crédit : volume par secteur d'activité (Banques, IMF, Poste, Trésor)
-----------------------------------------------------------------------------*/
use "$DonneesNettoyees/s02aq03_01.dta", clear
capture drop _merge
merge m:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", ///
    keepusing(s01aq01 s01aq02 s01aq03) keep(3) nogen
keep if inlist(s01aq01, 1, 2, 3, 4)
collapse (sum) s02aq03_01a s02aq03_01b, ///
    by(interview__key s01aq01 s01aq02 s01aq03 s02aq03_01__id)
fmt_fcfa s02aq03_01a s02aq03_01b
label var s02aq03_01a "Volume credit 2023"
label var s02aq03_01b "Volume credit 2024"
label var s02aq03_01__id "Secteur d'activite"
exportThematique, file("R07_Offre_Credit.xlsx") sheet("Credit_Secteurs") byvar(s01aq01)

/*-----------------------------------------------------------------------------
R16 — Contrats d'assurance par segment de clientèle
-----------------------------------------------------------------------------*/
use "$DonneesNettoyees/s03aq01_1.dta", clear
capture drop _merge
merge m:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", ///
    keepusing(s01aq01 s01aq02 s01aq03) keep(3) nogen
keep if s01aq01 == 5
collapse (sum) s03aq01_1a s03aq01_1b s03aq01_1c s03aq01_1d, ///
    by(interview__key s01aq01 s01aq02 s01aq03 s03aq01_1__id)
fmt_fcfa s03aq01_1a s03aq01_1b s03aq01_1c s03aq01_1d
label var s03aq01_1__id "Segment clientele"
exportThematique, file("R16_Assurance_Contrats.xlsx") sheet("Contrats")

/*-----------------------------------------------------------------------------
R27 — Volume des transferts par corridor (national / UEMOA / RDM)
-----------------------------------------------------------------------------*/
foreach src in s07aq01b s07aq01c s07aq01d {
    if "`src'" == "s07aq01b" local corridor "National"
    if "`src'" == "s07aq01c" local corridor "UEMOA"
    if "`src'" == "s07aq01d" local corridor "RDM"

    use "$DonneesNettoyees/`src'.dta", clear
    capture drop _merge
    merge m:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", ///
        keepusing(s01aq01 s01aq02 s01aq03) keep(3) nogen
    keep if `src'__id == 99
    duplicates drop interview__key, force
    keep if inlist(s01aq01, 1, 2, 3, 4, 6)
    gen Corridor = "`corridor'"
    keep interview__key s01aq01 s01aq02 s01aq03 Corridor `src'a `src'b
    rename `src'a Recus
    rename `src'b Envoyes
    gen Volume_Total = Recus + Envoyes
    fmt_fcfa Recus Envoyes Volume_Total
    exportThematique, file("R27_Transferts_Volume.xlsx") sheet("`corridor'") byvar(s01aq01)
}


/*=============================================================================
V. ANALYSE DES DONNEES
=============================================================================*/

* (à compléter — synthèse multi-thèmes vers $Outputs)


capture log close
