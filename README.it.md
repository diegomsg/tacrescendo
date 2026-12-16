# Tacrescendo

**Lingue:** [Português (Brasil)](README.pt-BR.md) · [English](README.en.md) · [Español](README.es.md) · **Italiano** · [Français](README.fr.md) · [Deutsch](README.de.md)

Monitoraggio della crescita infantile da **0 a 60 mesi (0 a 5 anni)** con le
curve di riferimento dell'**OMS (WHO Child Growth Standards, 2006)** — le stesse
adottate dalla **Società Brasiliana di Pediatria (SBP)** e dal **Ministero della
Salute del Brasile** nel Libretto del Bambino.

L'app funziona **100% nel browser dell'utente** grazie a **Shinylive/WebR
(WebAssembly)**: nessuna misurazione, data di nascita o dato personale viene
inviata a un server. L'hosting è statico e gratuito su **GitHub Pages**.

> **Avviso importante:** questo grafico offre solo una panoramica generale di
> monitoraggio. Ogni interpretazione diagnostica deve essere fatta dal
> **pediatra**. Una singola misurazione raramente dice qualcosa da sola: ciò che
> conta di più è l'andamento nel tempo.

---

## Indice

- [Cosa fa l'app](#cosa-fa-lapp)
- [Lingue](#lingue)
- [Privacy e architettura](#privacy-e-architettura)
- [Come si usa](#come-si-usa)
- [Esecuzione locale](#esecuzione-locale)
- [Test](#test)
- [Build Shinylive e pubblicazione su GitHub Pages](#build-shinylive-e-pubblicazione-su-github-pages)
- [Dati ufficiali, metodo LMS e validazione](#dati-ufficiali-metodo-lms-e-validazione)
- [Aggiornamento dei dati](#aggiornamento-dei-dati)
- [Struttura del repository](#struttura-del-repository)
- [Licenze](#licenze)
- [Limiti e ambito clinico](#limiti-e-ambito-clinico)
- [Riferimenti](#riferimenti)

---

## Cosa fa l'app

- **Metriche supportate:** Peso (kg), Lunghezza/Altezza (cm) e IMC (kg/m²), da 0
  a 60 mesi, per maschi e femmine.
- **Curve di riferimento:** fasce P3–P15, P15–P85 (centrale) e P85–P97, linea
  mediana P50 e transizione esplicita da lunghezza supino ad altezza in piedi a
  24 mesi.
- **Calcolo esatto:** punteggio Z e percentile stimato con il metodo LMS usando
  i parametri pubblici $L$, $M$, $S$ delle tabelle ufficiali OMS, per giorno di
  età (0 a 1856 giorni).
- **IMC automatico:** calcolato quando peso e lunghezza/altezza sono inseriti
  nella stessa riga/misurazione.
- **Flusso guidato a passaggi:**
  1. Profilo di base (sesso biologico della curva e data di nascita facoltativa —
     senza di essa, l'età può essere inserita in giorni, mesi o anni per ogni
     riga);
  2. Scelta della curva (metrica) e finestra di età (0–2 o 0–5 anni);
  3. Tabella reattiva delle misurazioni (aggiungi/rimuovi righe; compila solo
     peso, solo altezza o entrambi);
  4. Grafico con i punti del bambino, linea di andamento, etichette leggibili e
     download PNG ad alta risoluzione;
  5. Contenuti educativi: guida alla misurazione a casa espandibile, spiegazione
     di percentili/punteggio Z e nota sulla circonferenza cranica.
- **Validazione accogliente e non allarmista:** blocca valori negativi/zero e
  unità scambiate (es. peso in grammi come `3500`, altezza in metri come `0.65`);
  avvisa sui limiti biologici di punteggio Z dell'OMS, date incoerenti,
  misurazioni duplicate e calo brusco dell'altezza. **Nulla viene eliminato
  silenziosamente**: i valori sospetti restano visibili per la revisione.
- **Multi-lingua:** interfaccia completa in portoghese (Brasile, predefinito),
  inglese (USA), spagnolo, italiano, francese e tedesco, con selettore in alto
  nella pagina.
- **Bozza locale facoltativa:** scarica/carica CSV e salva/ripristina nel
  `localStorage` del browser, senza backend.
- **Circonferenza cranica volutamente esclusa:** la misurazione richiede un
  nastro anelastico standardizzato e punti anatomici specifici; piccole
  deviazioni tecniche alterano significativamente l'interpretazione clinica e
  deve essere eseguita durante la visita pediatrica.

Il grafico PNG esportato include automaticamente il piè di pagina con la fonte
OMS e l'avviso che l'interpretazione diagnostica spetta esclusivamente al
pediatra.

---

## Lingue

L'app può essere usata in **sei lingue**, selezionabili nell'angolo in alto a
destra della pagina:

| Lingua | Codice | README |
| --- | --- | --- |
| Português (Brasil) — predefinito | `pt-BR` | `README.md` / `README.pt-BR.md` |
| English (US) | `en-US` | [`README.en.md`](README.en.md) |
| Español | `es` | [`README.es.md`](README.es.md) |
| Italiano | `it` | [`README.it.md`](README.it.md) |
| Français | `fr` | [`README.fr.md`](README.fr.md) |
| Deutsch | `de` | [`README.de.md`](README.de.md) |

- Tutti i testi dell'interfaccia, i messaggi di validazione, i riepiloghi, le
  etichette del grafico, il piè clinico, la guida alla misurazione e le
  notifiche sono tradotti.
- I dizionari si trovano in `inst/translations/<codice>.json` (un JSON per
  lingua, con le stesse chiavi) e vengono risolti in `R/i18n.R` (`tr()`,
  `normalize_lang()`, `supported_languages()`), con fallback automatico su
  `pt-BR`.
- Numeri, date ed età seguono la lingua: `en-US` usa il punto decimale e
  `mm/dd/aaaa`; le altre usano la virgola decimale e `dd/mm/aaaa`.
- Il cambio di lingua conserva i dati inseriti, il grafico e la bozza.
- I README tradotti seguono la convenzione del codice lingua nel nome del file
  (`README.<codice>.md`), con selettore delle lingue in cima a ciascuno.

---

## Privacy e architettura

- **Esecuzione 100% lato client (WebAssembly):** l'app viene esportata con
  `shinylive::export()` e funziona interamente nel browser tramite WebR. Non
  esiste alcun server applicativo, database o telemetria.
- **Hosting statico:** la cartella generata (`docs/`) contiene solo HTML, JS,
  WebAssembly e i dati incorporati, e può essere pubblicata su GitHub Pages (o
  qualsiasi hosting statico).
- **Dati incorporati:** le curve pre-elaborate si trovano in
  `inst/extdata/who_curves_0_60m.rds` (~146 KB) e vengono lette dall'app senza
  alcun accesso a internet durante l'uso.
- **Front-end:** Shiny + `bslib` + `ggplot2` + `dplyr` + `jsonlite` — pacchetti
  leggeri disponibili nel repository WebR. Non c'è dipendenza da
  `rhandsontable`, `DT` o altri widget pesanti; la tabella delle misurazioni è
  nativa e reattiva.
- **Moduli Shiny:** `app.R` è solo l'orchestratore (carica `R/`, compone le
  schede dei passaggi e collega i moduli). Ogni passaggio ha il proprio file con
  UI e server incapsulati:
  - `R/i18n.R` — risoluzione della lingua, lettura dei dizionari JSON e `tr()`;
  - `R/mod_profile.R` — profilo (sesso, data di nascita facoltativa);
  - `R/mod_curve.R` — metrica, finestra di età e testi di supporto;
  - `R/mod_measurements.R` — righe dinamiche, riepilogo con Z/percentile e
    validazioni;
  - `R/mod_draft.R` — bozza locale (CSV e `localStorage`);
  - `R/mod_plot.R` — riepilogo dell'ultima misurazione, grafico e PNG.

  I moduli comunicano tramite reactive e liste di ritorno (`values`, `prepared`,
  `collect_rows()`, `replace_rows()`, `set_profile()`, `set_curve()`), mantenendo
  la logica pura (`age_utils`, `growth_math`, `validate_inputs`, `plot_growth`,
  `draft_utils`) indipendente da Shiny e testabile senza browser.

---

## Come si usa

1. **Profilo:** scegli maschio o femmina (sesso biologico usato come riferimento
   della curva). Se conosci la data di nascita, inseriscila per calcolare l'età
   automaticamente; altrimenti seleziona “Non conosco la data di nascita” e
   inserisci l'età per ogni misurazione.
2. **Curva:** scegli cosa monitorare (Peso, Lunghezza/Altezza o IMC) e la
   finestra di età del grafico (0–2 o 0–5 anni).
3. **Misurazioni:** fai clic su “+ Aggiungi misurazione” e compila solo ciò che
   hai in ogni riga. Il riepilogo mostra età, valore, punteggio Z, percentile e
   stato; i messaggi di revisione appaiono subito sotto, senza cancellare i
   valori.
4. **Grafico:** la curva si aggiorna mentre digiti. Usa “Scarica grafico (PNG)”
   per esportare un'immagine di 1440 × 1056 px pronta per la visita pediatrica.
5. **Bozza:** “Scarica bozza (CSV)”, “Carica CSV”, “Salva in questo browser” e
   “Ripristina dal browser” conservano profilo e misurazioni solo sul tuo
   dispositivo.

Suggerimento: il pannello “Per capire e misurare meglio” offre indicazioni
pratiche per pesare e misurare a casa con più precisione.

---

## Esecuzione locale

Requisiti: R (testato con R 4.6), pacchetti `shiny`, `bslib`, `ggplot2`,
`dplyr` e `jsonlite`. Per i test: `testthat`, `shinytest2`, `pkgload`. Per
l'esportazione: `shinylive`. Per rigenerare i dati: `readxl`, `yaml`, `digest`.

```r
# 1. (Facoltativo) rigenerare i dati dalle tabelle pubbliche OMS
#    inst/extdata/who_curves_0_60m.rds è già versionato nel repository.
Rscript data-raw/build_who_lms.R

# 2. Eseguire l'app localmente
Rscript -e 'shiny::runApp(".")'
```

L'app può anche essere servita come pacchetto in sviluppo:

```r
pkgload::load_all()
shiny::runApp(".")
```

### Generare il sito statico Shinylive

```r
Rscript scripts/export_shinylive.R
# Servire via HTTP (il service worker/WebAssembly non funziona su file://)
Rscript -e 'httpuv::runStaticServer("docs")'
# apri http://127.0.0.1:8080
```

Lo script effettua uno *staging* minimo (`app.R`, `R/`, `inst/extdata/`,
`inst/translations/`) prima di chiamare `shinylive::export()`. Questo evita di
includere `tests/`, `data-raw/` e `scripts/` nel bundle WebAssembly e impedisce
di aggiungere per errore dipendenze di sviluppo (`shinytest2`, `readxl`, `yaml`).

---

## Test

I test coprono i punti rilevanti — non sono esaustivi, ma coprono il nucleo
matematico, le regole di validazione, l'internazionalizzazione e il flusso
principale dell'interfaccia.

```r
# Tutti i test (unitari + shinytest2)
testthat::test_local()

# Solo il nucleo (veloce, senza browser)
testthat::test_local(filter = "age_utils|growth_math|validate_inputs|data|draft_utils|i18n")
```

- `tests/testthat/test-age_utils.R`: conversione date ↔ giorni, mesi/anni,
  transizione a 24 mesi (giorno 731), formattazione dell'età.
- `tests/testthat/test-growth_math.R`: formula LMS (confrontata con valori
  ufficiali OMS), IMC, Z/percentile, inverso, classificazione descrittiva,
  riepilogo dell'ultima misurazione, dati del grafico, etichette e generazione
  PNG.
- `tests/testthat/test-validate_inputs.R`: unità scambiate (grammi/metri),
  negativi, limiti biologici di Z, età fuori 0–60 mesi, date future o anteriori
  alla nascita, duplicati, calo dell'altezza e garanzia che gli avvisi non
  cancellino i dati.
- `tests/testthat/test-data.R`: integrità dell'insieme consolidato (6 curve ×
  1857 giorni), percentili in ordine, `measure_type` alla transizione e valori di
  riferimento alla nascita/5 anni.
- `tests/testthat/test-draft_utils.R`: normalizzazione delle righe, andata e
  ritorno CSV, valori predefiniti sicuri e rifiuto di file non validi.
- `tests/testthat/test-i18n.R`: completezza e parità delle chiavi tra le sei
  lingue, segnaposto di formattazione, normalizzazione dei codici lingua,
  traduzioni di età/numeri/date, validazioni, riepilogo e grafico in ogni lingua.
- `tests/testthat/test-app.R` (**shinytest2**): avvisi permanenti e nota sulla
  circonferenza cranica; flusso a passaggi (con ID dei moduli `profile-*`,
  `curve-*`, `measurements-*`, `draft-*`, `plot-*`); input reattivo e riga
  dinamica; riepilogo con Z/percentile/IMC; validazioni visive; download PNG
  (firma e dimensioni); modalità date; download/reimportazione CSV; bozza in
  `localStorage`; rimozione della riga.
- `tests/testthat/test-app-i18n.R` (**shinytest2**): cambio lingua in tempo reale
  (en-US, de, es, it, fr), conservazione dei dati inseriti, handler dinamici
  (bozza e PNG) dopo il cambio e assenza di errori JS.
- L'esportazione Shinylive è stata validata anche manualmente in Chromium
  headless (WebAssembly): calcolo Z/percentile, grafico renderizzato, validazione
  delle unità, cambio lingua e download PNG 1440 × 1056 generato dal Cairo di
  WebR.

I test dell'interfaccia richiedono un browser Chromium/Chrome. Imposta
`CHROMOTE_CHROME=/percorso/al/chromium` se necessario; senza browser vengono
saltati con `skip()`.

---

## Build Shinylive e pubblicazione su GitHub Pages

### `.github/workflows/deploy-shinylive.yml`

A ogni push su `main` (o esecuzione manuale):

1. installa solo i pacchetti leggeri necessari (`shiny`, `bslib`, `ggplot2`,
   `dplyr`, `jsonlite`, `testthat`, `shinytest2`, `pkgload`, `shinylive`);
2. esegue `testthat::test_local()` (unitari + shinytest2);
3. esegue `Rscript scripts/export_shinylive.R`, che chiama
   `shinylive::export()` per generare `docs/`;
4. pubblica `docs/` su GitHub Pages con `actions/configure-pages`,
   `actions/upload-pages-artifact` e `actions/deploy-pages`.

Per attivarlo: su GitHub vai su **Settings → Pages → Build and deployment** e
scegli **Source: GitHub Actions**. L'indirizzo diventa
`https://<utente>.github.io/<repository>/`.

### `.github/workflows/update-data.yml`

Viene eseguito mensilmente, su richiesta e su modifiche in `data-raw/`:

1. scarica le tabelle pubbliche OMS e convalida i checksum SHA-256 versionati in
   `data-raw/sources.yml`;
2. rigenera `inst/extdata/who_curves_0_60m.rds` in modo deterministico (lo stesso
   insieme di tabelle produce sempre lo stesso file);
3. esegue i test di dati/matematica/validazione;
4. esegue automaticamente commit e push degli artefatti solo se cambiano — il che
   attiva il deploy del sito aggiornato.

---

## Dati ufficiali, metodo LMS e validazione

### Fonti

- Portale degli standard: <https://www.who.int/tools/child-growth-standards>
- Catalogo degli indicatori (0–5 anni): <https://www.who.int/tools/child-growth-standards/standards>
- Peso per età: <https://www.who.int/tools/child-growth-standards/standards/weight-for-age>
- Lunghezza/altezza per età: <https://www.who.int/tools/child-growth-standards/standards/length-height-for-age>
- IMC per età: <https://www.who.int/toolkits/child-growth-standards/standards/body-mass-index-for-age-bmi-for-age>
- Metodi e sviluppo (OMS 2006): <https://www.who.int/publications/i/item/924154693X>
- Specifica SAS / criteri di pulizia (`igrowup`): <https://cdn.who.int/media/docs/default-source/child-growth/child-growth-standards/software/readme-sas.pdf?sfvrsn=5308a21e_2>

Si usano le **tabelle espanse per giorno** (0 a 1856 giorni), nella versione
z-score (parametri $L, M, S$) e in quella dei percentili (usata per verifica
indipendente). URL e checksum SHA-256 sono versionati in
[`data-raw/sources.yml`](data-raw/sources.yml).

### Metodo LMS

Per ogni età (in giorni), sesso e indicatore, l'OMS pubblica $L$, $M$ e $S$. Il
punteggio Z di una misura $X$ è:

$$
Z = \frac{(X/M)^L - 1}{L \cdot S} \quad (L \ne 0), \qquad
Z = \frac{\ln(X/M)}{S} \quad (L = 0)
$$

e l'inverso, usato per disegnare le curve:

$$
X = M \cdot (1 + L \cdot S \cdot Z)^{1/L}, \qquad X = M \cdot e^{S Z} \ (L = 0)
$$

Il percentile stimato è $\Phi(Z) \times 100$. Per percentili fissi,
$Z = \Phi^{-1}(p)$ con $p \in \{0{,}03; 0{,}15; 0{,}50; 0{,}85; 0{,}97\}$.
L'app arrotonda l'età al giorno intero più vicino e interpola linearmente $L$,
$M$ e $S$ quando l'età è frazionaria, senza attraversare la transizione dei 24
mesi.

### Transizione a 24 mesi

- **Giorni da 0 a 730:** lunghezza supino (`length`).
- **Giorni da 731 a 1856:** altezza in piedi (`height`).
- Le curve di lunghezza/altezza e IMC hanno una piccola discontinuità a 24 mesi
  (l'altezza in piedi è ~0,7 cm inferiore); il grafico segna questa transizione e
  il testo educativo spiega che un piccolo calo in quel punto può essere atteso.
- L'età inserita come “24 mesi” viene convertita in 731 giorni (altezza in piedi).

### Limiti biologici del punteggio Z

Usati come **innesco di avviso per la revisione della digitazione** (mai per
cancellare dati silenziosamente), secondo il riferimento OMS/`igrowup`:

| Indicatore | Intervallo accettato senza avviso |
| --- | --- |
| Peso per età (`ZWEI`) | −6 a +5 |
| Lunghezza/Altezza per età (`ZLEN`) | −6 a +6 |
| IMC per età (`ZBMI`) | −5 a +5 |

### Validazioni della pipeline dati (`data-raw/`)

- checksum SHA-256 di ogni tabella rispetto a `sources.yml`;
- schema delle colonne, 1857 righe per curva, giorni 0..1856 senza duplicati o
  `NA`;
- $M > 0$, $S > 0$ e $L$ in intervallo plausibile;
- ricalcolo di P3/P15/P50/P85/P97 con la formula LMS e confronto con le tabelle
  ufficiali dei percentili (scostamento massimo osservato ≈ 0,0005);
- percentili strettamente crescenti a tutte le età;
- valori di controllo alla nascita e a 60 mesi e presenza del calo atteso
  lunghezza → altezza a 731 giorni.

---

## Aggiornamento dei dati

Il workflow `update-data.yml` esegue la pipeline e committa automaticamente gli
artefatti solo se qualcuno cambia. Se l'OMS pubblica una revisione delle tabelle,
il checksum fallirà in modo esplicito — è intenzionale per garantire la revisione
umana. Dopo aver ispezionato le nuove tabelle:

```bash
TACRESCENDO_UPDATE_CHECKSUMS=true Rscript data-raw/build_who_lms.R
Rscript -e 'testthat::test_local(filter = "age_utils|growth_math|validate_inputs|data")'
```

Controlla il diff di `data-raw/sources.yml` (nuovi checksum) e di
`inst/extdata/who_curves_0_60m.rds`, e apri una PR descrivendo la modifica.

---

## Struttura del repository

```text
tacrescendo/
├── .github/workflows/
│   ├── update-data.yml         # Convalida le fonti pubbliche e rigenera i dati (commit automatico)
│   └── deploy-shinylive.yml    # Testa, esporta con Shinylive e pubblica su Pages
├── data-raw/
│   ├── sources.yml             # URL ufficiali, checksum SHA-256 e limiti di Z
│   ├── fetch_and_parse_who.R   # Download, parsing e validazione delle tabelle
│   └── build_who_lms.R         # Genera inst/extdata/who_curves_0_60m.rds
├── inst/extdata/
│   └── who_curves_0_60m.rds    # Curve OMS pre-elaborate (LMS + P3..P97)
├── inst/translations/
│   ├── pt-BR.json              # Dizionario portoghese (predefinito)
│   ├── en-US.json              # English (US)
│   ├── es.json                 # Español
│   ├── it.json                 # Italiano
│   ├── fr.json                 # Français
│   └── de.json                 # Deutsch
├── R/
│   ├── i18n.R                  # Lingue supportate, dizionari JSON e tr()
│   ├── age_utils.R             # Età (date, giorni, mesi, anni) e transizione 24m
│   ├── growth_math.R           # Caricamento, IMC, LMS (Z/percentile), formato
│   ├── validate_inputs.R       # Validazione accogliente e preparazione tabella
│   ├── plot_growth.R           # ggplot2 con fasce, punti, etichette e piè
│   ├── ui_content.R            # Testi educativi, componenti, JS e CSS
│   ├── draft_utils.R           # Funzioni pure per la bozza (CSV/JSON)
│   ├── utils.R                 # Utilità interne
│   ├── mod_profile.R           # Modulo 1: profilo di base
│   ├── mod_curve.R             # Modulo 2: scelta della curva
│   ├── mod_measurements.R      # Modulo 3: tabella reattiva, riepilogo e validazione
│   ├── mod_draft.R             # Modulo 3b: bozza locale (CSV/localStorage)
│   └── mod_plot.R              # Modulo 4: riepilogo, grafico e PNG
├── man/                        # Documentazione roxygen2
├── scripts/
│   └── export_shinylive.R      # Staging minimo + shinylive::export() -> docs/
├── tests/testthat/
│   ├── helper-app.R
│   ├── test-age_utils.R
│   ├── test-growth_math.R
│   ├── test-validate_inputs.R
│   ├── test-draft_utils.R
│   ├── test-i18n.R
│   ├── test-data.R
│   ├── test-app.R              # shinytest2 (flusso principale)
│   └── test-app-i18n.R         # shinytest2 (cambio lingua)
├── app.R                       # Orchestratore leggero dei moduli Shiny
├── DESCRIPTION                 # Metadati e dipendenze (WebR/Shinylive)
├── NAMESPACE                   # Generato da roxygen2
├── LICENSE                     # MIT (codice) + nota CC BY 4.0 (contenuti)
├── README.md                   # Documentazione principale (pt-BR)
├── README.pt-BR.md             # Versione pt-BR con codice lingua esplicito
├── README.en.md                # English (US)
├── README.es.md                # Español
├── README.it.md                # Italiano
├── README.fr.md                # Français
└── README.de.md                # Deutsch
```

`docs/` è generato dalla CI (e da `scripts/export_shinylive.R`) e non è
versionato.

---

## Licenze

- **Codice sorgente:** [MIT](LICENSE).
- **Testi educativi, guide, avvisi e artefatti derivati:** [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/),
  con attribuzione a OMS, SBP e Ministero della Salute del Brasile per le curve e
  i riferimenti pubblici.
- **Curve di riferimento:** derivate dagli standard pubblici *WHO Child Growth
  Standards* (2006), © Organizzazione Mondiale della Sanità, usate con
  attribuzione.

---

## Limiti e ambito clinico

- **Non è un dispositivo medico né uno strumento diagnostico.** L'app è un
  supporto per seguire l'andamento di crescita; l'interpretazione clinica spetta
  al pediatra.
- Le curve OMS descrivono bambini sani in condizioni favorevoli di crescita;
  prematuri, condizioni croniche e sindromi specifiche possono richiedere curve o
  correzioni proprie (es. età corretta), fuori ambito.
- **Circonferenza cranica non inclusa**, per le ragioni tecniche e cliniche
  spiegate nell'app stessa.
- L'IMC viene calcolato solo quando peso e lunghezza/altezza sono inseriti nella
  stessa riga; misurazioni di date diverse non vengono combinate automaticamente.
- Valori estremi generano **avvisi** di plausibilità, non blocchi silenziosi; la
  decisione di rivedere spetta all'utente.
- Le tabelle espanse OMS usate coprono da 0 a 1856 giorni (0 a 60 mesi
  nell'ambito dell'app; l'ultimo tratto si estende fino a ~61 mesi nelle tabelle
  ufficiali). Il limite di accettazione dell'età è 1856 giorni.
- Il primo caricamento del sito scarica il runtime WebAssembly e i pacchetti
  (decine di MB) e può richiedere decine di secondi; i caricamenti successivi
  usano la cache del browser / service worker.

---

## Riferimenti

- WORLD HEALTH ORGANIZATION. **WHO Child Growth Standards: Length/height-for-age,
  weight-for-age, weight-for-length, weight-for-height and body mass index-for-age:
  Methods and development.** Ginevra: OMS, 2006.
  <https://www.who.int/publications/i/item/924154693X>
- WORLD HEALTH ORGANIZATION. **WHO Child Growth Standards: Training course on
  child growth assessment.** Ginevra: OMS, 2008.
- WORLD HEALTH ORGANIZATION. **Child growth standards — indicatori e tabelle
  espanse.** <https://www.who.int/tools/child-growth-standards/standards>
- SOCIEDADE BRASILEIRA DE PEDIATRIA. **Valutazione della crescita del bambino**
  (materiale scientifico e curve di riferimento OMS). <https://www.sbp.com.br/>
- BRASILE. Ministero della Salute. **Caderneta da Criança: Passaporte para a
  saúde (Libretto del Bambino).** Brasilia: Ministero della Salute.
  <https://www.gov.br/saude/pt-br/composicao/saps/caderneta-da-crianca>
- SHINYLIVE / WebR. **R in the browser.** <https://posit-dev.github.io/r-shinylive/>
  e <https://docs.r-wasm.org/webr/latest/>
