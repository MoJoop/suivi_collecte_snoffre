/*=============================================================================
PROGRAMME : comment_dta.do
OBJET     : Applique les corrections issues de interview__comments.dta sur
            les .dta de DonneesProvisoires/, et genere DonneesProvisoires_apuree/.
            A relancer a chaque nouvel import des donnees brutes.

USAGE     : do "$workdir/do/comment_dta.do"
            (les globals $workdir, $DonneesProvisoires doivent etre definis :
             executer d'abord la section I du do principal)

ENTREES   : $DonneesProvisoires/*.dta (incluant interview__comments.dta)
SORTIES   : $workdir/DonneesProvisoires_apuree/*.dta  (copie patchee)
            $workdir/tools/corrections.csv             (auto-applicables)
            $workdir/tools/review_manuel.csv           (a valider)
            $workdir/Log/corrections_applied_<ts>.log  (audit)

PIPELINE EN 3 ETAPES :
  1. profile_magnitudes.py  -> tools/expected_magnitudes.json
                               (ordres de grandeur attendus par variable)
  2. parse_comments.py      -> tools/corrections.csv (conf >= 0.85)
                            -> tools/review_manuel.csv (0.50 <= conf < 0.85)
  3. apply_corrections.py   -> DonneesProvisoires_apuree/

PRE-REQUIS:
  - Venv Python avec pyreadstat + pandas + numpy
    (chemin defaut : $workdir/env/Scripts/python.exe)
  - Les 3 scripts Python presents dans $workdir/tools/

OPTIONS   :
  global APUREE_AUTO_REDIRECT  1  // si 1, redirige $DonneesProvisoires vers
                                  //   la base apuree apres execution
=============================================================================*/

/*-----------------------------------------------------------------------------
0. Garde-fous : verifier les pre-requis
-----------------------------------------------------------------------------*/

if "$workdir" == "" {
    di as error "ERREUR : la global \$workdir n'est pas definie."
    di as error "         Lancer d'abord l'en-tete du do principal (Section I)."
    exit 601
}

* Detection automatique du Python du venv (Windows)
capture confirm file "$workdir/env/Scripts/python.exe"
if _rc == 0 {
    global PYTHON_BIN `"$workdir/env/Scripts/python.exe"'
}
else {
    capture confirm file "$workdir/env/bin/python"
    if _rc == 0 {
        global PYTHON_BIN `"$workdir/env/bin/python"'
    }
    else {
        global PYTHON_BIN "python"
        di as txt "  (venv local introuvable, fallback sur 'python' du PATH)"
    }
}
di as txt "  Python : $PYTHON_BIN"

* Verification des scripts
local scripts profile_magnitudes parse_comments apply_corrections
foreach s of local scripts {
    capture confirm file "$workdir/tools/`s'.py"
    if _rc {
        di as error "ERREUR : tools/`s'.py introuvable."
        di as error "         Verifier l'installation du pipeline d'apurement."
        exit 601
    }
}

* Verification des donnees brutes
capture confirm file "$DonneesProvisoires/interview__comments.dta"
if _rc {
    di as error "ERREUR : $DonneesProvisoires/interview__comments.dta absent."
    di as error "         Importer d'abord les donnees brutes (section II du do principal)."
    exit 601
}

* Creer Log/ si absent
capture mkdir "$workdir/Log"

/*-----------------------------------------------------------------------------
1. Profiling des ordres de grandeur attendus
-----------------------------------------------------------------------------*/
di as result _newline ">>> ETAPE 1/3 : profile_magnitudes.py"
di as txt    "    Calcule les distributions des variables numeriques par roster"
shell "$PYTHON_BIN" -X utf8 "$workdir/tools/profile_magnitudes.py"

capture confirm file "$workdir/tools/expected_magnitudes.json"
if _rc {
    di as error "ERREUR : etape 1 a echoue (expected_magnitudes.json non genere)."
    exit 198
}

/*-----------------------------------------------------------------------------
2. Parsing des commentaires -> table de corrections
-----------------------------------------------------------------------------*/
di as result _newline ">>> ETAPE 2/3 : parse_comments.py"
di as txt    "    Classifie chaque commentaire (milliards, %, NA, ...) et"
di as txt    "    croise avec la valeur Stata + magnitude attendue."
shell "$PYTHON_BIN" -X utf8 "$workdir/tools/parse_comments.py"

capture confirm file "$workdir/tools/corrections.csv"
if _rc {
    di as error "ERREUR : etape 2 a echoue (corrections.csv non genere)."
    di as error "         Verifier que review_manuel.csv n'est pas verrouille (IDE ouvert)."
    exit 198
}

/*-----------------------------------------------------------------------------
3. Application des corrections sur DonneesProvisoires_apuree/
-----------------------------------------------------------------------------*/
di as result _newline ">>> ETAPE 3/3 : apply_corrections.py"
di as txt    "    Copie DonneesProvisoires/ -> DonneesProvisoires_apuree/"
di as txt    "    puis remplace les valeurs ciblees (audit log dans Log/)."
shell "$PYTHON_BIN" -X utf8 "$workdir/tools/apply_corrections.py"

capture confirm file "$workdir/DonneesProvisoires_apuree/interview__comments.dta"
if _rc {
    di as error "ERREUR : etape 3 a echoue (DonneesProvisoires_apuree/ non genere)."
    exit 198
}

/*-----------------------------------------------------------------------------
4. Bilan + redirection optionnelle de la global
-----------------------------------------------------------------------------*/
di as result _newline "===== Pipeline d'apurement termine ====="
di as result "  Base apuree   : $workdir/DonneesProvisoires_apuree/"
di as result "  Corrections   : $workdir/tools/corrections.csv"
di as result "  Cas a revoir  : $workdir/tools/review_manuel.csv"
di as result "  Log audit     : $workdir/Log/corrections_applied_*.log"

* Lecture rapide du nombre de corrections appliquees
capture {
    import delimited "$workdir/tools/corrections.csv", clear varnames(1) bindquote(strict)
    qui count
    di as result "  -> `r(N)' corrections auto-applicables generees"
    capture import delimited "$workdir/tools/review_manuel.csv", clear varnames(1) bindquote(strict)
    if _rc == 0 {
        qui count
        di as result "  -> `r(N)' cas en revue manuelle"
    }
}
clear

* Redirection automatique de $DonneesProvisoires (opt-in via APUREE_AUTO_REDIRECT)
if "$APUREE_AUTO_REDIRECT" == "1" {
    global DonneesProvisoires "$workdir/DonneesProvisoires_apuree"
    di as result _newline ///
        "  \$DonneesProvisoires redirige vers DonneesProvisoires_apuree"
}
else {
    di as txt _newline ///
        "  Pour brancher le pipeline aval sur la base apuree, soit :" ///
        _newline "    global APUREE_AUTO_REDIRECT 1   // avant ce do" ///
        _newline "    global DonneesProvisoires \"\$workdir/DonneesProvisoires_apuree\""
}
