
/*=============================================================================
PROGRAMME : cleanRoster
OBJET     : Charger un roster depuis DonneesProvisoires, optionnellement
            tabuler une variable, exécuter une tabulation descriptive
            (tab <roster>__id + tabstat sum des numériques par __id en
            format FCFA), puis sauvegarder dans DonneesNettoyees.

USAGE     : cleanRoster nomFichier [, tab(varname) dropmiss(varname) noaudit]

OPTIONS   :
   tab()       Variable à tabuler en plus de l'audit standard
   dropmiss()  Drop des lignes pour lesquelles cette variable est missing
   noaudit     Désactive l'audit (tab + tabstat) automatique
=============================================================================*/

capture program drop cleanRoster
program define cleanRoster
    syntax anything(name=roster) [, TAB(name) DROPMISS(name) NOAUDit]

    clear
    use "$DonneesProvisoires/`roster'.dta"

    if "`dropmiss'" != "" {
        capture confirm variable `dropmiss'
        if _rc == 0 {
            drop if missing(`dropmiss')
        }
        else {
            di as error "  cleanRoster `roster' : variable `dropmiss' absente, dropmiss ignoré."
        }
    }

    if "`tab'" != "" {
        capture confirm variable `tab'
        if _rc == 0 {
            tab `tab', mi
        }
        else {
            di as error "  cleanRoster `roster' : variable `tab' absente, tab ignoré."
        }
    }

    /*-----------------------------------------------------------------
    Audit automatique : tab __id + tabstat sum FCFA des variables data
    -----------------------------------------------------------------*/
    if "`noaudit'" == "" {
        local idvar "`roster'__id"
        capture confirm variable `idvar'
        local has_id = (_rc == 0)

        di as txt _newline "==== Audit `roster' (N=" _N ") ===="

        if `has_id' {
            tab `idvar', mi
        }

        // Variables data = numériques hors fixes et hors __id
        local fixed "s01aq01 s01aq02 s01aq03 s01aq04 _merge `idvar'"
        qui ds, has(type numeric)
        local numvars `r(varlist)'
        local datavars : list numvars - fixed

        if "`datavars'" != "" {
            if `has_id' {
                capture noisily tabstat `datavars', by(`idvar') ///
                    stat(sum) format($FMT_FCFA) mi nototal
            }
            else {
                capture noisily tabstat `datavars', stat(sum) format($FMT_FCFA) mi
            }
        }
    }

    save "$DonneesNettoyees/`roster'.dta", replace
end
