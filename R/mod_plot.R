# mod_plot.R -----------------------------------------------------------------
# Módulo 4 — Curva de crescimento: resumo da última medição, gráfico
# (ggplot2) e exportação em PNG de alta resolução gerada no navegador.
# Textos do gráfico, resumo e botão seguem o idioma escolhido.

#' UI do gráfico de crescimento
#' @param id Identificador do módulo.
#' @return Conteúdo da etapa 4 (sem o cartão).
#' @noRd
mod_plot_ui <- function(id) {
  ns <- shiny::NS(id)
  htmltools::tagList(
    shiny::uiOutput(ns("latest_summary")),
    shiny::plotOutput(ns("growth_plot"), height = "520px"),
    htmltools::tags$div(
      class = "tcr-download",
      shiny::downloadButton(
        ns("download_plot"), tr("plot.download"), class = "btn-primary"
      )
    ),
    shiny::uiOutput(ns("plot_help"))
  )
}

#' Server do gráfico de crescimento
#' @param id Identificador do módulo.
#' @param profile Lista retornada por `mod_profile_server()`.
#' @param curve Lista retornada por `mod_curve_server()`.
#' @param measurements Lista retornada por `mod_measurements_server()`.
#' @param curves Curvas da OMS (lista de [load_who_curves()]).
#' @param lang Reativo com o código de idioma atual.
#' @return Invisível (`NULL`); registra outputs de resumo, gráfico e download.
#' @noRd
mod_plot_server <- function(id, profile, curve, measurements, curves,
                            lang = NULL) {
  lang_fn <- if (is.null(lang)) function() "pt-BR" else lang

  shiny::moduleServer(id, function(input, output, session) {
    ns <- session$ns

    output$latest_summary <- shiny::renderUI({
      l <- normalize_lang(lang_fn())
      summ <- latest_measurement_summary(
        measurements$prepared(), curve$values()$metric, l
      )
      if (is.null(summ)) {
        return(htmltools::tags$div(
          class = "tcr-latest",
          htmltools::tags$span(
            class = "tcr-help", tr("latest.none", l)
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
          tr("latest.classification_note", l, cls_cap)
        )
      )
    })

    output$plot_help <- shiny::renderUI({
      htmltools::p(class = "tcr-help", tr("plot.help", lang_fn()))
    })

    shiny::observe({
      session$sendCustomMessage(
        "tcr_set_text",
        list(items = list(
          list(id = ns("download_plot"),
               text = tr("plot.download", lang_fn()))
        ))
      )
    })

    plot_reactive <- shiny::reactive({
      prof <- profile$values()
      cur <- curve$values()
      build_growth_plot(
        curves, measurements$prepared(),
        sex = prof$sex, metric = cur$metric, window = cur$window,
        lang = normalize_lang(lang_fn())
      )
    })

    output$growth_plot <- shiny::renderPlot({
      plot_reactive()
    }, res = 96)

    output$download_plot <- shiny::downloadHandler(
      filename = function() {
        prof <- profile$values()
        cur <- curve$values()
        growth_plot_filename(
          prof$sex, cur$metric, cur$window,
          lang = normalize_lang(lang_fn())
        )
      },
      content = function(file) {
        prof <- profile$values()
        cur <- curve$values()
        p <- build_growth_plot(
          curves, measurements$prepared(),
          sex = prof$sex, metric = cur$metric, window = cur$window,
          for_export = TRUE, lang = normalize_lang(lang_fn())
        )
        ggplot2::ggsave(
          filename = file, plot = p,
          width = 9, height = 6.6, units = "in", dpi = 160,
          bg = "white", device = "png"
        )
      },
      contentType = "image/png"
    )
  })
}
