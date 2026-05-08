
/*=============================================================================
PROGRAMME : fmt_fcfa
OBJET     : Applique le format FCFA (%20.0fc) à une ou plusieurs variables.
USAGE     : fmt_fcfa varlist
=============================================================================*/

capture program drop fmt_fcfa
program define fmt_fcfa
    syntax varlist(numeric)
    foreach v of local varlist {
        format `v' %20.0fc
    }
end
