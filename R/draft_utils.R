# draft_utils.R --------------------------------------------------------------
# Funções puras para o rascunho local (CSV/JSON): normalização de linhas,
# serialização para CSV e leitura tolerante de CSV. Sem dependência de Shiny.

#' Normaliza uma linha de rascunho de medição
#'
#' @param r Lista (ou `NULL`) com campos `date`, `age_value`, `age_unit`,
#'   `weight_kg` e `height_cm`.
#' @return Lista com `date` (`Date` ou `NA`), numéricos em `numeric` e unidade
#'   restrita a `"days"`, `"months"` ou `"years"`.
#' @export
normalize_draft_row <- function(r) {
  r <- r %||% list()
  d <- r$date %||% NA
  if (length(d) == 0) d <- NA
  d <- parse_date_flexible(d)[[1]]
  unit <- r$age_unit %||% "months"
  if (length(unit) == 0 || is.na(unit) ||
      !unit %in% c("days", "months", "years")) {
    unit <- "months"
  }
  num <- function(v) {
    if (is.null(v) || length(v) == 0) return(NA_real_)
    v <- suppressWarnings(as.numeric(v[[1]]))
    if (length(v) == 0) NA_real_ else v
  }
  list(
    date = if (is.na(d)) as.Date(NA) else d,
    age_value = num(r$age_value),
    age_unit = unit,
    weight_kg = num(r$weight_kg),
    height_cm = num(r$height_cm)
  )
}

#' Converte um rascunho em `data.frame` para exportação CSV
#'
#' @param draft Lista de rascunho (`profile` + `rows`), como a coletada pelo
#'   módulo de rascunho.
#' @return `data.frame` com uma linha por medição (ou uma linha vazia quando
#'   não há medições).
#' @export
draft_to_csv_df <- function(draft) {
  prof <- draft$profile %||% list()
  rows <- draft$rows %||% list()
  if (length(rows) == 0) {
    rows <- list(list(
      date = NA_character_, age_value = NA_real_, age_unit = "months",
      weight_kg = NA_real_, height_cm = NA_real_
    ))
  }
  pick_chr <- function(r, name, default = NA_character_) {
    v <- r[[name]]
    if (is.null(v) || length(v) == 0 || is.na(v)) {
      default
    } else {
      as.character(v[[1]])
    }
  }
  pick_num <- function(r, name) {
    v <- r[[name]]
    if (is.null(v) || length(v) == 0 || is.na(v)) {
      NA_real_
    } else {
      suppressWarnings(as.numeric(v[[1]]))
    }
  }
  data.frame(
    sex = prof$sex %||% "boys",
    no_dob = as.integer(isTRUE(prof$no_dob)),
    dob = prof$dob %||% NA_character_,
    metric = prof$metric %||% "weight",
    window = prof$window %||% "0-2",
    row_order = seq_along(rows),
    date = vapply(rows, pick_chr, character(1), name = "date"),
    age_value = vapply(rows, pick_num, numeric(1), name = "age_value"),
    age_unit = vapply(rows, pick_chr, character(1), name = "age_unit",
                      default = "months"),
    weight_kg = vapply(rows, pick_num, numeric(1), name = "weight_kg"),
    height_cm = vapply(rows, pick_num, numeric(1), name = "height_cm"),
    stringsAsFactors = FALSE
  )
}

.na_if_blank <- function(x) {
  if (length(x) == 0 || is.na(x) || !nzchar(trimws(x))) {
    NA_character_
  } else {
    x
  }
}

#' Lê um rascunho exportado em CSV
#'
#' Aceita apenas arquivos com as colunas de perfil (`sex`, `metric`, `window`)
#' e devolve um rascunho com valores padrão seguros quando algum campo estiver
#' ausente ou inválido.
#'
#' @param path Caminho do arquivo CSV.
#' @param lang Código de idioma (padrão `"pt-BR"`).
#' @return Lista com `profile` e `rows` (linhas vazias são descartadas).
#' @export
draft_from_csv <- function(path, lang = "pt-BR") {
  df <- utils::read.csv(
    path, stringsAsFactors = FALSE, check.names = FALSE,
    colClasses = "character", na.strings = c("", "NA")
  )
  if (!all(c("sex", "metric", "window") %in% names(df))) {
    stop(tr("draft.invalid_csv", lang), call. = FALSE)
  }
  first <- function(col, default = NA_character_) {
    if (!col %in% names(df)) return(default)
    v <- df[[col]][[1]]
    if (is.na(v)) default else v
  }
  num_col <- function(col, i) {
    if (!col %in% names(df)) return(NA_real_)
    v <- df[[col]][[i]]
    if (is.na(v)) NA_real_ else suppressWarnings(as.numeric(v))
  }
  chr_col <- function(col, i, default = NA_character_) {
    if (!col %in% names(df)) return(default)
    v <- df[[col]][[i]]
    if (is.na(v) || !nzchar(trimws(v))) default else v
  }
  sex <- first("sex", "boys")
  if (!sex %in% c("boys", "girls")) sex <- "boys"
  metric <- first("metric", "weight")
  if (!metric %in% c("weight", "length_height", "bmi")) metric <- "weight"
  window <- first("window", "0-2")
  if (!window %in% c("0-2", "0-5")) window <- "0-2"
  no_dob_raw <- tolower(trimws(first("no_dob", "0")))
  no_dob <- no_dob_raw %in% c("1", "true", "sim", "yes", "t")

  rows <- lapply(seq_len(nrow(df)), function(i) {
    list(
      date = .na_if_blank(chr_col("date", i)),
      age_value = num_col("age_value", i),
      age_unit = chr_col("age_unit", i, "months"),
      weight_kg = num_col("weight_kg", i),
      height_cm = num_col("height_cm", i)
    )
  })
  rows <- Filter(function(r) {
    !(is.na(r$date) && is.na(r$age_value) && is.na(r$weight_kg) &&
        is.na(r$height_cm))
  }, rows)

  list(
    profile = list(
      sex = sex, no_dob = no_dob,
      dob = .na_if_blank(first("dob", NA_character_)),
      metric = metric, window = window
    ),
    rows = rows
  )
}
