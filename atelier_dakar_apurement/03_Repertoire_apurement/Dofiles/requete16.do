/*======================================================================
 Requete R16 — Contrats d'assurance par segment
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

log using "$root/Log/requete16.log", replace

* 1. Chargement roster s03aq01_1.dta
use "$datain/s03aq01_1.dta", clear

* 2. Merge avec fichier principal pour Sigle, Institution, Type
merge m:1 interview__key using "$datain/OffreServiceFinSN2.dta", ///
    keepusing(s01aq01 s01aq02 s01aq03) keep(master match) nogen

* 3. Merge avec diagnostics pour Responsable
merge m:1 interview__key using "$datain/interview__diagnostics.dta", ///
    keepusing(responsible) keep(master match) nogen

* 4. Filtre type institution
keep if s01aq01 == 5

* --- Corps specifique (collapse, computes) ---

* Multi-rosters — R16. On commence par s03aq01_1.dta; pour chaque roster
* additionnel, relancer ce do-file en adaptant la variable source.

* --- Formatage variables de valeur ---
format s03aq01_1a %20.0fc
format s03aq01_1b %20.0fc
format s03aq01_1c %20.0fc
format s03aq01_1d %20.0fc
format s03aq01_1e %20.0fc
format s03aq01_1f %20.0fc
format s03aq01_1g %20.0fc
format s03aq01_1h %20.0fc

* 5. Colonnes d'identite standard
rename interview__key Interview_Key
rename s01aq02 Institution
rename s01aq03 Sigle
rename responsible Responsable

* 6. PDM / Ranking / Cumul_PDM sur s03aq01_1a
egen _total_s03aq01_1a = total(s03aq01_1a), missing
gen PDM = 100 * s03aq01_1a / _total_s03aq01_1a
format PDM %6.2f
drop _total_s03aq01_1a
egen Ranking = rank(-s03aq01_1a), unique
sort Ranking
gen Cumul_PDM = sum(PDM)
format Cumul_PDM %6.2f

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
                export excel using "$dataout/Contrats_Assurance_SN.xlsx", ///
                    sheet("`lbl'") firstrow(variables) replace
                local first = 0
            }
            else {
                export excel using "$dataout/Contrats_Assurance_SN.xlsx", ///
                    sheet("`lbl'") firstrow(variables) sheetmodify
            }
        }
        restore
    }
    * Onglet Global
    export excel using "$dataout/Contrats_Assurance_SN.xlsx", ///
        sheet("Global") firstrow(variables) sheetmodify
}
else {
    export excel using "$dataout/Contrats_Assurance_SN.xlsx", ///
        sheet("Data") firstrow(variables) replace
}

di as result "✓ requete16.do termine. Sortie : $dataout/Contrats_Assurance_SN.xlsx"
log close
