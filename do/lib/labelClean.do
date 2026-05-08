
/*=============================================================================
PROGRAMME : labelClean
OBJET     : Nettoyer les variable labels Survey Solutions :
              - retire les balises HTML (&nbsp; etc.)
              - retire les placeholders non résolus (%rostertitle%, %rostertitle:c-1%...)
              - condense les espaces multiples
USAGE     : labelClean       (s'applique à toutes les variables en mémoire)
=============================================================================*/

capture program drop labelClean
program define labelClean
    qui ds
    foreach v of varlist `r(varlist)' {
        local lbl : variable label `v'
        if `"`lbl'"' == "" continue

        // Retirer placeholders %...%
        local lbl = ustrregexra(`"`lbl'"', "%[^%]*%", "")
        // Retirer entités HTML courantes
        local lbl = subinstr(`"`lbl'"', "&nbsp;", " ", .)
        local lbl = subinstr(`"`lbl'"', "&amp;", "&", .)
        local lbl = subinstr(`"`lbl'"', "&lt;", "<", .)
        local lbl = subinstr(`"`lbl'"', "&gt;", ">", .)
        // Espaces multiples -> simple
        local lbl = ustrregexra(`"`lbl'"', "[ \t]+", " ")
        // Trim
        local lbl = strtrim(`"`lbl'"')

        label var `v' `"`lbl'"'
    }
end
