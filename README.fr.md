# Tacrescendo

**Langues :** [Português (Brasil)](README.pt-BR.md) · [English](README.en.md) · [Español](README.es.md) · [Italiano](README.it.md) · **Français** · [Deutsch](README.de.md)

Suivi de la croissance de l'enfant de **0 à 60 mois (0 à 5 ans)** avec les
courbes de référence de l'**OMS (WHO Child Growth Standards, 2006)** — les mêmes
adoptées par la **Société brésilienne de pédiatrie (SBP)** et le **ministère de
la Santé du Brésil** dans le Carnet de l'enfant.

L'application fonctionne **100 % dans le navigateur de l'utilisateur** grâce à
**Shinylive/WebR (WebAssembly)** : aucune mesure, date de naissance ou donnée
personnelle n'est envoyée à un serveur. L'hébergement est statique et gratuit sur
**GitHub Pages**.

> **Avis important :** ce graphique n'offre qu'une vue d'ensemble pour le suivi.
> Toute interprétation diagnostique doit être réalisée par le **pédiatre**. Une
> mesure isolée dit rarement quelque chose à elle seule : ce qui compte le plus,
> c'est la tendance dans le temps.

---

## Sommaire

- [Ce que fait l'application](#ce-que-fait-lapplication)
- [Langues](#langues)
- [Confidentialité et architecture](#confidentialité-et-architecture)
- [Comment utiliser](#comment-utiliser)
- [Exécution locale](#exécution-locale)
- [Tests](#tests)
- [Build Shinylive et déploiement sur GitHub Pages](#build-shinylive-et-déploiement-sur-github-pages)
- [Données officielles, méthode LMS et validation](#données-officielles-méthode-lms-et-validation)
- [Mise à jour des données](#mise-à-jour-des-données)
- [Structure du dépôt](#structure-du-dépôt)
- [Licences](#licences)
- [Limites et portée clinique](#limites-et-portée-clinique)
- [Références](#références)

---

## Ce que fait l'application

- **Indicateurs pris en charge :** Poids (kg), Longueur/Taille (cm) et IMC
  (kg/m²), de 0 à 60 mois, pour les garçons et les filles.
- **Courbes de référence :** bandes P3–P15, P15–P85 (centrale) et P85–P97,
  ligne médiane P50 et transition explicite de la longueur allongée à la taille
  debout à 24 mois.
- **Calcul exact :** score Z et percentile estimé par la méthode LMS avec les
  paramètres publics $L$, $M$, $S$ des tables officielles de l'OMS, par jour
  d'âge (0 à 1856 jours).
- **IMC automatique :** calculé lorsque le poids et la longueur/taille sont
  saisis dans la même ligne/mesure.
- **Parcours guidé par étapes :**
  1. Profil de base (sexe biologique de la courbe et date de naissance
     facultative — sans elle, l'âge peut être saisi en jours, mois ou années
     pour chaque ligne) ;
  2. Choix de la courbe (indicateur) et fenêtre d'âge (0–2 ou 0–5 ans) ;
  3. Tableau réactif des mesures (ajouter/supprimer des lignes ; remplissez
     seulement le poids, seulement la taille, ou les deux) ;
  4. Graphique avec les points de l'enfant, ligne de tendance, étiquettes
     lisibles et téléchargement PNG haute résolution ;
  5. Contenu éducatif : guide de mesure à la maison repliable, explication des
     percentiles/scores Z et note sur le périmètre crânien.
- **Validation bienveillante et non alarmiste :** bloque les valeurs
  négatives/nulles et les unités inversées (p. ex. poids en grammes saisi comme
  `3500`, taille en mètres comme `0.65`) ; avertit sur les limites biologiques
  de score Z de l'OMS, les dates incohérentes, les mesures en double et une
  baisse brutale de la taille. **Rien n'est supprimé silencieusement** : les
  valeurs douteuses restent visibles pour vérification.
- **Multilingue :** interface complète en portugais (Brésil, par défaut),
  anglais (É.-U.), espagnol, italien, français et allemand, avec un sélecteur en
  haut de la page.
- **Brouillon local facultatif :** télécharger/charger un CSV et
  enregistrer/restaurer dans le `localStorage` du navigateur, sans backend.
- **Périmètre crânien volontairement exclu :** la mesure exige un mètre ruban
  inextensible standardisé et des repères anatomiques précis ; de petits écarts
  techniques modifient fortement l'interprétation clinique et elle doit être
  prise et évaluée lors de la consultation pédiatrique.

Le graphique PNG exporté inclut automatiquement le pied de page avec la source
OMS et l'avis indiquant que l'interprétation diagnostique revient exclusivement
au pédiatre.

---

## Langues

L'application peut être utilisée en **six langues**, sélectionnables dans le
coin supérieur droit de la page :

| Langue | Code | README |
| --- | --- | --- |
| Português (Brasil) — par défaut | `pt-BR` | `README.md` / `README.pt-BR.md` |
| English (US) | `en-US` | [`README.en.md`](README.en.md) |
| Español | `es` | [`README.es.md`](README.es.md) |
| Italiano | `it` | [`README.it.md`](README.it.md) |
| Français | `fr` | [`README.fr.md`](README.fr.md) |
| Deutsch | `de` | [`README.de.md`](README.de.md) |

- Tous les textes de l'interface, les messages de validation, les résumés, les
  étiquettes du graphique, le pied de page clinique, le guide de mesure et les
  notifications sont traduits.
- Les dictionnaires se trouvent dans `inst/translations/<code>.json` (un JSON
  par langue, avec les mêmes clés) et sont résolus par `R/i18n.R` (`tr()`,
  `normalize_lang()`, `supported_languages()`), avec repli automatique sur
  `pt-BR`.
- Les nombres, dates et âges suivent la langue : `en-US` utilise le point décimal
  et `mm/dd/aaaa` ; les autres utilisent la virgule décimale et `dd/mm/aaaa`.
- Le changement de langue conserve les données saisies, le graphique et le
  brouillon.
- Les README traduits suivent la convention du code de langue dans le nom du
  fichier (`README.<code>.md`), avec un sélecteur de langues en tête de chacun.

---

## Confidentialité et architecture

- **Exécution 100 % côté client (WebAssembly) :** l'application est exportée avec
  `shinylive::export()` et fonctionne entièrement dans le navigateur via WebR.
  Il n'existe aucun serveur applicatif, base de données ou télémétrie.
- **Hébergement statique :** le dossier généré (`docs/`) ne contient que du HTML,
  du JS, du WebAssembly et les données intégrées ; il peut être publié sur GitHub
  Pages (ou tout hébergement statique).
- **Données intégrées :** les courbes prétraitées se trouvent dans
  `inst/extdata/who_curves_0_60m.rds` (~146 Ko) et sont lues par l'application
  sans aucun accès à internet pendant l'utilisation.
- **Front-end :** Shiny + `bslib` + `ggplot2` + `dplyr` + `jsonlite` — des
  paquets légers disponibles dans le dépôt WebR. Aucune dépendance à
  `rhandsontable`, `DT` ou d'autres widgets lourds ; le tableau des mesures est
  natif et réactif.
- **Modules Shiny :** `app.R` n'est que l'orchestrateur (charge `R/`, compose les
  cartes des étapes et relie les modules). Chaque étape possède son propre
  fichier avec UI et server encapsulés :
  - `R/i18n.R` — résolution de la langue, lecture des dictionnaires JSON et
    `tr()` ;
  - `R/mod_profile.R` — profil (sexe, date de naissance facultative) ;
  - `R/mod_curve.R` — indicateur, fenêtre d'âge et textes d'aide ;
  - `R/mod_measurements.R` — lignes dynamiques, résumé avec Z/percentile et
    validations ;
  - `R/mod_draft.R` — brouillon local (CSV et `localStorage`) ;
  - `R/mod_plot.R` — résumé de la dernière mesure, graphique et PNG.

  Les modules communiquent par des réactifs et des listes de retour (`values`,
  `prepared`, `collect_rows()`, `replace_rows()`, `set_profile()`,
  `set_curve()`), ce qui maintient la logique pure (`age_utils`, `growth_math`,
  `validate_inputs`, `plot_growth`, `draft_utils`) indépendante de Shiny et
  testable sans navigateur.

---

## Comment utiliser

1. **Profil :** choisissez garçon ou fille (sexe biologique servant de référence
   à la courbe). Si vous connaissez la date de naissance, indiquez-la pour que
   l'âge soit calculé automatiquement ; sinon cochez « Je ne connais pas la date
   de naissance » et indiquez l'âge pour chaque mesure.
2. **Courbe :** choisissez ce que vous souhaitez suivre (Poids, Longueur/Taille
   ou IMC) et la fenêtre d'âge du graphique (0–2 ou 0–5 ans).
3. **Mesures :** cliquez sur « + Ajouter une mesure » et remplissez seulement ce
   que vous avez sur chaque ligne. Le résumé affiche l'âge, la valeur, le score Z,
   le percentile et la situation ; les messages de vérification apparaissent
   juste en dessous, sans effacer les valeurs.
4. **Graphique :** la courbe se met à jour à la saisie. Utilisez
   « Télécharger le graphique (PNG) » pour exporter une image 1440 × 1056 px
   prête pour la consultation.
5. **Brouillon :** « Télécharger le brouillon (CSV) », « Charger un CSV »,
   « Enregistrer dans ce navigateur » et « Restaurer depuis le navigateur »
   conservent le profil et les mesures uniquement sur votre appareil.

Astuce : le panneau « Comprendre et mesurer mieux » propose des conseils
pratiques pour peser et mesurer à la maison plus précisément.

---

## Exécution locale

Prérequis : R (testé avec R 4.6), paquets `shiny`, `bslib`, `ggplot2`, `dplyr`
et `jsonlite`. Pour les tests : `testthat`, `shinytest2`, `pkgload`. Pour
l'export : `shinylive`. Pour régénérer les données : `readxl`, `yaml`, `digest`.

```r
# 1. (Facultatif) régénérer les données à partir des tables publiques de l'OMS
#    inst/extdata/who_curves_0_60m.rds est déjà versionné dans le dépôt.
Rscript data-raw/build_who_lms.R

# 2. Lancer l'application localement
Rscript -e 'shiny::runApp(".")'
```

L'application peut aussi être servie comme paquet en développement :

```r
pkgload::load_all()
shiny::runApp(".")
```

### Générer le site statique Shinylive

```r
Rscript scripts/export_shinylive.R
# Servir via HTTP (le service worker/WebAssembly ne fonctionne pas en file://)
Rscript -e 'httpuv::runStaticServer("docs")'
# ouvrir http://127.0.0.1:8080
```

Le script effectue un *staging* minimal (`app.R`, `R/`, `inst/extdata/`,
`inst/translations/`) avant d'appeler `shinylive::export()`. Cela évite
d'empaqueter `tests/`, `data-raw/` et `scripts/` dans le bundle WebAssembly et
empêche d'inclure par erreur des dépendances de développement (`shinytest2`,
`readxl`, `yaml`).

---

## Tests

Les tests couvrent les points pertinents — ils ne sont pas exhaustifs, mais
couvrent le cœur mathématique, les règles de validation, l'internationalisation
et le parcours principal de l'interface.

```r
# Tous les tests (unitaires + shinytest2)
testthat::test_local()

# Cœur uniquement (rapide, sans navigateur)
testthat::test_local(filter = "age_utils|growth_math|validate_inputs|data|draft_utils|i18n")
```

- `tests/testthat/test-age_utils.R` : conversion dates ↔ jours, mois/années,
  transition à 24 mois (jour 731), formatage de l'âge.
- `tests/testthat/test-growth_math.R` : formule LMS (comparée aux valeurs
  officielles de l'OMS), IMC, Z/percentile, inverse, classification descriptive,
  résumé de la dernière mesure, données du graphique, étiquettes et génération
  PNG.
- `tests/testthat/test-validate_inputs.R` : unités inversées (grammes/mètres),
  valeurs négatives, limites biologiques de Z, âges hors 0–60 mois, dates futures
  ou antérieures à la naissance, doublons, baisse de taille et garantie que les
  avertissements n'effacent pas les données.
- `tests/testthat/test-data.R` : intégrité du jeu consolidé (6 courbes ×
  1857 jours), percentiles ordonnés, `measure_type` à la transition et valeurs de
  référence à la naissance/5 ans.
- `tests/testthat/test-draft_utils.R` : normalisation des lignes, aller-retour
  CSV, valeurs par défaut sûres et rejet d'un fichier invalide.
- `tests/testthat/test-i18n.R` : complétude et parité des clés entre les six
  langues, marqueurs de formatage, normalisation des codes de langue, traductions
  de l'âge/des nombres/des dates, validations, résumé et graphique dans chaque
  langue.
- `tests/testthat/test-app.R` (**shinytest2**) : avis permanents et note sur le
  périmètre crânien ; parcours par étapes (avec les IDs des modules `profile-*`,
  `curve-*`, `measurements-*`, `draft-*`, `plot-*`) ; saisie réactive et ligne
  dynamique ; résumé avec Z/percentile/IMC ; validations visuelles ;
  téléchargement PNG (signature et dimensions) ; mode dates ;
  téléchargement/réimport CSV ; brouillon `localStorage` ; suppression de ligne.
- `tests/testthat/test-app-i18n.R` (**shinytest2**) : changement de langue en
  temps réel (en-US, de, es, it, fr), conservation des données saisies, handlers
  dynamiques (brouillon et PNG) après changement et absence d'erreurs JS.
- L'export Shinylive a aussi été validé manuellement dans Chromium headless
  (WebAssembly) : calcul Z/percentile, graphique rendu, validation des unités,
  changement de langue et téléchargement PNG 1440 × 1056 généré par le Cairo de
  WebR.

Les tests d'interface nécessitent un navigateur Chromium/Chrome. Définissez
`CHROMOTE_CHROME=/chemin/vers/chromium` si besoin ; sans navigateur, ils sont
ignorés avec `skip()`.

---

## Build Shinylive et déploiement sur GitHub Pages

### `.github/workflows/deploy-shinylive.yml`

À chaque push sur `main` (ou lancement manuel) :

1. installe uniquement les paquets légers nécessaires (`shiny`, `bslib`,
   `ggplot2`, `dplyr`, `jsonlite`, `testthat`, `shinytest2`, `pkgload`,
   `shinylive`) ;
2. exécute `testthat::test_local()` (unitaires + shinytest2) ;
3. exécute `Rscript scripts/export_shinylive.R`, qui appelle
   `shinylive::export()` pour générer `docs/` ;
4. publie `docs/` sur GitHub Pages avec `actions/configure-pages`,
   `actions/upload-pages-artifact` et `actions/deploy-pages`.

Pour l'activer : dans GitHub, allez dans **Settings → Pages → Build and
deployment** et choisissez **Source: GitHub Actions**. L'adresse devient
`https://<utilisateur>.github.io/<dépôt>/`.

### `.github/workflows/update-data.yml`

S'exécute mensuellement, à la demande et lors de modifications dans `data-raw/` :

1. télécharge les tables publiques de l'OMS et valide les checksums SHA-256
   versionnés dans `data-raw/sources.yml` ;
2. régénère `inst/extdata/who_curves_0_60m.rds` de façon déterministe (le même
   ensemble de tables produit toujours le même fichier) ;
3. exécute les tests de données/mathématiques/validation ;
4. commit et pousse automatiquement les artefacts seulement s'ils changent — ce
   qui déclenche le déploiement du site mis à jour.

---

## Données officielles, méthode LMS et validation

### Sources

- Portail des normes : <https://www.who.int/tools/child-growth-standards>
- Catalogue des indicateurs (0–5 ans) : <https://www.who.int/tools/child-growth-standards/standards>
- Poids pour l'âge : <https://www.who.int/tools/child-growth-standards/standards/weight-for-age>
- Longueur/taille pour l'âge : <https://www.who.int/tools/child-growth-standards/standards/length-height-for-age>
- IMC pour l'âge : <https://www.who.int/toolkits/child-growth-standards/standards/body-mass-index-for-age-bmi-for-age>
- Méthodes et développement (OMS 2006) : <https://www.who.int/publications/i/item/924154693X>
- Spécification SAS / critères de nettoyage (`igrowup`) : <https://cdn.who.int/media/docs/default-source/child-growth/child-growth-standards/software/readme-sas.pdf?sfvrsn=5308a21e_2>

Les **tables étendues par jour** (0 à 1856 jours) sont utilisées, en version
z-score (paramètres $L, M, S$) et en version percentiles (servant de vérification
indépendante). Les URL et checksums SHA-256 sont versionnés dans
[`data-raw/sources.yml`](data-raw/sources.yml).

### Méthode LMS

Pour chaque âge (en jours), sexe et indicateur, l'OMS publie $L$, $M$ et $S$. Le
score Z d'une mesure $X$ est :

$$
Z = \frac{(X/M)^L - 1}{L \cdot S} \quad (L \ne 0), \qquad
Z = \frac{\ln(X/M)}{S} \quad (L = 0)
$$

et l'inverse, utilisé pour tracer les courbes :

$$
X = M \cdot (1 + L \cdot S \cdot Z)^{1/L}, \qquad X = M \cdot e^{S Z} \ (L = 0)
$$

Le percentile estimé est $\Phi(Z) \times 100$. Pour les percentiles fixes,
$Z = \Phi^{-1}(p)$ avec $p \in \{0{,}03; 0{,}15; 0{,}50; 0{,}85; 0{,}97\}$.
L'application arrondit l'âge au jour entier le plus proche et interpole
linéairement $L$, $M$ et $S$ lorsque l'âge est fractionnaire, sans franchir la
transition de 24 mois.

### Transition à 24 mois

- **Jours 0 à 730 :** longueur allongée (`length`).
- **Jours 731 à 1856 :** taille debout (`height`).
- Les courbes longueur/taille et IMC présentent une petite discontinuité à
  24 mois (la taille debout est inférieure d'environ 0,7 cm) ; le graphique
  marque cette transition et le texte éducatif explique qu'une légère baisse à ce
  point peut être attendue.
- Un âge saisi comme « 24 mois » est converti en 731 jours (taille debout).

### Limites biologiques du score Z

Utilisées comme **déclencheur d'avertissement pour vérifier la saisie** (jamais
pour supprimer des données silencieusement), selon la référence OMS/`igrowup` :

| Indicateur | Plage acceptée sans avertissement |
| --- | --- |
| Poids pour l'âge (`ZWEI`) | −6 à +5 |
| Longueur/Taille pour l'âge (`ZLEN`) | −6 à +6 |
| IMC pour l'âge (`ZBMI`) | −5 à +5 |

### Validations du pipeline de données (`data-raw/`)

- checksum SHA-256 de chaque table par rapport à `sources.yml` ;
- schéma des colonnes, 1857 lignes par courbe, jours 0..1856 sans doublons ni
  `NA` ;
- $M > 0$, $S > 0$ et $L$ dans une plage plausible ;
- recalcul de P3/P15/P50/P85/P97 par la formule LMS et comparaison avec les tables
  officielles de percentiles (écart maximal observé ≈ 0,0005) ;
- percentiles strictement croissants à tous les âges ;
- valeurs de contrôle à la naissance et à 60 mois et présence de la baisse
  attendue longueur → taille à 731 jours.

---

## Mise à jour des données

Le workflow `update-data.yml` exécute le pipeline et commit automatiquement les
artefacts seulement si l'un d'eux change. Si l'OMS publie une révision des
tables, le checksum échouera explicitement — c'est intentionnel afin de garantir
une revue humaine. Après avoir inspecté les nouvelles tables :

```bash
TACRESCENDO_UPDATE_CHECKSUMS=true Rscript data-raw/build_who_lms.R
Rscript -e 'testthat::test_local(filter = "age_utils|growth_math|validate_inputs|data")'
```

Vérifiez le diff de `data-raw/sources.yml` (nouveaux checksums) et de
`inst/extdata/who_curves_0_60m.rds`, puis ouvrez une PR décrivant la modification.

---

## Structure du dépôt

```text
tacrescendo/
├── .github/workflows/
│   ├── update-data.yml         # Valide les sources publiques et régénère les données (commit auto)
│   └── deploy-shinylive.yml    # Teste, exporte avec Shinylive et publie sur Pages
├── data-raw/
│   ├── sources.yml             # URL officielles, checksums SHA-256 et limites de Z
│   ├── fetch_and_parse_who.R   # Téléchargement, parsing et validation des tables
│   └── build_who_lms.R         # Génère inst/extdata/who_curves_0_60m.rds
├── inst/extdata/
│   └── who_curves_0_60m.rds    # Courbes OMS prétraitées (LMS + P3..P97)
├── inst/translations/
│   ├── pt-BR.json              # Dictionnaire portugais (par défaut)
│   ├── en-US.json              # English (US)
│   ├── es.json                 # Español
│   ├── it.json                 # Italiano
│   ├── fr.json                 # Français
│   └── de.json                 # Deutsch
├── R/
│   ├── i18n.R                  # Langues prises en charge, dictionnaires JSON et tr()
│   ├── age_utils.R             # Âge (dates, jours, mois, années) et transition 24m
│   ├── growth_math.R           # Chargement, IMC, LMS (Z/percentile), formatage
│   ├── validate_inputs.R       # Validation bienveillante et préparation du tableau
│   ├── plot_growth.R           # ggplot2 avec bandes, points, étiquettes et pied
│   ├── ui_content.R            # Textes éducatifs, composants, JS et CSS
│   ├── draft_utils.R           # Fonctions pures du brouillon (CSV/JSON)
│   ├── utils.R                 # Utilitaires internes
│   ├── mod_profile.R           # Module 1 : profil de base
│   ├── mod_curve.R             # Module 2 : choix de la courbe
│   ├── mod_measurements.R      # Module 3 : tableau réactif, résumé et validation
│   ├── mod_draft.R             # Module 3b : brouillon local (CSV/localStorage)
│   └── mod_plot.R              # Module 4 : résumé, graphique et PNG
├── man/                        # Documentation roxygen2
├── scripts/
│   └── export_shinylive.R      # Staging minimal + shinylive::export() -> docs/
├── tests/testthat/
│   ├── helper-app.R
│   ├── test-age_utils.R
│   ├── test-growth_math.R
│   ├── test-validate_inputs.R
│   ├── test-draft_utils.R
│   ├── test-i18n.R
│   ├── test-data.R
│   ├── test-app.R              # shinytest2 (parcours principal)
│   └── test-app-i18n.R         # shinytest2 (changement de langue)
├── app.R                       # Orchestrateur léger des modules Shiny
├── DESCRIPTION                 # Métadonnées et dépendances (WebR/Shinylive)
├── NAMESPACE                   # Généré par roxygen2
├── LICENSE                     # MIT (code) + note CC BY 4.0 (contenus)
├── README.md                   # Documentation principale (pt-BR)
├── README.pt-BR.md             # Version pt-BR avec code de langue explicite
├── README.en.md                # English (US)
├── README.es.md                # Español
├── README.it.md                # Italiano
├── README.fr.md                # Français
└── README.de.md                # Deutsch
```

`docs/` est généré par la CI (et par `scripts/export_shinylive.R`) et n'est pas
versionné.

---

## Licences

- **Code source :** [MIT](LICENSE).
- **Textes éducatifs, guides, avis et artefacts dérivés :** [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/),
  avec attribution à l'OMS, à la SBP et au ministère de la Santé du Brésil pour
  les courbes et références publiques.
- **Courbes de référence :** dérivées des normes publiques *WHO Child Growth
  Standards* (2006), © Organisation mondiale de la Santé, utilisées avec
  attribution.

---

## Limites et portée clinique

- **Ne constitue pas un dispositif médical ni un outil de diagnostic.**
  L'application aide à suivre la tendance de croissance ; l'interprétation
  clinique revient au pédiatre.
- Les courbes de l'OMS décrivent des enfants sains dans des conditions
  favorables ; les prématurés, maladies chroniques et syndromes spécifiques
  peuvent nécessiter leurs propres courbes ou corrections (p. ex. âge corrigé),
  hors périmètre.
- **Périmètre crânien non inclus**, pour les raisons techniques et cliniques
  expliquées dans l'application elle-même.
- L'IMC n'est calculé que lorsque le poids et la longueur/taille sont saisis sur
  la même ligne ; les mesures de dates différentes ne sont pas combinées
  automatiquement.
- Les valeurs extrêmes génèrent des **avertissements** de plausibilité, pas des
  blocages silencieux ; la décision de vérifier appartient à l'utilisateur.
- Les tables étendues de l'OMS utilisées couvrent 0 à 1856 jours (0 à 60 mois
  dans le périmètre de l'application ; le dernier tronçon s'étend jusqu'à
  ~61 mois dans les tables officielles). La limite d'âge acceptée est
  1856 jours.
- Le premier chargement du site télécharge le runtime WebAssembly et les paquets
  (dizaines de Mo) et peut prendre des dizaines de secondes ; les chargements
  suivants utilisent le cache du navigateur / service worker.

---

## Références

- WORLD HEALTH ORGANIZATION. **WHO Child Growth Standards: Length/height-for-age,
  weight-for-age, weight-for-length, weight-for-height and body mass index-for-age:
  Methods and development.** Genève : OMS, 2006.
  <https://www.who.int/publications/i/item/924154693X>
- WORLD HEALTH ORGANIZATION. **WHO Child Growth Standards: Training course on
  child growth assessment.** Genève : OMS, 2008.
- WORLD HEALTH ORGANIZATION. **Child growth standards — indicateurs et tables
  étendues.** <https://www.who.int/tools/child-growth-standards/standards>
- SOCIEDADE BRASILEIRA DE PEDIATRIA. **Évaluation de la croissance de l'enfant**
  (matériel scientifique et courbes de référence de l'OMS).
  <https://www.sbp.com.br/>
- BRÉSIL. Ministère de la Santé. **Caderneta da Criança : Passaporte para a
  saúde (Carnet de l'enfant).** Brasília : Ministère de la Santé.
  <https://www.gov.br/saude/pt-br/composicao/saps/caderneta-da-crianca>
- SHINYLIVE / WebR. **R in the browser.** <https://posit-dev.github.io/r-shinylive/>
  et <https://docs.r-wasm.org/webr/latest/>
