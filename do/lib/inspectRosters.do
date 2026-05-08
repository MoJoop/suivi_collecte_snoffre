
/*=============================================================================
PROGRAMME : inspectRosters
OBJET     : Diagnostic structurel des rosters de DonneesNettoyees.
            Pour chaque roster : nb obs, nb vars, présence et unicité de
            <roster>__id, nb de variables pivotables.
            Exporte un CSV de cartographie dans Outputs/.

USAGE     : inspectRosters varlist_de_noms_de_rosters
=============================================================================*/

capture program drop inspectRosters
program define inspectRosters
    syntax anything(name=rosters)

    tempname fh
    local out "$Outputs/inspect_rosters.csv"
    capture file close `fh'
    file open `fh' using "`out'", write replace
    file write `fh' "roster,nobs,nvars,idvar_present,idvar_isid,pivot_count" _n

    foreach r of local rosters {
        capture confirm file "$DonneesNettoyees/`r'.dta"
        if _rc != 0 {
            di as error "inspectRosters : `r' absent."
            file write `fh' "`r',NA,NA,0,0,NA" _n
            continue
        }

        qui use "$DonneesNettoyees/`r'.dta", clear
        local nobs = _N
        qui ds
        local allvars `r(varlist)'
        local nvars : word count `allvars'

        local idvar "`r'__id"
        capture confirm variable `idvar'
        local has_id = (_rc == 0)

        local idsid = 0
        if `has_id' & `nobs' > 0 {
            capture isid interview__key `idvar'
            local idsid = (_rc == 0)
        }

        local fixed "interview__key interview__id s01aq01 s01aq02 s01aq03 s01aq04 _merge `idvar'"
        local pivot : list allvars - fixed
        local npivot : word count `pivot'

        di as txt "`r' : `nobs' obs | `nvars' vars | id=`has_id' | isid=`idsid' | pivots=`npivot'"
        file write `fh' "`r',`nobs',`nvars',`has_id',`idsid',`npivot'" _n
    }

    file close `fh'
    di as result "Cartographie écrite dans : `out'"
end
