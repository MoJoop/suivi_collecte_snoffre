/*======================================================================
 Requete R34 — Synthese par type d'institution
 Generee automatiquement le 2026-04-23 03:26
 Cahier : CAHIER_DE_REQUETES.md
 Patron : reconciliation, Interview_Key/Sigle/Institution/Responsable,
          PDM/Ranking/Cumul, format %20.0fc, un onglet par type s01aq01.
======================================================================*/

clear all
set more off
cap log close
set linesize 255

global root    "D:/gdi_traitement"
global datain  "$root/Dataout/base_corrigee_v2"
global dataout "$root/Rapports/Requetes"
cap mkdir "$dataout"

log using "$root/Log/requete34.log", replace

* 1. Chargement fichier principal
use "$datain/OffreServiceFinSN2.dta", clear

* 2. Merge avec diagnostics
merge 1:1 interview__key using "$datain/interview__diagnostics.dta", ///
    keepusing(responsible) keep(master match) nogen

* --- Corps specifique (collapse, computes) ---

* Agregation type par type, a completer avec les autres rosters selon besoin
collapse (count) N_Institutions=s01aq02 ///
         (sum) Capital_Total_Agrege=s01aq26a ///
         (mean) Capital_Moyen=s01aq26a ///
         (mean) Nb_Regions_Moyen=s01aq08, ///
         by(s01aq01)
format Capital_* %20.0fc
format Nb_Regions_Moyen %6.2f

* --- Formatage variables de valeur ---

* 5. Colonnes d'identite standard
rename interview__key Interview_Key
rename s01aq02 Institution
rename s01aq03 Sigle
rename responsible Responsable

* 7. Export Excel — un onglet par type s01aq01
cap confirm variable s01aq01
if _rc == 0 {
    levelsof s01aq01, local(types)
    local first = 1
    foreach t of local types {
        local lbl : label (s01aq01) `t'
        if "`lbl'" == "" local lbl = "Type_`t'"
        preserve
        keep if s01aq01 == `t'
        if _N > 0 {
            if `first' == 1 {
                export excel using "$dataout/Synthese_Institutions_SN.xlsx", ///
                    sheet("`lbl'") firstrow(variables) replace
                local first = 0
            }
            else {
                export excel using "$dataout/Synthese_Institutions_SN.xlsx", ///
                    sheet("`lbl'") firstrow(variables) sheetmodify
            }
        }
        restore
    }
    * Onglet Global
    export excel using "$dataout/Synthese_Institutions_SN.xlsx", ///
        sheet("Global") firstrow(variables) sheetmodify
}
else {
    export excel using "$dataout/Synthese_Institutions_SN.xlsx", ///
        sheet("Data") firstrow(variables) replace
}

di as result "✓ requete34.do termine. Sortie : $dataout/Synthese_Institutions_SN.xlsx"
log close
