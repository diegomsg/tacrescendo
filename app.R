# app.R ----------------------------------------------------------------------
# Tacrescendo — acompanhamento do crescimento infantil (0 a 60 meses)
#
# Execução 100% no navegador via Shinylive/WebR (nenhum dado sai do dispositivo).
# Código: MIT. Conteúdos educativos: CC BY 4.0. Curvas: WHO Child Growth
# Standards (2006), parâmetros LMS públicos.
#
# Multi-idioma: pt-BR (padrão), en-US, es, it, fr e de. Os textos ficam em
# inst/translations/*.json e são resolvidos por R/i18n.R.
#
# Arquitetura:
#   R/i18n.R            → idiomas suportados, dicionários JSON e `tr()`
#   R/age_utils.R       → idade (datas, dias, meses, anos) e transição 24m
#   R/growth_math.R     → carregamento das curvas, IMC, LMS (Z/percentil)
#   R/validate_inputs.R → validação acolhedora e preparação da tabela
#   R/plot_growth.R     → gráfico ggplot2 com faixas, pontos e rótulos
#   R/ui_content.R      → textos educativos, componentes, JS e CSS
#   R/draft_utils.R     → funções puras de rascunho (CSV)
#   R/mod_profile.R     → módulo 1: perfil básico
#   R/mod_curve.R       → módulo 2: escolha da curva
#   R/mod_measurements.R→ módulo 3: tabela reativa + resumo + validação
#   R/mod_draft.R       → módulo 3b: rascunho local (CSV/localStorage)
#   R/mod_plot.R        → módulo 4: curva, resumo e PNG
#   R/utils.R           → utilitários internos
#   inst/translations/  → dicionários pt-BR, en-US, es, it, fr, de

library(shiny)
library(bslib)
library(ggplot2)
library(dplyr)
library(jsonlite)

# Carrega toda a lógica do projeto (funciona no Shiny local e no Shinylive/WebR)
local({
  r_dir <- "R"
  files <- if (dir.exists(r_dir)) {
    sort(list.files(r_dir, pattern = "[.][Rr]$", full.names = TRUE))
  } else {
    character(0)
  }
  if (length(files) == 0) {
    stop("Nenhum arquivo de l\u00f3gica encontrado em R/.", call. = FALSE)
  }
  for (f in files) source(f, local = FALSE, encoding = "UTF-8")
})

WHO <- load_who_curves()

ui <- htmltools::tagList(
  htmltools::tags$head(
    htmltools::tags$meta(name = "viewport",
                         content = "width=device-width, initial-scale=1"),
    htmltools::tags$title(tr("app.doc_title")),
    app_css(),
    js_handlers()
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
          shiny::textOutput("header_tag", inline = TRUE)
        ),
        htmltools::tags$div(
          class = "tcr-lang-wrap",
          shiny::selectInput(
            "language", NULL,
            choices = supported_languages(), selected = "pt-BR",
            selectize = FALSE, width = "100%"
          )
        )
      ),
      shiny::uiOutput("disclaimer_ui"),
      card_step(
        1, tr("step1.title"), mod_profile_ui("profile"),
        title_id = "step_title_1"
      ),
      card_step(
        2, tr("step2.title"), mod_curve_ui("curve"),
        title_id = "step_title_2"
      ),
      card_step(
        3, tr("step3.title"),
        mod_measurements_ui("measurements"),
        mod_draft_ui("draft"),
        title_id = "step_title_3"
      ),
      card_step(
        4, tr("step4.title"), mod_plot_ui("plot"),
        title_id = "step_title_4"
      ),
      card_step(
        5, tr("step5.title"), shiny::uiOutput("guide_ui"),
        title_id = "step_title_5"
      ),
      shiny::uiOutput("footer_ui")
    )
  )
)

server <- function(input, output, session) {
  lang <- shiny::reactive({
    normalize_lang(input$language %||% "pt-BR")
  })

  # ---- Textos do casco (cabeçalho, aviso, guia, rodapé) --------------------
  output$header_tag <- shiny::renderText({
    tr("app.tagline", lang())
  })

  output$disclaimer_ui <- shiny::renderUI({
    disclaimer_ui(lang())
  })

  output$guide_ui <- shiny::renderUI({
    l <- lang()
    htmltools::tagList(
      measurement_guide_ui(l),
      dbe_note_ui(l)
    )
  })

  output$footer_ui <- shiny::renderUI({
    app_footer(lang())
  })

  # Atualiza título da página e títulos dos cartões quando o idioma muda
  shiny::observe({
    l <- lang()
    session$sendCustomMessage(
      "tcr_set_text",
      list(
        title = tr("app.doc_title", l),
        items = list(
          list(id = "step_title_1", text = tr("step1.title", l)),
          list(id = "step_title_2", text = tr("step2.title", l)),
          list(id = "step_title_3", text = tr("step3.title", l)),
          list(id = "step_title_4", text = tr("step4.title", l)),
          list(id = "step_title_5", text = tr("step5.title", l))
        )
      )
    )
  })

  # ---- Módulos -------------------------------------------------------------
  profile <- mod_profile_server("profile", lang = lang)
  curve <- mod_curve_server("curve", lang = lang)
  measurements <- mod_measurements_server(
    "measurements", profile = profile, curves = WHO, lang = lang
  )
  mod_draft_server(
    "draft", profile = profile, curve = curve,
    measurements = measurements, lang = lang
  )
  mod_plot_server(
    "plot", profile = profile, curve = curve,
    measurements = measurements, curves = WHO, lang = lang
  )
}

shiny::shinyApp(ui = ui, server = server)
