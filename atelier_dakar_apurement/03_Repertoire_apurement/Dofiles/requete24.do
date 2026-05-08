/*======================================================================
 Requete R24 — Qualite du portefeuille de credit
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

log using "$root/Log/requete24.log", replace

* 1. Chargement roster s05bq01_1a.dta
use "$datain/s05bq01_1a.dta", clear

* 2. Merge avec fichier principal pour Sigle, Institution, Type
merge m:1 interview__key using "$datain/OffreServiceFinSN2.dta", ///
    keepusing(s01aq01 s01aq02 s01aq03) keep(master match) nogen

* 3. Merge avec diagnostics pour Responsable
merge m:1 interview__key using "$datain/interview__diagnostics.dta", ///
    keepusing(responsible) keep(master match) nogen

* 4. Filtre type institution
keep if inlist(s01aq01, 1,2,3,4)

* --- Corps specifique (collapse, computes) ---

* Multi-rosters — R24. On commence par s05bq01_1a.dta; pour chaque roster
* additionnel, relancer ce do-file en adaptant la variable source.

* Autre roster a exploiter : s05bq01_1b.dta (onglet Par_Segment_b)

* Autre roster a exploiter : s05bq01_2a.dta (onglet Par_Genre_a)

* Autre roster a exploiter : s05bq01_2b.dta (onglet Par_Genre_b)

* Autre roster a exploiter : s05bq01_3a.dta (onglet Par_Age_a)

* Autre roster a exploiter : s05bq01_3b.dta (onglet Par_Age_b)

* Autre roster a exploiter : s05bq01_4a.dta (onglet Par_Region_a)

* Autre roster a exploiter : s05bq01_4b.dta (onglet Par_Region_b)

* Autre roster a exploiter : s05bq01_5a_R.dta (onglet Par_Secteur_a)

* Autre roster a exploiter : s05bq01_5b_R.dta (onglet Par_Secteur_b)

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
                export excel using "$dataout/Qualite_Portefeuille_SN.xlsx", ///
                    sheet("`lbl'") firstrow(variables) replace
                local first = 0
            }
            else {
                export excel using "$dataout/Qualite_Portefeuille_SN.xlsx", ///
                    sheet("`lbl'") firstrow(variables) sheetmodify
            }
        }
        restore
    }
    * Onglet Global
    export excel using "$dataout/Qualite_Portefeuille_SN.xlsx", ///
        sheet("Global") firstrow(variables) sheetmodify
}
else {
    export excel using "$dataout/Qualite_Portefeuille_SN.xlsx", ///
        sheet("Data") firstrow(variables) replace
}

di as result "✓ requete24.do termine. Sortie : $dataout/Qualite_Portefeuille_SN.xlsx"
log close
