
/*=============================================================================
PROGRAMME : exportThematique
OBJET     : Exporter le contenu courant de la base en mémoire vers un fichier
            Excel `Outputs/<file>.xlsx`, dans un onglet par type d'institution
            (s01aq01). Si l'option BYVAR n'est pas spécifiée, exporte un onglet
            unique. Premier appel : remplace le fichier ; appels suivants sur
            le même fichier : ajoutent des onglets.

USAGE     : exportThematique , file(<nom_fichier>.xlsx) ///
                              sheet(<onglet>)             ///
                              [byvar(<varname>)] [keepvars(<varlist>)]

EXEMPLE   : exportThematique, file("Caracteristiques_Personnel.xlsx") ///
                              sheet("Personnel") byvar(s01aq01)

NOTES     :
  - Si byvar() est fourni, un onglet est créé par modalité (label utilisé
    si présent, sinon code numérique).
  - keepvars() restreint l'export aux variables listées (dans l'ordre voulu).
=============================================================================*/

capture program drop exportThematique
program define exportThematique
    syntax , FILE(string) [SHEET(string) BYVAR(varname) KEEPVARS(varlist)]

    if "`sheet'" == "" local sheet "Global"
    local target "$Outputs/`file'"

    // Restreindre les colonnes si demandé
    if "`keepvars'" != "" {
        keep `keepvars'
    }

    if "`byvar'" == "" {
        // Export simple, un seul onglet
        capture confirm file "`target'"
        if _rc == 0 {
            export excel using "`target'", sheet("`sheet'") sheetreplace firstrow(variables)
        }
        else {
            export excel using "`target'", sheet("`sheet'") replace firstrow(variables)
        }
        di as result "  -> `file' / `sheet'"
        exit 0
    }

    // Export multi-onglets : un onglet par modalité de byvar
    qui levelsof `byvar', local(modalities)
    local first = 1
    capture confirm file "`target'"
    local exists = (_rc == 0)

    foreach m of local modalities {
        local lbl : label (`byvar') `m'
        if "`lbl'" == "" local lbl = "_`m'"
        // Tronquer le nom d'onglet à 31 caractères (limite Excel)
        local shname = substr("`sheet'_`lbl'", 1, 31)

        preserve
        keep if `byvar' == `m'
        if _N > 0 {
            if `first' == 1 & `exists' == 0 {
                export excel using "`target'", sheet("`shname'") replace firstrow(variables)
                local first = 0
            }
            else {
                export excel using "`target'", sheet("`shname'") sheetreplace firstrow(variables)
            }
            di as result "  -> `file' / `shname' (`=_N' obs)"
        }
        restore
    }
end
