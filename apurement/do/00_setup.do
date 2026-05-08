/*=============================================================================
PROGRAMME : 00_setup.do
OBJET     : Initialisation des globals, repertoires, formats, value labels.
            A executer en premier de la chaine.
=============================================================================*/

clear all
set more off
set seed 19850829

/*-----------------------------------------------------------------------------
Repertoires
-----------------------------------------------------------------------------*/
global apurdir              "d:/gdi_traitement__/apurement"
global data                 "$apurdir/data"
global DonneesProvisoires   "$apurdir/DonneesProvisoires"
global DonneesNettoyees     "$apurdir/DonneesNettoyees"
global Outputs              "$apurdir/Outputs"
global Log                  "$apurdir/Log"
global do_dir               "$apurdir/do"

capture mkdir "$DonneesProvisoires"
capture mkdir "$DonneesNettoyees"
capture mkdir "$Outputs"
capture mkdir "$Log"

/*-----------------------------------------------------------------------------
Formats
-----------------------------------------------------------------------------*/
global FMT_FCFA  "%20.0fc"
global FMT_PCT   "%5.2f"

/*-----------------------------------------------------------------------------
Fichier principal (a adapter par pays)
-----------------------------------------------------------------------------*/
global fichPrinc "OffreServiceFinSN2"

/*-----------------------------------------------------------------------------
Liste des rosters a traiter
-----------------------------------------------------------------------------*/
global rosters "s01aq27a s01bq01 localites categoriesClients categoriesComptes s01bq04 typesProdDepots s02aq02_2 s02aq03_01 s02aq03_9_R s02bq01a s02bq01b s02bq01c s02bq02 s02bq03 s02bq04a s02bq04b s02bq04c s02bq04d s02cq01a s02cq01b s02cq01c s02cq02a s02cq03a s02cq03b s02cq03c s02cq03d s02dq05 s02dq06a s04aq06b s04aq06c s03aq01_1 s03aq02 s03aq02a s03aq03 s03aq04 s03aq05a s03aq05b s03aq05c s03aq05d s03cq01a s03cq01b s03dq01a s03dq01b s04aq01 s04aq02 s04bq01a s04bq01b s04cq01 s04cq02 s03eq01a s03eq01b s05bq01_1a s05bq01_2a s05bq01_3a s05bq01_4a s05bq01_5a_R s05bq01_1b s05bq01_2b s05bq01_3b s05bq01_4b s05bq01_5b_R s05cq02_4 s05cq02_5 s07aq01a s07aq01b s07aq01c s07aq01d s07bq01a s07bq02a s07bq02b s07bq02c s08aq02 s08aq03 s08aq04 s08aq05 s08aq06a s08aq06b s08aq07 s08bq05_R s08bq06 s08bq07 s08cq05_R s08cq06 s08cq07 s08dq01 s08dq02 s08eq01 s08eq02 s08eq03"

/*-----------------------------------------------------------------------------
Log de session
-----------------------------------------------------------------------------*/
capture log close
local ts : di %tcCCYYNNDD!_HHMMSS clock("$S_DATE $S_TIME", "DMY hms")
log using "$Log/apurement_`=subinstr("`ts'", " ", "_", .)'.log", replace text

di as result _newline ">>> Setup OK"
di as txt    "    apurdir = $apurdir"
di as txt    "    rosters = `: word count $rosters' rosters"
