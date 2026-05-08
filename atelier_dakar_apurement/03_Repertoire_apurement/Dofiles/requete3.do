/*======================================================================
 Requete R03 — Profil du personnel par institution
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

log using "$root/Log/requete3.log", replace

* 1. Chargement roster s01aq27a.dta
use "$datain/s01aq27a.dta", clear

* 2. Merge avec fichier principal pour Sigle, Institution, Type
merge m:1 interview__key using "$datain/OffreServiceFinSN2.dta", ///
    keepusing(s01aq01 s01aq02 s01aq03) keep(master match) nogen

* 3. Merge avec diagnostics pour Responsable
merge m:1 interview__key using "$datain/interview__diagnostics.dta", ///
    keepusing(responsible) keep(master match) nogen

* --- Corps specifique (collapse, computes) ---

* Reshape : 1 ligne par interview, colonnes par categorie
collapse (sum) s01aq27aa s01aq27ab s01aq27ac, ///
         by(interview__key s01aq01 s01aq02 s01aq03 s01aq27a__id)

reshape wide s01aq27aa s01aq27ab s01aq27ac, i(interview__key) j(s01aq27a__id)

* Totaux
egen Total_Hommes  = rowtotal(s01aq27aa*)
egen Total_Femmes  = rowtotal(s01aq27ab*)
egen Total_Effectif = rowtotal(s01aq27ac*)

gen Taux_Feminisation = 100 * Total_Femmes / Total_Effectif if Total_Effectif > 0
format Taux_Feminisation %5.1f

* Merge Nationaux/Non-Nationaux
merge 1:1 interview__key using "$datain/OffreServiceFinSN2.dta", ///
    keepusing(s01aq27ba s01aq27bb) keep(master match) nogen
rename s01aq27ba Nationaux
rename s01aq27bb Non_Nationaux

* --- Formatage variables de valeur ---
format Total_Effectif %20.0fc

* 5. Colonnes d'identite standard
rename interview__key Interview_Key
rename s01aq02 Institution
rename s01aq03 Sigle
rename responsible Responsable

* 6. PDM / Ranking / Cumul_PDM sur Total_Effectif
egen _total_Total_Effectif = total(Total_Effectif), missing
gen PDM = 100 * Total_Effectif / _total_Total_Effectif
format PDM %6.2f
drop _total_Total_Effectif
egen Ranking = rank(-Total_Effectif), unique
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
                export excel using "$dataout/Profil_Personnel_SN.xlsx", ///
                    sheet("`lbl'") firstrow(variables) replace
                local first = 0
            }
            else {
                export excel using "$dataout/Profil_Personnel_SN.xlsx", ///
                    sheet("`lbl'") firstrow(variables) sheetmodify
            }
        }
        restore
    }
    * Onglet Global
    export excel using "$dataout/Profil_Personnel_SN.xlsx", ///
        sheet("Global") firstrow(variables) sheetmodify
}
else {
    export excel using "$dataout/Profil_Personnel_SN.xlsx", ///
        sheet("Data") firstrow(variables) replace
}

di as result "✓ requete3.do termine. Sortie : $dataout/Profil_Personnel_SN.xlsx"
log close
