/*======================================================================
 Requete R32 — Taux de bancarisation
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

log using "$root/Log/requete32.log", replace

* 1. Chargement roster categoriesClients.dta
use "$datain/categoriesClients.dta", clear

* 2. Merge avec fichier principal pour Sigle, Institution, Type
merge m:1 interview__key using "$datain/OffreServiceFinSN2.dta", ///
    keepusing(s01aq01 s01aq02 s01aq03) keep(master match) nogen

* 3. Merge avec diagnostics pour Responsable
merge m:1 interview__key using "$datain/interview__diagnostics.dta", ///
    keepusing(responsible) keep(master match) nogen

* --- Corps specifique (collapse, computes) ---

global popAdultes 7000000
egen Total_Comptes = total(s01bq03ca), missing
gen Taux_Bancarisation = 100 * Total_Comptes / $popAdultes
format Total_Comptes %20.0fc
format Taux_Bancarisation %6.2f

* --- Formatage variables de valeur ---
format s01bq03ca %20.0fc

* 5. Colonnes d'identite standard
rename interview__key Interview_Key
rename s01aq02 Institution
rename s01aq03 Sigle
rename responsible Responsable

* 6. PDM / Ranking / Cumul_PDM sur s01bq03ca
egen _total_s01bq03ca = total(s01bq03ca), missing
gen PDM = 100 * s01bq03ca / _total_s01bq03ca
format PDM %6.2f
drop _total_s01bq03ca
egen Ranking = rank(-s01bq03ca), unique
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
                export excel using "$dataout/Taux_Bancarisation_SN.xlsx", ///
                    sheet("`lbl'") firstrow(variables) replace
                local first = 0
            }
            else {
                export excel using "$dataout/Taux_Bancarisation_SN.xlsx", ///
                    sheet("`lbl'") firstrow(variables) sheetmodify
            }
        }
        restore
    }
    * Onglet Global
    export excel using "$dataout/Taux_Bancarisation_SN.xlsx", ///
        sheet("Global") firstrow(variables) sheetmodify
}
else {
    export excel using "$dataout/Taux_Bancarisation_SN.xlsx", ///
        sheet("Data") firstrow(variables) replace
}

di as result "✓ requete32.do termine. Sortie : $dataout/Taux_Bancarisation_SN.xlsx"
log close
