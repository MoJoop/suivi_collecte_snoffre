// Base globale

use "$DonneesNettoyees\Base_Offre_merge.dta", clear

order interview__key s01aq01

tab s01aq01

// TERANGA CAPITAL --> capital risque
replace s01aq01 = 12 if interview__key == "23-78-32-80"

drop if s01aq01 == .

tab s01aq27ac1, mi // a imputer et regarder si cadre > 100

egen total_agence = rsum( s01bq01b1 s01bq01b2 s01bq01b3 s01bq01b4 s01bq01b5 s01bq01b6 s01bq01b7 s01bq01b8 s01bq01b9 s01bq01b10 s01bq01b11 s01bq01b12 s01bq01b13 s01bq01b14)

tabstat s01bq01b1, by(s01aq01) stat(sum) format($FMT_FCFA) // verifier les valeurs

br interview__key  s01aq02 s01aq03 if s01bq03ca2 > 10000 // verifier les valeurs

count if (s01aq01 ==1 | s01aq01 ==2) // regarder les institutions qui n'ont pas de depot (22)

// list s01aq03 if (s01aq01 ==1 | s01aq01 ==2) & (s02aq02_2a99 == . | s02aq02_2a99 == .a)

// la valeur des transactions pour les EME





