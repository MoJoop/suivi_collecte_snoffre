
/*=============================================================================
PROGRAMME : tabstat_money
OBJET     : Tabulation montants (sum, mean, N) par groupe, formatée FCFA.
USAGE     : tabstat_money varname [, by(groupvar) stat(stats)]
EXEMPLE   : tabstat_money s02aq02_2a, by(s02aq02_2__id)
=============================================================================*/

capture program drop tabstat_money
program define tabstat_money
    syntax varlist(numeric) [, by(varname) STAT(string)]

    if "`stat'" == "" local stat "sum mean N"

    if "`by'" != "" {
        tabstat `varlist', by(`by') stat(`stat') format($FMT_FCFA) nototal mi
    }
    else {
        tabstat `varlist', stat(`stat') format($FMT_FCFA)
    }
end
