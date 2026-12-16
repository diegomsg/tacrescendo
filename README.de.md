# Tacrescendo

**Sprachen:** [Português (Brasil)](README.pt-BR.md) · [English](README.en.md) · [Español](README.es.md) · [Italiano](README.it.md) · [Français](README.fr.md) · **Deutsch**

Wachstumsverfolgung von Kindern von **0 bis 60 Monaten (0 bis 5 Jahren)** mit
den Referenzkurven der **WHO (WHO Child Growth Standards, 2006)** — denselben
Kurven, die von der **Brasilianischen Gesellschaft für Kinderheilkunde (SBP)**
und dem **brasilianischen Gesundheitsministerium** im Kinderuntersuchungsheft
verwendet werden.

Die App läuft **zu 100 % im Browser der Nutzerin/des Nutzers** dank
**Shinylive/WebR (WebAssembly)**: Keine Messung, kein Geburtsdatum und keine
personenbezogenen Daten werden an einen Server gesendet. Das Hosting ist
statisch und kostenlos auf **GitHub Pages**.

> **Wichtiger Hinweis:** Diese Grafik bietet nur einen allgemeinen Überblick zur
> Verlaufskontrolle. Jede diagnostische Beurteilung muss durch den
> **Kinderarzt** erfolgen. Eine einzelne Messung sagt selten etwas aus: Am
> wichtigsten ist der Verlauf über die Zeit.

---

## Inhalt

- [Was die App macht](#was-die-app-macht)
- [Sprachen](#sprachen)
- [Datenschutz und Architektur](#datenschutz-und-architektur)
- [Verwendung](#verwendung)
- [Lokale Ausführung](#lokale-ausführung)
- [Tests](#tests)
- [Shinylive-Build und Veröffentlichung auf GitHub Pages](#shinylive-build-und-veröffentlichung-auf-github-pages)
- [Offizielle Daten, LMS-Methode und Validierung](#offizielle-daten-lms-methode-und-validierung)
- [Aktualisierung der Daten](#aktualisierung-der-daten)
- [Repository-Struktur](#repository-struktur)
- [Lizenzen](#lizenzen)
- [Grenzen und klinischer Umfang](#grenzen-und-klinischer-umfang)
- [Literatur](#literatur)

---

## Was die App macht

- **Unterstützte Messgrößen:** Gewicht (kg), Länge/Größe (cm) und BMI (kg/m²),
  von 0 bis 60 Monaten, für Jungen und Mädchen.
- **Referenzkurven:** Bänder P3–P15, P15–P85 (zentral) und P85–P97,
  Medianlinie P50 sowie ein ausdrücklicher Übergang von der Liegelänge zur
  Stehgröße mit 24 Monaten.
- **Exakte Berechnung:** Z-Wert und geschätzte Perzentile mit der LMS-Methode
  anhand der öffentlichen $L$-, $M$- und $S$-Parameter der offiziellen
  WHO-Tabellen, tagesgenau von 0 bis 1856 Tagen.
- **Automatischer BMI:** wird berechnet, wenn Gewicht und Länge/Größe in
  derselben Zeile/Messung eingegeben werden.
- **Geführter Ablauf in Schritten:**
  1. Basisprofil (biologisches Geschlecht der Kurve und optionales Geburtsdatum
     — ohne es kann das Alter pro Zeile in Tagen, Monaten oder Jahren eingegeben
     werden);
  2. Kurvenauswahl (Messgröße) und Altersfenster (0–2 oder 0–5 Jahre);
  3. Reaktive Messtabelle (Zeilen hinzufügen/entfernen; nur Gewicht, nur Größe
     oder beides ausfüllen);
  4. Grafik mit den Punkten des Kindes, Verbindungslinie, lesbaren Beschriftungen
     und hochauflösendem PNG-Download;
  5. Bildungsinhalte: aufklappbarer Leitfaden zum Messen zu Hause, Erklärung von
     Perzentilen/Z-Werten und Hinweis zum Kopfumfang.
- **Freundliche, nicht alarmierende Validierung:** blockiert negative/Null-Werte
  und vertauschte Einheiten (z. B. Gewicht in Gramm als `3500`, Größe in Metern
  als `0.65`); warnt bei biologischen Z-Wert-Grenzen der WHO, widersprüchlichen
  Daten, doppelten Messungen und plötzlichem Größenrückgang. **Nichts wird
  stillschweigend gelöscht**: auffällige Werte bleiben zur Prüfung sichtbar.
- **Mehrsprachig:** vollständige Oberfläche auf Portugiesisch (Brasilien,
  Standard), Englisch (USA), Spanisch, Italienisch, Französisch und Deutsch, mit
  Sprachauswahl oben auf der Seite.
- **Optionaler lokaler Entwurf:** CSV herunterladen/hochladen und im
  `localStorage` des Browsers speichern/wiederherstellen, ohne Backend.
- **Kopfumfang bewusst nicht enthalten:** Die Messung erfordert ein
  standardisiertes, nicht dehnbares Maßband und spezifische anatomische Punkte;
  kleine technische Abweichungen verändern die klinische Beurteilung erheblich,
  daher sollte sie beim Kinderarzt gemessen und bewertet werden.

Das exportierte PNG-Diagramm enthält automatisch eine Fußzeile mit der
WHO-Quelle und dem Hinweis, dass die diagnostische Beurteilung ausschließlich
dem Kinderarzt obliegt.

---

## Sprachen

Die App kann in **sechs Sprachen** verwendet werden, auswählbar oben rechts auf
der Seite:

| Sprache | Code | README |
| --- | --- | --- |
| Português (Brasil) — Standard | `pt-BR` | `README.md` / `README.pt-BR.md` |
| English (US) | `en-US` | [`README.en.md`](README.en.md) |
| Español | `es` | [`README.es.md`](README.es.md) |
| Italiano | `it` | [`README.it.md`](README.it.md) |
| Français | `fr` | [`README.fr.md`](README.fr.md) |
| Deutsch | `de` | [`README.de.md`](README.de.md) |

- Alle Oberflächentexte, Validierungsmeldungen, Zusammenfassungen,
  Grafikbeschriftungen, die klinische Fußzeile, der Messleitfaden und
  Benachrichtigungen sind übersetzt.
- Die Wörterbücher liegen in `inst/translations/<Code>.json` (eine JSON-Datei
  pro Sprache mit denselben Schlüsseln) und werden in `R/i18n.R` (`tr()`,
  `normalize_lang()`, `supported_languages()`) aufgelöst, mit automatischem
  Rückfall auf `pt-BR`.
- Zahlen, Daten und Altersangaben folgen der Sprache: `en-US` verwendet
  Dezimalpunkt und `mm/dd/jjjj`; die übrigen verwenden Dezimalkomma und
  `dd/mm/jjjj`.
- Der Sprachwechsel erhält eingegebene Daten, die Grafik und den Entwurf.
- Übersetzte READMEs folgen der Konvention mit Sprachcode im Dateinamen
  (`README.<Code>.md`) und einer Sprachauswahl oben in jeder Datei.

---

## Datenschutz und Architektur

- **100 % clientseitige Ausführung (WebAssembly):** Die App wird mit
  `shinylive::export()` exportiert und läuft vollständig im Browser über WebR. Es
  gibt keinen Anwendungsserver, keine Datenbank und keine Telemetrie.
- **Statisches Hosting:** Der erzeugte Ordner (`docs/`) enthält nur HTML, JS,
  WebAssembly und eingebettete Daten und kann auf GitHub Pages (oder jedem
  statischen Host) veröffentlicht werden.
- **Eingebettete Daten:** Die vorverarbeiteten Kurven liegen in
  `inst/extdata/who_curves_0_60m.rds` (~146 KB) und werden von der App ohne
  Internetzugriff während der Nutzung gelesen.
- **Frontend:** Shiny + `bslib` + `ggplot2` + `dplyr` + `jsonlite` — leichte
  Pakete, die im WebR-Repository verfügbar sind. Es besteht keine Abhängigkeit von
  `rhandsontable`, `DT` oder anderen schweren Widgets; die Messtabelle ist nativ
  und reaktiv.
- **Shiny-Module:** `app.R` ist nur der Orchestrator (lädt `R/`, setzt die
  Schritt-Karten zusammen und verbindet die Module). Jeder Schritt hat eine
  eigene Datei mit gekapselter UI und Server:
  - `R/i18n.R` — Sprachauflösung, Laden der JSON-Wörterbücher und `tr()`;
  - `R/mod_profile.R` — Profil (Geschlecht, optionales Geburtsdatum);
  - `R/mod_curve.R` — Messgröße, Altersfenster und Hilfetexte;
  - `R/mod_measurements.R` — dynamische Zeilen, Zusammenfassung mit Z/Perzentile
    und Validierungen;
  - `R/mod_draft.R` — lokaler Entwurf (CSV und `localStorage`);
  - `R/mod_plot.R` — Zusammenfassung der letzten Messung, Grafik und PNG.

  Die Module kommunizieren über Reactive-Ausdrücke und Rückgabelisten (`values`,
  `prepared`, `collect_rows()`, `replace_rows()`, `set_profile()`,
  `set_curve()`). Die reine Logik (`age_utils`, `growth_math`,
  `validate_inputs`, `plot_growth`, `draft_utils`) bleibt unabhängig von Shiny
  und ohne Browser testbar.

---

## Verwendung

1. **Profil:** Jungen oder Mädchen wählen (biologisches Geschlecht als Referenz
   der Kurve). Wenn das Geburtsdatum bekannt ist, eingeben, damit das Alter
   automatisch berechnet wird; andernfalls „Ich kenne das Geburtsdatum nicht“
   aktivieren und das Alter bei jeder Messung eingeben.
2. **Kurve:** auswählen, was verfolgt werden soll (Gewicht, Länge/Größe oder
   BMI) und das Altersfenster der Grafik (0–2 oder 0–5 Jahre).
3. **Messungen:** auf „+ Messung hinzufügen“ klicken und in jeder Zeile nur das
   ausfüllen, was vorhanden ist. Die Zusammenfassung zeigt Alter, Wert, Z-Wert,
   Perzentile und Status; Prüfmeldungen erscheinen direkt darunter, ohne Werte zu
   löschen.
4. **Grafik:** Die Kurve wird beim Tippen aktualisiert. Mit „Grafik herunterladen
   (PNG)“ ein Bild mit 1440 × 1056 px exportieren, bereit für den Arztbesuch.
5. **Entwurf:** „Entwurf herunterladen (CSV)“, „CSV laden“, „In diesem Browser
   speichern“ und „Aus dem Browser wiederherstellen“ speichern Profil und
   Messungen nur auf Ihrem Gerät.

Tipp: Der Bereich „Besser verstehen und messen“ bietet praktische Hinweise zum
genaueren Wiegen und Messen zu Hause.

---

## Lokale Ausführung

Voraussetzungen: R (getestet mit R 4.6), Pakete `shiny`, `bslib`, `ggplot2`,
`dplyr` und `jsonlite`. Für Tests: `testthat`, `shinytest2`, `pkgload`. Für den
Export: `shinylive`. Zum Regenerieren der Daten: `readxl`, `yaml`, `digest`.

```r
# 1. (Optional) Daten aus den öffentlichen WHO-Tabellen regenerieren
#    inst/extdata/who_curves_0_60m.rds ist bereits im Repository versioniert.
Rscript data-raw/build_who_lms.R

# 2. App lokal starten
Rscript -e 'shiny::runApp(".")'
```

Die App kann auch als Entwicklungs-Paket bereitgestellt werden:

```r
pkgload::load_all()
shiny::runApp(".")
```

### Statische Shinylive-Seite erzeugen

```r
Rscript scripts/export_shinylive.R
# Über HTTP bereitstellen (Service Worker/WebAssembly funktioniert nicht über file://)
Rscript -e 'httpuv::runStaticServer("docs")'
# http://127.0.0.1:8080 öffnen
```

Das Skript führt ein minimales *Staging* (`app.R`, `R/`, `inst/extdata/`,
`inst/translations/`) durch, bevor es `shinylive::export()` aufruft. Dadurch
werden `tests/`, `data-raw/` und `scripts/` nicht in das WebAssembly-Bundle
aufgenommen und Entwicklungsabhängigkeiten (`shinytest2`, `readxl`, `yaml`)
nicht versehentlich eingebunden.

---

## Tests

Die Tests decken die relevanten Punkte ab — sie sind nicht erschöpfend, aber
umfassen den mathematischen Kern, die Validierungsregeln, die
Internationalisierung und den Hauptablauf der Oberfläche.

```r
# Alle Tests (Unit + shinytest2)
testthat::test_local()

# Nur der Kern (schnell, ohne Browser)
testthat::test_local(filter = "age_utils|growth_math|validate_inputs|data|draft_utils|i18n")
```

- `tests/testthat/test-age_utils.R`: Datum ↔ Tage, Monate/Jahre, Übergang mit
  24 Monaten (Tag 731), Altersformatierung.
- `tests/testthat/test-growth_math.R`: LMS-Formel (Vergleich mit offiziellen
  WHO-Werten), BMI, Z/Perzentile, Umkehrung, deskriptive Einordnung,
  Zusammenfassung der letzten Messung, Grafikdaten, Beschriftungen und
  PNG-Erzeugung.
- `tests/testthat/test-validate_inputs.R`: vertauschte Einheiten (Gramm/Meter),
  negative Werte, biologische Z-Grenzen, Alter außerhalb 0–60 Monate, zukünftige
  Daten oder Daten vor der Geburt, Duplikate, Größenrückgang und die Garantie,
  dass Warnungen keine Daten löschen.
- `tests/testthat/test-data.R`: Integrität des konsolidierten Datensatzes
  (6 Kurven × 1857 Tage), geordnete Perzentile, `measure_type` am Übergang und
  Referenzwerte bei Geburt/5 Jahren.
- `tests/testthat/test-draft_utils.R`: Zeilennormalisierung, CSV-Hin-und-Rück,
  sichere Standardwerte und Ablehnung ungültiger Dateien.
- `tests/testthat/test-i18n.R`: Vollständigkeit und Schlüsselparität zwischen den
  sechs Sprachen, Formatplatzhalter, Normalisierung von Sprachcodes, Übersetzung
  von Alter/Zahlen/Daten, Validierungen, Zusammenfassung und Grafik in jeder
  Sprache.
- `tests/testthat/test-app.R` (**shinytest2**): dauerhafte Hinweise und
  Kopfumfang-Hinweis; Schritt-Ablauf (mit Modul-IDs `profile-*`, `curve-*`,
  `measurements-*`, `draft-*`, `plot-*`); reaktive Eingabe und dynamische Zeile;
  Zusammenfassung mit Z/Perzentile/BMI; visuelle Validierungen; PNG-Download
  (Signatur und Abmessungen); Datumsmodus; CSV-Download/-Reimport;
  `localStorage`-Entwurf; Zeilenentfernung.
- `tests/testthat/test-app-i18n.R` (**shinytest2**): Sprachwechsel in Echtzeit
  (en-US, de, es, it, fr), Erhalt der eingegebenen Daten, dynamische Handler
  (Entwurf und PNG) nach dem Wechsel und keine JS-Fehler.
- Der Shinylive-Export wurde außerdem manuell in Headless-Chromium (WebAssembly)
  validiert: Z/Perzentile-Berechnung, gerenderte Grafik, Einheitenvalidierung,
  Sprachwechsel und ein 1440 × 1056 PNG-Download, erzeugt durch WebRs Cairo.

Die Oberflächentests erfordern einen Chromium/Chrome-Browser. Bei Bedarf
`CHROMOTE_CHROME=/Pfad/zu/chromium` setzen; ohne Browser werden sie mit `skip()`
übersprungen.

---

## Shinylive-Build und Veröffentlichung auf GitHub Pages

### `.github/workflows/deploy-shinylive.yml`

Bei jedem Push auf `main` (oder manueller Auslösung):

1. installiert nur die nötigen leichten Pakete (`shiny`, `bslib`, `ggplot2`,
   `dplyr`, `jsonlite`, `testthat`, `shinytest2`, `pkgload`, `shinylive`);
2. führt `testthat::test_local()` aus (Unit + shinytest2);
3. führt `Rscript scripts/export_shinylive.R` aus, das `shinylive::export()`
   aufruft und `docs/` erzeugt;
4. veröffentlicht `docs/` auf GitHub Pages mit `actions/configure-pages`,
   `actions/upload-pages-artifact` und `actions/deploy-pages`.

Zum Aktivieren: In GitHub zu **Settings → Pages → Build and deployment** gehen
und **Source: GitHub Actions** wählen. Die Adresse lautet dann
`https://<Benutzer>.github.io/<Repository>/`.

### `.github/workflows/update-data.yml`

Läuft monatlich, auf Anfrage und bei Änderungen unter `data-raw/`:

1. lädt die öffentlichen WHO-Tabellen herunter und prüft die in
   `data-raw/sources.yml` versionierten SHA-256-Prüfsummen;
2. erzeugt `inst/extdata/who_curves_0_60m.rds` deterministisch neu (dieselben
   Tabellen ergeben immer dieselbe Datei);
3. führt die Daten-/Mathematik-/Validierungstests aus;
4. committet und pusht die Artefakte automatisch nur bei Änderungen — was die
   Veröffentlichung der aktualisierten Seite auslöst.

---

## Offizielle Daten, LMS-Methode und Validierung

### Quellen

- Standard-Portal: <https://www.who.int/tools/child-growth-standards>
- Indikatoren-Katalog (0–5 Jahre): <https://www.who.int/tools/child-growth-standards/standards>
- Gewicht nach Alter: <https://www.who.int/tools/child-growth-standards/standards/weight-for-age>
- Länge/Größe nach Alter: <https://www.who.int/tools/child-growth-standards/standards/length-height-for-age>
- BMI nach Alter: <https://www.who.int/toolkits/child-growth-standards/standards/body-mass-index-for-age-bmi-for-age>
- Methoden und Entwicklung (WHO 2006): <https://www.who.int/publications/i/item/924154693X>
- SAS-Spezifikation / Bereinigungskriterien (`igrowup`): <https://cdn.who.int/media/docs/default-source/child-growth/child-growth-standards/software/readme-sas.pdf?sfvrsn=5308a21e_2>

Verwendet werden die **tagesgenauen erweiterten Tabellen** (0 bis 1856 Tage), in
der Z-Score-Version ($L$-, $M$-, $S$-Parameter) und in der Perzentilversion (zur
unabhängigen Prüfung). URLs und SHA-256-Prüfsummen sind in
[`data-raw/sources.yml`](data-raw/sources.yml) versioniert.

### LMS-Methode

Für jedes Alter (in Tagen), Geschlecht und jede Messgröße veröffentlicht die WHO
$L$, $M$ und $S$. Der Z-Wert einer Messung $X$ ist:

$$
Z = \frac{(X/M)^L - 1}{L \cdot S} \quad (L \ne 0), \qquad
Z = \frac{\ln(X/M)}{S} \quad (L = 0)
$$

und die Umkehrung, mit der die Kurven gezeichnet werden:

$$
X = M \cdot (1 + L \cdot S \cdot Z)^{1/L}, \qquad X = M \cdot e^{S Z} \ (L = 0)
$$

Die geschätzte Perzentile ist $\Phi(Z) \times 100$. Für feste Perzentile gilt
$Z = \Phi^{-1}(p)$ mit $p \in \{0{,}03; 0{,}15; 0{,}50; 0{,}85; 0{,}97\}$.
Die App rundet das Alter auf den nächsten ganzen Tag und interpoliert $L$, $M$
und $S$ linear bei gebrochenem Alter, ohne den Übergang bei 24 Monaten zu
überschreiten.

### Übergang bei 24 Monaten

- **Tage 0 bis 730:** Liegelänge (`length`).
- **Tage 731 bis 1856:** Stehgröße (`height`).
- Die Länge/Größe- und BMI-Kurven haben bei 24 Monaten eine kleine
  Unstetigkeit (Stehgröße ist etwa 0,7 cm geringer); die Grafik markiert diesen
  Übergang und der Bildungstext erklärt, dass ein kleiner Rückgang an diesem
  Punkt erwartet werden kann.
- Ein Alter von „24 Monaten“ wird in 731 Tage (Stehgröße) umgerechnet.

### Biologische Z-Wert-Grenzen

Werden als **Warnauslöser zur Prüfung der Eingabe** verwendet (niemals zum
stillschweigenden Löschen von Daten), gemäß WHO/`igrowup`-Referenz:

| Indikator | Ohne Warnung akzeptierter Bereich |
| --- | --- |
| Gewicht nach Alter (`ZWEI`) | −6 bis +5 |
| Länge/Größe nach Alter (`ZLEN`) | −6 bis +6 |
| BMI nach Alter (`ZBMI`) | −5 bis +5 |

### Validierungen der Datenpipeline (`data-raw/`)

- SHA-256-Prüfsumme jeder Tabelle gegen `sources.yml`;
- Spaltenschema, 1857 Zeilen pro Kurve, Tage 0..1856 ohne Duplikate oder `NA`;
- $M > 0$, $S > 0$ und $L$ in plausiblem Bereich;
- Neuberechnung von P3/P15/P50/P85/P97 mit der LMS-Formel und Vergleich mit den
  offiziellen Perzentiltabellen (maximale beobachtete Abweichung ≈ 0,0005);
- Perzentile an jedem Alter streng steigend;
- Plausibilitätswerte bei Geburt und mit 60 Monaten sowie Vorhandensein des
  erwarteten Länge → Größe-Rückgangs an Tag 731.

---

## Aktualisierung der Daten

Der Workflow `update-data.yml` führt die Pipeline aus und committet die
Artefakte automatisch nur, wenn sich eines ändert. Wenn die WHO eine Überarbeitung
der Tabellen veröffentlicht, schlägt die Prüfsumme ausdrücklich fehl — dies ist
beabsichtigt, um eine menschliche Prüfung zu gewährleisten. Nach Prüfung der neuen
Tabellen:

```bash
TACRESCENDO_UPDATE_CHECKSUMS=true Rscript data-raw/build_who_lms.R
Rscript -e 'testthat::test_local(filter = "age_utils|growth_math|validate_inputs|data")'
```

Prüfen Sie den Diff von `data-raw/sources.yml` (neue Prüfsummen) und von
`inst/extdata/who_curves_0_60m.rds` und öffnen Sie einen PR mit Beschreibung der
Änderung.

---

## Repository-Struktur

```text
tacrescendo/
├── .github/workflows/
│   ├── update-data.yml         # Validiert öffentliche Quellen und regeneriert Daten (Auto-Commit)
│   └── deploy-shinylive.yml    # Testet, exportiert mit Shinylive und veröffentlicht auf Pages
├── data-raw/
│   ├── sources.yml             # Offizielle URLs, SHA-256-Prüfsummen und Z-Grenzen
│   ├── fetch_and_parse_who.R   # Download, Parsing und Validierung der Tabellen
│   └── build_who_lms.R         # Erzeugt inst/extdata/who_curves_0_60m.rds
├── inst/extdata/
│   └── who_curves_0_60m.rds    # Vorverarbeitete WHO-Kurven (LMS + P3..P97)
├── inst/translations/
│   ├── pt-BR.json              # Portugiesisches Wörterbuch (Standard)
│   ├── en-US.json              # English (US)
│   ├── es.json                 # Español
│   ├── it.json                 # Italiano
│   ├── fr.json                 # Français
│   └── de.json                 # Deutsch
├── R/
│   ├── i18n.R                  # Unterstützte Sprachen, JSON-Wörterbücher und tr()
│   ├── age_utils.R             # Alter (Daten, Tage, Monate, Jahre) und 24m-Übergang
│   ├── growth_math.R           # Laden, BMI, LMS (Z/Perzentile), Formatierung
│   ├── validate_inputs.R       # Freundliche Validierung und Tabellenvorbereitung
│   ├── plot_growth.R           # ggplot2 mit Bändern, Punkten, Beschriftungen, Fußzeile
│   ├── ui_content.R            # Bildungstexte, Komponenten, JS und CSS
│   ├── draft_utils.R           # Reine Entwurfsfunktionen (CSV/JSON)
│   ├── utils.R                 # Interne Hilfsfunktionen
│   ├── mod_profile.R           # Modul 1: Basisprofil
│   ├── mod_curve.R             # Modul 2: Kurvenauswahl
│   ├── mod_measurements.R      # Modul 3: reaktive Tabelle, Zusammenfassung, Validierung
│   ├── mod_draft.R             # Modul 3b: lokaler Entwurf (CSV/localStorage)
│   └── mod_plot.R              # Modul 4: Zusammenfassung, Grafik und PNG
├── man/                        # roxygen2-Dokumentation
├── scripts/
│   └── export_shinylive.R      # Minimales Staging + shinylive::export() -> docs/
├── tests/testthat/
│   ├── helper-app.R
│   ├── test-age_utils.R
│   ├── test-growth_math.R
│   ├── test-validate_inputs.R
│   ├── test-draft_utils.R
│   ├── test-i18n.R
│   ├── test-data.R
│   ├── test-app.R              # shinytest2 (Hauptablauf)
│   └── test-app-i18n.R         # shinytest2 (Sprachwechsel)
├── app.R                       # Schlanker Orchestrator der Shiny-Module
├── DESCRIPTION                 # Metadaten und Abhängigkeiten (WebR/Shinylive)
├── NAMESPACE                   # Von roxygen2 erzeugt
├── LICENSE                     # MIT (Code) + CC BY 4.0-Hinweis (Inhalte)
├── README.md                   # Hauptdokumentation (pt-BR)
├── README.pt-BR.md             # pt-BR-Version mit explizitem Sprachcode
├── README.en.md                # English (US)
├── README.es.md                # Español
├── README.it.md                # Italiano
├── README.fr.md                # Français
└── README.de.md                # Deutsch
```

`docs/` wird von der CI (und von `scripts/export_shinylive.R`) erzeugt und nicht
versioniert.

---

## Lizenzen

- **Quellcode:** [MIT](LICENSE).
- **Bildungstexte, Leitfäden, Hinweise und abgeleitete Artefakte:** [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/),
  mit Namensnennung von WHO, SBP und dem brasilianischen Gesundheitsministerium
  für die Kurven und öffentlichen Referenzen.
- **Referenzkurven:** abgeleitet aus den öffentlichen *WHO Child Growth
  Standards* (2006), © Weltgesundheitsorganisation, mit Namensnennung verwendet.

---

## Grenzen und klinischer Umfang

- **Kein Medizinprodukt und kein Diagnosewerkzeug.** Die App unterstützt die
  Verfolgung des Wachstumsverlaufs; die klinische Beurteilung obliegt dem
  Kinderarzt.
- Die WHO-Kurven beschreiben gesunde Kinder unter günstigen Wachstumsbedingungen;
  Frühgeborene, chronische Erkrankungen und spezifische Syndrome können eigene
  Kurven oder Korrekturen erfordern (z. B. korrigiertes Alter), die außerhalb des
  Umfangs liegen.
- **Kopfumfang nicht enthalten**, aus den in der App selbst erklärten technischen
  und klinischen Gründen.
- Der BMI wird nur berechnet, wenn Gewicht und Länge/Größe in derselben Zeile
  eingegeben werden; Messungen unterschiedlicher Daten werden nicht automatisch
  kombiniert.
- Extremwerte erzeugen **Plausibilitätswarnungen**, keine stillschweigenden
  Sperren; die Entscheidung zur Prüfung liegt bei den Nutzenden.
- Die verwendeten erweiterten WHO-Tabellen decken 0 bis 1856 Tage ab (0 bis 60
  Monate im App-Umfang; der letzte Abschnitt reicht in den offiziellen Tabellen
  bis ~61 Monate). Die akzeptierte Altersgrenze beträgt 1856 Tage.
- Der erste Ladevorgang der Seite lädt WebAssembly-Laufzeit und Pakete (Dutzende
  MB) und kann dutzende Sekunden dauern; weitere Ladevorgänge nutzen den
  Browser-/Service-Worker-Cache.

---

## Literatur

- WORLD HEALTH ORGANIZATION. **WHO Child Growth Standards: Length/height-for-age,
  weight-for-age, weight-for-length, weight-for-height and body mass index-for-age:
  Methods and development.** Genf: WHO, 2006.
  <https://www.who.int/publications/i/item/924154693X>
- WORLD HEALTH ORGANIZATION. **WHO Child Growth Standards: Training course on
  child growth assessment.** Genf: WHO, 2008.
- WORLD HEALTH ORGANIZATION. **Child growth standards — Indikatoren und erweiterte
  Tabellen.** <https://www.who.int/tools/child-growth-standards/standards>
- SOCIEDADE BRASILEIRA DE PEDIATRIA. **Beurteilung des Wachstums von Kindern**
  (wissenschaftliches Material und WHO-Referenzkurven). <https://www.sbp.com.br/>
- BRASILIEN. Gesundheitsministerium. **Caderneta da Criança: Passaporte para a
  saúde (Kinderuntersuchungsheft).** Brasília: Gesundheitsministerium.
  <https://www.gov.br/saude/pt-br/composicao/saps/caderneta-da-crianca>
- SHINYLIVE / WebR. **R in the browser.** <https://posit-dev.github.io/r-shinylive/>
  und <https://docs.r-wasm.org/webr/latest/>
