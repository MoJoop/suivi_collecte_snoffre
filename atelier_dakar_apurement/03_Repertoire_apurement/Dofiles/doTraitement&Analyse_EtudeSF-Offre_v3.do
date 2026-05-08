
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
local workdir		"D:\GDI_Apurement"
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
global dossPrinc "OffreServiceFin_1_STATA_All_20250922T1415Z"

*Fichier principal 
global fichPrinc "OffreServiceFin"

*Population adultes
global popAdultes 7000000

/*=============================================================================
II.PREPARATION ET GESTION DES DONNEES
=============================================================================*/

*Dezziper le dossier principal et ranger les fichiers dans le dossier Provisoire
clear 
cd  "`workdir'/DonneesProvisoires"
unzipfile  "`workdir'/Inputs/${dossPrinc}", replace 

/*=============================================================================
III.APUREMENT DES DONNEES
=============================================================================*/

/*===II.1.Les questions/variables du fichier principal===*/

*Le fichier OffreServiceFin
clear
use "`workdir'/DonneesProvisoires/${fichPrinc}.dta"
order s01bq02_1*

ta s01aq01


save "`workdir'/DonneesNettoyees/${fichPrinc}.dta", replace 


/*===II.2.Les autres questions par section===*/

/*I.PRESENTATION GENERALE*/

*Le fichier s01aq27a
clear
use "`workdir'/DonneesProvisoires/s01aq27a.dta"

save "`workdir'/DonneesNettoyees/s01aq27a.dta", replace 

*Le fichier s01bq01
clear
use "`workdir'/DonneesProvisoires/s01bq01.dta"

*Verifier la liste des regions 
ta s01bq01__id

*verification des localités 
ta s01bq01a__0


save "`workdir'/DonneesNettoyees/s01bq01.dta", replace 

*Le fichier localites
clear
use "`workdir'/DonneesProvisoires/localites.dta"

save "`workdir'/DonneesNettoyees/localites.dta", replace 

*Le fichier categoriesClients
clear
use "`workdir'/DonneesProvisoires/categoriesClients.dta"

*Une erreur detecté (diff total=10). L'institution confirme une erreur au niveau du total. A corriger
replace s01bq03ca=77 if interview__key=="07-05-13-85" & categoriesClients__id==2

*Verifions les totaux en ligne
gen Somme_catClien_TL=s01bq03aa+ s01bq03ba
gen diff_catClien_TL=Somme_catClien_TL-s01bq03ca
ta diff_catClien_TL

*Verifions les totaux en Collone
*bys interview__key: egen Somme_catClien_TCH=total(s01bq03aa) if categoriesClients__id!=

save "`workdir'/DonneesNettoyees/categoriesClients.dta", replace 



*Le fichier categoriesComptes
clear
use "`workdir'/DonneesProvisoires/categoriesComptes.dta"

save "`workdir'/DonneesNettoyees/categoriesComptes.dta", replace 

*Le fichier s01bq04
clear
use "`workdir'/DonneesProvisoires/s01bq04.dta"

save "`workdir'/DonneesNettoyees/s01bq04.dta", replace 



/*II. BANQUES-IMF-POSTE-TRESORS*/

*Le fichier typesProdDepots
clear
use "`workdir'/DonneesProvisoires/typesProdDepots.dta"

save "`workdir'/DonneesNettoyees/typesProdDepots.dta", replace 

*Le fichier s02aq02_2
clear
use "`workdir'/DonneesProvisoires/s02aq02_2.dta"

save "`workdir'/DonneesNettoyees/s02aq02_2.dta", replace 

*Le fichier s02aq03_01
clear
use "`workdir'/DonneesProvisoires/s02aq03_01.dta"

save "`workdir'/DonneesNettoyees/s02aq03_01.dta", replace 

*Le fichier s02aq03_9_R
clear
use "`workdir'/DonneesProvisoires/s02aq03_9_R.dta"

save "`workdir'/DonneesNettoyees/s02aq03_9_R.dta", replace 

*Le fichier s02bq01a
clear
use "`workdir'/DonneesProvisoires/s02bq01a.dta"

save "`workdir'/DonneesNettoyees/s02bq01a.dta", replace 

*Le fichier s02bq01b
clear
use "`workdir'/DonneesProvisoires/s02bq01b.dta"

save "`workdir'/DonneesNettoyees/s02bq01b.dta", replace 

*Le fichier s02bq01c
clear
use "`workdir'/DonneesProvisoires/s02bq01c.dta"

save "`workdir'/DonneesNettoyees/s02bq01c.dta", replace 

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
use "`workdir'/DonneesProvisoires/s03aq01_1.dta"

save "`workdir'/DonneesNettoyees/s03aq01_1.dta", replace 

*Le fichier s03aq02
clear
use "`workdir'/DonneesProvisoires/s03aq02.dta"

save "`workdir'/DonneesNettoyees/s03aq02.dta", replace 

*Le fichier s03aq02a
clear
use "`workdir'/DonneesProvisoires/s03aq02a.dta"

save "`workdir'/DonneesNettoyees/s03aq02a.dta", replace 

*Le fichier s03aq03
clear
use "`workdir'/DonneesProvisoires/s03aq03.dta"

save "`workdir'/DonneesNettoyees/s03aq03.dta", replace 

*Le fichier s03aq04
clear
use "`workdir'/DonneesProvisoires/s03aq04.dta"

save "`workdir'/DonneesNettoyees/s03aq04.dta", replace 

*Le fichier s03aq05a
clear
use "`workdir'/DonneesProvisoires/s03aq05a.dta"

save "`workdir'/DonneesNettoyees/s03aq05a.dta", replace 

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
use "`workdir'/DonneesProvisoires/s03dq01a.dta"

save "`workdir'/DonneesNettoyees/s03dq01a.dta", replace 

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
use "`workdir'/DonneesProvisoires/s04aq01.dta"

save "`workdir'/DonneesNettoyees/s04aq01.dta", replace 


*Le fichier s04aq02
clear
use "`workdir'/DonneesProvisoires/s04aq02.dta"

save "`workdir'/DonneesNettoyees/s04aq02.dta", replace 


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



/*V.QUALITÉ : BANQUES, IMF, POSTE, TRESOR*/

*Le fichier s05bq01_1a
clear
use "`workdir'/DonneesProvisoires/s05bq01_1a.dta"

save "`workdir'/DonneesNettoyees/s05bq01_1a.dta", replace 


*Le fichier s05bq01_2a
clear
use "`workdir'/DonneesProvisoires/s05bq01_2a.dta"

save "`workdir'/DonneesNettoyees/s05bq01_2a.dta", replace 


*Le fichier s05bq01_3a
clear
use "`workdir'/DonneesProvisoires/s05bq01_3a.dta"

save "`workdir'/DonneesNettoyees/s05bq01_3a.dta", replace 


*Le fichier s05bq01_4a
clear
use "`workdir'/DonneesProvisoires/s05bq01_4a.dta"

save "`workdir'/DonneesNettoyees/s05bq01_4a.dta", replace 


*Le fichier s05bq01_5a_R
clear
use "`workdir'/DonneesProvisoires/s05bq01_5a_R.dta"

save "`workdir'/DonneesNettoyees/s05bq01_5a_R.dta", replace 


*Le fichier s05bq01_1b
clear
use "`workdir'/DonneesProvisoires/s05bq01_1b.dta"

save "`workdir'/DonneesNettoyees/s05bq01_1b.dta", replace 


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
use "`workdir'/DonneesProvisoires/s05bq01_4b.dta"

save "`workdir'/DonneesNettoyees/s05bq01_4b.dta", replace 


*Le fichier s05bq01_5b_R
clear
use "`workdir'/DonneesProvisoires/s05bq01_5b_R.dta"

save "`workdir'/DonneesNettoyees/s05bq01_5b_R.dta", replace 


*Le fichier s05cq02_4
clear
use "`workdir'/DonneesProvisoires/s05cq02_4.dta"

save "`workdir'/DonneesNettoyees/s05cq02_4.dta", replace 


*Le fichier s05cq02_5
clear
use "`workdir'/DonneesProvisoires/s05cq02_5.dta"

save "`workdir'/DonneesNettoyees/s05cq02_5.dta", replace 



/*VI. OPERATIONS DE REFINANCEMENTS SPECIFIQUES AUX IMF*/


/*VII. TRANSFERTS : BANQUES, IMF, POSTE, TRESOR, SOCIETES DE TRANSFERTS D'ARGENT*/

*Le fichier s07aq01a
clear
use "`workdir'/DonneesProvisoires/s07aq01a.dta"

save "`workdir'/DonneesNettoyees/s07aq01a.dta", replace 


*Le fichier s07aq01b
clear
use "`workdir'/DonneesProvisoires/s07aq01b.dta"

save "`workdir'/DonneesNettoyees/s07aq01b.dta", replace 


*Le fichier s07aq01c
clear
use "`workdir'/DonneesProvisoires/s07aq01c.dta"

save "`workdir'/DonneesNettoyees/s07aq01c.dta", replace 


*Le fichier s07aq01d
clear
use "`workdir'/DonneesProvisoires/s07aq01d.dta"

save "`workdir'/DonneesNettoyees/s07aq01d.dta", replace 


*Le fichier s07bq01a
clear
use "`workdir'/DonneesProvisoires/s07bq01a.dta"

save "`workdir'/DonneesNettoyees/s07bq01a.dta", replace 


*Le fichier s07bq02a
clear
use "`workdir'/DonneesProvisoires/s07bq02a.dta"

save "`workdir'/DonneesNettoyees/s07bq02a.dta", replace 


*Le fichier s07bq02b
clear
use "`workdir'/DonneesProvisoires/s07bq02b.dta"

save "`workdir'/DonneesNettoyees/s07bq02b.dta", replace 


*Le fichier s07bq02c
clear
use "`workdir'/DonneesProvisoires/s07bq02c.dta"

save "`workdir'/DonneesNettoyees/s07bq02c.dta", replace 



/*VIII. AUTRES INSTITUTIONS FINANCIERES ET ASSIMILEES*/

*Le fichier s08aq02
clear
use "`workdir'/DonneesProvisoires/s08aq02.dta"

save "`workdir'/DonneesNettoyees/s08aq02.dta", replace 


*Le fichier s08aq03
clear
use "`workdir'/DonneesProvisoires/s08aq03.dta"

save "`workdir'/DonneesNettoyees/s08aq03.dta", replace 


*Le fichier s08aq04
clear
use "`workdir'/DonneesProvisoires/s08aq04.dta"

save "`workdir'/DonneesNettoyees/s08aq04.dta", replace 


*Le fichier s08aq05
clear
use "`workdir'/DonneesProvisoires/s08aq05.dta"

save "`workdir'/DonneesNettoyees/s08aq05.dta", replace 


*Le fichier s08aq06a
clear
use "`workdir'/DonneesProvisoires/s08aq06a.dta"

save "`workdir'/DonneesNettoyees/s08aq06a.dta", replace 


*Le fichier s08aq06b
clear
use "`workdir'/DonneesProvisoires/s08aq06b.dta"

save "`workdir'/DonneesNettoyees/s08aq06b.dta", replace 


*Le fichier s08aq07
clear
use "`workdir'/DonneesProvisoires/s08aq07.dta"

save "`workdir'/DonneesNettoyees/s08aq07.dta", replace 


*Le fichier s08bq05_R
clear
use "`workdir'/DonneesProvisoires/s08bq05_R.dta"

save "`workdir'/DonneesNettoyees/s08bq05_R.dta", replace

 
*Le fichier s08bq06
clear
use "`workdir'/DonneesProvisoires/s08bq06.dta"

save "`workdir'/DonneesNettoyees/s08bq06.dta", replace 


*Le fichier s08bq07
clear
use "`workdir'/DonneesProvisoires/s08bq07.dta"

save "`workdir'/DonneesNettoyees/s08bq07.dta", replace 


*Le fichier s08cq05_R
clear
use "`workdir'/DonneesProvisoires/s08cq05_R.dta"

save "`workdir'/DonneesNettoyees/s08cq05_R.dta", replace 


*Le fichier s08cq06
clear
use "`workdir'/DonneesProvisoires/s08cq06.dta"

save "`workdir'/DonneesNettoyees/s08cq06.dta", replace 


*Le fichier s08cq07
clear
use "`workdir'/DonneesProvisoires/s08cq07.dta"

save "`workdir'/DonneesNettoyees/s08cq07.dta", replace 


*Le fichier s08dq01
clear
use "`workdir'/DonneesProvisoires/s08dq01.dta"

save "`workdir'/DonneesNettoyees/s08dq01.dta", replace 


*Le fichier s08dq02
clear
use "`workdir'/DonneesProvisoires/s08dq02.dta"

save "`workdir'/DonneesNettoyees/s08dq02.dta", replace 


*Le fichier s08eq01
clear
use "`workdir'/DonneesProvisoires/s08eq01.dta"

save "`workdir'/DonneesNettoyees/s08eq01.dta", replace 


*Le fichier s08eq02
clear
use "`workdir'/DonneesProvisoires/s08eq02.dta"

save "`workdir'/DonneesNettoyees/s08eq02.dta", replace 


*Le fichier s08eq03
clear
use "`workdir'/DonneesProvisoires/s08eq03.dta"

save "`workdir'/DonneesNettoyees/s08eq03.dta", replace 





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

STOP





/*=============================================================================
V.ANALYSE DES DONNEES
=============================================================================*/






*log close
*translate "$Log/EtudeSF_Offre.log" "$Log/EtudeSF_Offre.pdf", replace
