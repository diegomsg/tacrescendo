# Tacrescendo

**Languages:** [Português (Brasil)](README.pt-BR.md) · **English** · [Español](README.es.md) · [Italiano](README.it.md) · [Français](README.fr.md) · [Deutsch](README.de.md)

Child growth tracking from **0 to 60 months (0 to 5 years)** using the **WHO
(WHO Child Growth Standards, 2006)** reference curves — the same curves adopted
by the **Brazilian Society of Pediatrics (SBP)** and the **Brazilian Ministry of
Health** in the Child Health Booklet.

The app runs **100% in the user's browser** thanks to **Shinylive/WebR
(WebAssembly)**: no measurement, date of birth or personal data is sent to any
server. Hosting is static and free on **GitHub Pages**.

> **Important notice:** this chart provides only a general overview for
> tracking. Any diagnostic interpretation must be made by the **pediatrician**.
> A single measurement rarely means much on its own: what matters most is the
> trend over time.

---

## Table of contents

- [What the app does](#what-the-app-does)
- [Languages](#languages)
- [Privacy and architecture](#privacy-and-architecture)
- [How to use](#how-to-use)
- [Running locally](#running-locally)
- [Tests](#tests)
- [Shinylive build and GitHub Pages deployment](#shinylive-build-and-github-pages-deployment)
- [Official data, LMS method and validation](#official-data-lms-method-and-validation)
- [Updating the data](#updating-the-data)
- [Repository structure](#repository-structure)
- [Licensing](#licensing)
- [Limitations and clinical scope](#limitations-and-clinical-scope)
- [References](#references)

---

## What the app does

- **Supported metrics:** Weight (kg), Length/Height (cm) and BMI (kg/m²), from
  0 to 60 months, for boys and girls.
- **Reference curves:** P3–P15, P15–P85 (central) and P85–P97 bands, P50 median
  line, and an explicit transition from recumbent length to standing height at
  24 months.
- **Exact calculation:** Z-score and estimated percentile using the LMS method
  with the public $L$, $M$, $S$ parameters from the WHO official tables, daily
  from 0 to 1856 days.
- **Automatic BMI:** calculated when weight and length/height are entered in
  the same row/measurement.
- **Guided flow in steps:**
  1. Basic profile (biological sex for the curve and optional date of birth —
     without it, age can be entered in days, months or years for each row);
  2. Curve choice (metric) and age window (0–2 or 0–5 years);
  3. Reactive measurement table (add/remove rows; fill in only weight, only
     height, or both);
  4. Chart with the child's points, connecting line, readable labels and
     high-resolution PNG download;
  5. Educational content: collapsible home measurement guide, explanation of
     percentiles/Z-scores and a note on head circumference.
- **Friendly, non-alarming validation:** blocks negative/zero values and swapped
  units (e.g., weight in grams entered as `3500`, height in metres as `0.65`);
  warns about WHO biological Z-score limits, inconsistent dates, duplicate
  measurements and sudden height decrease. **Nothing is silently deleted**:
  suspicious values remain visible for review.
- **Multi-language:** full interface in Portuguese (Brazil, default), English
  (US), Spanish, Italian, French and German, with a selector at the top of the
  page.
- **Optional local draft:** download/upload CSV and save/restore in the browser's
  own `localStorage`, with no backend.
- **Head circumference deliberately out of scope:** the measurement requires a
  standardized non-stretch tape and specific anatomical landmarks; small
  technical deviations significantly change the clinical interpretation, so it
  should be taken and assessed at the pediatric visit.

The exported PNG chart automatically includes a footer with the WHO source and
the notice that diagnostic interpretation is exclusively up to the pediatrician.

---

## Languages

The app can be used in **six languages**, selectable in the top-right corner of
the page:

| Language | Code | README |
| --- | --- | --- |
| Português (Brasil) — default | `pt-BR` | `README.md` / `README.pt-BR.md` |
| English (US) | `en-US` | [`README.en.md`](README.en.md) |
| Español | `es` | [`README.es.md`](README.es.md) |
| Italiano | `it` | [`README.it.md`](README.it.md) |
| Français | `fr` | [`README.fr.md`](README.fr.md) |
| Deutsch | `de` | [`README.de.md`](README.de.md) |

- All interface text, validation messages, summaries, chart labels, clinical
  footer, measurement guide and notifications are translated.
- Dictionaries live in `inst/translations/<code>.json` (one JSON per language,
  with the same keys) and are resolved by `R/i18n.R` (`tr()`,
  `normalize_lang()`, `supported_languages()`), with automatic fallback to
  `pt-BR`.
- Numbers, dates and ages follow the language: `en-US` uses a decimal point and
  `mm/dd/yyyy`; the others use a decimal comma and `dd/mm/yyyy`.
- Switching language preserves entered data, the chart and the draft.
- Localized READMEs follow the language-code filename convention
  (`README.<code>.md`), with a language selector at the top of each file.

---

## Privacy and architecture

- **100% client-side execution (WebAssembly):** the app is exported with
  `shinylive::export()` and runs entirely in the browser via WebR. There is no
  application server, database or telemetry.
- **Static hosting:** the generated folder (`docs/`) contains only HTML, JS,
  WebAssembly and embedded data, and can be published on GitHub Pages (or any
  static host).
- **Embedded data:** the pre-processed curves live in
  `inst/extdata/who_curves_0_60m.rds` (~146 KB) and are read by the app without
  any internet access during use.
- **Front-end:** Shiny + `bslib` + `ggplot2` + `dplyr` + `jsonlite` — lightweight
  packages available in the WebR repository. There is no dependency on
  `rhandsontable`, `DT` or other heavy widgets; the measurement table is native
  and reactive.
- **Shiny modules:** `app.R` is only the orchestrator (loads `R/`, composes the
  step cards and connects the modules). Each step has its own file with
  encapsulated UI and server:
  - `R/i18n.R` — language resolution, JSON dictionary loading and `tr()`;
  - `R/mod_profile.R` — profile (sex, optional date of birth);
  - `R/mod_curve.R` — metric, age window and contextual help;
  - `R/mod_measurements.R` — dynamic rows, summary with Z/percentile and
    validations;
  - `R/mod_draft.R` — local draft (CSV and `localStorage`);
  - `R/mod_plot.R` — latest measurement summary, chart and PNG.

  Modules communicate through reactives and return lists (`values`, `prepared`,
  `collect_rows()`, `replace_rows()`, `set_profile()`, `set_curve()`), keeping the
  pure logic (`age_utils`, `growth_math`, `validate_inputs`, `plot_growth`,
  `draft_utils`) independent of Shiny and testable without a browser.

---

## How to use

1. **Profile:** choose boy or girl (biological sex used as the curve reference).
   If you know the date of birth, enter it so age is calculated automatically;
   otherwise tick “I don't know the date of birth” and enter age for each
   measurement.
2. **Curve:** choose what to track (Weight, Length/Height or BMI) and the chart
   age window (0–2 or 0–5 years).
3. **Measurements:** click “+ Add measurement” and fill in only what you have in
   each row. The summary shows age, value, Z-score, percentile and status;
   review messages appear just below, without deleting values.
4. **Chart:** the curve updates as you type. Use “Download chart (PNG)” to export
   a 1440 × 1056 px image ready to bring to the pediatric visit.
5. **Draft:** “Download draft (CSV)”, “Load CSV”, “Save in this browser” and
   “Restore from browser” keep profile and measurements only on your device.

Tip: the “Understanding and measuring better” panel provides practical guidance
for weighing and measuring at home more accurately.

---

## Running locally

Prerequisites: R (tested with R 4.6), packages `shiny`, `bslib`, `ggplot2`,
`dplyr` and `jsonlite`. For tests: `testthat`, `shinytest2`, `pkgload`. For
exporting: `shinylive`. To regenerate data: `readxl`, `yaml`, `digest`.

```r
# 1. (Optional) regenerate data from the WHO public tables
#    inst/extdata/who_curves_0_60m.rds is already committed to the repository.
Rscript data-raw/build_who_lms.R

# 2. Run the app locally
Rscript -e 'shiny::runApp(".")'
```

The app can also be served as a development package:

```r
pkgload::load_all()
shiny::runApp(".")
```

### Generating the Shinylive static site

```r
Rscript scripts/export_shinylive.R
# Serve over HTTP (the service worker/WebAssembly does not work on file://)
Rscript -e 'httpuv::runStaticServer("docs")'
# open http://127.0.0.1:8080
```

The script performs a minimal *staging* (`app.R`, `R/`, `inst/extdata/`,
`inst/translations/`) before calling `shinylive::export()`. This avoids bundling
`tests/`, `data-raw/` and `scripts/` into the WebAssembly bundle and prevents
development dependencies (`shinytest2`, `readxl`, `yaml`) from being included by
mistake.

---

## Tests

The tests map the relevant points — they are not exhaustive, but they cover the
mathematical core, validation rules, internationalization and the main interface
flow.

```r
# All tests (unit + shinytest2)
testthat::test_local()

# Core only (fast, no browser)
testthat::test_local(filter = "age_utils|growth_math|validate_inputs|data|draft_utils|i18n")
```

- `tests/testthat/test-age_utils.R`: date ↔ day conversion, months/years,
  24-month transition (day 731), age formatting.
- `tests/testthat/test-growth_math.R`: LMS formula (compared against official WHO
  values), BMI, Z/percentile, inverse, descriptive classification, latest
  measurement summary, chart data, labels and PNG generation.
- `tests/testthat/test-validate_inputs.R`: swapped units (grams/metres),
  negative values, biological Z limits, ages outside 0–60 months, future dates
  or dates before birth, duplicates, height decrease and the guarantee that
  warnings do not delete data.
- `tests/testthat/test-data.R`: integrity of the consolidated dataset (6 curves ×
  1857 days), ordered percentiles, `measure_type` at the transition and
  reference values at birth/5 years.
- `tests/testthat/test-draft_utils.R`: row normalization, CSV round-trip, safe
  defaults and rejection of invalid files.
- `tests/testthat/test-i18n.R`: completeness and key parity across the six
  languages, formatting placeholders, language-code normalization, translations
  of age/numbers/dates, validations, summary and chart in each language.
- `tests/testthat/test-app.R` (**shinytest2**): permanent notices and head
  circumference note; step flow (with module IDs `profile-*`, `curve-*`,
  `measurements-*`, `draft-*`, `plot-*`); reactive input and dynamic row;
  summary with Z/percentile/BMI; visual validations; PNG download (signature and
  dimensions); date mode; CSV download/re-import; `localStorage` draft; row
  removal.
- `tests/testthat/test-app-i18n.R` (**shinytest2**): real-time language switching
  (en-US, de, es, it, fr), preservation of entered data, dynamic handlers (draft
  and PNG) after switching and absence of JS errors.
- The Shinylive export has also been manually validated in headless Chromium
  (WebAssembly): Z/percentile calculation, rendered chart, unit validation,
  language switching and a 1440 × 1056 PNG download generated by WebR's Cairo.

The interface tests require a Chromium/Chrome browser. Set
`CHROMOTE_CHROME=/path/to/chromium` if needed; without a browser they are
skipped with `skip()`.

---

## Shinylive build and GitHub Pages deployment

### `.github/workflows/deploy-shinylive.yml`

On every push to `main` (or manual dispatch):

1. installs only the required lightweight packages (`shiny`, `bslib`, `ggplot2`,
   `dplyr`, `jsonlite`, `testthat`, `shinytest2`, `pkgload`, `shinylive`);
2. runs `testthat::test_local()` (unit + shinytest2);
3. runs `Rscript scripts/export_shinylive.R`, which calls `shinylive::export()`
   to generate `docs/`;
4. publishes `docs/` to GitHub Pages with `actions/configure-pages`,
   `actions/upload-pages-artifact` and `actions/deploy-pages`.

To enable it: in GitHub, go to **Settings → Pages → Build and deployment** and
choose **Source: GitHub Actions**. The address becomes
`https://<user>.github.io/<repository>/`.

### `.github/workflows/update-data.yml`

Runs monthly, on demand and on changes under `data-raw/`:

1. downloads the WHO public tables and validates the SHA-256 checksums versioned
   in `data-raw/sources.yml`;
2. regenerates `inst/extdata/who_curves_0_60m.rds` deterministically (the same
   set of tables always produces the same file);
3. runs the data/math/validation tests;
4. commits and pushes the artifacts automatically only if they change — which
   triggers deployment of the updated site.

---

## Official data, LMS method and validation

### Sources

- Standards portal: <https://www.who.int/tools/child-growth-standards>
- Indicator catalogue (0–5 years): <https://www.who.int/tools/child-growth-standards/standards>
- Weight-for-age: <https://www.who.int/tools/child-growth-standards/standards/weight-for-age>
- Length/height-for-age: <https://www.who.int/tools/child-growth-standards/standards/length-height-for-age>
- BMI-for-age: <https://www.who.int/toolkits/child-growth-standards/standards/body-mass-index-for-age-bmi-for-age>
- Methods and development (WHO 2006): <https://www.who.int/publications/i/item/924154693X>
- SAS specification / cleaning criteria (`igrowup`): <https://cdn.who.int/media/docs/default-source/child-growth/child-growth-standards/software/readme-sas.pdf?sfvrsn=5308a21e_2>

The **daily expanded tables** (0 to 1856 days) are used, in the z-score version
($L, M, S$ parameters) and in the percentile version (used for independent
verification). URLs and SHA-256 checksums are versioned in
[`data-raw/sources.yml`](data-raw/sources.yml).

### LMS method

For each age (in days), sex and indicator, WHO publishes $L$, $M$ and $S$. The
Z-score of a measurement $X$ is:

$$
Z = \frac{(X/M)^L - 1}{L \cdot S} \quad (L \ne 0), \qquad
Z = \frac{\ln(X/M)}{S} \quad (L = 0)
$$

and the inverse, used to draw the curves:

$$
X = M \cdot (1 + L \cdot S \cdot Z)^{1/L}, \qquad X = M \cdot e^{S Z} \ (L = 0)
$$

The estimated percentile is $\Phi(Z) \times 100$. For fixed percentiles,
$Z = \Phi^{-1}(p)$ with $p \in \{0.03; 0.15; 0.50; 0.85; 0.97\}$.
The app rounds age to the nearest whole day and linearly interpolates $L$, $M$
and $S$ when age is fractional, without crossing the 24-month transition.

### Transition at 24 months

- **Days 0 to 730:** recumbent length (`length`).
- **Days 731 to 1856:** standing height (`height`).
- The length/height and BMI curves have a small discontinuity at 24 months
  (standing height is about 0.7 cm shorter); the chart marks this transition and
  the educational text explains that a small drop at that point may be expected.
- Age entered as “24 months” is converted to 731 days (standing height).

### Biological Z-score limits

Used as a **warning trigger for typing review** (never to silently delete data),
following the WHO/`igrowup` reference:

| Indicator | Range accepted without warning |
| --- | --- |
| Weight-for-age (`ZWEI`) | −6 to +5 |
| Length/Height-for-age (`ZLEN`) | −6 to +6 |
| BMI-for-age (`ZBMI`) | −5 to +5 |

### Data pipeline validations (`data-raw/`)

- SHA-256 checksum of each table against `sources.yml`;
- column schema, 1857 rows per curve, days 0..1856 without duplicates or `NA`;
- $M > 0$, $S > 0$ and $L$ within a plausible range;
- recomputation of P3/P15/P50/P85/P97 with the LMS formula and comparison with
  the official percentile tables (maximum observed deviation ≈ 0.0005);
- percentiles strictly increasing at every age;
- sanity values at birth and at 60 months and presence of the expected
  length → height drop at 731 days.

---

## Updating the data

The `update-data.yml` workflow runs the pipeline and automatically commits the
artifacts only if any of them changes. If WHO publishes a revision of the
tables, the checksum will fail explicitly — this is intentional to guarantee
human review. After inspecting the new tables:

```bash
TACRESCENDO_UPDATE_CHECKSUMS=true Rscript data-raw/build_who_lms.R
Rscript -e 'testthat::test_local(filter = "age_utils|growth_math|validate_inputs|data")'
```

Check the diff of `data-raw/sources.yml` (new checksums) and of
`inst/extdata/who_curves_0_60m.rds`, and open a PR describing the change.

---

## Repository structure

```text
tacrescendo/
├── .github/workflows/
│   ├── update-data.yml         # Validates public sources and regenerates data (auto-commit)
│   └── deploy-shinylive.yml    # Tests, exports with Shinylive and publishes to Pages
├── data-raw/
│   ├── sources.yml             # Official URLs, SHA-256 checksums and Z limits
│   ├── fetch_and_parse_who.R   # Download, parsing and validation of the tables
│   └── build_who_lms.R         # Generates inst/extdata/who_curves_0_60m.rds
├── inst/extdata/
│   └── who_curves_0_60m.rds    # Pre-processed WHO curves (LMS + P3..P97)
├── inst/translations/
│   ├── pt-BR.json              # Portuguese dictionary (default)
│   ├── en-US.json              # English (US)
│   ├── es.json                 # Español
│   ├── it.json                 # Italiano
│   ├── fr.json                 # Français
│   └── de.json                 # Deutsch
├── R/
│   ├── i18n.R                  # Supported languages, JSON dictionaries and tr()
│   ├── age_utils.R             # Age (dates, days, months, years) and 24m transition
│   ├── growth_math.R           # Loading, BMI, LMS (Z/percentile), formatting
│   ├── validate_inputs.R       # Friendly validation and table preparation
│   ├── plot_growth.R           # ggplot2 with bands, points, labels and footer
│   ├── ui_content.R            # Educational texts, components, JS and CSS
│   ├── draft_utils.R           # Pure draft helpers (CSV/JSON)
│   ├── utils.R                 # Internal utilities
│   ├── mod_profile.R           # Module 1: basic profile
│   ├── mod_curve.R             # Module 2: curve choice
│   ├── mod_measurements.R      # Module 3: reactive table, summary and validation
│   ├── mod_draft.R             # Module 3b: local draft (CSV/localStorage)
│   └── mod_plot.R              # Module 4: summary, chart and PNG
├── man/                        # roxygen2 documentation
├── scripts/
│   └── export_shinylive.R      # Minimal staging + shinylive::export() -> docs/
├── tests/testthat/
│   ├── helper-app.R
│   ├── test-age_utils.R
│   ├── test-growth_math.R
│   ├── test-validate_inputs.R
│   ├── test-draft_utils.R
│   ├── test-i18n.R
│   ├── test-data.R
│   ├── test-app.R              # shinytest2 (main flow)
│   └── test-app-i18n.R         # shinytest2 (language switching)
├── app.R                       # Lean orchestrator of the Shiny modules
├── DESCRIPTION                 # Metadata and dependencies (WebR/Shinylive)
├── NAMESPACE                   # Generated by roxygen2
├── LICENSE                     # MIT (code) + CC BY 4.0 note (content)
├── README.md                   # Main documentation (pt-BR)
├── README.pt-BR.md             # pt-BR version with explicit language code
├── README.en.md                # English (US)
├── README.es.md                # Español
├── README.it.md                # Italiano
├── README.fr.md                # Français
└── README.de.md                # Deutsch
```

`docs/` is generated by CI (and by `scripts/export_shinylive.R`) and is not
versioned.

---

## Licensing

- **Source code:** [MIT](LICENSE).
- **Educational texts, guides, notices and derived artifacts:** [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/),
  with attribution to WHO, SBP and the Brazilian Ministry of Health for the
  curves and public references.
- **Reference curves:** derived from the public *WHO Child Growth Standards*
  (2006), © World Health Organization, used with attribution.

---

## Limitations and clinical scope

- **Not a medical device or diagnostic tool.** The app supports tracking a
  child's growth trend; clinical interpretation belongs to the pediatrician.
- The WHO curves describe healthy children under favourable growth conditions;
  preterm infants, chronic conditions and specific syndromes may require their
  own curves or corrections (e.g., corrected age), which are out of scope.
- **Head circumference not included**, for the technical and clinical reasons
  explained in the app itself.
- BMI is only calculated when weight and length/height are entered in the same
  row; measurements from different dates are not combined automatically.
- Extreme values generate **plausibility warnings**, not silent blocks; the
  decision to review is up to the user.
- The WHO expanded tables used cover 0 to 1856 days (0 to 60 months in the app
  scope; the last stretch extends to ~61 months in the official tables). The
  accepted age limit is 1856 days.
- The first load of the site downloads the WebAssembly runtime and packages
  (tens of MB) and may take tens of seconds; subsequent loads use the browser /
  service worker cache.

---

## References

- WORLD HEALTH ORGANIZATION. **WHO Child Growth Standards: Length/height-for-age,
  weight-for-age, weight-for-length, weight-for-height and body mass index-for-age:
  Methods and development.** Geneva: WHO, 2006.
  <https://www.who.int/publications/i/item/924154693X>
- WORLD HEALTH ORGANIZATION. **WHO Child Growth Standards: Training course on
  child growth assessment.** Geneva: WHO, 2008.
- WORLD HEALTH ORGANIZATION. **Child growth standards — indicators and expanded
  tables.** <https://www.who.int/tools/child-growth-standards/standards>
- SOCIEDADE BRASILEIRA DE PEDIATRIA. **Child growth assessment** (scientific
  material and WHO reference curves). <https://www.sbp.com.br/>
- BRAZIL. Ministry of Health. **Caderneta da Criança: Passaporte para a saúde
  (Child Health Booklet).** Brasília: Ministry of Health.
  <https://www.gov.br/saude/pt-br/composicao/saps/caderneta-da-crianca>
- SHINYLIVE / WebR. **R in the browser.** <https://posit-dev.github.io/r-shinylive/>
  and <https://docs.r-wasm.org/webr/latest/>
