/*=============================================================================
PROGRAMME : 01_preparation.do
OBJET     : Recopie data/ -> DonneesProvisoires/ et enrichit chaque roster
            avec les identifiants institutionnels (s01aq01-04) issus du
            fichier principal. Idempotent (rejouable).
=============================================================================*/

di as result _newline "===== 01_preparation : data/ -> DonneesProvisoires/ ====="

/*-----------------------------------------------------------------------------
Copie de data/ vers DonneesProvisoires/ (snapshot de travail)
-----------------------------------------------------------------------------*/
local files : dir "$data" files "*.dta"
local n = 0
foreach f of local files {
    capture copy "$data/`f'" "$DonneesProvisoires/`f'", replace
    if _rc == 0 local ++n
}
di as txt "  `n' .dta copies dans \$DonneesProvisoires"

/*-----------------------------------------------------------------------------
Enrichissement de chaque roster avec s01aq01-04 du fichier principal
-----------------------------------------------------------------------------*/
foreach r of global rosters {
    capture confirm file "$DonneesProvisoires/`r'.dta"
    if _rc == 0 {
        use "$DonneesProvisoires/`r'.dta", clear
        capture drop _merge s01aq01 s01aq02 s01aq03 s01aq04
        merge m:1 interview__key using "$DonneesProvisoires/${fichPrinc}.dta", ///
            keepusing(s01aq01 s01aq02 s01aq03 s01aq04) keep(1 3) nogen
        order s01aq01 s01aq02 s01aq03 s01aq04
        save "$DonneesProvisoires/`r'.dta", replace
    }
    else {
        di as error "  ! roster manquant : `r'.dta"
    }
}
di as result "  Enrichissement institutionnel applique sur les rosters"

di as result _newline ">>> Preparation OK"
