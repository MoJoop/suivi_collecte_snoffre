/*=============================================================================
PROGRAMME : analyse_donnees.do
OBJET     : Analyses descriptives produisant les tableaux du rapport
            "RAPPORT PAR TYPE DE FOURNISSEURS DE SERVICES FINANCIERS"
            (cf. docs/RAPPORT PAR TYPE DE FOURNISSEURS_LES BANQUES.docx)

STRUCTURE :
   I.    ECOSYSTEME ET OFFRE DE SERVICES FINANCIERS
         I.1  Types et nombre d'institutions
         I.2  Reseaux de distribution (points d'acces, geographie, comptes)
         I.3  Produits et services bancaires (epargne / credit / paiements)
   II.   ACCES PAR LES MENAGES ET LES PME
         II.1 Niveau de proximite / penetration / accessibilite
   III.  UTILISATION DES SERVICES FINANCIERS
         III.1 Comptes / bancarisation / epargne / credit / digital
   IV.   QUALITE DES SERVICES OFFERTS
         IV.1 Portefeuille (PAR, creances saines, irrecouvrables)
   V.    BARRIERES ET RECOMMANDATIONS

USAGE     : do "$workdir/do/analyse_donnees.do"
            (executer apres do_v29_04_26.do, qui a genere les bases dans
             $DonneesNettoyees + Base_Offre_merge.dta)

PRE-REQUIS:
   - $DonneesNettoyees/${fichPrinc}.dta          (fichier principal apure)
   - $DonneesNettoyees/Base_Offre_merge.dta      (cumul reshap_global.do)
   - $DonneesNettoyees/<roster>.dta              (rosters apures)
   - $Outputs/                                    (cible exports Excel)

TYPES D'INSTITUTIONS (s01aq01) :
   1=Banque  2=IMF  3=Poste  4=Tresor  5=Assurance  6=EME
   7=Intervenants AMF  8=Fonds garantie  9=Credit-bail
   10=Fonds nationaux  11=Caisse retraites  12=Capital-risque
=============================================================================*/

capture log close
log using "$workdir/Log/Analyse_Donnees.log", replace text


/*=============================================================================
I. ECOSYSTEME ET OFFRE DE SERVICES FINANCIERS
=============================================================================*/

/*-----------------------------------------------------------------------------
I.1 Types et nombre d'etablissements de credit / IF a caractere bancaire
-----------------------------------------------------------------------------*/
use "$DonneesNettoyees/${fichPrinc}.dta", clear
di as result _newline "===== I.1 Types et nombre d'institutions ====="
tab s01aq01, mi sort

* Filtrer Banques + EFCB (s01aq01 ∈ {1, 9})
preserve
    keep if inlist(s01aq01, 1, 9)
    di as txt _newline "Banques + EFCB (s01aq01 in {1,9}) :"
    tab s01aq02 s01aq01, mi
    contract s01aq02 s01aq01, freq(n_inst)
    export excel using "$Outputs/I1_Types_Institutions.xlsx", ///
        sheet("Banques_EFCB") sheetreplace firstrow(varlabels)
restore


/*-----------------------------------------------------------------------------
I.2 Reseaux de distribution
-----------------------------------------------------------------------------*/

* I.2.1 Nombre de points d'acces par type d'institution (issu de Base_Offre_merge)
capture confirm file "$DonneesNettoyees/Base_Offre_merge.dta"
if _rc == 0 {
    use "$DonneesNettoyees/Base_Offre_merge.dta", clear

    di as result _newline "===== I.2.1 Points d'acces par institution ====="
    * Indicateurs synthetiques generes par reshap_global.do
    capture confirm variable nb_agences_total
    if _rc == 0 {
        tabstat nb_agences_total nb_points_cash_total nb_caisses_total ///
                nb_gab_total nb_tpe_total, ///
            by(s01aq01) stat(N mean p50 sum) format($FMT_FCFA) nototal
    }

    * Detail par region : utiliser le pattern s01bq01<lettre><region>
    di as txt _newline "Nombre d'agences par region (col 1=Dakar, 14=Sedhiou) :"
    capture confirm variable s01bq01b1
    if _rc == 0 {
        tabstat s01bq01b1-s01bq01b14 if inlist(s01aq01, 1, 9), ///
            by(s01aq01) stat(sum) format($FMT_FCFA) nototal
    }

    * I.2.3 Repartition des nombres de comptes et de clients (Banques + EFCB)
    di as result _newline "===== I.2.3 Comptes et clients (Banques + EFCB) ====="
    capture confirm variable client_particulier
    if _rc == 0 {
        tabstat client_particulier client_pme client_pme_producteur ///
                client_grande_entreprise client_autres ///
            if inlist(s01aq01, 1, 9), ///
            by(s01aq01) stat(sum mean) format($FMT_FCFA) nototal
    }
    capture confirm variable nbr_compte_particulier
    if _rc == 0 {
        tabstat nbr_compte_particulier nbr_compte_pme ///
                nbr_compte_pme_producteur nbr_compte_grande_entreprise ///
            if inlist(s01aq01, 1, 9), ///
            by(s01aq01) stat(sum mean) format($FMT_FCFA) nototal
    }
}


/*-----------------------------------------------------------------------------
I.3 Produits et services financiers — Epargne / Credit / Paiements
-----------------------------------------------------------------------------*/

/*===== I.3.1 Types de produits d'epargne (typesProdDepots) =====*/
use "$DonneesNettoyees/typesProdDepots.dta", clear
capture drop _merge
merge m:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", ///
    keepusing(s01aq01 s01aq02 s01aq03) keep(3) nogen
keep if inlist(s01aq01, 1, 2, 3, 4, 9)

di as result _newline "===== I.3.1 Frequence des produits de depot ====="
* 1=DAV, 2=DAT, 3=DepGar, 4=PortefElec, 5=Epargne
tab typesProdDepots__id s01aq01, mi col

di as result _newline "===== I.3.1 Duree des produits de depot (s02aq01_2a) ====="
* 1=0-12mois, 2=12-24mois, 3=24-60mois, 4=>5ans
tab s02aq01_2a typesProdDepots__id, mi col

di as result _newline "===== I.3.1 Taux moyen de remuneration (s02aq01_2b) en % ====="
tabstat s02aq01_2b, by(typesProdDepots__id) stat(N min p25 mean sd p75 max) ///
    format($FMT_PCT) nototal

* I.3.2 Taux par segment de marche (Particuliers / PME / GE / Autres)
di as result _newline "===== I.3.2 Taux annuels par segment (s02aq01_3a..3d) ====="
foreach seg in 3a 3b 3c 3d {
    if "`seg'" == "3a" local seglabel "Particuliers"
    if "`seg'" == "3b" local seglabel "PME"
    if "`seg'" == "3c" local seglabel "Grandes Entreprises"
    if "`seg'" == "3d" local seglabel "Autres"
    di as txt _newline "  -- Segment : `seglabel'"
    tabstat s02aq01_`seg', by(typesProdDepots__id) ///
        stat(mean p50) format($FMT_PCT) nototal
}

/*===== I.3.3 Difficultes mobilisation epargne (s02aq02_2 et al.) =====*/
capture confirm file "$DonneesNettoyees/s02aq02_2.dta"
if _rc == 0 {
    use "$DonneesNettoyees/s02aq02_2.dta", clear
    capture drop _merge
    merge m:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", ///
        keepusing(s01aq01) keep(3) nogen
    keep if inlist(s01aq01, 1, 2, 3, 4, 9)
    di as result _newline "===== I.3.3 Difficultes mobilisation depots ====="
    tab s02aq02_2__id, mi
}

/*===== I.3.4 Offre de credit : volumes par secteur (s02aq03_9_R) =====*/
use "$DonneesNettoyees/s02aq03_9_R.dta", clear
capture drop _merge
merge m:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", ///
    keepusing(s01aq01 s01aq02) keep(3) nogen
keep if inlist(s01aq01, 1, 2, 3, 4, 9)

di as result _newline "===== I.3.4 Encours credit par secteur d'activite (FCFA) ====="
* Filtrer la modalite 99 (TOTAL pre-calcule)
preserve
    keep if s02aq03_9_R__id != 99 & !missing(s02aq03_9_R__id)
    tabstat s02aq03_9a s02aq03_9b, ///
        by(s02aq03_9_R__id) stat(N sum mean) format($FMT_FCFA) nototal
restore

* Export Excel par secteur
preserve
    keep if s02aq03_9_R__id != 99 & inlist(s01aq01, 1, 9)
    collapse (sum) s02aq03_9a s02aq03_9b, ///
        by(s02aq03_9_R__id s01aq01)
    rename s02aq03_9a Encours_2023
    rename s02aq03_9b Encours_2024
    label var s02aq03_9_R__id "Secteur d'activite"
    label var Encours_2023 "Encours 2023 (FCFA)"
    label var Encours_2024 "Encours 2024 (FCFA)"
    capture export excel using "$Outputs/I3_Credit_Secteurs.xlsx", ///
        sheet("Banques_EFCB") sheetreplace firstrow(varlabels)
restore

/*===== I.3.5 Taux d'interet credit par segment (s02aq03_01) =====*/
use "$DonneesNettoyees/s02aq03_01.dta", clear
capture drop _merge
merge m:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", ///
    keepusing(s01aq01) keep(3) nogen
keep if inlist(s01aq01, 1, 2, 3, 4, 9)

di as result _newline "===== I.3.5 Taux d'interet par segment de clientele ====="
* s02aq03_01__id : segments client (1=Particuliers, 2=PME, ...)
* s02aq03_01a/b  : taux nominal / TEG moyens
tabstat s02aq03_01a s02aq03_01b, by(s02aq03_01__id) ///
    stat(N mean p50) format($FMT_PCT) nototal


/*=============================================================================
II. ACCES PAR LES MENAGES ET LES PME
=============================================================================*/

/*-----------------------------------------------------------------------------
II.1 Niveau de proximite / penetration / accessibilite
-----------------------------------------------------------------------------*/

* Indicateur : densite de points d'acces / 10 000 adultes
di as result _newline "===== II.1 Densite des points d'acces ====="
capture confirm file "$DonneesNettoyees/Base_Offre_merge.dta"
if _rc == 0 {
    use "$DonneesNettoyees/Base_Offre_merge.dta", clear
    capture confirm variable nb_agences_total
    if _rc == 0 {
        gen densite_agences_10kAdultes = ///
            nb_agences_total / ($popAdultes / 10000)
        format densite_agences_10kAdultes %8.2f
        label var densite_agences_10kAdultes ///
            "Agences pour 10 000 adultes"
        tabstat densite_agences_10kAdultes if inlist(s01aq01, 1, 9), ///
            by(s01aq01) stat(sum mean) format(%8.2f) nototal
    }
}

/*===== II.2 Acces par les PME — niveau d'acces au credit =====*/
* s02aq05* : facilite acces crédit pour les PME (cf. questionnaire)
capture confirm file "$DonneesNettoyees/${fichPrinc}.dta"
if _rc == 0 {
    use "$DonneesNettoyees/${fichPrinc}.dta", clear
    di as result _newline "===== II.2 Acces credit PME ====="
    * Indicateur 1 (deja calcule en IV du do principal) :
    *   PME contraints de fournir des garanties pour tout pret
    capture confirm variable s02aq05bb__10
    if _rc == 0 {
        gen byte garantie_obligatoire = inlist(s02aq05bb__10, 1, 2, 3)
        tab garantie_obligatoire s01aq01, col mi
    }
}


/*=============================================================================
III. UTILISATION DES SERVICES FINANCIERS
=============================================================================*/

/*-----------------------------------------------------------------------------
III.1 Utilisation des comptes de depots (categoriesComptes)
-----------------------------------------------------------------------------*/
use "$DonneesNettoyees/categoriesComptes.dta", clear
capture drop _merge
merge m:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", ///
    keepusing(s01aq01) keep(3) nogen
keep if inlist(s01aq01, 1, 2, 3, 4, 9)
* Filtrer total 99
keep if categoriesComptes__id != 99 & !missing(categoriesComptes__id)

di as result _newline "===== III.1 Comptes de depot par categorie de clients ====="
* 1=Particuliers, 2=PME, 3=PME Producteurs, 4=Gdes Entreprises, 5=Autres
tabstat s01bq03ab s01bq03bb s01bq03cb, ///
    by(categoriesComptes__id) stat(sum mean) format($FMT_FCFA) nototal

/*===== III.2 Utilisation des produits digitaux et repartition par canal =====*/
* (s02bq01a/b/c, s02bq02, s02bq03 — paiements digitaux)
foreach roster in s02bq01a s02bq01b s02bq01c s02bq02 s02bq03 {
    capture confirm file "$DonneesNettoyees/`roster'.dta"
    if _rc == 0 {
        use "$DonneesNettoyees/`roster'.dta", clear
        capture drop _merge
        merge m:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", ///
            keepusing(s01aq01) keep(3) nogen
        keep if inlist(s01aq01, 1, 2, 3, 4, 9)

        di as txt _newline "  -- `roster' --"
        capture {
            qui ds, has(type numeric)
            local numvars `r(varlist)'
            local numvars : list numvars - "interview__key s01aq01"
            local numvars : subinstr local numvars "`roster'__id" "", word
            tabstat `numvars', by(`roster'__id) stat(sum) ///
                format($FMT_FCFA) nototal
        }
    }
}

/*===== III.3 Volume des transferts par corridor (s07aq01b/c/d) =====*/
di as result _newline "===== III.3 Volume des transferts (Recus + Envoyes) ====="
local i 0
foreach src in s07aq01b s07aq01c s07aq01d {
    local ++i
    if `i' == 1 local corridor "National"
    if `i' == 2 local corridor "UEMOA"
    if `i' == 3 local corridor "RDM"

    use "$DonneesNettoyees/`src'.dta", clear
    capture drop _merge
    merge m:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", ///
        keepusing(s01aq01) keep(3) nogen
    keep if `src'__id == 99
    duplicates drop interview__key, force
    keep if inlist(s01aq01, 1, 2, 3, 4, 6, 9)

    di as txt _newline "  Corridor : `corridor'"
    rename `src'a Recus
    rename `src'b Envoyes
    gen Volume_Total = Recus + Envoyes
    fmt_fcfa Recus Envoyes Volume_Total
    tabstat Recus Envoyes Volume_Total, by(s01aq01) ///
        stat(N sum mean) format($FMT_FCFA) nototal
}


/*=============================================================================
IV. QUALITE DES SERVICES OFFERTS — Portefeuille (creances)
=============================================================================*/

/*-----------------------------------------------------------------------------
IV.1 Qualite du portefeuille — par age (s05bq01_4a/b)
                              — par region (s05bq01_5a_R/5b_R)
-----------------------------------------------------------------------------*/
foreach roster in s05bq01_4a s05bq01_4b s05bq01_5a_R s05bq01_5b_R {
    capture confirm file "$DonneesNettoyees/`roster'.dta"
    if _rc == 0 {
        use "$DonneesNettoyees/`roster'.dta", clear
        capture drop _merge
        merge m:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", ///
            keepusing(s01aq01) keep(3) nogen
        keep if inlist(s01aq01, 1, 2, 3, 4, 9)

        di as result _newline "===== IV.1 Qualite portefeuille `roster' ====="
        * Variables typiques : *aa = Saines, *ab = En souffrance, *ac = Irrecouvrables
        * Pour _R : *ba/bb/bc (par region)
        capture {
            qui ds, has(type numeric)
            local numvars `r(varlist)'
            local numvars : list numvars - "interview__key s01aq01"
            local numvars : subinstr local numvars "`roster'__id" "", word
            tabstat `numvars', by(`roster'__id) stat(N sum mean p50) ///
                format($FMT_FCFA) nototal
        }
    }
}

/*-----------------------------------------------------------------------------
IV.2 Indicateur PAR (Portefeuille a Risque) — derive
-----------------------------------------------------------------------------*/
* PAR > 30j / portefeuille total = s05bq01_5aa / (s05bq01_5aa + s05bq01_5ba)
* (formule indicative — a calibrer selon definition retenue)


/*=============================================================================
V. BARRIERES ET RECOMMANDATIONS
=============================================================================*/

/*-----------------------------------------------------------------------------
V.1 Difficultes / barrieres declarees par les institutions
-----------------------------------------------------------------------------*/
* Variables dichotomiques recensees dans le questionnaire :
*   - difficultes mobilisation depots (s02aq02*)
*   - barrieres digitalisation (s04*)
*   - rejet de la clientele (s02cq02*)
use "$DonneesNettoyees/${fichPrinc}.dta", clear
di as result _newline "===== V.1 Barrieres declarees ====="
foreach v of varlist s02aq02_1 s02aq03_2 {
    capture confirm variable `v'
    if _rc == 0 {
        di as txt "  -- `v' :  " `: variable label `v''
        tab `v', mi
    }
}


/*=============================================================================
VI. EXPORTS DE SYNTHESE — par type d'institution
=============================================================================*/

* Tableau de bord : 1 ligne par institution avec les indicateurs cles
capture confirm file "$DonneesNettoyees/Base_Offre_merge.dta"
if _rc == 0 {
    use "$DonneesNettoyees/Base_Offre_merge.dta", clear
    keep if inlist(s01aq01, 1, 2, 3, 4, 9)

    * Selectionner les indicateurs cles s'ils existent
    local ind_keep "interview__key s01aq01 s01aq02 s01aq03"
    foreach v in nb_agences_total nb_points_cash_total nb_gab_total ///
                 client_particulier client_pme client_grande_entreprise ///
                 nbr_compte_particulier nbr_compte_pme {
        capture confirm variable `v'
        if _rc == 0 local ind_keep "`ind_keep' `v'"
    }
    keep `ind_keep'
    capture export excel using "$Outputs/Synthese_Banques_EFCB.xlsx", ///
        sheet("Synthese") sheetreplace firstrow(varlabels)
}


/*=============================================================================
FIN
=============================================================================*/
di as result _newline "===== analyse_donnees.do : termine ====="
di as result "  Sorties Excel : $Outputs/"
di as result "  Log           : $Log/Analyse_Donnees.log"

capture log close
