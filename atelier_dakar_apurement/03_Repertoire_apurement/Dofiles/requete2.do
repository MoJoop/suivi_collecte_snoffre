/*======================================================================
 Requete R02 — Reseaux de distribution par institution et par region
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

log using "$root/Log/requete2.log", replace

* 1. Chargement roster localites.dta
use "$datain/localites.dta", clear

* 2. Merge avec fichier principal pour Sigle, Institution, Type
merge m:1 interview__key using "$datain/OffreServiceFinSN2.dta", ///
    keepusing(s01aq01 s01aq02 s01aq03) keep(master match) nogen

* 3. Merge avec diagnostics pour Responsable
merge m:1 interview__key using "$datain/interview__diagnostics.dta", ///
    keepusing(responsible) keep(master match) nogen

* --- Corps specifique (collapse, computes) ---

* Agregation par institution
collapse (sum) s01bq01b s01bq01c s01bq01d s01bq01e s01bq01f ///
               s01bq01g s01bq01h s01bq01i s01bq01j s01bq01k s01bq01l, ///
         by(interview__key s01aq01 s01aq02 s01aq03)

gen Total_Points_Physiques = s01bq01b + s01bq01c + s01bq01d + s01bq01i + s01bq01l
gen Total_Equipements      = s01bq01e + s01bq01f
gen Total_Instruments_Digitaux = s01bq01g + s01bq01h + s01bq01j + s01bq01k

label var s01bq01b "Agences"
label var s01bq01c "Points express / Agents"
label var s01bq01d "Caisses / Guichets"
label var s01bq01e "GAB / DAB"
label var s01bq01f "TPE"
label var s01bq01g "Cartes bancaires actives"
label var s01bq01h "Comptes PME electronique"
label var s01bq01i "Maisons PME"
label var s01bq01j "Mobile accepteurs / Agents EME"
label var s01bq01k "Sites internet accepteurs"
label var s01bq01l "Autres points"

* --- Formatage variables de valeur ---
format Total_Points_Physiques %20.0fc

* 5. Colonnes d'identite standard
rename interview__key Interview_Key
rename s01aq02 Institution
rename s01aq03 Sigle
rename responsible Responsable

* 6. PDM / Ranking / Cumul_PDM sur Total_Points_Physiques
egen _total_Total_Points_Physiques = total(Total_Points_Physiques), missing
gen PDM = 100 * Total_Points_Physiques / _total_Total_Points_Physiques
format PDM %6.2f
drop _total_Total_Points_Physiques
egen Ranking = rank(-Total_Points_Physiques), unique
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
                export excel using "$dataout/Reseaux_Distribution_SN.xlsx", ///
                    sheet("`lbl'") firstrow(variables) replace
                local first = 0
            }
            else {
                export excel using "$dataout/Reseaux_Distribution_SN.xlsx", ///
                    sheet("`lbl'") firstrow(variables) sheetmodify
            }
        }
        restore
    }
    * Onglet Global
    export excel using "$dataout/Reseaux_Distribution_SN.xlsx", ///
        sheet("Global") firstrow(variables) sheetmodify
}
else {
    export excel using "$dataout/Reseaux_Distribution_SN.xlsx", ///
        sheet("Data") firstrow(variables) replace
}

di as result "✓ requete2.do termine. Sortie : $dataout/Reseaux_Distribution_SN.xlsx"
log close
