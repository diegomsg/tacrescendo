# mod_profile.R --------------------------------------------------------------
# Módulo 1 — Perfil básico: sexo biológico da curva e data de nascimento
# opcional. Retorna um reativo com os valores normalizados e uma função para
# restaurar o perfil a partir de um rascunho.

#' UI do perfil básico
#' @param id Identificador do módulo.
#' @return Conteúdo da etapa 1.
#' @noRd
mod_profile_ui <- function(id) {
  ns <- shiny::NS(id)
  bslib::layout_columns(
    col_widths = c(4, 5, 3),
    shiny::radioButtons(
      ns("sex"), "Sexo biol\u00f3gico da curva de refer\u00eancia",
      choices = sex_choices(), selected = "boys", inline = TRUE
    ),
    htmltools::div(
      shiny::checkboxInput(
        ns("no_dob"), "N\u00e3o sei a data de nascimento", value = FALSE
      ),
      shiny::conditionalPanel(
        condition = "!input.no_dob",
        ns = ns,
        date_native_input(ns("dob"), "Data de nascimento")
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
}

#' Server do perfil básico
#' @param id Identificador do módulo.
#' @return Lista com `values` (reativo com sexo, data de nascimento e modo de
#'   idade) e `set_profile()` (restaura o perfil a partir de um rascunho).
#' @noRd
mod_profile_server <- function(id) {
  shiny::moduleServer(id, function(input, output, session) {
    ns <- session$ns

    values <- shiny::reactive({
      no_dob <- isTRUE(input$no_dob)
      dob <- parse_date_flexible(input$dob)[[1]]
      dob_effective <- if (no_dob) as.Date(NA) else dob
      sex <- input$sex
      if (is.null(sex) || !sex %in% c("boys", "girls")) sex <- "boys"
      list(
        sex = sex,
        no_dob = no_dob,
        dob = dob,
        dob_effective = dob_effective,
        use_dates = !is.na(dob_effective)
      )
    })

    # Mantém a classe no <body> que alterna os campos de data/idade das linhas
    shiny::observe({
      session$sendCustomMessage(
        "tcr_mode", list(use_dates = isTRUE(values()$use_dates))
      )
    })

    set_profile <- function(prof) {
      prof <- prof %||% list()
      sex <- prof$sex %||% "boys"
      if (!sex %in% c("boys", "girls")) sex <- "boys"
      shiny::updateRadioButtons(session, "sex", selected = sex)
      shiny::updateCheckboxInput(
        session, "no_dob", value = isTRUE(prof$no_dob)
      )
      dob_d <- parse_date_flexible(prof$dob %||% NA)[[1]]
      session$sendCustomMessage(
        "tcr_set_dob",
        list(
          id = ns("dob"),
          value = if (is.na(dob_d)) "" else format(dob_d, "%Y-%m-%d")
        )
      )
    }

    list(values = values, set_profile = set_profile)
  })
}
