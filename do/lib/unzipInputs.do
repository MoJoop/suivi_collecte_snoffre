
/*=============================================================================
PROGRAMME : unzipInputs
OBJET     : Décompresser tous les .zip présents dans inputDir, chacun dans son
            propre sous-dossier (nommé d'après le zip), pour que appendAll
            puisse ensuite les fusionner.
USAGE     : unzipInputs, inputdir("$Inputs")
=============================================================================*/

capture program drop unzipInputs
program define unzipInputs
    syntax , inputdir(string)

    local zips : dir "`inputdir'" files "*.zip", respectcase

    foreach z of local zips {
        // Nom du sous-dossier = nom du zip sans extension
        local sub = subinstr("`z'", ".zip", "", .)
        local target "`inputdir'/`sub'"

        capture mkdir "`target'"
        di as txt "Décompression : `z' -> `target'"
        cd "`target'"
        unzipfile "`inputdir'/`z'", replace
    }
end
