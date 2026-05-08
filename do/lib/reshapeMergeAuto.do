
/*=============================================================================
PROGRAMME : reshapeMergeAuto
OBJET     : Version auto-discovery de reshapeAndMerge.
            Détecte automatiquement les variables d'un roster à pivoter,
            pré-vérifie l'unicité (interview__key, __id) avec isid, puis
            pivote en wide et fusionne 1:1 avec le fichier principal.
            Sauvegarde dans DonneesNettoyees/Base_<roster>_merge.dta.
            Ne plante jamais : retourne avec un message si le reshape échoue.

USAGE     : reshapeMergeAuto roster [, idvar(varname)]
=============================================================================*/

capture program drop reshapeMergeAuto
program define reshapeMergeAuto
    syntax anything(name=roster) [, IDVAR(name) SAVEAS(string)]

    use "$DonneesNettoyees/`roster'.dta", clear

    capture drop _merge
    capture drop interview__id

    if "`idvar'" == "" local idvar "`roster'__id"

    capture confirm variable `idvar'
    if _rc != 0 {
        di as error "  reshapeMergeAuto `roster' : variable d'index `idvar' introuvable. SKIP."
        exit 0
    }

    if _N == 0 {
        di as error "  reshapeMergeAuto `roster' : roster vide (0 obs). SKIP."
        exit 0
    }

    qui drop if missing(`idvar')
    if _N == 0 {
        di as error "  reshapeMergeAuto `roster' : `idvar' tout missing. SKIP."
        exit 0
    }

    // Pré-check : (interview__key, idvar) doivent être uniques pour reshape wide
    capture isid interview__key `idvar'
    if _rc != 0 {
        di as error "  reshapeMergeAuto `roster' : doublons (interview__key, `idvar') détectés. SKIP."
        di as error "    --> Ce roster contient un sub-niveau imbriqué et nécessite un traitement custom."
        exit 0
    }

    // Variables fixes à NE PAS pivoter
    local fixed "interview__key s01aq01 s01aq02 s01aq03 s01aq04 `idvar'"

    qui ds
    local allvars `r(varlist)'
    local pivotvars : list allvars - fixed

    if "`pivotvars'" == "" {
        di as error "  reshapeMergeAuto `roster' : aucune variable à pivoter. SKIP."
        exit 0
    }

    di as txt "reshapeMergeAuto `roster' : pivot sur `idvar', `: word count `pivotvars'' variables"

    // Reshape long -> wide ; on capture le rc immédiatement
    capture noisily reshape wide `pivotvars', i(interview__key) j(`idvar')
    local rsh_rc = _rc
    if `rsh_rc' != 0 {
        di as error "  reshapeMergeAuto `roster' : reshape échoué (rc=`rsh_rc'). SKIP."
        di as error "    --> Causes possibles : conflits de noms (var <base>__N déjà existante),"
        di as error "        variables non constantes par interview__key, ou types incompatibles."
        exit 0
    }

    // Merge 1:1 avec base principale
    capture noisily merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", ///
        keep(3) nogen
    local mrg_rc = _rc
    if `mrg_rc' != 0 {
        di as error "  reshapeMergeAuto `roster' : merge échoué (rc=`mrg_rc'). SKIP."
        exit 0
    }

    if "`saveas'" == "" local saveas "Base_`roster'_merge"
    save "$DonneesNettoyees/`saveas'.dta", replace
    di as result "  -> sauvé : $DonneesNettoyees/`saveas'.dta"
end
