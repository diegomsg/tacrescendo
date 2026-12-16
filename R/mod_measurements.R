# mod_measurements.R ---------------------------------------------------------
# Módulo 3 — Tabela reativa de medições: linhas dinâmicas, resumo com Z e
# percentil, mensagens de validação e API para rascunhos (coletar/substituir).

# ---- Helpers de UI das linhas ----------------------------------------------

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

.measurement_row_ui <- function(ns, id, init = list()) {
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
    id = ns(paste0("rowwrap_", id)),
    class = "tcr-measure-row",
    htmltools::tags$div(
      class = "tcr-row-fields",
      htmltools::tags$div(
        class = "tcr-field tcr-date-field",
        title = "Data em que a medi\u00e7\u00e3o foi feita",
        date_native_input(ns(paste0("date_", id)), "Data da medi\u00e7\u00e3o",
                          value = date_init)
      ),
      htmltools::tags$div(
        class = "tcr-field tcr-field-narrow tcr-age-field",
        title = "Idade da crian\u00e7a no dia da medi\u00e7\u00e3o",
        shiny::numericInput(
          ns(paste0("age_", id)), "Idade",
          value = age_init, min = 0, step = 1, width = "100%"
        )
      ),
      htmltools::tags$div(
        class = "tcr-field tcr-field-narrow tcr-age-field",
        title = "Unidade da idade informada",
        shiny::selectInput(
          ns(paste0("age_unit_", id)), "Unidade",
          choices = age_unit_choices(), selected = unit_init, width = "100%"
        )
      ),
      htmltools::tags$div(
        class = "tcr-field",
        title = "Peso em quilogramas (ex.: 7,8)",
        shiny::numericInput(
          ns(paste0("weight_", id)), "Peso (kg)",
          value = weight_init, min = 0, step = 0.1, width = "100%"
        )
      ),
      htmltools::tags$div(
        class = "tcr-field",
        title = paste(
          "Comprimento (deitado, at\u00e9 2 anos) ou altura",
          "(em p\u00e9, ap\u00f3s 2 anos), em cent\u00edmetros"
        ),
        shiny::numericInput(
          ns(paste0("height_", id)), "Comprimento/Altura (cm)",
          value = height_init, min = 0, step = 0.5, width = "100%"
        )
      ),
      htmltools::tags$div(
        class = "tcr-field tcr-field-btn",
        htmltools::tags$button(
          type = "button",
          class = "btn btn-sm btn-outline-secondary tcr-remove-btn",
          onclick = sprintf(
            "Shiny.setInputValue('%s', '%s', {priority: 'event'});",
            ns("remove_row"), id
          ),
          "Remover"
        )
      )
    )
  )
}

# ---- Helpers de exibição do resumo -----------------------------------------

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

# ---- UI do módulo ----------------------------------------------------------

#' UI das medições
#' @param id Identificador do módulo.
#' @return Conteúdo da etapa 3 (sem o cartão).
#' @noRd
mod_measurements_ui <- function(id) {
  ns <- shiny::NS(id)
  htmltools::tagList(
    shiny::uiOutput(ns("table_mode_help")),
    shiny::uiOutput(ns("measurement_rows")),
    htmltools::tags$div(
      class = "mt-2",
      shiny::actionButton(
        ns("add_row"), "+ Adicionar medi\u00e7\u00e3o", class = "btn-primary"
      )
    ),
    shiny::uiOutput(ns("summary_table")),
    shiny::uiOutput(ns("validation_messages"))
  )
}

# ---- Server do módulo ------------------------------------------------------

#' Server das medições
#' @param id Identificador do módulo.
#' @param profile Lista retornada por `mod_profile_server()`.
#' @param curves Curvas da OMS (lista de [load_who_curves()]).
#' @return Lista com `prepared` (reativo com a tabela validada),
#'   `collect_rows()` (lê os inputs atuais para rascunho) e
#'   `replace_rows()` (substitui as linhas ao carregar um rascunho).
#' @noRd
mod_measurements_server <- function(id, profile, curves) {
  shiny::moduleServer(id, function(input, output, session) {
    ns <- session$ns

    rows_rv <- shiny::reactiveVal("r1")
    row_init_rv <- shiny::reactiveVal(list())
    next_id_rv <- shiny::reactiveVal(2L)

    new_row_id <- function() {
      rid <- paste0("r", next_id_rv())
      next_id_rv(next_id_rv() + 1L)
      rid
    }

    rows_selector <- paste0("#", ns("measurement_rows"))

    # Leitores tolerantes de inputs (nomes sem namespace; o proxy do módulo
    # resolve o prefixo automaticamente)
    num_input <- function(name) {
      v <- input[[name]]
      if (is.null(v) || length(v) == 0) return(NA_real_)
      v <- suppressWarnings(as.numeric(v[[1]]))
      if (length(v) == 0 || is.na(v)) NA_real_ else v
    }
    chr_input <- function(name, default = "") {
      v <- input[[name]]
      if (is.null(v) || length(v) == 0 || is.na(v[[1]])) return(default)
      as.character(v[[1]])
    }
    date_input <- function(name) {
      v <- input[[name]]
      if (is.null(v) || length(v) == 0) return(as.Date(NA))
      parse_date_flexible(v)[[1]]
    }

    # ---- Linhas dinâmicas --------------------------------------------------
    output$measurement_rows <- shiny::renderUI({
      shiny::isolate({
        ids <- rows_rv()
        inits <- row_init_rv()
      })
      lapply(ids, function(rid) {
        .measurement_row_ui(ns, rid, inits[[rid]] %||% list())
      })
    })

    shiny::observeEvent(input$add_row, {
      ids <- rows_rv()
      if (length(ids) >= 30) {
        shiny::showNotification(
          "Limite de 30 medi\u00e7\u00f5es por rascunho.",
          type = "warning", duration = 4
        )
        return()
      }
      rid <- new_row_id()
      shiny::insertUI(
        selector = rows_selector, where = "beforeEnd",
        ui = .measurement_row_ui(ns, rid, list()), immediate = TRUE
      )
      rows_rv(c(ids, rid))
    })

    shiny::observeEvent(input$remove_row, {
      rid <- input$remove_row
      ids <- rows_rv()
      if (is.null(rid) || !rid %in% ids) return()
      shiny::removeUI(
        selector = paste0("#", ns(paste0("rowwrap_", rid))), immediate = TRUE
      )
      inits <- row_init_rv()
      inits[[rid]] <- NULL
      row_init_rv(inits)
      ids <- setdiff(ids, rid)
      if (length(ids) == 0) {
        new_id <- new_row_id()
        ids <- new_id
        shiny::insertUI(
          selector = rows_selector, where = "beforeEnd",
          ui = .measurement_row_ui(ns, new_id, list()), immediate = TRUE
        )
      }
      rows_rv(ids)
    })

    # ---- Tabela de medições (somente campos do modo ativo) -----------------
    measurements_raw <- shiny::reactive({
      ids <- rows_rv()
      dates_mode <- isTRUE(profile$values()$use_dates)
      lapply(ids, function(rid) {
        list(
          id = rid,
          date = if (dates_mode) {
            date_input(paste0("date_", rid))
          } else {
            as.Date(NA)
          },
          age_value = if (!dates_mode) {
            num_input(paste0("age_", rid))
          } else {
            NA_real_
          },
          age_unit = if (!dates_mode) {
            chr_input(paste0("age_unit_", rid), "months")
          } else {
            "months"
          },
          weight_kg = num_input(paste0("weight_", rid)),
          height_cm = num_input(paste0("height_", rid))
        )
      })
    })

    prepared <- shiny::reactive({
      prof <- profile$values()
      prepare_measurements(
        measurements_raw(),
        dob = prof$dob_effective, sex = prof$sex, lms_data = curves
      )
    })

    output$table_mode_help <- shiny::renderUI({
      prof <- profile$values()
      if (isTRUE(prof$use_dates)) {
        txt <- paste(
          "Informe a data de cada medi\u00e7\u00e3o. A idade \u00e9 calculada",
          "automaticamente a partir da data de nascimento."
        )
      } else if (!is.na(prof$dob_effective)) {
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

    # ---- Resumo tabular ----------------------------------------------------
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
      idx_in_view <- stats::setNames(seq_along(keep), keep)

      make_list <- function(rows) {
        items <- unlist(lapply(rows, function(i) {
          prefix <- if (multi) {
            sprintf("Medi\u00e7\u00e3o %d: ", idx_in_view[[as.character(i)]])
          } else {
            ""
          }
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

    # ---- API para o módulo de rascunho -------------------------------------
    collect_rows <- function() {
      ids <- rows_rv()
      rows <- lapply(ids, function(rid) {
        d <- date_input(paste0("date_", rid))
        list(
          date = if (is.na(d)) NA_character_ else format(d, "%Y-%m-%d"),
          age_value = num_input(paste0("age_", rid)),
          age_unit = chr_input(paste0("age_unit_", rid), "months"),
          weight_kg = num_input(paste0("weight_", rid)),
          height_cm = num_input(paste0("height_", rid))
        )
      })
      Filter(function(r) {
        !(is.na(r$date) && is.na(r$age_value) && is.na(r$weight_kg) &&
            is.na(r$height_cm))
      }, rows)
    }

    replace_rows <- function(rows) {
      rows <- lapply(rows %||% list(), normalize_draft_row)
      rows <- Filter(function(r) {
        !(is.na(r$date) && is.na(r$age_value) && is.na(r$weight_kg) &&
            is.na(r$height_cm))
      }, rows)
      if (length(rows) == 0) rows <- list(normalize_draft_row(list()))

      shiny::removeUI(
        selector = paste0(rows_selector, " .tcr-measure-row"),
        multiple = TRUE, immediate = TRUE
      )
      ids <- vapply(seq_along(rows), function(i) new_row_id(), character(1))
      inits <- stats::setNames(rows, ids)
      row_init_rv(inits)
      rows_rv(ids)
      for (rid in ids) {
        shiny::insertUI(
          selector = rows_selector, where = "beforeEnd",
          ui = .measurement_row_ui(ns, rid, inits[[rid]]), immediate = TRUE
        )
      }
      invisible(ids)
    }

    list(
      prepared = prepared,
      collect_rows = collect_rows,
      replace_rows = replace_rows
    )
  })
}
