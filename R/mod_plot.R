# mod_plot.R -----------------------------------------------------------------
# Módulo 4 — Curva de crescimento: resumo da última medição, gráfico
# (ggplot2) e exportação em PNG de alta resolução gerada no navegador.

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
        ns("download_plot"), "Baixar gr\u00e1fico (PNG)", class = "btn-primary"
      )
    ),
    htmltools::tags$p(
      class = "tcr-help",
      paste(
        "O PNG \u00e9 gerado no seu navegador e inclui as curvas de refer\u00eancia,",
        "suas medi\u00e7\u00f5es e o aviso de interpreta\u00e7\u00e3o pedi\u00e1trica."
      )
    )
  )
}

#' Server do gráfico de crescimento
#' @param id Identificador do módulo.
#' @param profile Lista retornada por `mod_profile_server()`.
#' @param curve Lista retornada por `mod_curve_server()`.
#' @param measurements Lista retornada por `mod_measurements_server()`.
#' @param curves Curvas da OMS (lista de [load_who_curves()]).
#' @return Invisível (`NULL`); registra outputs de resumo, gráfico e download.
#' @noRd
mod_plot_server <- function(id, profile, curve, measurements, curves) {
  shiny::moduleServer(id, function(input, output, session) {
    output$latest_summary <- shiny::renderUI({
      summ <- latest_measurement_summary(
        measurements$prepared(), curve$values()$metric
      )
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

    plot_reactive <- shiny::reactive({
      prof <- profile$values()
      cur <- curve$values()
      build_growth_plot(
        curves, measurements$prepared(),
        sex = prof$sex, metric = cur$metric, window = cur$window
      )
    })

    output$growth_plot <- shiny::renderPlot({
      plot_reactive()
    }, res = 96)

    output$download_plot <- shiny::downloadHandler(
      filename = function() {
        prof <- profile$values()
        cur <- curve$values()
        growth_plot_filename(prof$sex, cur$metric, cur$window)
      },
      content = function(file) {
        prof <- profile$values()
        cur <- curve$values()
        p <- build_growth_plot(
          curves, measurements$prepared(),
          sex = prof$sex, metric = cur$metric, window = cur$window,
          for_export = TRUE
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
