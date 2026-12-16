# mod_curve.R ----------------------------------------------------------------
# Módulo 2 — Escolha da curva: métrica (peso, comprimento/altura, IMC),
# janela etária do gráfico e textos de apoio contextuais.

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
        ns("metric"), "O que voc\u00ea quer acompanhar?",
        choices = metric_choices(), selected = "weight"
      ),
      shiny::radioButtons(
        ns("window"), "Janela et\u00e1ria do gr\u00e1fico",
        choices = window_choices(), selected = "0-2"
      )
    ),
    shiny::uiOutput(ns("metric_help_ui")),
    shiny::uiOutput(ns("curve_note_ui"))
  )
}

#' Server da escolha da curva
#' @param id Identificador do módulo.
#' @return Lista com `values` (reativo com `metric` e `window`) e
#'   `set_curve()` (restaura a seleção a partir de um rascunho).
#' @noRd
mod_curve_server <- function(id) {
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
      htmltools::p(class = "tcr-help", metric_help(values()$metric))
    })

    output$curve_note_ui <- shiny::renderUI({
      m <- values()$metric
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
