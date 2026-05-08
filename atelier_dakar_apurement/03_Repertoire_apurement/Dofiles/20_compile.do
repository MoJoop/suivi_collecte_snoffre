/*======================================================================
 20_compile.do — Compilation finale des rejets en un All_incoherence.dta

 Prend chaque rejets_*.dta produit par 10_rejet_global.do et les
 concatène en format long : 1 ligne = 1 violation (interview × règle).
======================================================================*/

clear

/*--------- Fichier principal : rejets wide -> long -----------------*/
use "$dataout/rejets_main.dta", clear
gen _rowid = _n

// Reshape long : cherche toutes les paires rejet*/obs*
reshape long rejet@ obs@, i(_rowid interview__key) j(regle_suffix) string

// Ne conserver que les rejets déclenchés
keep if rejet == 1
drop _rowid rejet

gen regle_id = ""
replace regle_id = "RG01"  if regle_suffix == "01"
replace regle_id = "RG02"  if regle_suffix == "02"
replace regle_id = "RG21"  if regle_suffix == "21"
replace regle_id = "RG60"  if regle_suffix == "60"
replace regle_id = "RG61"  if regle_suffix == "61"
replace regle_id = "RG63"  if regle_suffix == "63"
replace regle_id = "RG65"  if inlist(regle_suffix, "65a", "65b")
replace regle_id = "RG41"  if inlist(regle_suffix, "41a", "41b")
gen gravite = ""
replace gravite = "BLQ" if inlist(regle_id, "RG01", "RG02", "RG60", "RG63", "RG65")
replace gravite = "IMP" if inlist(regle_id, "RG21", "RG61", "RG41")

rename obs message
gen source_fichier = "main"
tempfile m_long
save `m_long'

/*--------- Rosters : rejets wide -> long ---------------------------*/
foreach roster in s01aq27a s04cq02 categoriesClients {
    use "$dataout/rejets_`roster'.dta", clear
    gen _rowid = _n
    reshape long rejet@ obs@, i(_rowid interview__key) j(regle_suffix) string
    keep if rejet == 1
    drop _rowid rejet

    gen regle_id = ""
    replace regle_id = "RG62" if regle_suffix == "62"
    replace regle_id = "RG20" if regle_suffix == "20"
    replace regle_id = "RG04" if regle_suffix == "04"
    replace regle_id = "RG03" if regle_suffix == "03"
    gen gravite = ""
    replace gravite = "BLQ" if inlist(regle_id, "RG62", "RG04", "RG03")
    replace gravite = "IMP" if inlist(regle_id, "RG20")

    rename obs message
    gen source_fichier = "`roster'"
    tempfile r_`roster'
    save `r_`roster''
}

/*--------- Concaténation ------------------------------------------*/
use `m_long', clear
append using `r_s01aq27a', force
append using `r_s04cq02', force
append using `r_categoriesClients', force

order interview__key interview__id responsible supervisor s01aq01 s01aq02 ///
      source_fichier regle_id gravite regle_suffix message

// Tri par gravité puis responsable
gen _g = cond(gravite == "BLQ", 1, cond(gravite == "IMP", 2, 3))
sort _g responsible s01aq02 regle_id
drop _g

save "$dataout/All_incoherence.dta", replace

// Récap
display as txt "Récapitulatif :"
tabulate regle_id gravite

export delimited using "$dataout/All_incoherence.csv", replace

display as result "✓ All_incoherence.dta (`=_N' lignes) et .csv écrits."
