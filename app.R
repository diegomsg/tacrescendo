# app.R ----------------------------------------------------------------------
# Tacrescendo — acompanhamento do crescimento infantil (0 a 60 meses)
# Execução 100% no navegador via Shinylive/WebR (nenhum dado sai do dispositivo).
# Código: MIT. Conteúdos educativos: CC BY 4.0. Curvas: WHO Child Growth
# Standards (2006), parâmetros LMS públicos.

library(shiny)
library(bslib)
library(ggplot2)
library(dplyr)
library(jsonlite)

# Carrega a lógica pura do projeto (funciona no Shiny local e no Shinylive/WebR)
local({
  required <- c("age_utils.R", "growth_math.R", "validate_inputs.R",
                "plot_growth.R", "ui_content.R")
  for (f in required) {
    path <- file.path("R", f)
    if (!file.exists(path)) {
      stop("Arquivo de lógica não encontrado: ", path, call. = FALSE)
    }
    source(path, local = FALSE, encoding = "UTF-8")
  }
})

`%||%` <- function(x, y) if (is.null(x) || length(x) == 0) y else x

WHO <- load_who_curves()

# ---------------------------------------------------------------------------
# Helpers de UI (linhas de medição)
# ---------------------------------------------------------------------------
.num_or_null <- function(v) {
  if (is.null(v) || length(v) == 0) return(NULL)
  v <- suppressWarnings(as.numeric(v[[1]]))
  if (is.na(v) || !is.finite(v)) NULL else v
}

.date_or_null <- function(v) {
  if (is.null(v) || length(v) == 0) return(NULL)
  d <- parse_date_flexible(v)[[1]]
  if (is.na(d)) NULL else d
}

measurement_row_ui <- function(id, init = list()) {
  init <- init %||% list()
  date_init <- .date_or_null(init$date)
  age_init <- .num_or_null(init$age_value)
  unit_init <- init$age_unit %||% "months"
  if (length(unit_init) == 0 || is.na(unit_init) ||
      !unit_init %in% c("days", "months", "years")) {
    unit_init <- "months"
  }
  weight_init <- .num_or_null(init$weight_kg)
  height_init <- .num_or_null(init$height_cm)

  htmltools::tags$div(
    id = paste0("rowwrap_", id),
    class = "tcr-measure-row",
    htmltools::tags$div(
      class = "tcr-row-fields",
      htmltools::tags$div(
        class = "tcr-field tcr-date-field",
        title = "Data em que a medição foi feita",
        htmltools::tags$div(
          class = "form-group shiny-input-container",
          htmltools::tags$label(
            `for` = paste0("date_", id), class = "control-label",
            "Data da medi\u00e7\u00e3o"
          ),
          do.call(
            htmltools::tags$input,
            c(
              list(
                type = "date", id = paste0("date_", id),
                class = "form-control tcr-date-native"
              ),
              if (!is.null(date_init)) {
                list(value = format(date_init, "%Y-%m-%d"))
              }
            )
          )
        )
      ),
      htmltools::tags$div(
        class = "tcr-field tcr-field-narrow tcr-age-field",
        title = "Idade da criança no dia da medição",
        shiny::numericInput(
          paste0("age_", id), "Idade",
          value = age_init, min = 0, step = 1, width = "100%"
        )
      ),
      htmltools::tags$div(
        class = "tcr-field tcr-field-narrow tcr-age-field",
        title = "Unidade da idade informada",
        shiny::selectInput(
          paste0("age_unit_", id), "Unidade",
          choices = age_unit_choices(), selected = unit_init, width = "100%"
        )
      ),
      htmltools::tags$div(
        class = "tcr-field",
        title = "Peso em quilogramas (ex.: 7,8)",
        shiny::numericInput(
          paste0("weight_", id), "Peso (kg)",
          value = weight_init, min = 0, step = 0.1, width = "100%"
        )
      ),
      htmltools::tags$div(
        class = "tcr-field",
        title = "Comprimento (deitado, até 2 anos) ou altura (em pé, após 2 anos), em centímetros",
        shiny::numericInput(
          paste0("height_", id), "Comprimento/Altura (cm)",
          value = height_init, min = 0, step = 0.5, width = "100%"
        )
      ),
      htmltools::tags$div(
        class = "tcr-field tcr-field-btn",
        htmltools::tags$button(
          type = "button",
          class = "btn btn-sm btn-outline-secondary tcr-remove-btn",
          onclick = sprintf(
            "Shiny.setInputValue('remove_row', '%s', {priority: 'event'});",
            id
          ),
          "Remover"
        )
      )
    )
  )
}

# ---------------------------------------------------------------------------
# UI
# ---------------------------------------------------------------------------
js_handlers <- htmltools::HTML("
  (function() {
    function registerTcrNativeDate() {
      if (!window.Shiny || !Shiny.inputBindings || window.__tcrNativeDate) return;
      window.__tcrNativeDate = true;
      function NativeDateBinding() {}
      NativeDateBinding.prototype = new Shiny.InputBinding();
      NativeDateBinding.prototype.find = function(scope) {
        return $(scope).find('input[type=\"date\"].tcr-date-native');
      };
      NativeDateBinding.prototype.getId = function(el) { return el.id; };
      NativeDateBinding.prototype.getValue = function(el) {
        return el.value ? el.value : null;
      };
      NativeDateBinding.prototype.setValue = function(el, value) {
        el.value = value || '';
      };
      NativeDateBinding.prototype.subscribe = function(el, callback) {
        $(el).on('change.tcrDate input.tcrDate', function() { callback(); });
      };
      NativeDateBinding.prototype.unsubscribe = function(el) {
        $(el).off('.tcrDate');
      };
      NativeDateBinding.prototype.receiveMessage = function(el, data) {
        if (data && Object.prototype.hasOwnProperty.call(data, 'value')) {
          el.value = data.value || '';
        }
      };
      Shiny.inputBindings.register(new NativeDateBinding(), 'tacrescendo.nativeDate');
    }
    if (window.Shiny && Shiny.inputBindings) {
      registerTcrNativeDate();
    }
    document.addEventListener('DOMContentLoaded', registerTcrNativeDate);
    document.addEventListener('shiny:sessioninitialized', registerTcrNativeDate);
  })();
  Shiny.addCustomMessageHandler('tcr_mode', function(msg) {
    document.body.classList.toggle('tcr-use-dates', !!(msg && msg.use_dates));
  });
  Shiny.addCustomMessageHandler('tcr_set_dob', function(msg) {
    var el = document.getElementById('dob');
    if (!el) return;
    el.value = (msg && msg.value) ? msg.value : '';
    el.dispatchEvent(new Event('change', {bubbles: true}));
  });
  Shiny.addCustomMessageHandler('tcr_save_local', function(msg) {
    try {
      window.localStorage.setItem('tacrescendo_draft_v1', msg.json);
      Shiny.setInputValue('local_saved', Date.now(), {priority: 'event'});
    } catch (err) {
      Shiny.setInputValue('local_saved', -1, {priority: 'event'});
    }
  });
")

ui <- htmltools::tagList(
  htmltools::tags$head(
    htmltools::tags$meta(name = "viewport",
                         content = "width=device-width, initial-scale=1"),
    htmltools::tags$title("Tacrescendo | Crescimento infantil de 0 a 5 anos"),
    app_css(),
    htmltools::tags$script(js_handlers)
  ),
  bslib::page_fluid(
    theme = bslib::bs_theme(version = 5, primary = "#1f6f68"),
    htmltools::tags$div(
      class = "tcr-shell",
      htmltools::tags$div(
        class = "tcr-header",
        htmltools::tags$h1("Tacrescendo"),
        htmltools::tags$span(
          class = "tcr-tag",
          "Crescimento infantil de 0 a 5 anos \u2022 curvas OMS (2006)"
        )
      ),
      disclaimer_ui(),

      # ---- Etapa 1 ----------------------------------------------------------
      htmltools::tags$div(
        class = "tcr-card",
        htmltools::tags$h2(
          class = "tcr-step-title",
          htmltools::tags$span(class = "tcr-step-num", "1"),
          "Perfil b\u00e1sico"
        ),
        bslib::layout_columns(
          col_widths = c(4, 5, 3),
          shiny::radioButtons(
            "sex", "Sexo biol\u00f3gico da curva de refer\u00eancia",
            choices = sex_choices(), selected = "boys", inline = TRUE
          ),
          htmltools::div(
            shiny::checkboxInput(
              "no_dob", "N\u00e3o sei a data de nascimento", value = FALSE
            ),
            shiny::conditionalPanel(
              condition = "!input.no_dob",
              htmltools::tags$div(
                class = "form-group shiny-input-container",
                htmltools::tags$label(
                  `for` = "dob", class = "control-label",
                  "Data de nascimento"
                ),
                htmltools::tags$input(
                  type = "date", id = "dob",
                  class = "form-control tcr-date-native"
                )
              )
            )
          ),
          htmltools::p(
            class = "tcr-help",
            paste(
              "A data de nascimento permite calcular a idade automaticamente.",
              "Se voc\u00ea n\u00e3o souber, marque a op\u00e7\u00e3o ao lado e informe",
              "a idade em cada medi\u00e7\u00e3o."
            )
          )
        )
      ),

      # ---- Etapa 2 ----------------------------------------------------------
      htmltools::tags$div(
        class = "tcr-card",
        htmltools::tags$h2(
          class = "tcr-step-title",
          htmltools::tags$span(class = "tcr-step-num", "2"),
          "Escolha a curva"
        ),
        bslib::layout_columns(
          col_widths = c(6, 6),
          shiny::radioButtons(
            "metric", "O que voc\u00ea quer acompanhar?",
            choices = metric_choices(), selected = "weight"
          ),
          shiny::radioButtons(
            "window", "Janela et\u00e1ria do gr\u00e1fico",
            choices = window_choices(), selected = "0-2"
          )
        ),
        shiny::uiOutput("metric_help_ui"),
        shiny::uiOutput("curve_note_ui")
      ),

      # ---- Etapa 3 ----------------------------------------------------------
      htmltools::tags$div(
        class = "tcr-card",
        htmltools::tags$h2(
          class = "tcr-step-title",
          htmltools::tags$span(class = "tcr-step-num", "3"),
          "Suas medi\u00e7\u00f5es"
        ),
        shiny::uiOutput("table_mode_help"),
        shiny::uiOutput("measurement_rows"),
        htmltools::tags$div(
          class = "mt-2",
          shiny::actionButton(
            "add_row", "+ Adicionar medi\u00e7\u00e3o", class = "btn-primary"
          )
        ),
        shiny::uiOutput("summary_table"),
        shiny::uiOutput("validation_messages"),
        htmltools::tags$hr(),
        htmltools::tags$h3(
          class = "tcr-step-title",
          style = "font-size: 1rem;",
          "Rascunho no seu dispositivo"
        ),
        htmltools::tags$p(
          class = "tcr-help",
          paste(
            "Salve ou retome o preenchimento sem enviar nada para servidores.",
            "O arquivo CSV pode ser aberto em qualquer dispositivo."
          )
        ),
        htmltools::tags$div(
          class = "tcr-draft-actions",
          shiny::downloadButton(
            "download_draft", "Baixar rascunho (CSV)",
            class = "btn-sm btn-outline-secondary"
          ),
          shiny::fileInput(
            "draft_upload", NULL,
            accept = c(".csv", "text/csv"),
            buttonLabel = "Carregar CSV", placeholder = "Nenhum arquivo",
            width = "auto"
          ),
          shiny::actionButton(
            "save_local", "Salvar neste navegador",
            class = "btn-sm btn-outline-secondary"
          ),
          htmltools::tags$button(
            id = "load_local", type = "button",
            class = "btn btn-sm btn-outline-secondary action-button",
            onclick = paste0(
              "try {",
              "var v = window.localStorage.getItem('tacrescendo_draft_v1') || '';",
              "Shiny.setInputValue('local_draft', v, {priority: 'event'});",
              "} catch (e) {",
              "Shiny.setInputValue('local_draft', '', {priority: 'event'});",
              "}"
            ),
            "Restaurar do navegador"
          )
        )
      ),

      # ---- Etapa 4 ----------------------------------------------------------
      htmltools::tags$div(
        class = "tcr-card",
        htmltools::tags$h2(
          class = "tcr-step-title",
          htmltools::tags$span(class = "tcr-step-num", "4"),
          "Curva de crescimento"
        ),
        shiny::uiOutput("latest_summary"),
        shiny::plotOutput("growth_plot", height = "520px"),
        htmltools::tags$div(
          class = "tcr-download",
          shiny::downloadButton(
            "download_plot", "Baixar gr\u00e1fico (PNG)", class = "btn-primary"
          )
        ),
        htmltools::tags$p(
          class = "tcr-help",
          paste(
            "O PNG \u00e9 gerado no seu navegador e inclui as curvas de refer\u00eancia,",
            "suas medi\u00e7\u00f5es e o aviso de interpreta\u00e7\u00e3o pedi\u00e1trica."
          )
        )
      ),

      # ---- Etapa 5 ----------------------------------------------------------
      htmltools::tags$div(
        class = "tcr-card",
        htmltools::tags$h2(
          class = "tcr-step-title",
          htmltools::tags$span(class = "tcr-step-num", "5"),
          "Para entender e medir melhor"
        ),
        measurement_guide_ui(),
        dbe_note_ui()
      ),

      htmltools::tags$div(
        class = "tcr-footer",
        "Tacrescendo \u2022 dados abertos da OMS (WHO Child Growth Standards, 2006) \u2022 c\u00f3digo MIT \u2022 conte\u00fado educativo CC BY 4.0",
        htmltools::tags$br(),
        "Curvas adotadas pela SBP e pelo Minist\u00e9rio da Sa\u00fade (Caderneta da Crian\u00e7a)."
      )
    )
  )
)

# ---------------------------------------------------------------------------
# Server
# ---------------------------------------------------------------------------
server <- function(input, output, session) {
  # ---- Estado das linhas de medição ---------------------------------------
  rows_rv <- shiny::reactiveVal("r1")
  row_init_rv <- shiny::reactiveVal(list())
  next_id_rv <- shiny::reactiveVal(2L)

  new_row_id <- function() {
    id <- paste0("r", next_id_rv())
    next_id_rv(next_id_rv() + 1L)
    id
  }

  # ---- Leitores tolerantes de inputs --------------------------------------
  num_input <- function(id) {
    v <- input[[id]]
    if (is.null(v) || length(v) == 0) return(NA_real_)
    v <- suppressWarnings(as.numeric(v[[1]]))
    if (length(v) == 0 || is.na(v)) NA_real_ else v
  }
  chr_input <- function(id, default = "") {
    v <- input[[id]]
    if (is.null(v) || length(v) == 0 || is.na(v[[1]])) return(default)
    as.character(v[[1]])
  }
  date_input <- function(id) {
    v <- input[[id]]
    if (is.null(v) || length(v) == 0) return(as.Date(NA))
    parse_date_flexible(v)[[1]]
  }

  dob_value <- shiny::reactive({
    parse_date_flexible(input$dob)[[1]]
  })

  dob_effective <- shiny::reactive({
    if (isTRUE(input$no_dob)) as.Date(NA) else dob_value()
  })

  use_dates <- shiny::reactive({
    !is.na(dob_effective())
  })

  sex_selected <- shiny::reactive({
    s <- input$sex
    if (is.null(s) || !s %in% c("boys", "girls")) "boys" else s
  })
  metric_selected <- shiny::reactive({
    m <- input$metric
    if (is.null(m) || !m %in% c("weight", "length_height", "bmi")) "weight" else m
  })
  window_selected <- shiny::reactive({
    w <- input$window
    if (is.null(w) || !w %in% c("0-2", "0-5")) "0-2" else w
  })

  shiny::observe({
    session$sendCustomMessage(
      "tcr_mode", list(use_dates = isTRUE(use_dates()))
    )
  })

  # ---- Linhas dinâmicas ----------------------------------------------------
  output$measurement_rows <- shiny::renderUI({
    shiny::isolate({
      ids <- rows_rv()
      inits <- row_init_rv()
    })
    lapply(ids, function(id) measurement_row_ui(id, inits[[id]] %||% list()))
  })

  shiny::observeEvent(input$add_row, {
    ids <- rows_rv()
    if (length(ids) >= 30) {
      shiny::showNotification(
        "Limite de 30 medi\u00e7\u00f5es por rascunho.", type = "warning", duration = 4
      )
      return()
    }
    id <- new_row_id()
    shiny::insertUI(
      selector = "#measurement_rows", where = "beforeEnd",
      ui = measurement_row_ui(id, list()), immediate = TRUE
    )
    rows_rv(c(ids, id))
  })

  shiny::observeEvent(input$remove_row, {
    id <- input$remove_row
    ids <- rows_rv()
    if (is.null(id) || !id %in% ids) return()
    shiny::removeUI(selector = paste0("#rowwrap_", id), immediate = TRUE)
    inits <- row_init_rv()
    inits[[id]] <- NULL
    row_init_rv(inits)
    ids <- setdiff(ids, id)
    if (length(ids) == 0) {
      new_id <- new_row_id()
      ids <- new_id
      shiny::insertUI(
        selector = "#measurement_rows", where = "beforeEnd",
        ui = measurement_row_ui(new_id, list()), immediate = TRUE
      )
    }
    rows_rv(ids)
  })

  # ---- Tabela de medições (somente campos do modo ativo) ------------------
  measurements_raw <- shiny::reactive({
    ids <- rows_rv()
    dates_mode <- isTRUE(use_dates())
    lapply(ids, function(id) {
      list(
        id = id,
        date = if (dates_mode) date_input(paste0("date_", id)) else as.Date(NA),
        age_value = if (!dates_mode) num_input(paste0("age_", id)) else NA_real_,
        age_unit = if (!dates_mode) chr_input(paste0("age_unit_", id), "months") else "months",
        weight_kg = num_input(paste0("weight_", id)),
        height_cm = num_input(paste0("height_", id))
      )
    })
  })

  prepared <- shiny::reactive({
    rows <- measurements_raw()
    dob <- dob_effective()
    prepare_measurements(
      rows, dob = dob, sex = sex_selected(), lms_data = WHO
    )
  })

  # ---- Textos de apoio -----------------------------------------------------
  output$metric_help_ui <- shiny::renderUI({
    htmltools::p(class = "tcr-help", metric_help(metric_selected()))
  })

  output$curve_note_ui <- shiny::renderUI({
    m <- metric_selected()
    if (m == "bmi") {
      htmltools::tags$div(
        class = "tcr-note tcr-note-info",
        htmltools::tags$p(
          paste(
            "O IMC \u00e9 calculado automaticamente quando peso e",
            "comprimento/altura s\u00e3o informados na mesma linha.",
            transition_help_text()
          )
        )
      )
    } else if (m == "length_height") {
      htmltools::tags$div(
        class = "tcr-note tcr-note-info",
        htmltools::tags$p(transition_help_text())
      )
    } else {
      NULL
    }
  })

  output$table_mode_help <- shiny::renderUI({
    dob <- dob_effective()
    if (isTRUE(use_dates())) {
      txt <- paste(
        "Informe a data de cada medi\u00e7\u00e3o. A idade \u00e9 calculada",
        "automaticamente a partir da data de nascimento."
      )
    } else if (!is.na(dob)) {
      txt <- paste(
        "Informe a idade de cada medi\u00e7\u00e3o em dias, meses ou anos.",
        "Preencha apenas o que voc\u00ea tem: s\u00f3 peso, s\u00f3 altura ou os dois."
      )
    } else {
      txt <- paste(
        "Voc\u00ea pode informar a data de nascimento na etapa 1 para calcular",
        "a idade automaticamente. Enquanto isso, informe a idade em dias,",
        "meses ou anos em cada medi\u00e7\u00e3o. Preencha apenas o que tem:",
        "s\u00f3 peso, s\u00f3 altura ou os dois."
      )
    }
    htmltools::p(class = "tcr-help", txt)
  })

  # ---- Resumo tabular ------------------------------------------------------
  .badge_level <- function(level) {
    if (identical(level, "error")) {
      htmltools::tags$span(class = "tcr-badge tcr-badge-error", "Revisar")
    } else if (identical(level, "warning")) {
      htmltools::tags$span(class = "tcr-badge tcr-badge-warning", "Vale conferir")
    } else {
      htmltools::tags$span(class = "tcr-badge tcr-badge-ok", "Sem alertas")
    }
  }

  .value_cell <- function(value, z, p, valid, unit) {
    if (is.na(value) || !isTRUE(valid)) {
      return(htmltools::tags$span(class = "tcr-placeholder", "\u2014"))
    }
    htmltools::tags$div(
      htmltools::tags$strong(paste(format_num_pt(value, 1), unit)),
      htmltools::tags$br(),
      htmltools::tags$small(
        class = "tcr-help",
        paste0("Z ", format_z(z), " \u00b7 ", format_percentile(p))
      )
    )
  }

  output$summary_table <- shiny::renderUI({
    prep <- prepared()
    keep <- which(!prep$empty)
    if (length(keep) == 0) {
      return(htmltools::p(
        class = "tcr-placeholder",
        "Preencha uma medi\u00e7\u00e3o acima para ver o resumo."
      ))
    }
    body_rows <- lapply(keep, function(i) {
      age_cell <- htmltools::tags$div(
        htmltools::tags$strong(prep$age_long[i]),
        if (!is.na(prep$date[i])) {
          htmltools::tagList(
            htmltools::tags$br(),
            htmltools::tags$small(
              class = "tcr-help", format(prep$date[i], "%d/%m/%Y")
            )
          )
        }
      )
      htmltools::tags$tr(
        htmltools::tags$td(age_cell),
        htmltools::tags$td(.value_cell(
          prep$weight_kg[i], prep$weight_z[i], prep$weight_pct[i],
          prep$weight_valid[i], "kg"
        )),
        htmltools::tags$td(.value_cell(
          prep$height_cm[i], prep$height_z[i], prep$height_pct[i],
          prep$height_valid[i], "cm"
        )),
        htmltools::tags$td(.value_cell(
          prep$bmi[i], prep$bmi_z[i], prep$bmi_pct[i],
          prep$bmi_valid[i], "kg/m\u00b2"
        )),
        htmltools::tags$td(.badge_level(prep$level[i]))
      )
    })
    htmltools::tags$div(
      class = "tcr-table-wrap",
      htmltools::tags$table(
        class = "tcr-table",
        htmltools::tags$thead(
          htmltools::tags$tr(
            htmltools::tags$th("Idade"),
            htmltools::tags$th("Peso"),
            htmltools::tags$th("Comprimento/Altura"),
            htmltools::tags$th("IMC"),
            htmltools::tags$th("Situa\u00e7\u00e3o")
          )
        ),
        htmltools::tags$tbody(body_rows)
      ),
      htmltools::tags$p(
        class = "tcr-help",
        paste(
          "Z = escore-Z e P = percentil estimado (m\u00e9todo LMS, OMS 2006).",
          "Valores s\u00e3o apenas refer\u00eancia de acompanhamento."
        )
      )
    )
  })

  output$validation_messages <- shiny::renderUI({
    prep <- prepared()
    keep <- which(!prep$empty)
    if (length(keep) == 0) return(NULL)
    err_rows <- keep[prep$level[keep] == "error"]
    warn_rows <- keep[prep$level[keep] == "warning"]
    multi <- length(keep) > 1
    idx_in_view <- setNames(seq_along(keep), keep)

    make_list <- function(rows) {
      items <- unlist(lapply(rows, function(i) {
        prefix <- if (multi) sprintf("Medi\u00e7\u00e3o %d: ", idx_in_view[[as.character(i)]]) else ""
        paste0(prefix, prep$messages[[i]])
      }), use.names = FALSE)
      items <- unique(items[nzchar(items)])
      if (length(items) == 0) return(NULL)
      htmltools::tags$ul(
        class = "tcr-msg-list",
        lapply(items, htmltools::tags$li)
      )
    }

    out <- list()
    if (length(err_rows) > 0) {
      out[[length(out) + 1]] <- htmltools::tags$div(
        class = "tcr-alert tcr-alert-error",
        htmltools::tags$strong("Revisar antes de usar estes valores:"),
        make_list(err_rows)
      )
    }
    if (length(warn_rows) > 0) {
      out[[length(out) + 1]] <- htmltools::tags$div(
        class = "tcr-alert tcr-alert-warning",
        htmltools::tags$strong("Vale conferir (nada foi apagado):"),
        make_list(warn_rows)
      )
    }
    if (length(out) == 0) return(NULL)
    htmltools::tagList(out)
  })

  # ---- Resumo da última medição -------------------------------------------
  output$latest_summary <- shiny::renderUI({
    summ <- latest_measurement_summary(prepared(), metric_selected())
    if (is.null(summ)) {
      return(htmltools::tags$div(
        class = "tcr-latest",
        htmltools::tags$span(
          class = "tcr-help",
          paste(
            "Ainda n\u00e3o h\u00e1 medi\u00e7\u00e3o v\u00e1lida para esta curva.",
            "Preencha a etapa 3 para ver o ponto no gr\u00e1fico."
          )
        )
      ))
    }
    cls <- summ$classification
    cls_cap <- paste0(toupper(substr(cls, 1, 1)), substr(cls, 2, nchar(cls)))
    htmltools::tags$div(
      class = paste0(
        "tcr-latest",
        if (identical(summ$level, "atencao")) " tcr-latest-atencao" else ""
      ),
      htmltools::tags$strong(summ$text),
      htmltools::tags$span(
        class = "tcr-class",
        paste0(
          cls_cap,
          " (leitura descritiva; a interpreta\u00e7\u00e3o \u00e9 do pediatra)."
        )
      )
    )
  })

  # ---- Gráfico -------------------------------------------------------------
  plot_reactive <- shiny::reactive({
    build_growth_plot(
      WHO, prepared(),
      sex = sex_selected(), metric = metric_selected(),
      window = window_selected()
    )
  })

  output$growth_plot <- shiny::renderPlot({
    plot_reactive()
  }, res = 96)

  output$download_plot <- shiny::downloadHandler(
    filename = function() {
      growth_plot_filename(
        sex_selected(), metric_selected(), window_selected()
      )
    },
    content = function(file) {
      p <- build_growth_plot(
        WHO, prepared(),
        sex = sex_selected(), metric = metric_selected(),
        window = window_selected(), for_export = TRUE
      )
      ggplot2::ggsave(
        filename = file, plot = p,
        width = 9, height = 6.6, units = "in", dpi = 160,
        bg = "white", device = "png"
      )
    },
    contentType = "image/png"
  )

  # ---- Rascunho: coleta, CSV e localStorage -------------------------------
  collect_draft <- function() {
    ids <- rows_rv()
    rows <- lapply(ids, function(id) {
      d <- date_input(paste0("date_", id))
      list(
        date = if (is.na(d)) NA_character_ else format(d, "%Y-%m-%d"),
        age_value = num_input(paste0("age_", id)),
        age_unit = chr_input(paste0("age_unit_", id), "months"),
        weight_kg = num_input(paste0("weight_", id)),
        height_cm = num_input(paste0("height_", id))
      )
    })
    rows <- Filter(function(r) {
      !(is.na(r$date) && is.na(r$age_value) && is.na(r$weight_kg) &&
          is.na(r$height_cm))
    }, rows)
    dob <- dob_effective()
    list(
      app = "tacrescendo",
      version = 1L,
      saved_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%S"),
      profile = list(
        sex = sex_selected(),
        no_dob = isTRUE(input$no_dob),
        dob = if (is.na(dob)) NA_character_ else format(dob, "%Y-%m-%d"),
        metric = metric_selected(),
        window = window_selected()
      ),
      rows = rows
    )
  }

  draft_to_csv_df <- function(draft) {
    prof <- draft$profile
    rows <- draft$rows
    if (length(rows) == 0) {
      rows <- list(list(
        date = NA_character_, age_value = NA_real_, age_unit = "months",
        weight_kg = NA_real_, height_cm = NA_real_
      ))
    }
    pick_chr <- function(r, name, default = NA_character_) {
      v <- r[[name]]
      if (is.null(v) || length(v) == 0 || is.na(v)) default else as.character(v[[1]])
    }
    pick_num <- function(r, name) {
      v <- r[[name]]
      if (is.null(v) || length(v) == 0 || is.na(v)) NA_real_ else suppressWarnings(as.numeric(v[[1]]))
    }
    data.frame(
      sex = prof$sex,
      no_dob = as.integer(isTRUE(prof$no_dob)),
      dob = prof$dob %||% NA_character_,
      metric = prof$metric,
      window = prof$window,
      row_order = seq_along(rows),
      date = vapply(rows, pick_chr, character(1), name = "date"),
      age_value = vapply(rows, pick_num, numeric(1), name = "age_value"),
      age_unit = vapply(rows, pick_chr, character(1), name = "age_unit", default = "months"),
      weight_kg = vapply(rows, pick_num, numeric(1), name = "weight_kg"),
      height_cm = vapply(rows, pick_num, numeric(1), name = "height_cm"),
      stringsAsFactors = FALSE
    )
  }

  draft_from_csv <- function(path) {
    df <- utils::read.csv(
      path, stringsAsFactors = FALSE, check.names = FALSE,
      colClasses = "character", na.strings = c("", "NA")
    )
    if (!all(c("sex", "metric", "window") %in% names(df))) {
      stop("O CSV n\u00e3o parece ser um rascunho do Tacrescendo.")
    }
    first <- function(col, default = NA_character_) {
      if (!col %in% names(df)) return(default)
      v <- df[[col]][[1]]
      if (is.na(v)) default else v
    }
    na_blank <- function(x) {
      if (length(x) == 0 || is.na(x) || !nzchar(trimws(x))) NA_character_ else x
    }
    num_col <- function(col, i) {
      if (!col %in% names(df)) return(NA_real_)
      v <- df[[col]][[i]]
      if (is.na(v)) NA_real_ else suppressWarnings(as.numeric(v))
    }
    chr_col <- function(col, i, default = NA_character_) {
      if (!col %in% names(df)) return(default)
      v <- df[[col]][[i]]
      if (is.na(v) || !nzchar(trimws(v))) default else v
    }
    sex <- first("sex", "boys")
    if (!sex %in% c("boys", "girls")) sex <- "boys"
    metric <- first("metric", "weight")
    if (!metric %in% c("weight", "length_height", "bmi")) metric <- "weight"
    window <- first("window", "0-2")
    if (!window %in% c("0-2", "0-5")) window <- "0-2"
    no_dob_raw <- tolower(trimws(first("no_dob", "0")))
    no_dob <- no_dob_raw %in% c("1", "true", "sim", "yes", "t")
    rows <- lapply(seq_len(nrow(df)), function(i) {
      list(
        date = na_blank(chr_col("date", i)),
        age_value = num_col("age_value", i),
        age_unit = chr_col("age_unit", i, "months"),
        weight_kg = num_col("weight_kg", i),
        height_cm = num_col("height_cm", i)
      )
    })
    rows <- Filter(function(r) {
      !(is.na(r$date) && is.na(r$age_value) && is.na(r$weight_kg) &&
          is.na(r$height_cm))
    }, rows)
    list(
      profile = list(
        sex = sex, no_dob = no_dob,
        dob = na_blank(first("dob", NA_character_)),
        metric = metric, window = window
      ),
      rows = rows
    )
  }

  normalize_init_row <- function(r) {
    r <- r %||% list()
    d <- r$date %||% NA
    if (length(d) == 0) d <- NA
    d <- parse_date_flexible(d)[[1]]
    unit <- r$age_unit %||% "months"
    if (length(unit) == 0 || is.na(unit) || !unit %in% c("days", "months", "years")) {
      unit <- "months"
    }
    num <- function(v) {
      if (is.null(v) || length(v) == 0) return(NA_real_)
      v <- suppressWarnings(as.numeric(v[[1]]))
      if (length(v) == 0) NA_real_ else v
    }
    list(
      date = if (is.na(d)) as.Date(NA) else d,
      age_value = num(r$age_value),
      age_unit = unit,
      weight_kg = num(r$weight_kg),
      height_cm = num(r$height_cm)
    )
  }

  apply_draft <- function(draft) {
    prof <- draft$profile %||% list()
    rows <- draft$rows %||% list()
    if (!is.list(rows)) rows <- list()
    rows <- lapply(rows, normalize_init_row)
    rows <- Filter(function(r) {
      !(is.na(r$date) && is.na(r$age_value) && is.na(r$weight_kg) &&
          is.na(r$height_cm))
    }, rows)
    if (length(rows) == 0) rows <- list(normalize_init_row(list()))

    sex <- prof$sex %||% "boys"
    if (!sex %in% c("boys", "girls")) sex <- "boys"
    metric <- prof$metric %||% "weight"
    if (!metric %in% c("weight", "length_height", "bmi")) metric <- "weight"
    win <- prof$window %||% "0-2"
    if (!win %in% c("0-2", "0-5")) win <- "0-2"

    shiny::updateRadioButtons(session, "sex", selected = sex)
    shiny::updateCheckboxInput(session, "no_dob", value = isTRUE(prof$no_dob))
    dob_d <- parse_date_flexible(prof$dob %||% NA)[[1]]
    session$sendCustomMessage(
      "tcr_set_dob",
      list(value = if (is.na(dob_d)) "" else format(dob_d, "%Y-%m-%d"))
    )
    shiny::updateRadioButtons(session, "metric", selected = metric)
    shiny::updateRadioButtons(session, "window", selected = win)

    shiny::removeUI(
      selector = ".tcr-measure-row", multiple = TRUE, immediate = TRUE
    )
    ids <- vapply(seq_along(rows), function(i) new_row_id(), character(1))
    inits <- stats::setNames(rows, ids)
    row_init_rv(inits)
    rows_rv(ids)
    for (id in ids) {
      shiny::insertUI(
        selector = "#measurement_rows", where = "beforeEnd",
        ui = measurement_row_ui(id, inits[[id]]), immediate = TRUE
      )
    }
  }

  output$download_draft <- shiny::downloadHandler(
    filename = function() {
      paste0("tacrescendo-rascunho-", format(Sys.Date(), "%Y%m%d"), ".csv")
    },
    content = function(file) {
      utils::write.csv(
        draft_to_csv_df(collect_draft()), file,
        row.names = FALSE, na = "", fileEncoding = "UTF-8"
      )
    },
    contentType = "text/csv"
  )

  shiny::observeEvent(input$draft_upload, {
    up <- input$draft_upload
    if (is.null(up) || is.null(up$datapath) || !nzchar(up$datapath)) return()
    tryCatch({
      draft <- draft_from_csv(up$datapath)
      apply_draft(draft)
      shiny::showNotification(
        "Rascunho carregado do arquivo.", type = "message", duration = 3
      )
    }, error = function(e) {
      shiny::showNotification(
        paste("N\u00e3o consegui carregar o arquivo:", conditionMessage(e)),
        type = "error", duration = 6
      )
    })
  })

  shiny::observeEvent(input$save_local, {
    payload <- jsonlite::toJSON(
      collect_draft(), auto_unbox = TRUE, null = "null", na = "null",
      digits = NA
    )
    session$sendCustomMessage("tcr_save_local", list(json = as.character(payload)))
  })

  shiny::observeEvent(input$local_saved, {
    v <- input$local_saved
    if (is.null(v)) return()
    if (is.numeric(v) && is.finite(v) && v > 0) {
      shiny::showNotification(
        "Rascunho salvo neste navegador.", type = "message", duration = 3
      )
    } else {
      shiny::showNotification(
        paste(
          "N\u00e3o foi poss\u00edvel salvar neste navegador",
          "(armazenamento local indispon\u00edvel)."
        ),
        type = "warning", duration = 5
      )
    }
  }, ignoreInit = TRUE)

  shiny::observeEvent(input$local_draft, {
    txt <- input$local_draft
    if (is.null(txt) || !nzchar(txt)) {
      shiny::showNotification(
        "Nenhum rascunho salvo neste navegador.",
        type = "message", duration = 3
      )
      return()
    }
    tryCatch({
      draft <- jsonlite::fromJSON(txt, simplifyVector = FALSE)
      if (!is.list(draft) || is.null(draft$profile)) {
        stop("Formato de rascunho inesperado.")
      }
      apply_draft(draft)
      shiny::showNotification(
        "Rascunho restaurado deste navegador.",
        type = "message", duration = 3
      )
    }, error = function(e) {
      shiny::showNotification(
        paste("N\u00e3o consegui restaurar o rascunho:", conditionMessage(e)),
        type = "error", duration = 6
      )
    })
  }, ignoreInit = TRUE)
}

shiny::shinyApp(ui = ui, server = server)
