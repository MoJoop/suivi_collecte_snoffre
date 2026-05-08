
/*=============================================================================
PROGRAMME : reshapeAndMerge
OBJET     : Pivoter un roster (long -> wide sur __id) puis le fusionner 1:1
            avec le fichier principal sur interview__key.
            Sauvegarde le résultat dans DonneesNettoyees/Base_<roster>_merge.dta
USAGE     : reshapeAndMerge nomRoster, vars(liste_vars_a_pivoter) idvar(__id_var)
EXEMPLE   : reshapeAndMerge s01aq27a, ///
                vars(s01aq27aa s01aq27ab s01aq27ac) idvar(s01aq27a__id)
=============================================================================*/

capture program drop reshapeAndMerge
program define reshapeAndMerge
    syntax anything(name=roster), VARS(varlist) IDVAR(varname) ///
        [SAVEAS(string)]

    use "$DonneesNettoyees/`roster'.dta", clear

    // Nettoyer résidus de merges antérieurs et identifiants déjà dans la base principale
    capture drop _merge
    capture drop s01aq01 s01aq02 s01aq03 s01aq04

    // Filtrer les lignes sans identifiant de roster (sinon reshape échoue)
    drop if missing(`idvar')

    // Pivot long -> wide
    reshape wide `vars', i(interview__key) j(`idvar')

    // Fusion 1:1 avec la base principale
    merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen

    // Nom de sortie : par défaut Base_<roster>_merge.dta
    if "`saveas'" == "" local saveas "Base_`roster'_merge"
    save "$DonneesNettoyees/`saveas'.dta", replace
end
