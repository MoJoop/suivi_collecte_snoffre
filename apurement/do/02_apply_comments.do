/*=============================================================================
PROGRAMME : 02_apply_comments.do
OBJET     : Traitement LIGNE PAR LIGNE de interview__comments.dta en Stata.
            Pour chaque commentaire, identifier le pattern, calculer la
            valeur cible, et appliquer un `replace` sur le roster concerne.

LOGIQUE :
   1. Charge interview__comments.dta -> 1 obs = 1 commentaire
   2. Parse le commentaire avec `regexm()` Stata (ordre de priorite) :
        - milliards    "X milliard(s)" -> X * 1e9
        - millions     "X million(s)"  -> X * 1e6
        - taux pct     "X %"            -> X (replace direct)
        - valeur brute  >= 7 chiffres   -> valeur directe
        - non disp     "non/pas dispo" -> mark missing
        - autres                        -> ignore (reste a traiter via skill semantique)
   3. Stocke les corrections decisionnelles dans une matrice de travail.
   4. Pour chaque roster cible, ouvre le .dta et applique `replace` ciblee
      sur (interview__id, var, id1, id2).
   5. Logue chaque correction dans Log/comments_apply_<ts>.log.

PROPRIETES :
   - Pure Stata (pas de Python).
   - Re-jouable : ecrase DonneesProvisoires/<roster>.dta a chaque relance.
   - Audit log complet (avant/apres/regle).
=============================================================================*/

di as result _newline "===== 02_apply_comments : traitement ligne par ligne ====="

/*-----------------------------------------------------------------------------
Etape 1 : chargement et inventaire
-----------------------------------------------------------------------------*/
use "$DonneesProvisoires/interview__comments.dta", clear
di as txt "  Lignes totales dans interview__comments : `=_N'"

/*-----------------------------------------------------------------------------
Etape 2 : nettoyage et normalisation du texte
-----------------------------------------------------------------------------*/
gen str400 cleaned = strtrim(comment)
replace cleaned = subinstr(cleaned, `"""', "", .)        // strip guillemets
replace cleaned = subinstr(cleaned, char(8217), "'", .)  // apostrophe typographique
replace cleaned = lower(cleaned)
replace cleaned = subinstr(cleaned, ",", ".", 1)         // virgule -> point pour parse num

/*-----------------------------------------------------------------------------
Etape 3 : detection des patterns + extraction de la valeur cible

   On cree :
     - pattern  : nom du pattern matche (string)
     - new_val  : valeur numerique a injecter (missing si action != replace)
     - action   : "replace", "missing", "skip"
     - reason   : explication courte
-----------------------------------------------------------------------------*/
gen str20  pattern = ""
gen double new_val = .
gen str10  action  = ""
gen str200 reason  = ""

* --- 3a. MILLIARDS (orthographe correcte + variantes) ---
* Capture "X milliard(s)" ou variantes ortho ("millard", "miliard")
foreach kw in "milliard" "millards" "milliars" "miliard" "miliards" "mlds" "mrds" "mds" {
    quietly replace pattern = "milliards" if pattern == "" & ///
        regexm(cleaned, "([0-9]+(\.[0-9]+)?)\s*`kw'\b")
    quietly replace new_val = real(regexs(1)) * 1e9 if pattern == "milliards" & new_val == . & ///
        regexm(cleaned, "([0-9]+(\.[0-9]+)?)\s*`kw'\b")
}

* --- 3b. MILLIONS ---
foreach kw in "million" "millions" "mio" "mn" "mns" {
    quietly replace pattern = "millions" if pattern == "" & ///
        regexm(cleaned, "([0-9]+(\.[0-9]+)?)\s*`kw'\b")
    quietly replace new_val = real(regexs(1)) * 1e6 if pattern == "millions" & new_val == . & ///
        regexm(cleaned, "([0-9]+(\.[0-9]+)?)\s*`kw'\b")
}

* --- 3c. TAUX % (X% ou X %) ---
quietly replace pattern = "taux_pct" if pattern == "" & ///
    regexm(cleaned, "([0-9]+(\.[0-9]+)?)\s*%")
quietly replace new_val = real(regexs(1)) if pattern == "taux_pct" & new_val == . & ///
    regexm(cleaned, "([0-9]+(\.[0-9]+)?)\s*%")

* --- 3d. VALEUR BRUTE (>= 7 chiffres consecutifs, possiblement avec separateurs) ---
* Detection : nettoie d'abord les separateurs, puis verifie >= 7 chiffres
gen str200 raw_digits = regexr(cleaned, "[^0-9]", "")
quietly replace pattern = "valeur_brute" if pattern == "" & ///
    strlen(raw_digits) >= 7 & strlen(cleaned) <= 25 & ///
    regexm(cleaned, "^[0-9 .,]+$")
quietly replace new_val = real(raw_digits) if pattern == "valeur_brute" & new_val == .

* --- 3e. NON DISPONIBLE / NON APPLICABLE ---
quietly replace pattern = "non_disponible" if pattern == "" & ///
    (regexm(cleaned, "non.{0,3}(disponible|dispo|communique|renseigne|fournie?)") | ///
     regexm(cleaned, "pas.{0,3}(disponible|dispo|communique|renseigne|fournie?)") | ///
     regexm(cleaned, "ne.{1,5}(disposent?|connait?|connaissent?|savent?|sait)") | ///
     regexm(cleaned, "donnees? non disponible") | ///
     regexm(cleaned, "information non disponible") | ///
     regexm(cleaned, "n'existe pas") | ///
     cleaned == "nd" | cleaned == "n/a" | cleaned == "n.a")

quietly replace pattern = "non_applicable" if pattern == "" & ///
    (regexm(cleaned, "il n'?y a pas de") | ///
     regexm(cleaned, "ne s'applique pas") | ///
     regexm(cleaned, "sans objet"))

/*-----------------------------------------------------------------------------
Etape 4 : assignation de l'action
-----------------------------------------------------------------------------*/
quietly replace action = "replace" if inlist(pattern, "milliards", "millions", "taux_pct", "valeur_brute") & new_val < .
quietly replace action = "missing_a" if pattern == "non_disponible"
quietly replace action = "missing_b" if pattern == "non_applicable"
quietly replace action = "skip" if action == ""

quietly replace reason = pattern + " (val=" + string(new_val, "%20.0fc") + ")" if action == "replace"
quietly replace reason = pattern if inlist(action, "missing_a", "missing_b")
quietly replace reason = "non parsable / qualitatif" if action == "skip"

/*-----------------------------------------------------------------------------
Etape 5 : statistiques de classification
-----------------------------------------------------------------------------*/
di as result _newline "  Distribution par pattern :"
tabulate pattern, mi sort
di as result _newline "  Distribution par action :"
tabulate action, mi sort

/*-----------------------------------------------------------------------------
Etape 6 : export du plan de corrections (CSV pour audit + script aval)
-----------------------------------------------------------------------------*/
preserve
    keep if action != "skip"
    keep interview__id interview__key roster id1 id2 variable comment ///
         pattern new_val action reason
    order interview__id interview__key roster id1 id2 variable action ///
          new_val pattern reason comment
    export delimited "$Log/plan_corrections.csv", replace
    di as txt _newline "  Plan exporte : $Log/plan_corrections.csv (`=_N' corrections)"
restore

/*-----------------------------------------------------------------------------
Etape 7 : APPLICATION ligne par ligne sur les .dta des rosters

   On boucle sur toutes les corrections actionables. Pour chaque ligne :
   - on connait le roster cible (peut etre vide pour les vars hors-roster)
   - on connait interview__id + id1 [+id2] qui localisent la cellule
   - on applique le replace dans le .dta correspondant

   Optimisation : on regroupe par roster pour ne charger chaque .dta qu'une
   seule fois.
-----------------------------------------------------------------------------*/
preserve
    keep if action != "skip"
    drop if missing(roster) | roster == ""   // skipper hors-roster pour cette iteration
    sort roster
    by roster: gen long _idx = _n
    levelsof roster, local(rosters_to_patch)
    save "$Log/_corrections_pending.dta", replace
restore

local n_total_applied = 0
local n_nomatch = 0

* Audit log
tempname audit
file open `audit' using "$Log/comments_applied_audit.log", write replace text
file write `audit' "# Audit application commentaires -- " "$S_DATE $S_TIME" _n
file write `audit' "# Format : [roster] var iid=... id1=... id2=... old=Y -> action(new_val) [pattern]" _n _n

foreach r in `rosters_to_patch' {
    capture confirm file "$DonneesProvisoires/`r'.dta"
    if _rc {
        di as error "  ! `r'.dta absent dans \$DonneesProvisoires - skip"
        continue
    }
    * On sous-extrait les corrections du roster courant
    use "$Log/_corrections_pending.dta", clear
    keep if roster == "`r'"
    local n_corr = _N
    if `n_corr' == 0 continue

    * Capturer chaque correction dans des locaux indexes
    forvalues i = 1/`n_corr' {
        local iid_`i'    = interview__id[`i']
        local var_`i'    = variable[`i']
        local id1_`i'    = id1[`i']
        local id2_`i'    = id2[`i']
        local act_`i'    = action[`i']
        local val_`i'    = new_val[`i']
        local pat_`i'    = pattern[`i']
    }

    * Charger le .dta cible et appliquer
    use "$DonneesProvisoires/`r'.dta", clear
    local id_col_1 = "`r'__id"
    capture confirm variable `id_col_1'
    if _rc {
        * Fallback : prendre la premiere variable __id du roster
        ds *__id
        local id_col_1 = word("`r(varlist)'", 1)
    }

    local applied_here = 0
    forvalues i = 1/`n_corr' {
        local iid    "`iid_`i''"
        local var    "`var_`i''"
        local id1    "`id1_`i''"
        local id2    "`id2_`i''"
        local act    "`act_`i''"
        local val    "`val_`i''"
        local pat    "`pat_`i''"

        capture confirm variable `var'
        if _rc {
            file write `audit' "  SKIP [`r'] `var' iid=" substr("`iid'", 1, 8) ///
                ": variable absente" _n
            continue
        }

        * Construire le mask : interview__id + id1 (+ id2 si non vide)
        local where `"interview__id == "`iid'""'
        if "`id1'" != "" & "`id1'" != "." local where `"`where' & `id_col_1' == `id1'"'
        if "`id2'" != "" & "`id2'" != "." {
            ds *__id
            local id_col_2 = word("`r(varlist)'", 2)
            if "`id_col_2'" != "" {
                local where `"`where' & `id_col_2' == `id2'"'
            }
        }

        * Capturer la valeur ancienne (1ere ligne matchee, pour le log)
        capture qui count if `where'
        local n_match = r(N)
        if `n_match' == 0 {
            file write `audit' "  NOMATCH [`r'] `var' iid=" substr("`iid'", 1, 8) ///
                " id1=`id1' id2=`id2'" _n
            local ++n_nomatch
            continue
        }
        local old_val = `var'[_n]   // approx : la 1ere ligne matchee
        qui sum `var' if `where', meanonly
        local old_val = r(mean)

        * Appliquer
        if "`act'" == "replace" {
            qui replace `var' = `val' if `where'
        }
        else if "`act'" == "missing_a" {
            * Stata extended missing : .a = refus
            qui replace `var' = .a if `where'
        }
        else if "`act'" == "missing_b" {
            * Stata extended missing : .b = ne sait pas / sans objet
            qui replace `var' = .b if `where'
        }

        file write `audit' "  OK [`r'] `var' iid=" substr("`iid'", 1, 8) ///
            " id1=`id1' id2=`id2' old=" %12.0f (`old_val') ///
            " -> `act'(`val') [`pat']" _n
        local ++applied_here
        local ++n_total_applied
    }

    if `applied_here' > 0 {
        save "$DonneesProvisoires/`r'.dta", replace
        di as txt "  `r' : `applied_here' corrections appliquees"
    }
}

file write `audit' _n "Total applique : `n_total_applied'  |  NoMatch : `n_nomatch'" _n
file close `audit'

* Cleanup
capture rm "$Log/_corrections_pending.dta"

di as result _newline ">>> 02_apply_comments OK"
di as txt    "    Total cellules modifiees : `n_total_applied'"
di as txt    "    NoMatch                  : `n_nomatch'"
di as txt    "    Plan complet             : $Log/plan_corrections.csv"
di as txt    "    Audit detaille           : $Log/comments_applied_audit.log"
