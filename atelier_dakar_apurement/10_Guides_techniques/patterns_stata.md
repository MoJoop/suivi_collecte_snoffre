# Patterns Stata — Do-files de rejet QnrOffreSF

Recueil des patterns idiomatiques extraits des programmes existants (`RejetS2.do`, `RejetS3.do`, `ProgPrincipal.do`). À respecter pour que les do-files générés s'intègrent sans friction dans le pipeline existant.

## Table des matières

1. [Architecture globale d'un RejetSXX.do](#architecture)
2. [Macros et globals standard](#macros)
3. [Pattern du merge initial](#merge-initial)
4. [Pattern rejet + observation](#rejet-obs)
5. [Pattern merge auxiliaire pour cohérence inter-interviews](#merge-aux)
6. [Pattern roster et `reshape`](#roster)
7. [Construction de messages avec `string()`](#messages)
8. [Fin de programme : compilation](#compilation)

---

## Architecture globale d'un RejetSXX.do <a id="architecture"></a>

Chaque do-file suit la structure suivante :

```stata
**# SECTION XX
// 1. CHARGEMENT + MERGES avec diagnostics
use "$datain/sXX_me_${pays}.dta", clear
merge m:1 interview__key interview__id using "$datain/s00_me_${pays}", ///
    keepusing(grappe id_menage s00q01 s00q02 s00q03 s00q04 s00q05)
keep if _merge == 3
cap drop _merge
save "$datain/sXX_me_${pays}.dta", replace

// Optionnel : merge avec d'autres sections (ex. âge du membre, consentement)
merge 1:1 interview__key membres__id using "$datain/s01_me_${pays}", ///
    keepusing(AgeAnnee NOM_PRENOMS)
keep if _merge == 3
cap drop _merge

// 2. RESPONSIBLE depuis diagnostics
merge m:1 interview__key interview__id using "$version/interview__diagnostics", ///
    keepusing(responsible)
keep if _merge == 3
cap drop _merge

// 3. RÈGLES — série de blocs rejetN / obsN
gen rejet0 = (<condition>)
gen obs0   = "<message>" if rejet0 == 1

gen rejet1 = (<condition>)
gen obs1   = "<message>" if rejet1 == 1

// ... rejetN pour chaque règle

// 4. EXPORT DES REJETS
// keep uniquement les variables de rejet + identifiants
// sauvegarde dans Dataout
keep interview__key interview__id responsible rejet* obs*
save "$dataout/rejets_sXX.dta", replace
```

---

## Macros et globals standard <a id="macros"></a>

Les programmes utilisent systématiquement ces globals (définis dans `ProgPrincipal.do`) :

```stata
global data     "D:\Cq"
global datain   "$data\gtCq\Datain\Menage"   // sera adapté : \FinancialSurvey pour QnrOffreSF
global dataout  "$data\gtCq\Dataout"
global programs "$data\gtCq\Programme"
global version  "$data\gtCq\Base_Brute\Institutions\version"

global pays "SEN2025"
global Enq  "QnrOffreSF"
```

**Adaptation pour QnrOffreSF** : remplacer `\Menage` par `\Institutions` et `\Base_Brute\Menage` par `\Base_Brute\Institutions`. Le pattern reste identique.

---

## Pattern du merge initial <a id="merge-initial"></a>

Pour chaque section traitée, on charge la section et on enrichit avec les infos d'identification (s01a = section institution).

```stata
**# SECTION II.A — Offre de services (dépôts, crédits)
use "$datain/s02a_${pays}.dta", clear

// Enrichir avec identification institution (type, nom, consentement)
merge m:1 interview__key interview__id using "$datain/s01a_${pays}", ///
    keepusing(s01aq01 s01aq02 s01aq17)
keep if _merge == 3
cap drop _merge

// Responsible pour le rapport
merge m:1 interview__key interview__id using "$version/interview__diagnostics", ///
    keepusing(responsible supervisor interview__status)
keep if _merge == 3
cap drop _merge

// Filtre sur consentement — les questions s02a… ne sont activées que si consentement
keep if s01aq17 == 1
```

**Points critiques** :
- Toujours `cap drop _merge` (ne plante pas si `_merge` n'existe pas).
- `keep if _merge == 3` pour ne garder que les lignes fusionnées.
- Filtrer dès le départ sur le consentement pour éviter les faux rejets.

---

## Pattern rejet + observation <a id="rejet-obs"></a>

La convention de base est **deux variables par règle** : `rejetN` (0/1) et `obsN` (texte ou missing).

### Règle simple

```stata
// Exemple : effectif personnel > 10 000 → invraisemblable
gen rejet5 = (!missing(s01aq27aa) & s01aq27aa > 10000)
gen obs5   = "Attention! Effectif Hommes Cadre (" + string(s01aq27aa) + ") pour l'institution " ///
           + s01aq02 + " semble invraisemblable. Veuillez vérifier." if rejet5 == 1
```

### Règle de somme

```stata
// Capital total = somme des 4 composantes
gen somme_capital = s01aq26b + s01aq26c + s01aq26d + s01aq26e
gen rejet1 = (!missing(s01aq26a) & s01aq26a != somme_capital)
gen obs1   = "RG01 — Total capital " + string(s01aq26a) ///
           + " FCFA ≠ somme composantes " + string(somme_capital) ///
           + " FCFA pour " + s01aq02 + "." if rejet1 == 1
drop somme_capital
```

### Règle avec plusieurs conditions

```stata
// RG41 — Type banque mais pas de données dépôts
gen rejet10 = (s01aq01 == 1 & missing(s02aq02_1f))
gen obs10   = "Banque " + s01aq02 + " sans donnée de dépôts totale. " ///
            + "Section II obligatoire pour une banque." if rejet10 == 1
```

### Convention de numérotation

Dans `RejetS2.do`, on voit jusqu'à `rejet50` dans une même section. Toujours numéroter séquentiellement depuis 0 et documenter en commentaire à chaque règle ce qui est testé. Ne pas ré-utiliser les mêmes numéros entre do-files (`RejetS1`, `RejetS2`, … sont concaténés à la fin).

---

## Pattern merge auxiliaire pour cohérence inter-interviews <a id="merge-aux"></a>

Quand la règle nécessite des données d'une autre section ou d'un autre fichier (typique pour détecter les doublons sur nom d'institution ou comparer 2024 vs 2023 issues de deux fichiers séparés), utiliser `preserve` + `restore`.

```stata
// RG65 — Doublon sur nom d'institution
preserve
contract s01aq02, freq(nb_occurrences)
keep if nb_occurrences > 1
tempfile doublons
save `doublons'
restore

merge m:1 s01aq02 using `doublons', keep(master match)
gen rejet30 = (_merge == 3)
gen obs30   = "Doublon sur nom d'institution : '" + s01aq02 ///
            + "' apparaît " + string(nb_occurrences) + " fois." if rejet30 == 1
drop _merge nb_occurrences
```

### Pattern extrait de `RejetS2.do` — merge avec table auxiliaire

```stata
preserve
gen id_enf = membres__id
keep interview__id interview__key NOM_PRENOMS s01q26 s01q28 s01q25 id_enf
gen id_pere_bio = s01q26
rename s01q26 membres__id
merge m:1 interview__id interview__key membres__id ///
    using "$datain/s02_me_${pays}.dta", keepusing(s02q30)
keep if _merge == 3
gen rejet3 = (s01q25 == 1 & !missing(s01q28) & s01q28 != s02q30 & !missing(s02q30))
gen obs3   = "Incohérence niveau d'instruction père biologique pour " + NOM_PRENOMS + "." if rejet3 == 1
cap drop membres__id
rename id_enf membres__id
save "$dataout/niv_pere_bio.dta", replace
restore

merge 1:1 interview__key membres__id using "$dataout/niv_pere_bio.dta", ///
    keepusing(rejet3 obs3)
drop _merge
```

**À retenir** : `preserve/restore` encadre un bloc de transformation temporaire, `tempfile` + `save` + `merge` + `restore` est l'idiome pour enrichir la table principale avec un calcul dérivé.

---

## Pattern roster et reshape <a id="roster"></a>

Certains tableaux du questionnaire (personnel, dépôts par région, crédits par secteur) sont exportés comme **rosters** dans Survey Solutions. Deux formes possibles :

### Forme 1 — Variables numérotées dans le fichier principal
```
s02aq02_2a_1, s02aq02_2a_2, s02aq02_2a_3, s02aq02_2a_99  // (Région 1, 2, 3, Total)
```

**Pattern** : loop sur les régions
```stata
forvalues r = 1/3 {
    gen rejet_reg`r' = (!missing(s02aq02_2a_`r') & s02aq02_2a_`r' < 0)
    gen obs_reg`r'   = "Dépôts négatifs pour région `r'" if rejet_reg`r' == 1
}

// Cohérence total = somme régions
gen somme_regions = s02aq02_2a_1 + s02aq02_2a_2 + s02aq02_2a_3
gen rejet_tot_reg = (!missing(s02aq02_2a_99) & s02aq02_2a_99 != somme_regions)
gen obs_tot_reg   = "Total régional " + string(s02aq02_2a_99) ///
                  + " ≠ somme des régions " + string(somme_regions) if rejet_tot_reg == 1
```

### Forme 2 — Fichier roster séparé
```
s02aq02_2_me_SEN2025.dta  // une ligne par région par interview
```

**Pattern** :
```stata
use "$datain/s02aq02_2_me_${pays}.dta", clear  // 1 ligne = 1 région
merge m:1 interview__key interview__id using "$datain/s01a_${pays}", ///
    keepusing(s01aq02)
keep if _merge == 3

gen rejet_reg = (!missing(s02aq02_2a) & s02aq02_2a < 0)
gen obs_reg   = "Dépôts négatifs (région " + string(s02aq02_2__rowcode) ///
              + ") pour " + s01aq02 if rejet_reg == 1
```

**Règle** : identifier en amont (via `ds` ou `describe using ...`) quelle forme adopte la base exportée pour la section traitée. Ne jamais présumer.

---

## Construction de messages avec `string()` <a id="messages"></a>

Les messages de rejet contiennent souvent des valeurs numériques à insérer. Deux pièges :

### Piège 1 — Concaténation numérique
```stata
// ERREUR :
gen obs = "Valeur " + s01aq27aa + " invalide"  // ne compile pas si numérique

// CORRECT :
gen obs = "Valeur " + string(s01aq27aa) + " invalide"
```

### Piège 2 — Missing values silencieuses
```stata
// Si s02aq02_1f est missing, string(.) retourne "."
// Le message devient "Total déclaré : . FCFA..." ce qui n'est pas clair
// Toujours protéger avec !missing()
gen obs = "Total " + cond(missing(s02aq02_1f), "non renseigné", string(s02aq02_1f)) ///
        + " pour " + s01aq02 if rejet1 == 1
```

### Format numérique avec séparateurs de milliers
```stata
// Pour les grands montants, utiliser format "%15.0fc"
gen obs = "Capital " + string(s01aq26a, "%15.0fc") + " FCFA" if rejet == 1
// affiche "1,234,567" au lieu de "1234567"
```

### Templates de messages par gravité

Convention à appliquer dans les messages générés :

| Gravité | Préfixe |
|---|---|
| Bloquante | `"RGXX — ERREUR — "` |
| Importante | `"RGXX — Incohérence — "` |
| Avertissement | `"RGXX — Avertissement — "` |

---

## Fin de programme : compilation <a id="compilation"></a>

À la fin de chaque `RejetSXX.do`, ne garder que les identifiants et les variables de rejet, puis sauvegarder dans un fichier attendu par `ProgPrincipal.do` ou par le `generer_rapports.py`.

```stata
// Convertir les paires rejet/obs en format long
keep interview__key interview__id responsible supervisor s01aq02 s01aq01 rejet* obs*

// Option A : garder le format wide (1 ligne par interview, rejet0...rejet50)
save "$dataout/rejets_s02a_${pays}.dta", replace

// Option B : pivoter en long (1 ligne par couple interview × règle déclenchée)
preserve
local n_rules : word count `r(vars)'
gen long id = _n
reshape long rejet obs, i(id interview__key interview__id) j(rule_num)
keep if rejet == 1
drop id
save "$dataout/rejets_s02a_long_${pays}.dta", replace
restore
```

### Concaténation finale (dans `ProgPrincipal.do`)

```stata
// Compilation de tous les rejets en un seul fichier
use "$dataout/rejets_s01a_${pays}_long.dta", clear
append using "$dataout/rejets_s02a_${pays}_long.dta"
append using "$dataout/rejets_s03_${pays}_long.dta"
// ...
append using "$dataout/rejets_s08g_${pays}_long.dta"

// Enrichir avec libellé de la règle (à croiser avec une table de correspondance)
merge m:1 regle_id using "$programs/libelles_regles.dta", keepusing(regle_libelle gravite)

save "$dataout/All_incoherence.dta", replace
```

---

## Checklist de qualité d'un do-file généré

Avant de valider un `RejetSXX.do` généré par le skill :

- [ ] Les globals `$datain`, `$dataout`, `$version`, `$pays` sont utilisés partout.
- [ ] Les merges initiaux se font sur `interview__key interview__id`, jamais sur `interview__id` seul.
- [ ] Chaque `merge` est suivi de `keep if _merge == 3` et de `cap drop _merge`.
- [ ] Le filtre sur `s01aq17 == 1` (consentement) est posé en tête.
- [ ] Chaque règle a son couple `rejetN` / `obsN`.
- [ ] Les messages citent le **nom de l'institution** (`s01aq02`) pour faciliter le retour terrain.
- [ ] Les valeurs numériques passent par `string()` dans les messages.
- [ ] La numérotation des règles ne chevauche pas celle d'un autre do-file.
- [ ] Le fichier de sortie est sauvegardé dans `$dataout` avec un nom stable.
- [ ] Pas d'`exit` prématuré, pas de `list` qui spam le log sur des bases de production.
