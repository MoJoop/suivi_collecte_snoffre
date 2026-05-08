/*======================================================================
 Requete R29 — Intervenants AMF-UEMOA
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

log using "$root/Log/requete29.log", replace

* 1. Chargement roster s08aq02.dta
use "$datain/s08aq02.dta", clear

* 2. Merge avec fichier principal pour Sigle, Institution, Type
merge m:1 interview__key using "$datain/OffreServiceFinSN2.dta", ///
    keepusing(s01aq01 s01aq02 s01aq03) keep(master match) nogen

* 3. Merge avec diagnostics pour Responsable
merge m:1 interview__key using "$datain/interview__diagnostics.dta", ///
    keepusing(responsible) keep(master match) nogen

* 4. Filtre type institution
keep if s01aq01 == 7

* --- Corps specifique (collapse, computes) ---

* Multi-rosters — R29. On commence par s08aq02.dta; pour chaque roster
* additionnel, relancer ce do-file en adaptant la variable source.

* Autre roster a exploiter : s08aq03.dta (onglet Detail_03)

* Autre roster a exploiter : s08aq04.dta (onglet Detail_04)

* Autre roster a exploiter : s08aq05.dta (onglet Produits)

* Autre roster a exploiter : s08aq06a.dta (onglet Detail_06a)

* Autre roster a exploiter : s08aq06b.dta (onglet Detail_06b)

* Autre roster a exploiter : s08aq07.dta (onglet Detail_07)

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
                export excel using "$dataout/Intervenants_AMF_SN.xlsx", ///
                    sheet("`lbl'") firstrow(variables) replace
                local first = 0
            }
            else {
                export excel using "$dataout/Intervenants_AMF_SN.xlsx", ///
                    sheet("`lbl'") firstrow(variables) sheetmodify
            }
        }
        restore
    }
    * Onglet Global
    export excel using "$dataout/Intervenants_AMF_SN.xlsx", ///
        sheet("Global") firstrow(variables) sheetmodify
}
else {
    export excel using "$dataout/Intervenants_AMF_SN.xlsx", ///
        sheet("Data") firstrow(variables) replace
}

di as result "✓ requete29.do termine. Sortie : $dataout/Intervenants_AMF_SN.xlsx"
log close
