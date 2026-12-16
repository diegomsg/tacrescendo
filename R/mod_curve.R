# mod_curve.R ----------------------------------------------------------------
# Módulo 2 — Escolha da curva: métrica (peso, comprimento/altura, IMC),
# janela etária do gráfico e textos de apoio contextuais (traduzidos).

#' UI da escolha da curva
#' @param id Identificador do módulo.
#' @return Conteúdo da etapa 2.
#' @noRd
mod_curve_ui <- function(id) {
  ns <- shiny::NS(id)
  htmltools::tagList(
    bslib::layout_columns(
      col_widths = c(6, 6),
      shiny::radioButtons(
        ns("metric"), tr("curve.metric_label"),
        choices = metric_choices(), selected = "weight"
      ),
      shiny::radioButtons(
        ns("window"), tr("curve.window_label"),
        choices = window_choices(), selected = "0-2"
      )
    ),
    shiny::uiOutput(ns("metric_help_ui")),
    shiny::uiOutput(ns("curve_note_ui"))
  )
}

#' Server da escolha da curva
#' @param id Identificador do módulo.
#' @param lang Reativo com o código de idioma atual.
#' @return Lista com `values` (reativo com `metric` e `window`) e
#'   `set_curve()` (restaura a seleção a partir de um rascunho).
#' @noRd
mod_curve_server <- function(id, lang = NULL) {
  lang_fn <- if (is.null(lang)) function() "pt-BR" else lang

  shiny::moduleServer(id, function(input, output, session) {
    values <- shiny::reactive({
      metric <- input$metric
      if (is.null(metric) || !metric %in% c("weight", "length_height", "bmi")) {
        metric <- "weight"
      }
      window <- input$window
      if (is.null(window) || !window %in% c("0-2", "0-5")) {
        window <- "0-2"
      }
      list(metric = metric, window = window)
    })

    output$metric_help_ui <- shiny::renderUI({
      htmltools::p(
        class = "tcr-help", metric_help(values()$metric, lang_fn())
      )
    })

    output$curve_note_ui <- shiny::renderUI({
      l <- normalize_lang(lang_fn())
      m <- values()$metric
      if (m == "bmi") {
        htmltools::tags$div(
          class = "tcr-note tcr-note-info",
          htmltools::tags$p(
            paste(tr("curve.bmi_note", l), transition_help_text(l))
          )
        )
      } else if (m == "length_height") {
        htmltools::tags$div(
          class = "tcr-note tcr-note-info",
          htmltools::tags$p(transition_help_text(l))
        )
      } else {
        NULL
      }
    })

    # Traduz rótulos/opções quando o idioma muda, preservando a seleção atual
    shiny::observe({
      l <- normalize_lang(lang_fn())
      current <- shiny::isolate(values())
      shiny::updateRadioButtons(
        session, "metric",
        label = tr("curve.metric_label", l),
        choices = metric_choices(l),
        selected = current$metric
      )
      shiny::updateRadioButtons(
        session, "window",
        label = tr("curve.window_label", l),
        choices = window_choices(l),
        selected = current$window
      )
    })

    set_curve <- function(metric, window) {
      if (!metric %in% c("weight", "length_height", "bmi")) {
        metric <- "weight"
      }
      if (!window %in% c("0-2", "0-5")) window <- "0-2"
      shiny::updateRadioButtons(session, "metric", selected = metric)
      shiny::updateRadioButtons(session, "window", selected = window)
    }

    list(values = values, set_curve = set_curve)
  })
}
