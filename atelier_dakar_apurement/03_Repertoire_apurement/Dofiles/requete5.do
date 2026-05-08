/*======================================================================
 Requete R05 — Structure du capital par institution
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

log using "$root/Log/requete5.log", replace

* 1. Chargement fichier principal
use "$datain/OffreServiceFinSN2.dta", clear

* 2. Merge avec diagnostics
merge 1:1 interview__key using "$datain/interview__diagnostics.dta", ///
    keepusing(responsible) keep(master match) nogen

* --- Corps specifique (collapse, computes) ---

* Parts de chaque composante
gen Part_Nat_Etat       = 100 * s01aq26b / s01aq26a if s01aq26a > 0
gen Part_Nat_Prives     = 100 * s01aq26c / s01aq26a if s01aq26a > 0
gen Part_NonNat_Etat    = 100 * s01aq26d / s01aq26a if s01aq26a > 0
gen Part_NonNat_Prives  = 100 * s01aq26e / s01aq26a if s01aq26a > 0
format Part_* %5.1f

* Coherence : somme composantes vs total declare
egen Somme_Composantes = rowtotal(s01aq26b s01aq26c s01aq26d s01aq26e)
gen Ecart_Total_Composantes = s01aq26a - Somme_Composantes
format s01aq26* Somme_Composantes Ecart_Total_Composantes %20.0fc

rename s01aq26a Capital_Total
rename s01aq26b Nat_Etat
rename s01aq26c Nat_Prives
rename s01aq26d NonNat_Etat
rename s01aq26e NonNat_Prives

* --- Formatage variables de valeur ---
format Capital_Total %20.0fc

* 5. Colonnes d'identite standard
rename interview__key Interview_Key
rename s01aq02 Institution
rename s01aq03 Sigle
rename responsible Responsable

* 6. PDM / Ranking / Cumul_PDM sur Capital_Total
egen _total_Capital_Total = total(Capital_Total), missing
gen PDM = 100 * Capital_Total / _total_Capital_Total
format PDM %6.2f
drop _total_Capital_Total
egen Ranking = rank(-Capital_Total), unique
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
                export excel using "$dataout/Structure_Capital_SN.xlsx", ///
                    sheet("`lbl'") firstrow(variables) replace
                local first = 0
            }
            else {
                export excel using "$dataout/Structure_Capital_SN.xlsx", ///
                    sheet("`lbl'") firstrow(variables) sheetmodify
            }
        }
        restore
    }
    * Onglet Global
    export excel using "$dataout/Structure_Capital_SN.xlsx", ///
        sheet("Global") firstrow(variables) sheetmodify
}
else {
    export excel using "$dataout/Structure_Capital_SN.xlsx", ///
        sheet("Data") firstrow(variables) replace
}

di as result "✓ requete5.do termine. Sortie : $dataout/Structure_Capital_SN.xlsx"
log close
