/*======================================================================
 Requete R33 — Penetration demographique et geographique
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

log using "$root/Log/requete33.log", replace

* 1. Chargement roster localites.dta
use "$datain/localites.dta", clear

* 2. Merge avec fichier principal pour Sigle, Institution, Type
merge m:1 interview__key using "$datain/OffreServiceFinSN2.dta", ///
    keepusing(s01aq01 s01aq02 s01aq03) keep(master match) nogen

* 3. Merge avec diagnostics pour Responsable
merge m:1 interview__key using "$datain/interview__diagnostics.dta", ///
    keepusing(responsible) keep(master match) nogen

* --- Corps specifique (collapse, computes) ---

global popAdultes 7000000
global superficie 196712

collapse (sum) s01bq01b s01bq01c s01bq01d s01bq01e s01bq01f ///
               s01bq01i s01bq01l, ///
         by(s01bq01__id s01aq01 s01aq02 s01aq03)
egen Total_Physique = rowtotal(s01bq01b s01bq01c s01bq01d s01bq01i s01bq01l)
egen Total_Equipements = rowtotal(s01bq01e s01bq01f)
gen Pen_Demo_Physique_10k = 10000 * Total_Physique / $popAdultes
gen Pen_Geo_Physique_1000km2 = 1000 * Total_Physique / $superficie
format Pen_* %8.2f

* --- Formatage variables de valeur ---
format Total_Physique %20.0fc

* 5. Colonnes d'identite standard
rename interview__key Interview_Key
rename s01aq02 Institution
rename s01aq03 Sigle
rename responsible Responsable

* 6. PDM / Ranking / Cumul_PDM sur Total_Physique
egen _total_Total_Physique = total(Total_Physique), missing
gen PDM = 100 * Total_Physique / _total_Total_Physique
format PDM %6.2f
drop _total_Total_Physique
egen Ranking = rank(-Total_Physique), unique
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
                export excel using "$dataout/Penetration_Acces_SN.xlsx", ///
                    sheet("`lbl'") firstrow(variables) replace
                local first = 0
            }
            else {
                export excel using "$dataout/Penetration_Acces_SN.xlsx", ///
                    sheet("`lbl'") firstrow(variables) sheetmodify
            }
        }
        restore
    }
    * Onglet Global
    export excel using "$dataout/Penetration_Acces_SN.xlsx", ///
        sheet("Global") firstrow(variables) sheetmodify
}
else {
    export excel using "$dataout/Penetration_Acces_SN.xlsx", ///
        sheet("Data") firstrow(variables) replace
}

di as result "✓ requete33.do termine. Sortie : $dataout/Penetration_Acces_SN.xlsx"
log close
