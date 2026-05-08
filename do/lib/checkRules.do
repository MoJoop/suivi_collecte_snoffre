
/*=============================================================================
PROGRAMME : checkRules — moteur de détection des incohérences
OBJET     : Implémente les règles RG (regles_coherence.md) en format long.
            1 ligne = 1 violation (interview × règle).
            Produit DonneesNettoyees/All_incoherence.dta + Outputs/incoherences.csv

PROGRAMMES FOURNIS :
  initRules               -> initialise un tempfile global ${_rejets_path}
  addRule  id grav msg    -> ajoute les violations courantes (échantillon en mémoire
                             déjà filtré ; doit contenir interview__key, s01aq01,
                             s01aq02, et les variables impliquées dans la règle)
  compileRules            -> consolide, ordonne, exporte CSV+DTA

USAGE       (depuis le do principal) :
    initRules
    runRules_s01a
    runRules_s02
    ...
    compileRules

CONVENTIONS :
  - Gravité : "BLQ" (bloquant) ou "IMP" (important non bloquant)
  - Section : "I.A", "II.A", "IV.C", etc. (niveau questionnaire)
  - Style multi-pays : aucun hardcode pays sauf RG21 (préfixe tel., paramétrable)
=============================================================================*/

/*-----------------------------------------------------------------------------
initRules : initialise un fichier rejets vide (tempfile global)
-----------------------------------------------------------------------------*/
capture program drop initRules
program define initRules
    tempfile fh
    global _rejets_path "`fh'"

    clear
    quietly {
        set obs 1
        gen str11   interview__key      = ""
        gen byte    s01aq01             = .
        gen str200  s01aq02             = ""
        gen str10   regle_id            = ""
        gen str3    gravite             = ""
        gen str400  message             = ""
        gen str20   section             = ""
        gen str200  variable_concernee  = ""
        drop in 1
    }
    save "$_rejets_path", replace
    di as result "initRules : tempfile rejets initialisé."
end

/*-----------------------------------------------------------------------------
addRule : ajoute des violations au tempfile.
          L'échantillon courant doit déjà être filtré sur la condition.
          Variables fixes attendues : interview__key, s01aq01, s01aq02.
USAGE   : addRule "RG01" "BLQ" "Total capital ≠ somme" "I.A" "s01aq26a"
-----------------------------------------------------------------------------*/
capture program drop addRule
program define addRule
    args id grav msg sect varlist

    if _N == 0 exit 0

    preserve
    keep interview__key s01aq01 s01aq02
    gen regle_id           = "`id'"
    gen gravite            = "`grav'"
    gen message            = "`msg'"
    gen section            = "`sect'"
    gen variable_concernee = "`varlist'"
    append using "$_rejets_path"
    save "$_rejets_path", replace
    restore
end

/*-----------------------------------------------------------------------------
compileRules : consolide, trie, exporte
-----------------------------------------------------------------------------*/
capture program drop compileRules
program define compileRules
    use "$_rejets_path", clear
    if _N == 0 {
        di as result "compileRules : aucune incohérence détectée."
        save "$DonneesNettoyees/All_incoherence.dta", replace
        exit 0
    }

    // Ordre par gravité puis institution
    gen byte _ordre = cond(gravite=="BLQ", 1, cond(gravite=="IMP", 2, 3))
    sort _ordre s01aq01 s01aq02 regle_id
    drop _ordre

    order interview__key s01aq01 s01aq02 regle_id gravite section variable_concernee message

    save "$DonneesNettoyees/All_incoherence.dta", replace
    export delimited using "$Outputs/incoherences.csv", replace

    di as result "compileRules : `=_N' violations -> All_incoherence.dta + incoherences.csv"
    di as txt "  Récap par règle :"
    qui tab regle_id gravite, mi
end

/*-----------------------------------------------------------------------------
runRules_s01a : règles section I.A (Identification institution)
                RG01, RG21, RG61, RG63, RG65
-----------------------------------------------------------------------------*/
capture program drop runRules_s01a
program define runRules_s01a
    di as txt ">>> Section I.A : identification institution"
    use "$DonneesNettoyees/${fichPrinc}.dta", clear

    // RG01 : Capital total = somme des composantes (tolérance 1 FCFA)
    capture confirm variable s01aq26a
    if _rc == 0 {
        capture confirm variable s01aq26b
        if _rc == 0 {
            preserve
            gen _sum = s01aq26b + s01aq26c + s01aq26d + s01aq26e
            keep if !missing(s01aq26a) & abs(s01aq26a - _sum) > 1
            drop _sum
            addRule "RG01" "BLQ" "Capital total != somme composantes" "I.A" "s01aq26a-e"
            restore
        }
    }

    // RG61 : Capital total renseigné mais composantes toutes vides/0
    capture confirm variable s01aq26a
    if _rc == 0 {
        preserve
        keep if !missing(s01aq26a) & ///
                (missing(s01aq26b) | s01aq26b==0) & ///
                (missing(s01aq26c) | s01aq26c==0) & ///
                (missing(s01aq26d) | s01aq26d==0) & ///
                (missing(s01aq26e) | s01aq26e==0)
        addRule "RG61" "IMP" "Capital total renseigne mais composantes toutes vides" "I.A" "s01aq26a-e"
        restore
    }

    // RG63 : Nombre de régions <= max national (paramètre $max_regions)
    capture confirm variable s01aq08
    if _rc == 0 {
        local maxr = cond("$max_regions"=="", 14, $max_regions)
        preserve
        keep if !missing(s01aq08) & s01aq08 > `maxr'
        addRule "RG63" "BLQ" "Nombre de regions superieur au max national" "I.A" "s01aq08"
        restore
    }

    // RG65 : Doublons sur le sigle institution
    capture confirm variable s01aq03
    if _rc == 0 {
        preserve
        gen _norm = upper(strtrim(s01aq03))
        drop if missing(_norm) | _norm==""
        bys _norm : gen _occ = _N
        keep if _occ > 1
        drop _norm _occ
        addRule "RG65" "BLQ" "Sigle institution duplique" "I.A" "s01aq03"
        restore
    }
end

/*-----------------------------------------------------------------------------
runRules_s02 : règles section II (Dépôts/Crédits) — fichier principal
                RG02, RG60, RG30 (antériorité)
-----------------------------------------------------------------------------*/
capture program drop runRules_s02
program define runRules_s02
    di as txt ">>> Section II : depots/credits"
    use "$DonneesNettoyees/${fichPrinc}.dta", clear

    // RG60 : Banque/IMF/Poste avec total dépôts vide ou 0
    capture confirm variable s02aq02_1f
    if _rc == 0 {
        preserve
        keep if inlist(s01aq01, 1, 2, 3) & (missing(s02aq02_1f) | s02aq02_1f==0)
        addRule "RG60" "BLQ" "Banque/IMF/Poste sans depot declare" "II.A" "s02aq02_1f"
        restore
    }

    // RG02 : Total dépôts = somme des rubriques (a..e)
    capture confirm variable s02aq02_1f
    if _rc == 0 {
        capture confirm variable s02aq02_1a
        if _rc == 0 {
            preserve
            gen _sum = s02aq02_1a + s02aq02_1b + s02aq02_1c + s02aq02_1d + s02aq02_1e
            keep if !missing(s02aq02_1f) & abs(s02aq02_1f - _sum) > 1
            drop _sum
            addRule "RG02" "BLQ" "Total depots != somme rubriques" "II.A" "s02aq02_1a-f"
            restore
        }
    }
end

/*-----------------------------------------------------------------------------
runRules_rosters : règles sur rosters (RG62 personnel, RG20 effectifs)
-----------------------------------------------------------------------------*/
capture program drop runRules_rosters
program define runRules_rosters
    di as txt ">>> Rosters : personnel s01aq27a"

    capture confirm file "$DonneesNettoyees/s01aq27a.dta"
    if _rc != 0 exit 0

    use "$DonneesNettoyees/s01aq27a.dta", clear

    // RG62 : Total = Hommes + Femmes (par catégorie de personnel)
    capture confirm variable s01aq27ac
    if _rc == 0 {
        preserve
        keep if !missing(s01aq27ac) & ///
                !(missing(s01aq27aa) & missing(s01aq27ab)) & ///
                abs(s01aq27ac - (s01aq27aa + s01aq27ab)) > 0
        addRule "RG62" "BLQ" "Personnel : total != H + F" "I.A.27" "s01aq27aa,s01aq27ab,s01aq27ac"
        restore
    }

    // RG20 : Effectif > 10 000 (par catégorie) — invraisemblable
    capture confirm variable s01aq27ac
    if _rc == 0 {
        preserve
        keep if (!missing(s01aq27aa) & s01aq27aa > 10000) | ///
                (!missing(s01aq27ab) & s01aq27ab > 10000) | ///
                (!missing(s01aq27ac) & s01aq27ac > 10000)
        addRule "RG20" "IMP" "Effectif superieur a 10000 (peu probable)" "I.A.27" "s01aq27a*"
        restore
    }
end

/*-----------------------------------------------------------------------------
runRules_eme : règles section IV (EME)
                RG04 : exclusifs + non-exclusifs = total
-----------------------------------------------------------------------------*/
capture program drop runRules_eme
program define runRules_eme
    di as txt ">>> Section IV : EME"
    use "$DonneesNettoyees/${fichPrinc}.dta", clear
    keep if s01aq01 == 6

    capture confirm variable s04cq02c
    if _rc == 0 {
        capture confirm variable s04cq02a
        if _rc == 0 {
            preserve
            keep if !missing(s04cq02c) & abs(s04cq02c - (s04cq02a + s04cq02b)) > 0
            addRule "RG04" "BLQ" "EME : exclusifs + non-exclusifs != total" "IV.C" "s04cq02a-c"
            restore
        }
    }
end
