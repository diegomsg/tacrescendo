# app.R ----------------------------------------------------------------------
# Tacrescendo — acompanhamento do crescimento infantil (0 a 60 meses)
#
# Execução 100% no navegador via Shinylive/WebR (nenhum dado sai do dispositivo).
# Código: MIT. Conteúdos educativos: CC BY 4.0. Curvas: WHO Child Growth
# Standards (2006), parâmetros LMS públicos.
#
# Arquitetura:
#   R/age_utils.R       → idade (datas, dias, meses, anos) e transição 24m
#   R/growth_math.R     → carregamento das curvas, IMC, LMS (Z/percentil)
#   R/validate_inputs.R → validação acolhedora e preparação da tabela
#   R/plot_growth.R     → gráfico ggplot2 com faixas, pontos e rótulos
#   R/ui_content.R      → textos educativos, componentes e CSS
#   R/draft_utils.R     → funções puras de rascunho (CSV)
#   R/mod_profile.R     → módulo 1: perfil básico
#   R/mod_curve.R       → módulo 2: escolha da curva
#   R/mod_measurements.R→ módulo 3: tabela reativa + resumo + validação
#   R/mod_draft.R       → módulo 3b: rascunho local (CSV/localStorage)
#   R/mod_plot.R        → módulo 4: curva, resumo e PNG
#   R/utils.R           → utilitários internos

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
    htmltools::tags$title("Tacrescendo | Crescimento infantil de 0 a 5 anos"),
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
          "Crescimento infantil de 0 a 5 anos \u2022 curvas OMS (2006)"
        )
      ),
      disclaimer_ui(),
      card_step(1, "Perfil b\u00e1sico", mod_profile_ui("profile")),
      card_step(2, "Escolha a curva", mod_curve_ui("curve")),
      card_step(
        3, "Suas medi\u00e7\u00f5es",
        mod_measurements_ui("measurements"),
        mod_draft_ui("draft")
      ),
      card_step(4, "Curva de crescimento", mod_plot_ui("plot")),
      card_step(
        5, "Para entender e medir melhor",
        measurement_guide_ui(), dbe_note_ui()
      ),
      app_footer()
    )
  )
)

server <- function(input, output, session) {
  profile <- mod_profile_server("profile")
  curve <- mod_curve_server("curve")
  measurements <- mod_measurements_server(
    "measurements", profile = profile, curves = WHO
  )
  mod_draft_server(
    "draft", profile = profile, curve = curve, measurements = measurements
  )
  mod_plot_server(
    "plot", profile = profile, curve = curve,
    measurements = measurements, curves = WHO
  )
}

shiny::shinyApp(ui = ui, server = server)
