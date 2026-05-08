/*======================================================================
 10_rejet_global.do — Règles de cohérence QnrOffreSF (BCEAO · Sénégal)

 Réplique en Stata les règles appliquées par Python/verifier_coherences.py
 pour permettre à l'équipe terrain de rejouer/auditer sur n'importe quelle
 extraction de la base.

 Conventions (cf. guideline/patterns_stata.md) :
  - Pour chaque règle : paire rejetN / obsN.
  - Messages en français, citent nom institution (s01aq02).
  - Filtre consentement s01aq17==1 en tête.
  - Sortie : $dataout/rejets_global.dta (wide) + rejets_global_long.dta.

 Règles couvertes :
    RG01  BLQ   Capital total = Σ composantes
    RG02  BLQ   Total dépôts = Σ rubriques
    RG03  BLQ   Clients par catégorie : total ligne = H + F (roster)
    RG04  BLQ   EME : exclusifs + non exclusifs = total (roster)
    RG20  IMP   Effectif ≤ 10 000 (roster)
    RG21  IMP   Préfixe téléphone sénégalais valide
    RG41  IMP   Type institution ↔ sections attendues
    RG60  BLQ   Banque/IMF avec 0 dépôt
    RG61  IMP   Capital déclaré sans répartition
    RG62  BLQ   Personnel : total = H + F (roster)
    RG63  BLQ   Nombre de régions ≤ 14
    RG65  BLQ   Doublons nom / sigle institution
======================================================================*/

/*---------------------------------------------------------------------
  PARTIE 1 — Règles sur le fichier principal OffreServiceFinSN2.dta
---------------------------------------------------------------------*/

use "$datain/OffreServiceFinSN2.dta", clear

// Enrichir avec responsible/supervisor via interview__diagnostics
merge 1:1 interview__key using "$datain/interview__diagnostics.dta", ///
    keepusing(responsible supervisor)
keep if _merge == 3 | _merge == 1
cap drop _merge

// Filtrer sur consentement (tous les 113 l'ont, mais garde la règle)
keep if s01aq17 == 1

// Variables d'identification gardées
tempvar _ord
gen `_ord' = _n

*===== RG01 — Capital total = Σ composantes ==========================
gen __somme_cap = s01aq26b + s01aq26c + s01aq26d + s01aq26e
gen rejet01 = !missing(s01aq26a) & abs(s01aq26a - __somme_cap) > 1
gen obs01 = ""
replace obs01 = "[RG01] Capital total " + string(s01aq26a, "%15.0fc") ///
    + " FCFA ≠ somme composantes " + string(__somme_cap, "%15.0fc") ///
    + " FCFA pour " + s01aq02 + "." if rejet01 == 1
drop __somme_cap

*===== RG02 — Total dépôts = Σ rubriques =============================
gen __somme_dep = s02aq02_1a + s02aq02_1b + s02aq02_1c + s02aq02_1d + s02aq02_1e
gen rejet02 = !missing(s02aq02_1f) & abs(s02aq02_1f - __somme_dep) > 1
gen obs02 = ""
replace obs02 = "[RG02] Total dépôts " + string(s02aq02_1f, "%15.0fc") ///
    + " FCFA ≠ somme rubriques " + string(__somme_dep, "%15.0fc") ///
    + " FCFA pour " + s01aq02 + "." if rejet02 == 1
drop __somme_dep

*===== RG21 — Préfixe téléphone sénégalais ===========================
gen __pref = floor(s01aq06 / 10000000) if !missing(s01aq06)
gen rejet21 = !missing(__pref) & !inlist(__pref, 33, 70, 75, 76, 77, 78, 79, 88, 30, 36) & __pref != 99
gen obs21 = ""
replace obs21 = "[RG21] Préfixe téléphone " + string(__pref, "%02.0f") ///
    + " non sénégalais pour " + s01aq02 + "." if rejet21 == 1
drop __pref

*===== RG60 — Banque/IMF avec 0 dépôt ================================
gen rejet60 = inlist(s01aq01, 1, 2) & (missing(s02aq02_1f) | s02aq02_1f == 0)
gen obs60 = ""
replace obs60 = "[RG60] " + cond(s01aq01==1, "Banque", "IMF") ///
    + " « " + s01aq02 + " » déclarant " ///
    + cond(missing(s02aq02_1f), "aucun", "0") + " dépôt. Très peu probable." if rejet60 == 1

*===== RG61 — Capital déclaré sans répartition =======================
gen rejet61 = !missing(s01aq26a) & ///
    (missing(s01aq26b) | s01aq26b == 0) & ///
    (missing(s01aq26c) | s01aq26c == 0) & ///
    (missing(s01aq26d) | s01aq26d == 0) & ///
    (missing(s01aq26e) | s01aq26e == 0)
gen obs61 = ""
replace obs61 = "[RG61] Capital total " + string(s01aq26a, "%15.0fc") ///
    + " FCFA renseigné mais toutes les composantes vides pour " + s01aq02 + "." if rejet61 == 1

*===== RG63 — Nombre de régions > 14 =================================
gen rejet63 = !missing(s01aq08) & s01aq08 > 14
gen obs63 = ""
replace obs63 = "[RG63] Nombre de régions d'intervention (" + string(s01aq08) ///
    + ") > 14 pour " + s01aq02 + "." if rejet63 == 1

*===== RG65 — Doublons nom / sigle ====================================
preserve
keep interview__key s01aq02
gen _nom_norm = upper(strtrim(s01aq02))
drop if missing(_nom_norm) | _nom_norm == ""
bys _nom_norm: gen _occ = _N
keep if _occ > 1
keep interview__key _occ
rename _occ occ_nom
tempfile dbl_nom
save `dbl_nom'
restore
merge 1:1 interview__key using `dbl_nom', keep(master match)
gen rejet65a = _merge == 3
gen obs65a = ""
replace obs65a = "[RG65] Doublon nom : « " + s01aq02 + " » apparaît " ///
    + string(occ_nom) + " fois dans la base." if rejet65a == 1
drop _merge occ_nom

preserve
keep interview__key s01aq03
gen _sig_norm = upper(strtrim(s01aq03))
drop if missing(_sig_norm) | _sig_norm == ""
bys _sig_norm: gen _occ = _N
keep if _occ > 1
keep interview__key _occ
rename _occ occ_sig
tempfile dbl_sig
save `dbl_sig'
restore
merge 1:1 interview__key using `dbl_sig', keep(master match)
gen rejet65b = _merge == 3
gen obs65b = ""
replace obs65b = "[RG65] Doublon sigle : « " + s01aq03 + " » apparaît " ///
    + string(occ_sig) + " fois." if rejet65b == 1
drop _merge occ_sig

*===== RG41 — Cohérence type institution ↔ sections ==================
// Banque attend section II.A dépôts
gen rejet41a = s01aq01 == 1 & missing(s02aq02_1f)
gen obs41a = ""
replace obs41a = "[RG41] Banque « " + s01aq02 + " » sans donnée section II.A (dépôts)." if rejet41a == 1

// IMF attend section II.A + s06
gen rejet41b = s01aq01 == 2 & (missing(s02aq02_1f) | missing(s06q02))
gen obs41b = ""
replace obs41b = "[RG41] IMF « " + s01aq02 + "» : section II.A ou VI incomplète." if rejet41b == 1

/*---------------------------------------------------------------------
  SAUVEGARDE wide sur fichier principal
---------------------------------------------------------------------*/

sort `_ord'
keep interview__key interview__id responsible supervisor s01aq01 s01aq02 s01aq03 ///
     rejet01 obs01 rejet02 obs02 rejet21 obs21 rejet60 obs60 rejet61 obs61 ///
     rejet63 obs63 rejet65a obs65a rejet65b obs65b rejet41a obs41a rejet41b obs41b
save "$dataout/rejets_main.dta", replace


/*---------------------------------------------------------------------
  PARTIE 2 — Règles sur rosters
---------------------------------------------------------------------*/

*===== RG62 — Personnel : ac = aa + ab (roster s01aq27a) =============
use "$datain/s01aq27a.dta", clear
merge m:1 interview__key using "$datain/OffreServiceFinSN2.dta", ///
    keepusing(s01aq01 s01aq02)
keep if _merge == 3
cap drop _merge
merge m:1 interview__key using "$datain/interview__diagnostics.dta", ///
    keepusing(responsible supervisor)
cap drop _merge

gen rejet62 = !missing(s01aq27ac) & (s01aq27aa + s01aq27ab) != s01aq27ac ///
    & !(missing(s01aq27aa) & missing(s01aq27ab))
gen obs62 = ""
replace obs62 = "[RG62] Personnel cat." + string(s01aq27a__id) ///
    + " : total " + string(s01aq27ac) ///
    + " ≠ H(" + string(s01aq27aa) + ") + F(" + string(s01aq27ab) + ") pour " ///
    + s01aq02 + "." if rejet62 == 1

*===== RG20 — Effectif ≤ 10 000 =======================================
gen rejet20 = (!missing(s01aq27aa) & s01aq27aa > 10000) ///
           | (!missing(s01aq27ab) & s01aq27ab > 10000) ///
           | (!missing(s01aq27ac) & s01aq27ac > 10000)
gen obs20 = ""
replace obs20 = "[RG20] Effectif > 10 000 cat." + string(s01aq27a__id) ///
    + " pour " + s01aq02 + " (aa=" + string(s01aq27aa) ///
    + ", ab=" + string(s01aq27ab) + ", ac=" + string(s01aq27ac) + ")." if rejet20 == 1

keep interview__key s01aq27a__id responsible supervisor s01aq01 s01aq02 ///
     rejet62 obs62 rejet20 obs20
save "$dataout/rejets_s01aq27a.dta", replace


*===== RG04 — EME (roster s04cq02) ====================================
use "$datain/s04cq02.dta", clear
merge m:1 interview__key using "$datain/OffreServiceFinSN2.dta", ///
    keepusing(s01aq01 s01aq02)
keep if _merge == 3
cap drop _merge
merge m:1 interview__key using "$datain/interview__diagnostics.dta", ///
    keepusing(responsible supervisor)
cap drop _merge

gen rejet04 = !missing(s04cq02c) & (s04cq02a + s04cq02b) != s04cq02c
gen obs04 = ""
replace obs04 = "[RG04] EME : total " + string(s04cq02c) ///
    + " ≠ exclusifs(" + string(s04cq02a) + ") + non exclusifs(" + string(s04cq02b) ///
    + ") pour " + s01aq02 + "." if rejet04 == 1

keep interview__key s04cq02__id responsible supervisor s01aq01 s01aq02 rejet04 obs04
save "$dataout/rejets_s04cq02.dta", replace


*===== RG03 — Catégories clients (roster) =============================
use "$datain/categoriesClients.dta", clear
merge m:1 interview__key using "$datain/OffreServiceFinSN2.dta", ///
    keepusing(s01aq01 s01aq02)
keep if _merge == 3
cap drop _merge
merge m:1 interview__key using "$datain/interview__diagnostics.dta", ///
    keepusing(responsible supervisor)
cap drop _merge

gen rejet03 = !missing(s01bq03ca) & ///
    !(missing(s01bq03aa) & missing(s01bq03ba)) & ///
    (s01bq03aa + s01bq03ba) != s01bq03ca
gen obs03 = ""
replace obs03 = "[RG03] Clients cat." + string(categoriesClients__id) ///
    + " : total " + string(s01bq03ca) ///
    + " ≠ H(" + string(s01bq03aa) + ") + F(" + string(s01bq03ba) + ") pour " ///
    + s01aq02 + "." if rejet03 == 1

keep interview__key categoriesClients__id responsible supervisor s01aq01 s01aq02 ///
     rejet03 obs03
save "$dataout/rejets_categoriesClients.dta", replace

display as result "✓ 10_rejet_global.do terminé — voir $dataout/rejets_*.dta"
