# Tacrescendo

**Idiomas:** [Português (Brasil)](README.pt-BR.md) · [English](README.en.md) · **Español** · [Italiano](README.it.md) · [Français](README.fr.md) · [Deutsch](README.de.md)

Seguimiento del crecimiento infantil de **0 a 60 meses (0 a 5 años)** con las
curvas de referencia de la **OMS (WHO Child Growth Standards, 2006)** — las
mismas adoptadas por la **Sociedad Brasileña de Pediatría (SBP)** y por el
**Ministerio de Salud de Brasil** en la Cartilla de la Niñez.

La app funciona **100 % en el navegador del usuario** gracias a
**Shinylive/WebR (WebAssembly)**: ninguna medición, fecha de nacimiento o dato
personal se envía a un servidor. El alojamiento es estático y gratuito en
**GitHub Pages**.

> **Aviso importante:** este gráfico ofrece solo una visión general de
> seguimiento. Toda interpretación diagnóstica debe ser realizada por el
> **pediatra**. Una medición aislada rara vez dice algo por sí sola: lo que más
> importa es la tendencia a lo largo del tiempo.

---

## Índice

- [Qué hace la app](#qué-hace-la-app)
- [Idiomas](#idiomas)
- [Privacidad y arquitectura](#privacidad-y-arquitectura)
- [Cómo usar](#cómo-usar)
- [Cómo ejecutar localmente](#cómo-ejecutar-localmente)
- [Pruebas](#pruebas)
- [Compilación Shinylive y publicación en GitHub Pages](#compilación-shinylive-y-publicación-en-github-pages)
- [Datos oficiales, método LMS y validación](#datos-oficiales-método-lms-y-validación)
- [Actualización de los datos](#actualización-de-los-datos)
- [Estructura del repositorio](#estructura-del-repositorio)
- [Licencias](#licencias)
- [Limitaciones y alcance clínico](#limitaciones-y-alcance-clínico)
- [Referencias](#referencias)

---

## Qué hace la app

- **Métricas compatibles:** Peso (kg), Longitud/Talla (cm) e IMC (kg/m²), de 0 a
  60 meses, para niños y niñas.
- **Curvas de referencia:** bandas P3–P15, P15–P85 (central) y P85–P97, línea
  mediana P50 y transición explícita de longitud acostado a talla de pie a los
  24 meses.
- **Cálculo exacto:** puntuación Z y percentil estimado por el método LMS usando
  los parámetros públicos $L$, $M$, $S$ de las tablas oficiales de la OMS, por
  día de edad (0 a 1856 días).
- **IMC automático:** se calcula cuando peso y longitud/talla se informan en la
  misma fila/medición.
- **Flujo guiado en etapas:**
  1. Perfil básico (sexo biológico de la curva y fecha de nacimiento opcional —
     sin ella, la edad puede informarse en días, meses o años en cada fila);
  2. Elección de la curva (métrica) y ventana de edad (0–2 o 0–5 años);
  3. Tabla reactiva de mediciones (agregar/eliminar filas; complete solo peso,
     solo talla o ambos);
  4. Gráfico con los puntos del niño, línea de tendencia, rótulos legibles y
     descarga en PNG de alta resolución;
  5. Contenido educativo: guía de medición en casa desplegable, explicación de
     percentiles/puntuación Z y nota sobre el perímetro cefálico.
- **Validación amable y no alarmista:** bloquea valores negativos/cero y
  unidades intercambiadas (p. ej., peso en gramos como `3500`, talla en metros
  como `0.65`); avisa sobre límites biológicos de puntuación Z de la OMS, fechas
  incoherentes, mediciones duplicadas y reducción brusca de la talla. **Nada se
  elimina silenciosamente**: los valores sospechosos quedan visibles para
  revisión.
- **Multiidioma:** interfaz completa en portugués (Brasil, predeterminado),
  inglés (EE. UU.), español, italiano, francés y alemán, con selector en la
  parte superior de la página.
- **Borrador local opcional:** descargar/cargar CSV y guardar/restaurar en el
  `localStorage` del propio navegador, sin backend.
- **Perímetro cefálico deliberadamente fuera de alcance:** la medición exige una
  cinta inextensible estandarizada y puntos anatómicos específicos; pequeñas
  desviaciones técnicas alteran significativamente la interpretación clínica y
  debe realizarse en la consulta pediátrica.

El gráfico exportado en PNG incluye automáticamente el pie con la fuente OMS y
el aviso de que la interpretación diagnóstica es exclusiva del pediatra.

---

## Idiomas

La app puede usarse en **seis idiomas**, seleccionables en la esquina superior
derecha de la página:

| Idioma | Código | README |
| --- | --- | --- |
| Português (Brasil) — predeterminado | `pt-BR` | `README.md` / `README.pt-BR.md` |
| English (US) | `en-US` | [`README.en.md`](README.en.md) |
| Español | `es` | [`README.es.md`](README.es.md) |
| Italiano | `it` | [`README.it.md`](README.it.md) |
| Français | `fr` | [`README.fr.md`](README.fr.md) |
| Deutsch | `de` | [`README.de.md`](README.de.md) |

- Todos los textos de la interfaz, mensajes de validación, resúmenes, rótulos
  del gráfico, pie clínico, guía de medición y notificaciones están traducidos.
- Los diccionarios están en `inst/translations/<código>.json` (un JSON por
  idioma, con las mismas claves) y se resuelven en `R/i18n.R` (`tr()`,
  `normalize_lang()`, `supported_languages()`), con respaldo automático en
  `pt-BR`.
- Números, fechas y edades siguen el idioma: `en-US` usa punto decimal y
  `mm/dd/aaaa`; los demás usan coma decimal y `dd/mm/aaaa`.
- El cambio de idioma conserva los datos ingresados, el gráfico y el borrador.
- Los README traducidos siguen la convención de código de idioma en el nombre
  del archivo (`README.<código>.md`), con selector de idiomas en la parte
  superior de cada uno.

---

## Privacidad y arquitectura

- **Ejecución 100 % en el cliente (WebAssembly):** la app se exporta con
  `shinylive::export()` y funciona íntegramente en el navegador mediante WebR.
  No existe servidor de aplicaciones, base de datos ni telemetría.
- **Alojamiento estático:** la carpeta generada (`docs/`) contiene solo HTML, JS,
  WebAssembly y los datos incrustados, y puede publicarse en GitHub Pages (o
  cualquier alojamiento estático).
- **Datos incrustados:** las curvas preprocesadas están en
  `inst/extdata/who_curves_0_60m.rds` (~146 KB) y la app las lee sin ningún
  acceso a internet durante el uso.
- **Front-end:** Shiny + `bslib` + `ggplot2` + `dplyr` + `jsonlite` — paquetes
  ligeros disponibles en el repositorio WebR. No hay dependencia de
  `rhandsontable`, `DT` ni otros widgets pesados; la tabla de mediciones es
  nativa y reactiva.
- **Módulos Shiny:** `app.R` es solo el orquestador (carga `R/`, compone las
  tarjetas de las etapas y conecta los módulos). Cada etapa tiene su propio
  archivo con UI y server encapsulados:
  - `R/i18n.R` — resolución de idioma, lectura de diccionarios JSON y `tr()`;
  - `R/mod_profile.R` — perfil (sexo, fecha de nacimiento opcional);
  - `R/mod_curve.R` — métrica, ventana de edad y textos de apoyo;
  - `R/mod_measurements.R` — filas dinámicas, resumen con Z/percentil y
    validaciones;
  - `R/mod_draft.R` — borrador local (CSV y `localStorage`);
  - `R/mod_plot.R` — resumen de la última medición, gráfico y PNG.

  Los módulos se comunican mediante reactivos y listas de retorno (`values`,
  `prepared`, `collect_rows()`, `replace_rows()`, `set_profile()`,
  `set_curve()`), manteniendo la lógica pura (`age_utils`, `growth_math`,
  `validate_inputs`, `plot_growth`, `draft_utils`) independiente de Shiny y
  testeable sin navegador.

---

## Cómo usar

1. **Perfil:** elija niño o niña (sexo biológico usado como referencia de la
   curva). Si sabe la fecha de nacimiento, infórmela para que la edad se calcule
   automáticamente; si no, marque “No sé la fecha de nacimiento” e informe la
   edad en cada medición.
2. **Curva:** elija qué seguir (Peso, Longitud/Talla o IMC) y la ventana de edad
   del gráfico (0–2 o 0–5 años).
3. **Mediciones:** haga clic en “+ Agregar medición” y complete solo lo que tenga
   en cada fila. El resumen muestra edad, valor, puntuación Z, percentil y
   situación; los mensajes de revisión aparecen justo debajo, sin borrar los
   valores.
4. **Gráfico:** la curva se actualiza al escribir. Use “Descargar gráfico (PNG)”
   para exportar una imagen de 1440 × 1056 px lista para llevar a la consulta.
5. **Borrador:** “Descargar borrador (CSV)”, “Cargar CSV”, “Guardar en este
   navegador” y “Restaurar del navegador” guardan perfil y mediciones solo en su
   dispositivo.

Consejo: el panel “Para entender y medir mejor” ofrece orientaciones prácticas
para pesar y medir en casa con más precisión.

---

## Cómo ejecutar localmente

Requisitos: R (probado con R 4.6), paquetes `shiny`, `bslib`, `ggplot2`,
`dplyr` y `jsonlite`. Para las pruebas: `testthat`, `shinytest2`, `pkgload`.
Para exportar: `shinylive`. Para regenerar datos: `readxl`, `yaml`, `digest`.

```r
# 1. (Opcional) regenerar los datos a partir de las tablas públicas de la OMS
#    inst/extdata/who_curves_0_60m.rds ya está versionado en el repositorio.
Rscript data-raw/build_who_lms.R

# 2. Ejecutar la app localmente
Rscript -e 'shiny::runApp(".")'
```

La app también puede servirse como paquete en desarrollo:

```r
pkgload::load_all()
shiny::runApp(".")
```

### Generar el sitio estático de Shinylive

```r
Rscript scripts/export_shinylive.R
# Sirva por HTTP (el service worker/WebAssembly no funciona en file://)
Rscript -e 'httpuv::runStaticServer("docs")'
# abra http://127.0.0.1:8080
```

El script hace un *staging* mínimo (`app.R`, `R/`, `inst/extdata/`,
`inst/translations/`) antes de llamar a `shinylive::export()`. Esto evita
empaquetar `tests/`, `data-raw/` y `scripts/` en el bundle WebAssembly e impide
incluir por error dependencias de desarrollo (`shinytest2`, `readxl`, `yaml`).

---

## Pruebas

Las pruebas cubren los puntos relevantes — no son exhaustivas, pero abarcan el
núcleo matemático, las reglas de validación, la internacionalización y el flujo
principal de la interfaz.

```r
# Todas las pruebas (unitarias + shinytest2)
testthat::test_local()

# Solo el núcleo (rápido, sin navegador)
testthat::test_local(filter = "age_utils|growth_math|validate_inputs|data|draft_utils|i18n")
```

- `tests/testthat/test-age_utils.R`: conversión fechas ↔ días, meses/años,
  transición de 24 meses (día 731), formato de edad.
- `tests/testthat/test-growth_math.R`: fórmula LMS (comparada con valores
  oficiales de la OMS), IMC, Z/percentil, inverso, clasificación descriptiva,
  resumen de la última medición, datos del gráfico, rótulos y generación de PNG.
- `tests/testthat/test-validate_inputs.R`: unidades intercambiadas
  (gramos/metros), negativos, límites biológicos de Z, edades fuera de 0–60
  meses, fechas futuras o anteriores al nacimiento, duplicidad, caída de talla y
  garantía de que los avisos no borran datos.
- `tests/testthat/test-data.R`: integridad del conjunto consolidado (6 curvas ×
  1857 días), percentiles en orden, `measure_type` en la transición y valores de
  referencia al nacer/a los 5 años.
- `tests/testthat/test-draft_utils.R`: normalización de filas, ida y vuelta CSV,
  valores predeterminados seguros y rechazo de archivo inválido.
- `tests/testthat/test-i18n.R`: completitud y paridad de claves entre los seis
  idiomas, marcadores de formato, normalización de códigos de idioma,
  traducciones de edad/números/fechas, validaciones, resumen y gráfico en cada
  idioma.
- `tests/testthat/test-app.R` (**shinytest2**): avisos permanentes y nota del
  perímetro cefálico; flujo por etapas (con IDs de módulos `profile-*`,
  `curve-*`, `measurements-*`, `draft-*`, `plot-*`); entrada reactiva y fila
  dinámica; resumen con Z/percentil/IMC; validaciones visuales; descarga de PNG
  (firma y dimensiones); modo fechas; descarga/reimportación de CSV; borrador en
  `localStorage`; eliminación de fila.
- `tests/testthat/test-app-i18n.R` (**shinytest2**): cambio de idioma en tiempo
  real (en-US, de, es, it, fr), conservación de los datos ingresados, handlers
  dinámicos (borrador y PNG) tras el cambio y ausencia de errores de JS.
- La exportación Shinylive también se validó manualmente en Chromium headless
  (WebAssembly): cálculo de Z/percentil, gráfico renderizado, validación de
  unidades, cambio de idioma y descarga de PNG 1440 × 1056 generado por el Cairo
  de WebR.

Las pruebas de interfaz requieren un navegador Chromium/Chrome. Defina
`CHROMOTE_CHROME=/ruta/al/chromium` si es necesario; sin navegador se omiten con
`skip()`.

---

## Compilación Shinylive y publicación en GitHub Pages

### `.github/workflows/deploy-shinylive.yml`

En cada push a `main` (o ejecución manual):

1. instala solo los paquetes ligeros necesarios (`shiny`, `bslib`, `ggplot2`,
   `dplyr`, `jsonlite`, `testthat`, `shinytest2`, `pkgload`, `shinylive`);
2. ejecuta `testthat::test_local()` (unitarias + shinytest2);
3. ejecuta `Rscript scripts/export_shinylive.R`, que llama a
   `shinylive::export()` para generar `docs/`;
4. publica `docs/` en GitHub Pages con `actions/configure-pages`,
   `actions/upload-pages-artifact` y `actions/deploy-pages`.

Para activarlo: en GitHub, vaya a **Settings → Pages → Build and deployment** y
elija **Source: GitHub Actions**. La dirección queda
`https://<usuario>.github.io/<repositorio>/`.

### `.github/workflows/update-data.yml`

Se ejecuta mensualmente, bajo demanda y en cambios en `data-raw/`:

1. descarga las tablas públicas de la OMS y valida los checksums SHA-256
   versionados en `data-raw/sources.yml`;
2. regenera `inst/extdata/who_curves_0_60m.rds` de forma determinística (el mismo
   conjunto de tablas produce siempre el mismo archivo);
3. ejecuta las pruebas de datos/matemática/validación;
4. hace commit y push automático de los artefactos solo si cambian — lo que
   desencadena el despliegue del sitio actualizado.

---

## Datos oficiales, método LMS y validación

### Fuentes

- Portal de estándares: <https://www.who.int/tools/child-growth-standards>
- Catálogo de indicadores (0–5 años): <https://www.who.int/tools/child-growth-standards/standards>
- Peso para la edad: <https://www.who.int/tools/child-growth-standards/standards/weight-for-age>
- Longitud/talla para la edad: <https://www.who.int/tools/child-growth-standards/standards/length-height-for-age>
- IMC para la edad: <https://www.who.int/toolkits/child-growth-standards/standards/body-mass-index-for-age-bmi-for-age>
- Métodos y desarrollo (OMS 2006): <https://www.who.int/publications/i/item/924154693X>
- Especificación SAS / criterios de limpieza (`igrowup`): <https://cdn.who.int/media/docs/default-source/child-growth/child-growth-standards/software/readme-sas.pdf?sfvrsn=5308a21e_2>

Se usan las **tablas expandidas por día** (0 a 1856 días), en versión z-score
(parámetros $L, M, S$) y en versión de percentiles (usada para verificación
independiente). Las URL y los checksums SHA-256 están versionados en
[`data-raw/sources.yml`](data-raw/sources.yml).

### Método LMS

Para cada edad (en días), sexo e indicador, la OMS publica $L$, $M$ y $S$. La
puntuación Z de una medida $X$ es:

$$
Z = \frac{(X/M)^L - 1}{L \cdot S} \quad (L \ne 0), \qquad
Z = \frac{\ln(X/M)}{S} \quad (L = 0)
$$

y la inversa, usada para dibujar las curvas:

$$
X = M \cdot (1 + L \cdot S \cdot Z)^{1/L}, \qquad X = M \cdot e^{S Z} \ (L = 0)
$$

El percentil estimado es $\Phi(Z) \times 100$. Para percentiles fijos,
$Z = \Phi^{-1}(p)$ con $p \in \{0{,}03; 0{,}15; 0{,}50; 0{,}85; 0{,}97\}$.
La app redondea la edad al día entero más cercano e interpola linealmente $L$,
$M$ y $S$ cuando la edad es fraccionaria, sin cruzar la transición de 24 meses.

### Transición a los 24 meses

- **Días 0 a 730:** longitud acostado (`length`).
- **Días 731 a 1856:** talla de pie (`height`).
- Las curvas de longitud/talla e IMC tienen una pequeña discontinuidad a los 24
  meses (la talla de pie es ~0,7 cm menor); el gráfico marca esta transición y el
  texto educativo explica que una pequeña caída en ese punto puede ser esperada.
- La edad informada como “24 meses” se convierte en 731 días (talla de pie).

### Límites biológicos de puntuación Z

Usados como **disparador de aviso para revisión de digitación** (nunca para
borrar datos silenciosamente), según la referencia OMS/`igrowup`:

| Indicador | Rango aceptado sin aviso |
| --- | --- |
| Peso para la edad (`ZWEI`) | −6 a +5 |
| Longitud/Talla para la edad (`ZLEN`) | −6 a +6 |
| IMC para la edad (`ZBMI`) | −5 a +5 |

### Validaciones del pipeline de datos (`data-raw/`)

- checksum SHA-256 de cada tabla contra `sources.yml`;
- esquema de columnas, 1857 filas por curva, días 0..1856 sin duplicados ni `NA`;
- $M > 0$, $S > 0$ y $L$ en rango plausible;
- recálculo de P3/P15/P50/P85/P97 con la fórmula LMS y comparación con las tablas
  oficiales de percentiles (desviación máxima observada ≈ 0,0005);
- percentiles estrictamente crecientes en todas las edades;
- valores de cordura al nacer y a los 60 meses y presencia de la caída esperada
  de longitud → talla a los 731 días.

---

## Actualización de los datos

El workflow `update-data.yml` ejecuta el pipeline y hace commit automático de los
artefactos solo si alguno cambia. Si la OMS publica una revisión de las tablas,
el checksum fallará de forma explícita — esto es intencional para garantizar
revisión humana. Tras inspeccionar las nuevas tablas:

```bash
TACRESCENDO_UPDATE_CHECKSUMS=true Rscript data-raw/build_who_lms.R
Rscript -e 'testthat::test_local(filter = "age_utils|growth_math|validate_inputs|data")'
```

Revise el diff de `data-raw/sources.yml` (nuevos checksums) y de
`inst/extdata/who_curves_0_60m.rds`, y abra un PR describiendo el cambio.

---

## Estructura del repositorio

```text
tacrescendo/
├── .github/workflows/
│   ├── update-data.yml         # Valida fuentes públicas y regenera datos (commit automático)
│   └── deploy-shinylive.yml    # Prueba, exporta con Shinylive y publica en Pages
├── data-raw/
│   ├── sources.yml             # URL oficiales, checksums SHA-256 y límites de Z
│   ├── fetch_and_parse_who.R   # Descarga, parsing y validación de las tablas
│   └── build_who_lms.R         # Genera inst/extdata/who_curves_0_60m.rds
├── inst/extdata/
│   └── who_curves_0_60m.rds    # Curvas OMS preprocesadas (LMS + P3..P97)
├── inst/translations/
│   ├── pt-BR.json              # Diccionario portugués (predeterminado)
│   ├── en-US.json              # English (US)
│   ├── es.json                 # Español
│   ├── it.json                 # Italiano
│   ├── fr.json                 # Français
│   └── de.json                 # Deutsch
├── R/
│   ├── i18n.R                  # Idiomas soportados, diccionarios JSON y tr()
│   ├── age_utils.R             # Edad (fechas, días, meses, años) y transición 24m
│   ├── growth_math.R           # Carga, IMC, LMS (Z/percentil), formato
│   ├── validate_inputs.R       # Validación amable y preparación de la tabla
│   ├── plot_growth.R           # ggplot2 con bandas, puntos, rótulos y pie
│   ├── ui_content.R            # Textos educativos, componentes, JS y CSS
│   ├── draft_utils.R           # Funciones puras de borrador (CSV/JSON)
│   ├── utils.R                 # Utilidades internas
│   ├── mod_profile.R           # Módulo 1: perfil básico
│   ├── mod_curve.R             # Módulo 2: elección de la curva
│   ├── mod_measurements.R      # Módulo 3: tabla reactiva, resumen y validación
│   ├── mod_draft.R             # Módulo 3b: borrador local (CSV/localStorage)
│   └── mod_plot.R              # Módulo 4: resumen, gráfico y PNG
├── man/                        # Documentación roxygen2
├── scripts/
│   └── export_shinylive.R      # Staging mínimo + shinylive::export() -> docs/
├── tests/testthat/
│   ├── helper-app.R
│   ├── test-age_utils.R
│   ├── test-growth_math.R
│   ├── test-validate_inputs.R
│   ├── test-draft_utils.R
│   ├── test-i18n.R
│   ├── test-data.R
│   ├── test-app.R              # shinytest2 (flujo principal)
│   └── test-app-i18n.R         # shinytest2 (cambio de idioma)
├── app.R                       # Orquestador ligero de los módulos Shiny
├── DESCRIPTION                 # Metadatos y dependencias (WebR/Shinylive)
├── NAMESPACE                   # Generado por roxygen2
├── LICENSE                     # MIT (código) + nota CC BY 4.0 (contenido)
├── README.md                   # Documentación principal (pt-BR)
├── README.pt-BR.md             # Versión pt-BR con código de idioma explícito
├── README.en.md                # English (US)
├── README.es.md                # Español
├── README.it.md                # Italiano
├── README.fr.md                # Français
└── README.de.md                # Deutsch
```

`docs/` es generado por CI (y por `scripts/export_shinylive.R`) y no se versiona.

---

## Licencias

- **Código fuente:** [MIT](LICENSE).
- **Textos educativos, guías, avisos y artefactos derivados:** [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/),
  con atribución a la OMS, la SBP y el Ministerio de Salud de Brasil por las
  curvas y referencias públicas.
- **Curvas de referencia:** derivadas de los estándares públicos *WHO Child
  Growth Standards* (2006), © Organización Mundial de la Salud, utilizadas con
  atribución.

---

## Limitaciones y alcance clínico

- **No es un dispositivo médico ni una herramienta de diagnóstico.** La app es un
  apoyo para seguir la tendencia de crecimiento; la interpretación clínica es del
  pediatra.
- Las curvas de la OMS describen niños sanos en condiciones favorables de
  crecimiento; prematuros, condiciones crónicas y síndromes específicos pueden
  requerir curvas o correcciones propias (p. ej., edad corregida), fuera de
  alcance.
- **Perímetro cefálico no incluido**, por las razones técnicas y clínicas
  explicadas en la propia app.
- El IMC solo se calcula cuando peso y longitud/talla se informan en la misma
  fila; no se combinan automáticamente mediciones de fechas diferentes.
- Valores extremos generan **avisos** de plausibilidad, no bloqueos silenciosos;
  la decisión de revisar es del usuario.
- Las tablas expandidas de la OMS usadas cubren 0 a 1856 días (0 a 60 meses en el
  alcance de la app; el último tramo se extiende hasta ~61 meses en las tablas
  oficiales). El límite de aceptación de edad es 1856 días.
- La primera carga del sitio descarga el runtime WebAssembly y los paquetes
  (decenas de MB) y puede tardar decenas de segundos; las cargas siguientes usan
  la caché del navegador / service worker.

---

## Referencias

- WORLD HEALTH ORGANIZATION. **WHO Child Growth Standards: Length/height-for-age,
  weight-for-age, weight-for-length, weight-for-height and body mass index-for-age:
  Methods and development.** Ginebra: OMS, 2006.
  <https://www.who.int/publications/i/item/924154693X>
- WORLD HEALTH ORGANIZATION. **WHO Child Growth Standards: Training course on
  child growth assessment.** Ginebra: OMS, 2008.
- WORLD HEALTH ORGANIZATION. **Child growth standards — indicadores y tablas
  expandidas.** <https://www.who.int/tools/child-growth-standards/standards>
- SOCIEDADE BRASILEIRA DE PEDIATRIA. **Evaluación del crecimiento del niño**
  (material científico y curvas de referencia de la OMS).
  <https://www.sbp.com.br/>
- BRASIL. Ministerio de Salud. **Caderneta da Criança: Passaporte para a saúde
  (Cartilla de la Niñez).** Brasilia: Ministerio de Salud.
  <https://www.gov.br/saude/pt-br/composicao/saps/caderneta-da-crianca>
- SHINYLIVE / WebR. **R in the browser.** <https://posit-dev.github.io/r-shinylive/>
  y <https://docs.r-wasm.org/webr/latest/>
