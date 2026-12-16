# mod_draft.R ----------------------------------------------------------------
# Módulo de persistência local opcional: download/upload de CSV e
# salvar/restaurar no localStorage do navegador. Sem backend.

#' UI do rascunho local
#' @param id Identificador do módulo.
#' @return Conteúdo da área de rascunho (dentro do cartão de medições).
#' @noRd
mod_draft_ui <- function(id) {
  ns <- shiny::NS(id)
  local_input <- ns("local_draft")
  onclick <- sprintf(
    paste0(
      "try { var v = window.localStorage.getItem('tacrescendo_draft_v1') || ''; ",
      "Shiny.setInputValue('%s', v, {priority: 'event'}); } ",
      "catch (e) { Shiny.setInputValue('%s', '', {priority: 'event'}); }"
    ),
    local_input, local_input
  )
  htmltools::tagList(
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
        ns("download_draft"), "Baixar rascunho (CSV)",
        class = "btn-sm btn-outline-secondary"
      ),
      shiny::fileInput(
        ns("draft_upload"), NULL,
        accept = c(".csv", "text/csv"),
        buttonLabel = "Carregar CSV", placeholder = "Nenhum arquivo",
        width = "auto"
      ),
      shiny::actionButton(
        ns("save_local"), "Salvar neste navegador",
        class = "btn-sm btn-outline-secondary"
      ),
      htmltools::tags$button(
        id = ns("load_local"), type = "button",
        class = "btn btn-sm btn-outline-secondary action-button",
        onclick = onclick,
        "Restaurar do navegador"
      )
    )
  )
}

#' Server do rascunho local
#' @param id Identificador do módulo.
#' @param profile Lista retornada por `mod_profile_server()`.
#' @param curve Lista retornada por `mod_curve_server()`.
#' @param measurements Lista retornada por `mod_measurements_server()`.
#' @return Invisível (`NULL`); registra os outputs e observers do rascunho.
#' @noRd
mod_draft_server <- function(id, profile, curve, measurements) {
  shiny::moduleServer(id, function(input, output, session) {
    ns <- session$ns

    collect_draft <- function() {
      prof <- profile$values()
      cur <- curve$values()
      dob <- prof$dob_effective
      list(
        app = "tacrescendo",
        version = 1L,
        saved_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%S"),
        profile = list(
          sex = prof$sex,
          no_dob = prof$no_dob,
          dob = if (is.na(dob)) NA_character_ else format(dob, "%Y-%m-%d"),
          metric = cur$metric,
          window = cur$window
        ),
        rows = measurements$collect_rows()
      )
    }

    apply_draft <- function(draft) {
      prof <- draft$profile %||% list()
      profile$set_profile(prof)
      curve$set_curve(prof$metric %||% "weight", prof$window %||% "0-2")
      measurements$replace_rows(draft$rows %||% list())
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
      session$sendCustomMessage(
        "tcr_save_local",
        list(json = as.character(payload), input_id = ns("local_saved"))
      )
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
  })
}
