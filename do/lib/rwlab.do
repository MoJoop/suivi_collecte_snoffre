
/*=============================================================================
PROGRAMME : rwlab — reshape wide avec labellisation et légende des modalités
OBJET     : Wrapper de `reshape wide` qui :
              1) collecte le label original de chaque variable data
              2) collecte le libellé textuel de chaque modalité de l'idvar
                 (via son value label si présent, sinon "id=<num>")
              3) effectue le reshape wide
              4) applique sur chaque variable wide générée un label
                 de la forme : "<label original> [<libellé modalité>]"
              5) IMPRIME une légende compacte des modalités, pour comprendre
                 les colonnes du tabstat qui suit (où Stata tronque les noms).

USAGE     : rwlab <vars data>, i(<i_var>) j(<idvar>)
EXEMPLE   : rwlab s01aq27aa s01aq27ab s01aq27ac, i(interview__key) j(s01aq27a__id)

SORTIE    : Légende affichée :
            === Modalites s01aq27a__id ===
               1 = Cadres
               2 = Non-cadres
               ...
=============================================================================*/

capture program drop rwlab
program define rwlab
    syntax varlist , I(varname) J(varname)

    // 1. Sauver les labels des variables data
    foreach v of local varlist {
        local _lbl_`v' : variable label `v'
        if `"`_lbl_`v''"' == "" local _lbl_`v' "`v'"
    }

    // 2. Sauver les libellés des modalités de l'idvar
    qui levelsof `j', local(_mods)
    local _vlbl : value label `j'
    foreach m of local _mods {
        if "`_vlbl'" != "" {
            local _mlbl_`m' : label `_vlbl' `m'
        }
        else {
            local _mlbl_`m' ""
        }
        if `"`_mlbl_`m''"' == "" local _mlbl_`m' "id=`m'"
    }

    // 3. Reshape wide
    reshape wide `varlist', i(`i') j(`j')

    // 4. Appliquer le label combiné sur chaque variable wide
    foreach v of local varlist {
        foreach m of local _mods {
            capture confirm variable `v'`m'
            if _rc == 0 {
                local _new = substr(`"`_lbl_`v'' [`_mlbl_`m'']"', 1, 80)
                label var `v'`m' `"`_new'"'
            }
        }
    }

    // 5. Légende des modalités (pour lecture du tabstat suivant)
    di _newline as txt "=== Modalites `j' ==="
    foreach m of local _mods {
        di as txt "   `m' = " as result `"`_mlbl_`m''"'
    }
    di as txt "==============================="

    // 6. Légende des variables data (mapping nom -> label original)
    di as txt "=== Variables (suffixees par la modalite) ==="
    foreach v of local varlist {
        di as txt "   `v' = " as result `"`_lbl_`v''"'
    }
    di as txt "==============================================" _newline
end
