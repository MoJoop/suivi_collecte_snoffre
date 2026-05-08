/*======================================================================
 ProgPrincipal.do — Orchestrateur du traitement QnrOffreSF (BCEAO · Sénégal)
 Appelle successivement les do-files de rejet et compile les résultats.
======================================================================*/

clear all
set more off
set linesize 255
set seed 19850829

/*==================== Globals ====================*/
global root    "D:/gdi_traitement"
global datain  "$root/OffreServiceFinSN2_3_STATA_All_20260419T1615Z"
global dataout "$root/Dataout"
global log     "$root/Log"
global progs   "$root/Programmes"
global pays    "SEN2026"

cap mkdir "$dataout"
cap mkdir "$log"

log using "$log/ProgPrincipal.log", replace

/*==================== Pipeline ====================*/
display as txt "========== 10_rejet_global.do =========="
do "$progs/10_rejet_global.do"

display as txt "========== 20_compile.do =========="
do "$progs/20_compile.do"

display as result "✓ Pipeline terminé. Sorties dans $dataout."

log close
