/*=============================================================================
PROGRAMME : main.do
OBJET     : Orchestrateur du pipeline d'apurement Stata-natif.
            Enchaine 00_setup -> 01_preparation -> 02_apply_comments.

USAGE     : do "d:/gdi_traitement__/apurement/do/main.do"
=============================================================================*/

* Etape 0 : Setup (globals, repertoires, log)
do "d:/gdi_traitement__/apurement/do/00_setup.do"

* Etape 1 : Preparation (data/ -> DonneesProvisoires/, enrichissement IDs)
do "$do_dir/01_preparation.do"

* Etape 2 : Apurement par integration des commentaires (ligne par ligne)
do "$do_dir/02_apply_comments.do"

* (Etapes 3+ a venir : apurement classique III.x, reshape/merge, indicateurs)
* do "$do_dir/03_apurement_classique.do"
* do "$do_dir/04_reshape_merge.do"
* do "$do_dir/05_indicateurs.do"

di as result _newline "===== PIPELINE TERMINE ====="
di as txt    "  DonneesProvisoires/ : base apuree des commentaires"
di as txt    "  Log/                : plan_corrections.csv + comments_applied_audit.log"

capture log close
