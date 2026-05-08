
/*=============================================================================
PROGRAMME : mapRegions
OBJET     : Harmoniser le codage des régions sur l'ensemble des variables
            qui contiennent des codes régions (typiquement les __id de rosters
            régionaux et les variables s01bq01__id, s02aq02_2__id, etc.).

            Définit (ou redéfinit) le value label "lbl_region" via la macro
            globale ${lbl_region_def} (à fixer dans le do-file principal pour
            chaque pays), puis l'applique aux variables passées en argument.

USAGE     : mapRegions varlist
EXEMPLE   : mapRegions s01bq01__id s02aq02_2__id

PARAMÈTRE GLOBAL ATTENDU :
    global lbl_region_def `" 1 "Dakar" 2 "Diourbel" 3 "Fatick" ... "'
=============================================================================*/

capture program drop mapRegions
program define mapRegions
    syntax varlist

    if "$lbl_region_def" == "" {
        di as error "mapRegions : la macro globale lbl_region_def est vide. " ///
                    "Définissez-la dans le do-file principal."
        exit 198
    }

    // (Re)définir le value label pays
    capture label drop lbl_region
    label define lbl_region $lbl_region_def

    foreach v of local varlist {
        capture confirm numeric variable `v'
        if _rc == 0 {
            label values `v' lbl_region
            label var `v' "Région (harmonisée)"
        }
        else {
            di as error "  mapRegions : `v' n'est pas numérique, ignoré."
        }
    }
end
