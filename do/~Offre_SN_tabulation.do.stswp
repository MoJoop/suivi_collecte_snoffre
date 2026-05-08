/*=== I. PRESENTATION GENERALE ===*/

*Le fichier s01aq27a
clear
use "$DonneesProvisoires/s01aq27a.dta"
tab s01aq27a__id, mi
tabstat s01aq27aa s01aq27ab s01aq27ac, by(s01aq27a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s01aq27a.dta", replace

*Le fichier s01bq01
clear
use "$DonneesProvisoires/s01bq01.dta"
tab s01bq01__id, mi
tabstat s01bq01a__0c s01bq01a__1c s01bq01a__2c s01bq01a__3c s01bq01a__4c s01bq01a__5c s01bq01a__6c s01bq01a__7c, by(s01bq01__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s01bq01a__8c s01bq01a__9c s01bq01a__10c s01bq01a__11c s01bq01a__12c s01bq01a__13c s01bq01a__14c s01bq01a__15c, by(s01bq01__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s01bq01a__16c s01bq01a__17c s01bq01a__18c s01bq01a__19c s01bq01a__20c s01bq01a__21c s01bq01a__22c s01bq01a__23c, by(s01bq01__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s01bq01a__24c s01bq01a__25c s01bq01a__26c s01bq01a__27c s01bq01a__28c s01bq01a__29c s01bq01a__30c s01bq01a__31c, by(s01bq01__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s01bq01a__32c s01bq01a__33c s01bq01a__34c s01bq01a__35c s01bq01a__36c s01bq01a__37c s01bq01a__38c s01bq01a__39c, by(s01bq01__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s01bq01a__40c s01bq01a__41c s01bq01a__42c s01bq01a__43c s01bq01a__44c s01bq01a__45c s01bq01a__46c s01bq01a__47c, by(s01bq01__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s01bq01a__48c s01bq01a__49c s01bq01a__50c s01bq01a__51c s01bq01a__52c s01bq01a__53c s01bq01a__54c s01bq01a__55c, by(s01bq01__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s01bq01a__56c s01bq01a__57c s01bq01a__58c s01bq01a__59c, by(s01bq01__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s01bq01.dta", replace

*Le fichier localites
clear
use "$DonneesProvisoires/localites.dta"
tab localites__id, mi
tabstat s01bq01b s01bq01c s01bq01d s01bq01e s01bq01f s01bq01g s01bq01h s01bq01i, by(localites__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s01bq01j s01bq01k s01bq01l, by(localites__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/localites.dta", replace

*Le fichier categoriesClients
clear
use "$DonneesProvisoires/categoriesClients.dta"
tab categoriesClients__id, mi
tabstat s01bq03aa s01bq03ba s01bq03ca, by(categoriesClients__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/categoriesClients.dta", replace

*Le fichier categoriesComptes
clear
use "$DonneesProvisoires/categoriesComptes.dta"
tab categoriesComptes__id, mi
tabstat s01bq03ab s01bq03bb s01bq03cb, by(categoriesComptes__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/categoriesComptes.dta", replace

*Le fichier s01bq04
clear
use "$DonneesProvisoires/s01bq04.dta"
tab s01bq04__id, mi
tabstat s01bq04aa s01bq04ab s01bq04ac s01bq04ad s01bq04ae s01bq04af s01bq04ba s01bq04bb, by(s01bq04__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s01bq04bc s01bq04bd s01bq04be s01bq04bf s01bq04ca s01bq04cb s01bq04cc s01bq04cd, by(s01bq04__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s01bq04ce s01bq04cf s01bq04cg, by(s01bq04__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s01bq04.dta", replace

/*=== II. BANQUES-IMF-POSTE-TRESORS ===*/

*Le fichier typesProdDepots
clear
use "$DonneesProvisoires/typesProdDepots.dta"
drop if missing(typesProdDepots__id)
tab typesProdDepots__id, mi
tabstat s02aq01_2a s02aq01_2b s02aq01_3a s02aq01_3b s02aq01_3c s02aq01_3d, by(typesProdDepots__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/typesProdDepots.dta", replace

*Le fichier s02aq02_2
clear
use "$DonneesProvisoires/s02aq02_2.dta"
tab s02aq02_2__id, mi
tabstat s02aq02_2a s02aq02_2b s02aq02_2c s02aq02_2d s02aq02_2e, by(s02aq02_2__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02aq02_2.dta", replace

*Le fichier s02aq03_01
clear
use "$DonneesProvisoires/s02aq03_01.dta"
tab s02aq03_01__id, mi
tabstat s02aq03_01a s02aq03_01b, by(s02aq03_01__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02aq03_01.dta", replace

*Le fichier s02aq03_9_R
clear
use "$DonneesProvisoires/s02aq03_9_R.dta"
tab s02aq03_9_R__id, mi
tabstat s02aq03_9a s02aq03_9b, by(s02aq03_9_R__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02aq03_9_R.dta", replace

*Le fichier s02bq01a
clear
use "$DonneesProvisoires/s02bq01a.dta"
tab s02bq01a__id, mi
tabstat s02bq01aa s02bq01ab, by(s02bq01a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02bq01a.dta", replace

*Le fichier s02bq01b
clear
use "$DonneesProvisoires/s02bq01b.dta"
tab s02bq01b__id, mi
tabstat s02bq01ba s02bq01bb, by(s02bq01b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02bq01b.dta", replace

*Le fichier s02bq01c
clear
use "$DonneesProvisoires/s02bq01c.dta"
tab s02bq01c__id, mi
tabstat s02bq01ca s02bq01cb, by(s02bq01c__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02bq01c.dta", replace

*Le fichier s02bq02
clear
use "$DonneesProvisoires/s02bq02.dta"
tab s02bq02__id, mi
tabstat s02bq02a s02bq02b, by(s02bq02__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02bq02.dta", replace

*Le fichier s02bq03
clear
use "$DonneesProvisoires/s02bq03.dta"
tab s02bq03__id, mi
tabstat s02bq03a s02bq03b, by(s02bq03__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02bq03.dta", replace

*Le fichier s02bq04a
clear
use "$DonneesProvisoires/s02bq04a.dta"
tab s02bq04a__id, mi
tabstat s02bq04aa s02bq04ab s02bq04ac s02bq04ad, by(s02bq04a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02bq04a.dta", replace

*Le fichier s02bq04b
clear
use "$DonneesProvisoires/s02bq04b.dta"
tab s02bq04b__id, mi
tabstat s02bq04ba s02bq04bb s02bq04bc s02bq04bd, by(s02bq04b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02bq04b.dta", replace

*Le fichier s02bq04c
clear
use "$DonneesProvisoires/s02bq04c.dta"
tab s02bq04c__id, mi
tabstat s02bq04ca s02bq04cb s02bq04cc s02bq04cd, by(s02bq04c__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02bq04c.dta", replace

*Le fichier s02bq04d
clear
use "$DonneesProvisoires/s02bq04d.dta"
tab s02bq04d__id, mi
tabstat s02bq04da s02bq04db s02bq04dc s02bq04dd, by(s02bq04d__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02bq04d.dta", replace

*Le fichier s02cq01a
clear
use "$DonneesProvisoires/s02cq01a.dta"
tab s02cq01a__id, mi
tabstat s02cq01aa s02cq01ab, by(s02cq01a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02cq01a.dta", replace

*Le fichier s02cq01b
clear
use "$DonneesProvisoires/s02cq01b.dta"
tab s02cq01b__id, mi
tabstat s02cq01ba s02cq01bb, by(s02cq01b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02cq01b.dta", replace

*Le fichier s02cq01c
clear
use "$DonneesProvisoires/s02cq01c.dta"
tab s02cq01c__id, mi
tabstat s02cq01ca s02cq01cb, by(s02cq01c__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02cq01c.dta", replace

*Le fichier s02cq02a
clear
use "$DonneesProvisoires/s02cq02a.dta"
tab s02cq02a__id, mi
tabstat s02cq02aa s02cq02ab, by(s02cq02a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02cq02a.dta", replace

*Le fichier s02cq03a
clear
use "$DonneesProvisoires/s02cq03a.dta"
tab s02cq03a__id, mi
tabstat s02cq03aa s02cq03ab s02cq03ac s02cq03ad, by(s02cq03a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02cq03a.dta", replace

*Le fichier s02cq03b
clear
use "$DonneesProvisoires/s02cq03b.dta"
tab s02cq03b__id, mi
tabstat s02cq03ba s02cq03bb s02cq03bc s02cq03bd, by(s02cq03b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02cq03b.dta", replace

*Le fichier s02cq03c
clear
use "$DonneesProvisoires/s02cq03c.dta"
tab s02cq03c__id, mi
tabstat s02cq03ca s02cq03cb s02cq03cc s02cq03cd, by(s02cq03c__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02cq03c.dta", replace

*Le fichier s02cq03d
clear
use "$DonneesProvisoires/s02cq03d.dta"
tab s02cq03d__id, mi
tabstat s02cq03da s02cq03db s02cq03dc s02cq03dd, by(s02cq03d__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02cq03d.dta", replace

*Le fichier s02dq05
clear
use "$DonneesProvisoires/s02dq05.dta"
tab s02dq05__id, mi
tabstat s02dq05a s02dq05b s02dq05c s02dq05d s02dq05e s02dq05f s02dq05g s02dq05h, by(s02dq05__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02dq05.dta", replace

*Le fichier s02dq06a
clear
use "$DonneesProvisoires/s02dq06a.dta"
tab s02dq06a__id, mi
tabstat s02dq06aa s02dq06ab s02dq06ac s02dq06ad, by(s02dq06a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s02dq06a.dta", replace

*Le fichier s04aq06b
clear
use "$DonneesProvisoires/s04aq06b.dta"
tab s04aq06b__id, mi
tabstat s04aq06ba s04aq06bb s04aq06bc s04aq06bd, by(s04aq06b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s04aq06b.dta", replace

*Le fichier s04aq06c
clear
use "$DonneesProvisoires/s04aq06c.dta"
tab s04aq06c__id, mi
tabstat s04aq06ca s04aq06cb s04aq06cc s04aq06cd, by(s04aq06c__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s04aq06c.dta", replace

/*=== III. ASSURANCES ===*/

*Le fichier s03aq01_1
clear
use "$DonneesProvisoires/s03aq01_1.dta"
tab s03aq01_1__id, mi
tabstat s03aq01_1a s03aq01_1b s03aq01_1c s03aq01_1d s03aq01_1e s03aq01_1f s03aq01_1g s03aq01_1h, by(s03aq01_1__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03aq01_1.dta", replace

*Le fichier s03aq02
clear
use "$DonneesProvisoires/s03aq02.dta"
tab s03aq02__id, mi
// (aucune variable data numerique a tabuler)
save "$DonneesNettoyees/s03aq02.dta", replace

*Le fichier s03aq02a
clear
use "$DonneesProvisoires/s03aq02a.dta"
tab s03aq02a__id, mi
tabstat s03aq02b, by(s03aq02a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03aq02a.dta", replace

*Le fichier s03aq03
clear
use "$DonneesProvisoires/s03aq03.dta"
tab s03aq03__id, mi
tabstat s03aq03a s03aq03b, by(s03aq03__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03aq03.dta", replace

*Le fichier s03aq04
clear
use "$DonneesProvisoires/s03aq04.dta"
tab s03aq04__id, mi
tabstat s03aq04a s03aq04b s03aq04c s03aq04d s03aq04e s03aq04f s03aq04g s03aq04h, by(s03aq04__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03aq04.dta", replace

*Le fichier s03aq05a
clear
use "$DonneesProvisoires/s03aq05a.dta"
tab s03aq05a__id, mi
tabstat s03aq05aa s03aq05ab s03aq05ac s03aq05ad, by(s03aq05a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03aq05a.dta", replace

*Le fichier s03aq05b
clear
use "$DonneesProvisoires/s03aq05b.dta"
tab s03aq05b__id, mi
tabstat s03aq05ba s03aq05bb s03aq05bc s03aq05bd, by(s03aq05b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03aq05b.dta", replace

*Le fichier s03aq05c
clear
use "$DonneesProvisoires/s03aq05c.dta"
tab s03aq05c__id, mi
tabstat s03aq05ca s03aq05cb s03aq05cc s03aq05cd, by(s03aq05c__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03aq05c.dta", replace

*Le fichier s03aq05d
clear
use "$DonneesProvisoires/s03aq05d.dta"
tab s03aq05d__id, mi
tabstat s03aq05da s03aq05db s03aq05dc s03aq05dd, by(s03aq05d__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03aq05d.dta", replace

*Le fichier s03cq01a
clear
use "$DonneesProvisoires/s03cq01a.dta"
tab s03cq01a__id, mi
tabstat s03cq01aa, by(s03cq01a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03cq01a.dta", replace

*Le fichier s03cq01b
clear
use "$DonneesProvisoires/s03cq01b.dta"
tab s03cq01b__id, mi
tabstat s03cq01ba, by(s03cq01b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03cq01b.dta", replace

*Le fichier s03dq01a
clear
use "$DonneesProvisoires/s03dq01a.dta"
tab s03dq01a__id, mi
tabstat s03dq01aa s03dq01ab s03dq01ac, by(s03dq01a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03dq01a.dta", replace

*Le fichier s03dq01b
clear
use "$DonneesProvisoires/s03dq01b.dta"
tab s03dq01b__id, mi
tabstat s03dq01ba s03dq01bb s03dq01bc, by(s03dq01b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03dq01b.dta", replace

*Le fichier s03eq01a
clear
use "$DonneesProvisoires/s03eq01a.dta"
tab s03eq01a__id, mi
tabstat s03dq01ea s03dq01eb s03dq01ec, by(s03eq01a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03eq01a.dta", replace

*Le fichier s03eq01b
clear
use "$DonneesProvisoires/s03eq01b.dta"
tab s03eq01b__id, mi
tabstat s03eq01ba s03eq01bb s03eq01bc, by(s03eq01b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s03eq01b.dta", replace

/*=== IV. ETABLISSEMENT DE MONNAIE ELECTRONIQUE (EME) ===*/

*Le fichier s04aq01
clear
use "$DonneesProvisoires/s04aq01.dta"
tab s04aq01__id, mi
tabstat s04aq01a s04aq01b s04aq01c s04aq01d, by(s04aq01__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s04aq01.dta", replace

*Le fichier s04aq02
clear
use "$DonneesProvisoires/s04aq02.dta"
tab s04aq02__id, mi
tabstat s04aq02a s04aq02b s04aq02c s04aq02d, by(s04aq02__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s04aq02.dta", replace

*Le fichier s04bq01a
clear
use "$DonneesProvisoires/s04bq01a.dta"
tab s04bq01a__id, mi
tabstat s04bq01aa s04bq01ab s04bq01ac s04bq01ad, by(s04bq01a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s04bq01a.dta", replace

*Le fichier s04bq01b
clear
use "$DonneesProvisoires/s04bq01b.dta"
tab s04bq01b__id, mi
tabstat s04bq01ba s04bq01bb s04bq01bc s04bq01bd, by(s04bq01b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s04bq01b.dta", replace

*Le fichier s04cq01
clear
use "$DonneesProvisoires/s04cq01.dta"
tab s04cq01__id, mi
tabstat s04cq01a s04cq01b s04cq01c s04cq01d s04cq01e s04cq01f, by(s04cq01__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s04cq01.dta", replace

*Le fichier s04cq02
clear
use "$DonneesProvisoires/s04cq02.dta"
tab s04cq02__id, mi
tabstat s04cq02a s04cq02b s04cq02c, by(s04cq02__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s04cq02.dta", replace

/*=== V. QUALITE : BANQUES, IMF, POSTE, TRESOR ===*/

*Le fichier s05bq01_1a
clear
use "$DonneesProvisoires/s05bq01_1a.dta"
tab s05bq01_1a__id, mi
tabstat s05bq01_1aa s05bq01_1ab s05bq01_1ac, by(s05bq01_1a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s05bq01_1a.dta", replace

*Le fichier s05bq01_2a
clear
use "$DonneesProvisoires/s05bq01_2a.dta"
tab s05bq01_2a__id, mi
tabstat s05bq01_2aa s05bq01_2ab s05bq01_2ac, by(s05bq01_2a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s05bq01_2a.dta", replace

*Le fichier s05bq01_3a
clear
use "$DonneesProvisoires/s05bq01_3a.dta"
tab s05bq01_3a__id, mi
tabstat s05bq01_3aa s05bq01_3ab s05bq01_3ac, by(s05bq01_3a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s05bq01_3a.dta", replace

*Le fichier s05bq01_4a
clear
use "$DonneesProvisoires/s05bq01_4a.dta"
tab s05bq01_4a__id, mi
tabstat s05bq01_4aa s05bq01_4ab s05bq01_4ac, by(s05bq01_4a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s05bq01_4a.dta", replace

*Le fichier s05bq01_5a_R
clear
use "$DonneesProvisoires/s05bq01_5a_R.dta"
tab s05bq01_5a_R__id, mi
tabstat s05bq01_5aa s05bq01_5ab s05bq01_5ac, by(s05bq01_5a_R__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s05bq01_5a_R.dta", replace

*Le fichier s05bq01_1b
clear
use "$DonneesProvisoires/s05bq01_1b.dta"
tab s05bq01_1b__id, mi
tabstat s05bq01_1ba s05bq01_1bb s05bq01_1bc, by(s05bq01_1b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s05bq01_1b.dta", replace

*Le fichier s05bq01_2b
clear
use "$DonneesProvisoires/s05bq01_2b.dta"
tab s05bq01_2b__id, mi
tabstat s05bq01_2ba s05bq01_2bb s05bq01_2bc, by(s05bq01_2b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s05bq01_2b.dta", replace

*Le fichier s05bq01_3b
clear
use "$DonneesProvisoires/s05bq01_3b.dta"
tab s05bq01_3b__id, mi
tabstat s05bq01_3ba s05bq01_3bb s05bq01_3bc, by(s05bq01_3b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s05bq01_3b.dta", replace

*Le fichier s05bq01_4b
clear
use "$DonneesProvisoires/s05bq01_4b.dta"
tab s05bq01_4b__id, mi
tabstat s05bq01_4ba s05bq01_4bb s05bq01_4bc, by(s05bq01_4b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s05bq01_4b.dta", replace

*Le fichier s05bq01_5b_R
clear
use "$DonneesProvisoires/s05bq01_5b_R.dta"
tab s05bq01_5b_R__id, mi
tabstat s05bq01_5ba s05bq01_5bb s05bq01_5bc, by(s05bq01_5b_R__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s05bq01_5b_R.dta", replace

*Le fichier s05cq02_4
clear
use "$DonneesProvisoires/s05cq02_4.dta"
tab s05cq02_4__id, mi
tabstat s05cq02_4a s05cq02_4b s05cq02_4c, by(s05cq02_4__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s05cq02_4.dta", replace

*Le fichier s05cq02_5
clear
use "$DonneesProvisoires/s05cq02_5.dta"
tab s05cq02_5__id, mi
tabstat s05cq02_5a s05cq02_5b s05cq02_5c, by(s05cq02_5__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s05cq02_5.dta", replace

/*=== VI. OPERATIONS DE REFINANCEMENT - SPECIFIQUES IMF ===*/

// (rosters a ajouter ici quand collectes)

/*=== VII. TRANSFERTS ===*/

*Le fichier s07aq01a
clear
use "$DonneesProvisoires/s07aq01a.dta"
tab s07aq01a__id, mi
tabstat s07aq01aa s07aq01ab s07aq01ac s07aq01ad, by(s07aq01a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s07aq01a.dta", replace

*Le fichier s07aq01b
clear
use "$DonneesProvisoires/s07aq01b.dta"
tab s07aq01b__id, mi
tabstat s07aq01ba s07aq01bb s07aq01bc s07aq01bd, by(s07aq01b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s07aq01b.dta", replace

*Le fichier s07aq01c
clear
use "$DonneesProvisoires/s07aq01c.dta"
tab s07aq01c__id, mi
tabstat s07aq01ca s07aq01cb s07aq01cc s07aq01cd, by(s07aq01c__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s07aq01c.dta", replace

*Le fichier s07aq01d
clear
use "$DonneesProvisoires/s07aq01d.dta"
tab s07aq01d__id, mi
tabstat s07aq01da s07aq01db s07aq01dc s07aq01dd, by(s07aq01d__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s07aq01d.dta", replace

*Le fichier s07bq01a
clear
use "$DonneesProvisoires/s07bq01a.dta"
tab s07bq01a__id, mi
tabstat s07bq01aa s07bq01ab s07bq01ac s07bq01ad s07bq01ae s07bq01af s07bq01ag s07bq01ah, by(s07bq01a__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s07bq01ai s07bq01aj, by(s07bq01a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s07bq01a.dta", replace

*Le fichier s07bq02a
clear
use "$DonneesProvisoires/s07bq02a.dta"
tab s07bq02a__id, mi
tabstat s07bq02aa s07bq02ab s07bq02ac s07bq02ad s07bq02ae s07bq02af s07bq02ag s07bq02ah, by(s07bq02a__id) stat(sum) format($FMT_FCFA) mi nototal
tabstat s07bq02ai s07bq02aj, by(s07bq02a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s07bq02a.dta", replace

*Le fichier s07bq02b
clear
use "$DonneesProvisoires/s07bq02b.dta"
tab s07bq02b__id, mi
tabstat s07bq02ba s07bq02bb s07bq02bc s07bq02bd, by(s07bq02b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s07bq02b.dta", replace

*Le fichier s07bq02c
clear
use "$DonneesProvisoires/s07bq02c.dta"
tab s07bq02c__id, mi
tabstat s07bq02ca s07bq02cb s07bq02cc, by(s07bq02c__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s07bq02c.dta", replace

/*=== VIII. AUTRES INSTITUTIONS FINANCIERES ET ASSIMILEES ===*/

*Le fichier s08aq02
clear
use "$DonneesProvisoires/s08aq02.dta"
tab s08aq02__id, mi
tabstat s08aq02a s08aq02b s08aq02c s08aq02d s08aq02e, by(s08aq02__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08aq02.dta", replace

*Le fichier s08aq03
clear
use "$DonneesProvisoires/s08aq03.dta"
tab s08aq03__id, mi
tabstat s08aq03a s08aq03b s08aq03c s08aq03d s08aq03e, by(s08aq03__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08aq03.dta", replace

*Le fichier s08aq04
clear
use "$DonneesProvisoires/s08aq04.dta"
tab s08aq04__id, mi
tabstat s08aq04a s08aq04b, by(s08aq04__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08aq04.dta", replace

*Le fichier s08aq05
clear
use "$DonneesProvisoires/s08aq05.dta"
tab s08aq05__id, mi
tabstat s08aq05a s08aq05b, by(s08aq05__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08aq05.dta", replace

*Le fichier s08aq06a
clear
use "$DonneesProvisoires/s08aq06a.dta"
tab s08aq06a__id, mi
tabstat s08aq06aa s08aq06ab, by(s08aq06a__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08aq06a.dta", replace

*Le fichier s08aq06b
clear
use "$DonneesProvisoires/s08aq06b.dta"
tab s08aq06b__id, mi
tabstat s08aq06ba s08aq06bb s08aq06bc s08aq06bd s08aq06be, by(s08aq06b__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08aq06b.dta", replace

*Le fichier s08aq07
clear
use "$DonneesProvisoires/s08aq07.dta"
tab s08aq07__id, mi
tabstat s08aq07a s08aq07b, by(s08aq07__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08aq07.dta", replace

*Le fichier s08bq05_R
clear
use "$DonneesProvisoires/s08bq05_R.dta"
tab s08bq05_R__id, mi
tabstat s08bq05a s08bq05b, by(s08bq05_R__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08bq05_R.dta", replace

*Le fichier s08bq06
clear
use "$DonneesProvisoires/s08bq06.dta"
tab s08bq06__id, mi
tabstat s08bq06a s08bq06b s08bq06c s08bq06d, by(s08bq06__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08bq06.dta", replace

*Le fichier s08bq07
clear
use "$DonneesProvisoires/s08bq07.dta"
tab s08bq07__id, mi
tabstat s08bq07a s08bq07b s08bq07d, by(s08bq07__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08bq07.dta", replace

*Le fichier s08cq05_R
clear
use "$DonneesProvisoires/s08cq05_R.dta"
capture tab s08cq05_R__id, mi
capture tabstat s08cq05a s08cq05b, by(s08cq05_R__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08cq05_R.dta", replace

*Le fichier s08cq06
clear
use "$DonneesProvisoires/s08cq06.dta"
tab s08cq06__id, mi
tabstat s08cq06a s08cq06b s08cq06c s08cq06d, by(s08cq06__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08cq06.dta", replace

*Le fichier s08cq07
clear
use "$DonneesProvisoires/s08cq07.dta"
tab s08cq07__id, mi
tabstat s08cq07a s08cq07b s08cq07c s08cq07d, by(s08cq07__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08cq07.dta", replace

*Le fichier s08dq01
clear
use "$DonneesProvisoires/s08dq01.dta"
tab s08dq01__id, mi
tabstat s08dq01a s08dq01b, by(s08dq01__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08dq01.dta", replace

*Le fichier s08dq02
clear
use "$DonneesProvisoires/s08dq02.dta"
tab s08dq02__id, mi
tabstat s08dq02a s08dq02b s08dq02c s08dq02d s08dq02e, by(s08dq02__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08dq02.dta", replace

*Le fichier s08eq01
clear
use "$DonneesProvisoires/s08eq01.dta"
tab s08eq01__id, mi
tabstat s08eq01a s08eq01b s08eq01c s08eq01d s08eq01e s08eq01f, by(s08eq01__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08eq01.dta", replace

*Le fichier s08eq02
clear
use "$DonneesProvisoires/s08eq02.dta"
tab s08eq02__id, mi
tabstat s08eq02a s08eq02b s08eq02c s08eq02d s08eq02e s08eq02f, by(s08eq02__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08eq02.dta", replace

*Le fichier s08eq03
clear
use "$DonneesProvisoires/s08eq03.dta"
tab s08eq03__id, mi
tabstat s08eq03a s08eq03b s08eq03c s08eq03d, by(s08eq03__id) stat(sum) format($FMT_FCFA) mi nototal
save "$DonneesNettoyees/s08eq03.dta", replace