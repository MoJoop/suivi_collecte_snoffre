/*=== I. PRESENTATION GENERALE ===*/

*--- Reshape s01aq27a ---
clear
use "$DonneesNettoyees/s01aq27a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s01aq27a__id)
keep interview__key s01aq27a__id s01aq27aa s01aq27ab s01aq27ac
reshape wide s01aq27aa s01aq27ab s01aq27ac, i(interview__key) j(s01aq27a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s01aq27aa* s01aq27ab* s01aq27ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s01aq27a_merge.dta", replace


*--- Reshape categoriesClients ---
clear
use "$DonneesNettoyees/categoriesClients.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(categoriesClients__id)
keep interview__key categoriesClients__id s01bq03aa s01bq03ba s01bq03ca
reshape wide s01bq03aa s01bq03ba s01bq03ca, i(interview__key) j(categoriesClients__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s01bq03aa* s01bq03ba* s01bq03ca*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_categoriesClients_merge.dta", replace

*--- Reshape categoriesComptes ---
clear
use "$DonneesNettoyees/categoriesComptes.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(categoriesComptes__id)
keep interview__key categoriesComptes__id s01bq03ab s01bq03bb s01bq03cb
reshape wide s01bq03ab s01bq03bb s01bq03cb, i(interview__key) j(categoriesComptes__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s01bq03ab* s01bq03bb* s01bq03cb*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_categoriesComptes_merge.dta", replace

*--- Reshape s01bq04 ---
clear
use "$DonneesNettoyees/s01bq04.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s01bq04__id)
keep interview__key s01bq04__id s01bq04aa s01bq04ab s01bq04ac s01bq04ad s01bq04ae s01bq04af  s01bq04ba s01bq04bb s01bq04bc s01bq04bd s01bq04be s01bq04bf  s01bq04ca s01bq04cb s01bq04cc s01bq04cd s01bq04ce s01bq04cf  s01bq04cg
reshape wide s01bq04aa s01bq04ab s01bq04ac s01bq04ad s01bq04ae s01bq04af ///
    s01bq04ba s01bq04bb s01bq04bc s01bq04bd s01bq04be s01bq04bf ///
    s01bq04ca s01bq04cb s01bq04cc s01bq04cd s01bq04ce s01bq04cf ///
    s01bq04cg, i(interview__key) j(s01bq04__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s01bq04aa* s01bq04ab* s01bq04ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s01bq04_merge.dta", replace

/*=== II. BANQUES-IMF-POSTE-TRESORS ===*/

*--- Reshape typesProdDepots ---
clear
use "$DonneesNettoyees/typesProdDepots.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(typesProdDepots__id)
keep interview__key typesProdDepots__id s02aq01_2a s02aq01_2b s02aq01_3a s02aq01_3b s02aq01_3c s02aq01_3d
reshape wide s02aq01_2a s02aq01_2b s02aq01_3a s02aq01_3b s02aq01_3c s02aq01_3d, i(interview__key) j(typesProdDepots__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02aq01_2a* s02aq01_2b* s02aq01_3a*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_typesProdDepots_merge.dta", replace

*--- Reshape s02aq02_2 ---
clear
use "$DonneesNettoyees/s02aq02_2.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02aq02_2__id)
keep interview__key s02aq02_2__id s02aq02_2a s02aq02_2b s02aq02_2c s02aq02_2d s02aq02_2e
reshape wide s02aq02_2a s02aq02_2b s02aq02_2c s02aq02_2d s02aq02_2e, i(interview__key) j(s02aq02_2__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02aq02_2a* s02aq02_2b* s02aq02_2c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02aq02_2_merge.dta", replace

*--- Reshape s02aq03_01 ---
clear
use "$DonneesNettoyees/s02aq03_01.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02aq03_01__id)
keep interview__key s02aq03_01__id s02aq03_01a s02aq03_01b
reshape wide s02aq03_01a s02aq03_01b, i(interview__key) j(s02aq03_01__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02aq03_01a* s02aq03_01b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02aq03_01_merge.dta", replace

*--- Reshape s02aq03_9_R ---
clear
use "$DonneesNettoyees/s02aq03_9_R.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02aq03_9_R__id)
keep interview__key s02aq03_9_R__id s02aq03_9a s02aq03_9b
reshape wide s02aq03_9a s02aq03_9b, i(interview__key) j(s02aq03_9_R__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02aq03_9a* s02aq03_9b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02aq03_9_R_merge.dta", replace

*--- Reshape s02bq01a ---
clear
use "$DonneesNettoyees/s02bq01a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq01a__id)
keep interview__key s02bq01a__id s02bq01aa s02bq01ab
reshape wide s02bq01aa s02bq01ab, i(interview__key) j(s02bq01a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02bq01aa* s02bq01ab*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02bq01a_merge.dta", replace

*--- Reshape s02bq01b ---
clear
use "$DonneesNettoyees/s02bq01b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq01b__id)
keep interview__key s02bq01b__id s02bq01ba s02bq01bb
reshape wide s02bq01ba s02bq01bb, i(interview__key) j(s02bq01b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02bq01ba* s02bq01bb*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02bq01b_merge.dta", replace

*--- Reshape s02bq01c ---
clear
use "$DonneesNettoyees/s02bq01c.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq01c__id)
keep interview__key s02bq01c__id s02bq01ca s02bq01cb
reshape wide s02bq01ca s02bq01cb, i(interview__key) j(s02bq01c__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02bq01ca* s02bq01cb*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02bq01c_merge.dta", replace

*--- Reshape s02bq02 ---
clear
use "$DonneesNettoyees/s02bq02.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq02__id)
keep interview__key s02bq02__id s02bq02a s02bq02b
reshape wide s02bq02a s02bq02b, i(interview__key) j(s02bq02__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02bq02a* s02bq02b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02bq02_merge.dta", replace

*--- Reshape s02bq03 ---
clear
use "$DonneesNettoyees/s02bq03.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq03__id)
keep interview__key s02bq03__id s02bq03a s02bq03b
reshape wide s02bq03a s02bq03b, i(interview__key) j(s02bq03__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02bq03a* s02bq03b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02bq03_merge.dta", replace

*--- Reshape s02bq04a ---
clear
use "$DonneesNettoyees/s02bq04a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq04a__id)
keep interview__key s02bq04a__id s02bq04aa s02bq04ab s02bq04ac s02bq04ad
reshape wide s02bq04aa s02bq04ab s02bq04ac s02bq04ad, i(interview__key) j(s02bq04a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02bq04aa* s02bq04ab* s02bq04ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02bq04a_merge.dta", replace

*--- Reshape s02bq04b ---
clear
use "$DonneesNettoyees/s02bq04b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq04b__id)
keep interview__key s02bq04b__id s02bq04ba s02bq04bb s02bq04bc s02bq04bd
reshape wide s02bq04ba s02bq04bb s02bq04bc s02bq04bd, i(interview__key) j(s02bq04b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02bq04ba* s02bq04bb* s02bq04bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02bq04b_merge.dta", replace

*--- Reshape s02bq04c ---
clear
use "$DonneesNettoyees/s02bq04c.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq04c__id)
keep interview__key s02bq04c__id s02bq04ca s02bq04cb s02bq04cc s02bq04cd
reshape wide s02bq04ca s02bq04cb s02bq04cc s02bq04cd, i(interview__key) j(s02bq04c__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02bq04ca* s02bq04cb* s02bq04cc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02bq04c_merge.dta", replace

*--- Reshape s02bq04d ---
clear
use "$DonneesNettoyees/s02bq04d.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02bq04d__id)
keep interview__key s02bq04d__id s02bq04da s02bq04db s02bq04dc s02bq04dd
reshape wide s02bq04da s02bq04db s02bq04dc s02bq04dd, i(interview__key) j(s02bq04d__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02bq04da* s02bq04db* s02bq04dc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02bq04d_merge.dta", replace

*--- Reshape s02cq01a ---
clear
use "$DonneesNettoyees/s02cq01a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02cq01a__id)
keep interview__key s02cq01a__id s02cq01aa s02cq01ab
reshape wide s02cq01aa s02cq01ab, i(interview__key) j(s02cq01a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02cq01aa* s02cq01ab*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02cq01a_merge.dta", replace

*--- Reshape s02cq01b ---
clear
use "$DonneesNettoyees/s02cq01b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02cq01b__id)
keep interview__key s02cq01b__id s02cq01ba s02cq01bb
reshape wide s02cq01ba s02cq01bb, i(interview__key) j(s02cq01b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02cq01ba* s02cq01bb*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02cq01b_merge.dta", replace

*--- Reshape s02cq01c ---
clear
use "$DonneesNettoyees/s02cq01c.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02cq01c__id)
keep interview__key s02cq01c__id s02cq01ca s02cq01cb
reshape wide s02cq01ca s02cq01cb, i(interview__key) j(s02cq01c__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02cq01ca* s02cq01cb*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02cq01c_merge.dta", replace

*--- Reshape s02cq02a ---
clear
use "$DonneesNettoyees/s02cq02a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02cq02a__id)
keep interview__key s02cq02a__id s02cq02aa s02cq02ab
reshape wide s02cq02aa s02cq02ab, i(interview__key) j(s02cq02a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02cq02aa* s02cq02ab*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02cq02a_merge.dta", replace

*--- Reshape s02cq03a ---
clear
use "$DonneesNettoyees/s02cq03a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02cq03a__id)
keep interview__key s02cq03a__id s02cq03aa s02cq03ab s02cq03ac s02cq03ad
reshape wide s02cq03aa s02cq03ab s02cq03ac s02cq03ad, i(interview__key) j(s02cq03a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02cq03aa* s02cq03ab* s02cq03ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02cq03a_merge.dta", replace

*--- Reshape s02cq03b ---
clear
use "$DonneesNettoyees/s02cq03b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02cq03b__id)
keep interview__key s02cq03b__id s02cq03ba s02cq03bb s02cq03bc s02cq03bd
reshape wide s02cq03ba s02cq03bb s02cq03bc s02cq03bd, i(interview__key) j(s02cq03b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02cq03ba* s02cq03bb* s02cq03bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02cq03b_merge.dta", replace

*--- Reshape s02cq03c ---
clear
use "$DonneesNettoyees/s02cq03c.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02cq03c__id)
keep interview__key s02cq03c__id s02cq03ca s02cq03cb s02cq03cc s02cq03cd
reshape wide s02cq03ca s02cq03cb s02cq03cc s02cq03cd, i(interview__key) j(s02cq03c__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02cq03ca* s02cq03cb* s02cq03cc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02cq03c_merge.dta", replace

*--- Reshape s02cq03d ---
clear
use "$DonneesNettoyees/s02cq03d.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02cq03d__id)
keep interview__key s02cq03d__id s02cq03da s02cq03db s02cq03dc s02cq03dd
reshape wide s02cq03da s02cq03db s02cq03dc s02cq03dd, i(interview__key) j(s02cq03d__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02cq03da* s02cq03db* s02cq03dc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02cq03d_merge.dta", replace

*--- Reshape s02dq05 ---
clear
use "$DonneesNettoyees/s02dq05.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02dq05__id)
keep interview__key s02dq05__id s02dq05a s02dq05b s02dq05c s02dq05d s02dq05e s02dq05f  s02dq05g s02dq05h
reshape wide s02dq05a s02dq05b s02dq05c s02dq05d s02dq05e s02dq05f ///
    s02dq05g s02dq05h, i(interview__key) j(s02dq05__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02dq05a* s02dq05b* s02dq05c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02dq05_merge.dta", replace

*--- Reshape s02dq06a ---
clear
use "$DonneesNettoyees/s02dq06a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s02dq06a__id)
keep interview__key s02dq06a__id s02dq06aa s02dq06ab s02dq06ac s02dq06ad
reshape wide s02dq06aa s02dq06ab s02dq06ac s02dq06ad, i(interview__key) j(s02dq06a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s02dq06aa* s02dq06ab* s02dq06ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s02dq06a_merge.dta", replace

*--- Reshape s04aq06b ---
clear
use "$DonneesNettoyees/s04aq06b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s04aq06b__id)
keep interview__key s04aq06b__id s04aq06ba s04aq06bb s04aq06bc s04aq06bd
reshape wide s04aq06ba s04aq06bb s04aq06bc s04aq06bd, i(interview__key) j(s04aq06b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s04aq06ba* s04aq06bb* s04aq06bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s04aq06b_merge.dta", replace

*--- Reshape s04aq06c ---
clear
use "$DonneesNettoyees/s04aq06c.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s04aq06c__id)
keep interview__key s04aq06c__id s04aq06ca s04aq06cb s04aq06cc s04aq06cd
reshape wide s04aq06ca s04aq06cb s04aq06cc s04aq06cd, i(interview__key) j(s04aq06c__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s04aq06ca* s04aq06cb* s04aq06cc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s04aq06c_merge.dta", replace

/*=== III. ASSURANCES ===*/

*--- Reshape s03aq01_1 ---
clear
use "$DonneesNettoyees/s03aq01_1.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03aq01_1__id)
keep interview__key s03aq01_1__id s03aq01_1a s03aq01_1b s03aq01_1c s03aq01_1d s03aq01_1e s03aq01_1f  s03aq01_1g s03aq01_1h
reshape wide s03aq01_1a s03aq01_1b s03aq01_1c s03aq01_1d s03aq01_1e s03aq01_1f ///
    s03aq01_1g s03aq01_1h, i(interview__key) j(s03aq01_1__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03aq01_1a* s03aq01_1b* s03aq01_1c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03aq01_1_merge.dta", replace

*--- Reshape s03aq03 ---
clear
use "$DonneesNettoyees/s03aq03.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03aq03__id)
keep interview__key s03aq03__id s03aq03a s03aq03b
reshape wide s03aq03a s03aq03b, i(interview__key) j(s03aq03__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03aq03a* s03aq03b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03aq03_merge.dta", replace

*--- Reshape s03aq04 ---
clear
use "$DonneesNettoyees/s03aq04.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03aq04__id)
keep interview__key s03aq04__id s03aq04a s03aq04b s03aq04c s03aq04d s03aq04e s03aq04f  s03aq04g s03aq04h
reshape wide s03aq04a s03aq04b s03aq04c s03aq04d s03aq04e s03aq04f ///
    s03aq04g s03aq04h, i(interview__key) j(s03aq04__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03aq04a* s03aq04b* s03aq04c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03aq04_merge.dta", replace

*--- Reshape s03aq05a ---
clear
use "$DonneesNettoyees/s03aq05a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03aq05a__id)
keep interview__key s03aq05a__id s03aq05aa s03aq05ab s03aq05ac s03aq05ad
reshape wide s03aq05aa s03aq05ab s03aq05ac s03aq05ad, i(interview__key) j(s03aq05a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03aq05aa* s03aq05ab* s03aq05ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03aq05a_merge.dta", replace

*--- Reshape s03aq05b ---
clear
use "$DonneesNettoyees/s03aq05b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03aq05b__id)
keep interview__key s03aq05b__id s03aq05ba s03aq05bb s03aq05bc s03aq05bd
reshape wide s03aq05ba s03aq05bb s03aq05bc s03aq05bd, i(interview__key) j(s03aq05b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03aq05ba* s03aq05bb* s03aq05bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03aq05b_merge.dta", replace

*--- Reshape s03aq05c ---
clear
use "$DonneesNettoyees/s03aq05c.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03aq05c__id)
keep interview__key s03aq05c__id s03aq05ca s03aq05cb s03aq05cc s03aq05cd
reshape wide s03aq05ca s03aq05cb s03aq05cc s03aq05cd, i(interview__key) j(s03aq05c__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03aq05ca* s03aq05cb* s03aq05cc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03aq05c_merge.dta", replace

*--- Reshape s03aq05d ---
clear
use "$DonneesNettoyees/s03aq05d.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03aq05d__id)
keep interview__key s03aq05d__id s03aq05da s03aq05db s03aq05dc s03aq05dd
reshape wide s03aq05da s03aq05db s03aq05dc s03aq05dd, i(interview__key) j(s03aq05d__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03aq05da* s03aq05db* s03aq05dc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03aq05d_merge.dta", replace

*--- Reshape s03cq01a ---
clear
use "$DonneesNettoyees/s03cq01a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03cq01a__id)
keep interview__key s03cq01a__id s03cq01aa
reshape wide s03cq01aa, i(interview__key) j(s03cq01a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03cq01aa*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03cq01a_merge.dta", replace

*--- Reshape s03cq01b ---
clear
use "$DonneesNettoyees/s03cq01b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03cq01b__id)
keep interview__key s03cq01b__id s03cq01ba
reshape wide s03cq01ba, i(interview__key) j(s03cq01b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03cq01ba*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03cq01b_merge.dta", replace

*--- Reshape s03dq01a ---
clear
use "$DonneesNettoyees/s03dq01a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03dq01a__id)
keep interview__key s03dq01a__id s03dq01aa s03dq01ab s03dq01ac
reshape wide s03dq01aa s03dq01ab s03dq01ac, i(interview__key) j(s03dq01a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03dq01aa* s03dq01ab* s03dq01ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03dq01a_merge.dta", replace

*--- Reshape s03dq01b ---
clear
use "$DonneesNettoyees/s03dq01b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03dq01b__id)
keep interview__key s03dq01b__id s03dq01ba s03dq01bb s03dq01bc
reshape wide s03dq01ba s03dq01bb s03dq01bc, i(interview__key) j(s03dq01b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03dq01ba* s03dq01bb* s03dq01bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03dq01b_merge.dta", replace

*--- Reshape s03eq01a ---
clear
use "$DonneesNettoyees/s03eq01a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03eq01a__id)
keep interview__key s03eq01a__id s03dq01ea s03dq01eb s03dq01ec
reshape wide s03dq01ea s03dq01eb s03dq01ec, i(interview__key) j(s03eq01a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03dq01ea* s03dq01eb* s03dq01ec*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03eq01a_merge.dta", replace

*--- Reshape s03eq01b ---
clear
use "$DonneesNettoyees/s03eq01b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s03eq01b__id)
keep interview__key s03eq01b__id s03eq01ba s03eq01bb s03eq01bc
reshape wide s03eq01ba s03eq01bb s03eq01bc, i(interview__key) j(s03eq01b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s03eq01ba* s03eq01bb* s03eq01bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s03eq01b_merge.dta", replace

/*=== IV. EME ===*/

*--- Reshape s04aq01 ---
clear
use "$DonneesNettoyees/s04aq01.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s04aq01__id)
keep interview__key s04aq01__id s04aq01a s04aq01b s04aq01c s04aq01d
reshape wide s04aq01a s04aq01b s04aq01c s04aq01d, i(interview__key) j(s04aq01__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s04aq01a* s04aq01b* s04aq01c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s04aq01_merge.dta", replace

*--- Reshape s04aq02 ---
clear
use "$DonneesNettoyees/s04aq02.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s04aq02__id)
keep interview__key s04aq02__id s04aq02a s04aq02b s04aq02c s04aq02d
reshape wide s04aq02a s04aq02b s04aq02c s04aq02d, i(interview__key) j(s04aq02__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s04aq02a* s04aq02b* s04aq02c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s04aq02_merge.dta", replace

*--- Reshape s04bq01a ---
clear
use "$DonneesNettoyees/s04bq01a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s04bq01a__id)
keep interview__key s04bq01a__id s04bq01aa s04bq01ab s04bq01ac s04bq01ad
reshape wide s04bq01aa s04bq01ab s04bq01ac s04bq01ad, i(interview__key) j(s04bq01a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s04bq01aa* s04bq01ab* s04bq01ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s04bq01a_merge.dta", replace

*--- Reshape s04bq01b ---
clear
use "$DonneesNettoyees/s04bq01b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s04bq01b__id)
keep interview__key s04bq01b__id s04bq01ba s04bq01bb s04bq01bc s04bq01bd
reshape wide s04bq01ba s04bq01bb s04bq01bc s04bq01bd, i(interview__key) j(s04bq01b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s04bq01ba* s04bq01bb* s04bq01bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s04bq01b_merge.dta", replace

*--- Reshape s04cq01 ---
clear
use "$DonneesNettoyees/s04cq01.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s04cq01__id)
keep interview__key s04cq01__id s04cq01a s04cq01b s04cq01c s04cq01d s04cq01e s04cq01f
reshape wide s04cq01a s04cq01b s04cq01c s04cq01d s04cq01e s04cq01f, i(interview__key) j(s04cq01__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s04cq01a* s04cq01b* s04cq01c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s04cq01_merge.dta", replace

*--- Reshape s04cq02 ---
clear
use "$DonneesNettoyees/s04cq02.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s04cq02__id)
keep interview__key s04cq02__id s04cq02a s04cq02b s04cq02c
reshape wide s04cq02a s04cq02b s04cq02c, i(interview__key) j(s04cq02__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s04cq02a* s04cq02b* s04cq02c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s04cq02_merge.dta", replace

/*=== V. QUALITE ===*/

*--- Reshape s05bq01_1a ---
clear
use "$DonneesNettoyees/s05bq01_1a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_1a__id)
keep interview__key s05bq01_1a__id s05bq01_1aa s05bq01_1ab s05bq01_1ac
reshape wide s05bq01_1aa s05bq01_1ab s05bq01_1ac, i(interview__key) j(s05bq01_1a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s05bq01_1aa* s05bq01_1ab* s05bq01_1ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s05bq01_1a_merge.dta", replace

*--- Reshape s05bq01_2a ---
clear
use "$DonneesNettoyees/s05bq01_2a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_2a__id)
keep interview__key s05bq01_2a__id s05bq01_2aa s05bq01_2ab s05bq01_2ac
reshape wide s05bq01_2aa s05bq01_2ab s05bq01_2ac, i(interview__key) j(s05bq01_2a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s05bq01_2aa* s05bq01_2ab* s05bq01_2ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s05bq01_2a_merge.dta", replace

*--- Reshape s05bq01_3a ---
clear
use "$DonneesNettoyees/s05bq01_3a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_3a__id)
keep interview__key s05bq01_3a__id s05bq01_3aa s05bq01_3ab s05bq01_3ac
reshape wide s05bq01_3aa s05bq01_3ab s05bq01_3ac, i(interview__key) j(s05bq01_3a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s05bq01_3aa* s05bq01_3ab* s05bq01_3ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s05bq01_3a_merge.dta", replace

*--- Reshape s05bq01_4a ---
clear
use "$DonneesNettoyees/s05bq01_4a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_4a__id)
keep interview__key s05bq01_4a__id s05bq01_4aa s05bq01_4ab s05bq01_4ac
reshape wide s05bq01_4aa s05bq01_4ab s05bq01_4ac, i(interview__key) j(s05bq01_4a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s05bq01_4aa* s05bq01_4ab* s05bq01_4ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s05bq01_4a_merge.dta", replace

*--- Reshape s05bq01_5a_R ---
clear
use "$DonneesNettoyees/s05bq01_5a_R.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_5a_R__id)
keep interview__key s05bq01_5a_R__id s05bq01_5aa s05bq01_5ab s05bq01_5ac
reshape wide s05bq01_5aa s05bq01_5ab s05bq01_5ac, i(interview__key) j(s05bq01_5a_R__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s05bq01_5aa* s05bq01_5ab* s05bq01_5ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s05bq01_5a_R_merge.dta", replace

*--- Reshape s05bq01_1b ---
clear
use "$DonneesNettoyees/s05bq01_1b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_1b__id)
keep interview__key s05bq01_1b__id s05bq01_1ba s05bq01_1bb s05bq01_1bc
reshape wide s05bq01_1ba s05bq01_1bb s05bq01_1bc, i(interview__key) j(s05bq01_1b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s05bq01_1ba* s05bq01_1bb* s05bq01_1bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s05bq01_1b_merge.dta", replace

*--- Reshape s05bq01_2b ---
clear
use "$DonneesNettoyees/s05bq01_2b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_2b__id)
keep interview__key s05bq01_2b__id s05bq01_2ba s05bq01_2bb s05bq01_2bc
reshape wide s05bq01_2ba s05bq01_2bb s05bq01_2bc, i(interview__key) j(s05bq01_2b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s05bq01_2ba* s05bq01_2bb* s05bq01_2bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s05bq01_2b_merge.dta", replace

*--- Reshape s05bq01_3b ---
clear
use "$DonneesNettoyees/s05bq01_3b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_3b__id)
keep interview__key s05bq01_3b__id s05bq01_3ba s05bq01_3bb s05bq01_3bc
reshape wide s05bq01_3ba s05bq01_3bb s05bq01_3bc, i(interview__key) j(s05bq01_3b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s05bq01_3ba* s05bq01_3bb* s05bq01_3bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s05bq01_3b_merge.dta", replace

*--- Reshape s05bq01_4b ---
clear
use "$DonneesNettoyees/s05bq01_4b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_4b__id)
keep interview__key s05bq01_4b__id s05bq01_4ba s05bq01_4bb s05bq01_4bc
reshape wide s05bq01_4ba s05bq01_4bb s05bq01_4bc, i(interview__key) j(s05bq01_4b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s05bq01_4ba* s05bq01_4bb* s05bq01_4bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s05bq01_4b_merge.dta", replace

*--- Reshape s05bq01_5b_R ---
clear
use "$DonneesNettoyees/s05bq01_5b_R.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05bq01_5b_R__id)
keep interview__key s05bq01_5b_R__id s05bq01_5ba s05bq01_5bb s05bq01_5bc
reshape wide s05bq01_5ba s05bq01_5bb s05bq01_5bc, i(interview__key) j(s05bq01_5b_R__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s05bq01_5ba* s05bq01_5bb* s05bq01_5bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s05bq01_5b_R_merge.dta", replace

*--- Reshape s05cq02_4 ---
clear
use "$DonneesNettoyees/s05cq02_4.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05cq02_4__id)
keep interview__key s05cq02_4__id s05cq02_4a s05cq02_4b s05cq02_4c
reshape wide s05cq02_4a s05cq02_4b s05cq02_4c, i(interview__key) j(s05cq02_4__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s05cq02_4a* s05cq02_4b* s05cq02_4c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s05cq02_4_merge.dta", replace

*--- Reshape s05cq02_5 ---
clear
use "$DonneesNettoyees/s05cq02_5.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s05cq02_5__id)
keep interview__key s05cq02_5__id s05cq02_5a s05cq02_5b s05cq02_5c
reshape wide s05cq02_5a s05cq02_5b s05cq02_5c, i(interview__key) j(s05cq02_5__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s05cq02_5a* s05cq02_5b* s05cq02_5c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s05cq02_5_merge.dta", replace

/*=== VII. TRANSFERTS ===*/

*--- Reshape s07aq01a ---
clear
use "$DonneesNettoyees/s07aq01a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s07aq01a__id)
keep interview__key s07aq01a__id s07aq01aa s07aq01ab s07aq01ac s07aq01ad
reshape wide s07aq01aa s07aq01ab s07aq01ac s07aq01ad, i(interview__key) j(s07aq01a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s07aq01aa* s07aq01ab* s07aq01ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s07aq01a_merge.dta", replace

*--- Reshape s07aq01b ---
clear
use "$DonneesNettoyees/s07aq01b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s07aq01b__id)
keep interview__key s07aq01b__id s07aq01ba s07aq01bb s07aq01bc s07aq01bd
reshape wide s07aq01ba s07aq01bb s07aq01bc s07aq01bd, i(interview__key) j(s07aq01b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s07aq01ba* s07aq01bb* s07aq01bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s07aq01b_merge.dta", replace

*--- Reshape s07aq01c ---
clear
use "$DonneesNettoyees/s07aq01c.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s07aq01c__id)
keep interview__key s07aq01c__id s07aq01ca s07aq01cb s07aq01cc s07aq01cd
reshape wide s07aq01ca s07aq01cb s07aq01cc s07aq01cd, i(interview__key) j(s07aq01c__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s07aq01ca* s07aq01cb* s07aq01cc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s07aq01c_merge.dta", replace

*--- Reshape s07aq01d ---
clear
use "$DonneesNettoyees/s07aq01d.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s07aq01d__id)
keep interview__key s07aq01d__id s07aq01da s07aq01db s07aq01dc s07aq01dd
reshape wide s07aq01da s07aq01db s07aq01dc s07aq01dd, i(interview__key) j(s07aq01d__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s07aq01da* s07aq01db* s07aq01dc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s07aq01d_merge.dta", replace

*--- Reshape s07bq01a ---
clear
use "$DonneesNettoyees/s07bq01a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s07bq01a__id)
keep interview__key s07bq01a__id s07bq01aa s07bq01ab s07bq01ac s07bq01ad s07bq01ae s07bq01af  s07bq01ag s07bq01ah s07bq01ai s07bq01aj
reshape wide s07bq01aa s07bq01ab s07bq01ac s07bq01ad s07bq01ae s07bq01af ///
    s07bq01ag s07bq01ah s07bq01ai s07bq01aj, i(interview__key) j(s07bq01a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s07bq01aa* s07bq01ab* s07bq01ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s07bq01a_merge.dta", replace

*--- Reshape s07bq02a ---
clear
use "$DonneesNettoyees/s07bq02a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s07bq02a__id)
keep interview__key s07bq02a__id s07bq02aa s07bq02ab s07bq02ac s07bq02ad s07bq02ae s07bq02af  s07bq02ag s07bq02ah s07bq02ai s07bq02aj
reshape wide s07bq02aa s07bq02ab s07bq02ac s07bq02ad s07bq02ae s07bq02af ///
    s07bq02ag s07bq02ah s07bq02ai s07bq02aj, i(interview__key) j(s07bq02a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s07bq02aa* s07bq02ab* s07bq02ac*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s07bq02a_merge.dta", replace

*--- Reshape s07bq02b ---
clear
use "$DonneesNettoyees/s07bq02b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s07bq02b__id)
keep interview__key s07bq02b__id s07bq02ba s07bq02bb s07bq02bc s07bq02bd
reshape wide s07bq02ba s07bq02bb s07bq02bc s07bq02bd, i(interview__key) j(s07bq02b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s07bq02ba* s07bq02bb* s07bq02bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s07bq02b_merge.dta", replace

*--- Reshape s07bq02c ---
clear
use "$DonneesNettoyees/s07bq02c.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s07bq02c__id)
keep interview__key s07bq02c__id s07bq02ca s07bq02cb s07bq02cc
reshape wide s07bq02ca s07bq02cb s07bq02cc, i(interview__key) j(s07bq02c__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s07bq02ca* s07bq02cb* s07bq02cc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s07bq02c_merge.dta", replace

/*=== VIII. AUTRES IF ===*/

*--- Reshape s08aq02 ---
clear
use "$DonneesNettoyees/s08aq02.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08aq02__id)
keep interview__key s08aq02__id s08aq02a s08aq02b s08aq02c s08aq02d s08aq02e
reshape wide s08aq02a s08aq02b s08aq02c s08aq02d s08aq02e, i(interview__key) j(s08aq02__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08aq02a* s08aq02b* s08aq02c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08aq02_merge.dta", replace

*--- Reshape s08aq03 ---
clear
use "$DonneesNettoyees/s08aq03.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08aq03__id)
keep interview__key s08aq03__id s08aq03a s08aq03b s08aq03c s08aq03d s08aq03e
reshape wide s08aq03a s08aq03b s08aq03c s08aq03d s08aq03e, i(interview__key) j(s08aq03__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08aq03a* s08aq03b* s08aq03c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08aq03_merge.dta", replace

*--- Reshape s08aq04 ---
clear
use "$DonneesNettoyees/s08aq04.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08aq04__id)
keep interview__key s08aq04__id s08aq04a s08aq04b
reshape wide s08aq04a s08aq04b, i(interview__key) j(s08aq04__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08aq04a* s08aq04b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08aq04_merge.dta", replace

*--- Reshape s08aq05 ---
clear
use "$DonneesNettoyees/s08aq05.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08aq05__id)
keep interview__key s08aq05__id s08aq05a s08aq05b
reshape wide s08aq05a s08aq05b, i(interview__key) j(s08aq05__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08aq05a* s08aq05b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08aq05_merge.dta", replace

*--- Reshape s08aq06a ---
clear
use "$DonneesNettoyees/s08aq06a.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08aq06a__id)
keep interview__key s08aq06a__id s08aq06aa s08aq06ab
reshape wide s08aq06aa s08aq06ab, i(interview__key) j(s08aq06a__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08aq06aa* s08aq06ab*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08aq06a_merge.dta", replace

*--- Reshape s08aq06b ---
clear
use "$DonneesNettoyees/s08aq06b.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08aq06b__id)
keep interview__key s08aq06b__id s08aq06ba s08aq06bb s08aq06bc s08aq06bd s08aq06be
reshape wide s08aq06ba s08aq06bb s08aq06bc s08aq06bd s08aq06be, i(interview__key) j(s08aq06b__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08aq06ba* s08aq06bb* s08aq06bc*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08aq06b_merge.dta", replace

*--- Reshape s08aq07 ---
clear
use "$DonneesNettoyees/s08aq07.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08aq07__id)
keep interview__key s08aq07__id s08aq07a s08aq07b
reshape wide s08aq07a s08aq07b, i(interview__key) j(s08aq07__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08aq07a* s08aq07b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08aq07_merge.dta", replace

*--- Reshape s08bq05_R ---
clear
use "$DonneesNettoyees/s08bq05_R.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08bq05_R__id)
keep interview__key s08bq05_R__id s08bq05a s08bq05b
reshape wide s08bq05a s08bq05b, i(interview__key) j(s08bq05_R__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08bq05a* s08bq05b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08bq05_R_merge.dta", replace

*--- Reshape s08bq06 ---
clear
use "$DonneesNettoyees/s08bq06.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08bq06__id)
keep interview__key s08bq06__id s08bq06a s08bq06b s08bq06c s08bq06d
reshape wide s08bq06a s08bq06b s08bq06c s08bq06d, i(interview__key) j(s08bq06__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08bq06a* s08bq06b* s08bq06c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08bq06_merge.dta", replace

*--- Reshape s08bq07 ---
clear
use "$DonneesNettoyees/s08bq07.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08bq07__id)
keep interview__key s08bq07__id s08bq07a s08bq07b s08bq07d
reshape wide s08bq07a s08bq07b s08bq07d, i(interview__key) j(s08bq07__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08bq07a* s08bq07b* s08bq07d*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08bq07_merge.dta", replace

*--- Reshape s08cq06 ---
clear
use "$DonneesNettoyees/s08cq06.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08cq06__id)
keep interview__key s08cq06__id s08cq06a s08cq06b s08cq06c s08cq06d
reshape wide s08cq06a s08cq06b s08cq06c s08cq06d, i(interview__key) j(s08cq06__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08cq06a* s08cq06b* s08cq06c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08cq06_merge.dta", replace

*--- Reshape s08cq07 ---
clear
use "$DonneesNettoyees/s08cq07.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08cq07__id)
keep interview__key s08cq07__id s08cq07a s08cq07b s08cq07c s08cq07d
reshape wide s08cq07a s08cq07b s08cq07c s08cq07d, i(interview__key) j(s08cq07__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08cq07a* s08cq07b* s08cq07c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08cq07_merge.dta", replace

*--- Reshape s08dq01 ---
clear
use "$DonneesNettoyees/s08dq01.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08dq01__id)
keep interview__key s08dq01__id s08dq01a s08dq01b
reshape wide s08dq01a s08dq01b, i(interview__key) j(s08dq01__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08dq01a* s08dq01b*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08dq01_merge.dta", replace

*--- Reshape s08dq02 ---
clear
use "$DonneesNettoyees/s08dq02.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08dq02__id)
keep interview__key s08dq02__id s08dq02a s08dq02b s08dq02c s08dq02d s08dq02e
reshape wide s08dq02a s08dq02b s08dq02c s08dq02d s08dq02e, i(interview__key) j(s08dq02__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08dq02a* s08dq02b* s08dq02c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08dq02_merge.dta", replace

*--- Reshape s08eq01 ---
clear
use "$DonneesNettoyees/s08eq01.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08eq01__id)
keep interview__key s08eq01__id s08eq01a s08eq01b s08eq01c s08eq01d s08eq01e s08eq01f
reshape wide s08eq01a s08eq01b s08eq01c s08eq01d s08eq01e s08eq01f, i(interview__key) j(s08eq01__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08eq01a* s08eq01b* s08eq01c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08eq01_merge.dta", replace

*--- Reshape s08eq02 ---
clear
use "$DonneesNettoyees/s08eq02.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08eq02__id)
keep interview__key s08eq02__id s08eq02a s08eq02b s08eq02c s08eq02d s08eq02e s08eq02f
reshape wide s08eq02a s08eq02b s08eq02c s08eq02d s08eq02e s08eq02f, i(interview__key) j(s08eq02__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08eq02a* s08eq02b* s08eq02c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08eq02_merge.dta", replace

*--- Reshape s08eq03 ---
clear
use "$DonneesNettoyees/s08eq03.dta"
capture drop s01aq01 s01aq02 s01aq03 s01aq04 _merge
drop if missing(s08eq03__id)
keep interview__key s08eq03__id s08eq03a s08eq03b s08eq03c s08eq03d
reshape wide s08eq03a s08eq03b s08eq03c s08eq03d, i(interview__key) j(s08eq03__id)
merge 1:1 interview__key using "$DonneesNettoyees/${fichPrinc}.dta", keep(3) nogen
tabstat s08eq03a* s08eq03b* s08eq03c*, by(s01aq01) stat(sum) format($FMT_FCFA)
save "$DonneesNettoyees/Base_s08eq03_merge.dta", replace
