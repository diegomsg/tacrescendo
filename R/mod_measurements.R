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

.measurement_row_ui <- function(ns, id, init = list(), lang = "pt-BR") {
  init <- init %||% list()
  lang <- normalize_lang(lang)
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
        title = tr("measurements.row.date_title", lang),
        date_native_input(
          ns(paste0("date_", id)), tr("measurements.row.date", lang),
          value = date_init
        )
      ),
      htmltools::tags$div(
        class = "tcr-field tcr-field-narrow tcr-age-field tcr-field-age",
        title = tr("measurements.row.age_title", lang),
        shiny::numericInput(
          ns(paste0("age_", id)), tr("measurements.row.age", lang),
          value = age_init, min = 0, step = 1, width = "100%"
        )
      ),
      htmltools::tags$div(
        class = "tcr-field tcr-field-narrow tcr-age-field tcr-field-unit",
        title = tr("measurements.row.unit_title", lang),
        shiny::selectInput(
          ns(paste0("age_unit_", id)), tr("measurements.row.unit", lang),
          choices = age_unit_choices(lang), selected = unit_init,
          selectize = FALSE, width = "100%"
        )
      ),
      htmltools::tags$div(
        class = "tcr-field tcr-field-weight",
        title = tr("measurements.row.weight_title", lang),
        shiny::numericInput(
          ns(paste0("weight_", id)), tr("measurements.row.weight", lang),
          value = weight_init, min = 0, step = 0.1, width = "100%"
        )
      ),
      htmltools::tags$div(
        class = "tcr-field tcr-field-height",
        title = tr("measurements.row.height_title", lang),
        shiny::numericInput(
          ns(paste0("height_", id)), tr("measurements.row.height", lang),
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
          tr("measurements.row.remove", lang)
        )
      )
    )
  )
}

# ---- Helpers de exibição do resumo -----------------------------------------

.badge_level <- function(level, lang = "pt-BR") {
  if (identical(level, "error")) {
    htmltools::tags$span(
      class = "tcr-badge tcr-badge-error",
      tr("measurements.badge.error", lang)
    )
  } else if (identical(level, "warning")) {
    htmltools::tags$span(
      class = "tcr-badge tcr-badge-warning",
      tr("measurements.badge.warning", lang)
    )
  } else {
    htmltools::tags$span(
      class = "tcr-badge tcr-badge-ok",
      tr("measurements.badge.ok", lang)
    )
  }
}

.value_cell <- function(value, z, p, valid, unit, lang = "pt-BR") {
  if (is.na(value) || !isTRUE(valid)) {
    return(htmltools::tags$span(class = "tcr-placeholder", "\u2014"))
  }
  htmltools::tags$div(
    htmltools::tags$strong(paste(format_num_pt(value, 1, lang = lang), unit)),
    htmltools::tags$br(),
    htmltools::tags$small(
      class = "tcr-help",
      paste0("Z ", format_z(z, lang), " \u00b7 ", format_percentile(p))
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
        ns("add_row"), tr("measurements.add"), class = "btn-primary"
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
mod_measurements_server <- function(id, profile, curves, lang = NULL) {
  lang_fn <- if (is.null(lang)) function() "pt-BR" else lang

  shiny::moduleServer(id, function(input, output, session) {
    ns <- session$ns
    current_lang <- shiny::reactive(normalize_lang(lang_fn()))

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
        l <- current_lang()
      })
      lapply(ids, function(rid) {
        .measurement_row_ui(ns, rid, inits[[rid]] %||% list(), l)
      })
    })

    shiny::observeEvent(input$add_row, {
      ids <- rows_rv()
      if (length(ids) >= 30) {
        shiny::showNotification(
          tr("measurements.limit", current_lang()),
          type = "warning", duration = 4
        )
        return()
      }
      rid <- new_row_id()
      shiny::insertUI(
        selector = rows_selector, where = "beforeEnd",
        ui = .measurement_row_ui(ns, rid, list(), current_lang()),
        immediate = TRUE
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
          ui = .measurement_row_ui(ns, new_id, list(), current_lang()),
          immediate = TRUE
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
        dob = prof$dob_effective, sex = prof$sex, lms_data = curves,
        lang = current_lang()
      )
    })

    output$table_mode_help <- shiny::renderUI({
      l <- current_lang()
      prof <- profile$values()
      txt <- if (isTRUE(prof$use_dates)) {
        tr("measurements.table_help_dates", l)
      } else {
        tr("measurements.table_help_age", l)
      }
      htmltools::p(class = "tcr-help", txt)
    })

    # ---- Resumo tabular ----------------------------------------------------
    output$summary_table <- shiny::renderUI({
      l <- current_lang()
      prep <- prepared()
      keep <- which(!prep$empty)
      if (length(keep) == 0) {
        return(htmltools::p(
          class = "tcr-placeholder",
          tr("measurements.summary_placeholder", l)
        ))
      }
      body_rows <- lapply(keep, function(i) {
        age_cell <- htmltools::tags$div(
          htmltools::tags$strong(prep$age_long[i]),
          if (!is.na(prep$date[i])) {
            htmltools::tagList(
              htmltools::tags$br(),
              htmltools::tags$small(
                class = "tcr-help", format_date_short(prep$date[i], l)
              )
            )
          }
        )
        htmltools::tags$tr(
          htmltools::tags$td(age_cell),
          htmltools::tags$td(.value_cell(
            prep$weight_kg[i], prep$weight_z[i], prep$weight_pct[i],
            prep$weight_valid[i], "kg", l
          )),
          htmltools::tags$td(.value_cell(
            prep$height_cm[i], prep$height_z[i], prep$height_pct[i],
            prep$height_valid[i], "cm", l
          )),
          htmltools::tags$td(.value_cell(
            prep$bmi[i], prep$bmi_z[i], prep$bmi_pct[i],
            prep$bmi_valid[i], "kg/m\u00b2", l
          )),
          htmltools::tags$td(.badge_level(prep$level[i], l))
        )
      })
      htmltools::tags$div(
        class = "tcr-table-wrap",
        htmltools::tags$table(
          class = "tcr-table",
          htmltools::tags$thead(
            htmltools::tags$tr(
              htmltools::tags$th(tr("measurements.table.age", l)),
              htmltools::tags$th(tr("measurements.table.weight", l)),
              htmltools::tags$th(tr("measurements.table.height", l)),
              htmltools::tags$th(tr("measurements.table.bmi", l)),
              htmltools::tags$th(tr("measurements.table.status", l))
            )
          ),
          htmltools::tags$tbody(body_rows)
        ),
        htmltools::tags$p(
          class = "tcr-help",
          tr("measurements.table.note", l)
        )
      )
    })

    output$validation_messages <- shiny::renderUI({
      l <- current_lang()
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
            tr("measurements.validation.row_prefix", l,
               idx_in_view[[as.character(i)]])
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
          htmltools::tags$strong(
            tr("measurements.validation.errors_title", l)
          ),
          make_list(err_rows)
        )
      }
      if (length(warn_rows) > 0) {
        out[[length(out) + 1]] <- htmltools::tags$div(
          class = "tcr-alert tcr-alert-warning",
          htmltools::tags$strong(
            tr("measurements.validation.warnings_title", l)
          ),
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
      l <- current_lang()
      for (rid in ids) {
        shiny::insertUI(
          selector = rows_selector, where = "beforeEnd",
          ui = .measurement_row_ui(ns, rid, inits[[rid]], l),
          immediate = TRUE
        )
      }
      invisible(ids)
    }

    # Traduz in-place o botão de adicionar e os rótulos/unidades/botões das
    # linhas existentes, sem recriar os inputs (preserva valores e estado)
    shiny::observeEvent(current_lang(), {
      l <- current_lang()
      shiny::updateActionButton(
        session, "add_row", label = tr("measurements.add", l)
      )
      unit_labels <- age_unit_choices(l)
      session$sendCustomMessage(
        "tcr_translate_rows",
        list(
          labels = list(
            date = tr("measurements.row.date", l),
            age = tr("measurements.row.age", l),
            unit = tr("measurements.row.unit", l),
            weight = tr("measurements.row.weight", l),
            height = tr("measurements.row.height", l),
            remove = tr("measurements.row.remove", l)
          ),
          titles = list(
            date = tr("measurements.row.date_title", l),
            age = tr("measurements.row.age_title", l),
            unit = tr("measurements.row.unit_title", l),
            weight = tr("measurements.row.weight_title", l),
            height = tr("measurements.row.height_title", l)
          ),
          units = as.list(stats::setNames(names(unit_labels),
                                          unname(unit_labels)))
        )
      )
    }, ignoreInit = TRUE)

    list(
      prepared = prepared,
      collect_rows = collect_rows,
      replace_rows = replace_rows
    )
  })
}
