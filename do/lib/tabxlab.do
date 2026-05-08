
/*=============================================================================
PROGRAMME : tabxlab — tabulation avec libellés (Stata 17+)
OBJET     : Remplaçant de `tabstat ... , by(<g>) stat(sum) format(...)` qui
            affiche les VRAIS LIBELLÉS des variables (et non les noms tronqués
            "s01aq~a1" générés par tabstat).

            Utilise la commande `table (var) (<groupe>)` qui :
              - met une variable par ligne (avec son label complet)
              - met les modalités du groupe en colonnes (avec leur value label)
              - applique le format numérique (FCFA par défaut)

USAGE     : tabxlab <varlist>, BY(<groupvar>) [STATistic(sum)] [NFormat(%20.0fc)]

EXEMPLE   : tabxlab s01aq27aa* s01aq27ab* s01aq27ac*, by(s01aq01)

REPLI     : Si `table` échoue (Stata < 17 ou autre), bascule sur tabstat
            classique pour ne pas casser le pipeline.
=============================================================================*/

capture program drop tabxlab
program define tabxlab
    syntax varlist , BY(varname) ///
        [ STATistic(string) NFormat(string) ]

    if "`statistic'" == "" local statistic "sum"
    if "`nformat'"   == "" local nformat   "$FMT_FCFA"
    if "`nformat'"   == "" local nformat   "%20.0fc"

    capture noisily {
        table (var) (`by'), ///
            statistic(`statistic' `varlist') ///
            nformat(`nformat')
    }
    if _rc {
        di as err "tabxlab : 'table' a echoue (rc=`=_rc'), bascule sur tabstat."
        tabstat `varlist', by(`by') stat(`statistic') format(`nformat')
    }
end
