# age_utils.R ----------------------------------------------------------------
# Conversão e formatação de idade. Tudo é normalizado para idade em dias
# (inteiros ou fracionários), que é a granularidade das tabelas da OMS.

#' Dias por mês (convenção OMS: 365,25 / 12)
#' @export
DAYS_PER_MONTH <- 365.25 / 12

#' Primeiro dia em que a OMS considera altura em pé (24 meses)
#'
#' Dias 0 a 730 correspondem a comprimento deitado (`length`); a partir do dia
#' 731 (24 meses completos) a referência é altura em pé (`height`).
#' @export
LENGTH_HEIGHT_CUTOFF_DAYS <- 731L

#' Converte texto/data em Date de forma tolerante
#'
#' Aceita objetos `Date`/`POSIXt` e texto nos formatos ISO (`YYYY-MM-DD`) ou
#' brasileiro (`DD/MM/YYYY`). Valores vazios ou inválidos retornam `NA`.
#'
#' @param x Vetor a converter.
#' @return Vetor `Date` (possivelmente com `NA`).
#' @export
parse_date_flexible <- function(x) {
  if (inherits(x, "Date")) return(x)
  if (inherits(x, "POSIXt")) return(as.Date(x))
  if (is.null(x) || length(x) == 0) return(as.Date(NA))
  x <- trimws(as.character(x))
  out <- as.Date(rep(NA_character_, length(x)))
  non_empty <- !is.na(x) & nzchar(x)
  if (any(non_empty)) {
    iso <- suppressWarnings(as.Date(x[non_empty], format = "%Y-%m-%d"))
    br <- suppressWarnings(as.Date(x[non_empty], format = "%d/%m/%Y"))
    out[non_empty] <- ifelse(is.na(iso), br, iso)
  }
  out
}

#' Idade em dias a partir da data de nascimento e da data da medição
#'
#' @param dob Data de nascimento (`Date` ou texto).
#' @param measure_date Data da medição (`Date` ou texto).
#' @return Idade em dias (numérico). `NA` se alguma data estiver ausente.
#'   Diferenças negativas são retornadas para que a camada de validação as
#'   sinalize com uma mensagem adequada.
#' @export
age_days_from_dates <- function(dob, measure_date) {
  dob <- parse_date_flexible(dob)
  measure_date <- parse_date_flexible(measure_date)
  n <- max(length(dob), length(measure_date))
  if (n == 0) return(numeric(0))
  dob <- rep_len(dob, n)
  measure_date <- rep_len(measure_date, n)
  as.numeric(as.Date(measure_date) - as.Date(dob), units = "days")
}

#' Idade em dias a partir de um valor informado diretamente
#'
#' @param value Valor numérico da idade. Pode ser vetor.
#' @param unit Unidade: `"days"`, `"months"` ou `"years"`.
#' @return Idade em dias (numérico).
#' @export
age_days_from_value <- function(value, unit = c("days", "months", "years")) {
  unit <- match.arg(unit)
  value <- suppressWarnings(as.numeric(value))
  factor <- switch(unit,
    days = 1,
    months = DAYS_PER_MONTH,
    years = 365.25
  )
  value * factor
}

#' Resolve a idade em dias combinando datas e/ou idade informada
#'
#' Datas têm prioridade quando ambas estão presentes. Caso contrário, usa a
#' idade informada diretamente.
#'
#' @param dob Data de nascimento (opcional).
#' @param measure_date Data da medição (opcional).
#' @param age_value Idade numérica informada (opcional).
#' @param age_unit Unidade da idade informada.
#' @return Idade em dias (numérico), ou `NA_real_` se não houver informação.
#' @export
resolve_age_days <- function(dob = NULL, measure_date = NULL,
                             age_value = NULL,
                             age_unit = c("days", "months", "years")) {
  age_unit <- match.arg(age_unit)
  dob_d <- parse_date_flexible(dob)
  md_d <- parse_date_flexible(measure_date)
  n <- max(length(dob_d), length(md_d), length(age_value), 1L)
  dob_d <- rep_len(dob_d, n)
  md_d <- rep_len(md_d, n)
  age_value <- rep_len(suppressWarnings(as.numeric(age_value)), n)

  from_dates <- age_days_from_dates(dob_d, md_d)
  from_value <- age_days_from_value(age_value, age_unit)
  ifelse(!is.na(from_dates), from_dates, from_value)
}

#' Tipo de medida esperado para a idade (comprimento vs. altura)
#'
#' Aos 24 meses (dia 731) a OMS passa de comprimento deitado para altura em pé.
#' Para peso não há distinção posicional.
#'
#' @param age_days Idade em dias.
#' @param metric Métrica: `"weight"`, `"length_height"` ou `"bmi"`.
#' @return `"weight"`, `"length"` ou `"height"` (vetorizado).
#' @export
measure_type_for_age <- function(age_days, metric = c("length_height", "bmi", "weight")) {
  metric <- match.arg(metric)
  age_days <- as.numeric(age_days)
  if (metric == "weight") return(rep("weight", length(age_days)))
  ifelse(is.na(age_days), NA_character_,
         ifelse(age_days < LENGTH_HEIGHT_CUTOFF_DAYS, "length", "height"))
}

#' Idade em meses (convenção OMS)
#' @param age_days Idade em dias.
#' @return Idade em meses (numérico).
#' @export
age_in_months <- function(age_days) {
  as.numeric(age_days) / DAYS_PER_MONTH
}

# Termos de idade por idioma: abreviações e formas extensas
.age_terms <- function(lang = "pt-BR") {
  lang <- normalize_lang(lang)
  switch(lang,
    "en-US" = list(
      d = "d", mo = "mo", y = "y",
      day = "day", days = "days",
      month = "month", months = "months",
      year = "year", years = "years", and = "and"
    ),
    "es" = list(
      d = "d", mo = "m", y = "a",
      day = "d\u00eda", days = "d\u00edas",
      month = "mes", months = "meses",
      year = "a\u00f1o", years = "a\u00f1os", and = "y"
    ),
    "it" = list(
      d = "g", mo = "m", y = "a",
      day = "giorno", days = "giorni",
      month = "mese", months = "mesi",
      year = "anno", years = "anni", and = "e"
    ),
    "fr" = list(
      d = "j", mo = "m", y = "a",
      day = "jour", days = "jours",
      month = "mois", months = "mois",
      year = "an", years = "ans", and = "et"
    ),
    "de" = list(
      d = "T", mo = "M", y = "J",
      day = "Tag", days = "Tage",
      month = "Monat", months = "Monate",
      year = "Jahr", years = "Jahre", and = "und"
    ),
    list(
      d = "d", mo = "m", y = "a",
      day = "dia", days = "dias",
      month = "m\u00eas", months = "meses",
      year = "ano", years = "anos", and = "e"
    )
  )
}

#' Formata idade de forma curta (para rótulos de gráfico)
#'
#' Exemplos: `"12d"`, `"6m"`, `"1a 3m"`, `"2a"` (pt-BR); `"6mo"`,
#' `"1y 3mo"` (en-US); `"12T"` (de); conforme o idioma.
#'
#' @param age_days Idade em dias (vetor).
#' @param lang Código de idioma (padrão `"pt-BR"`).
#' @return Vetor de caractéres; `"—"` para valores inválidos.
#' @export
format_age_short <- function(age_days, lang = "pt-BR") {
  age_days <- as.numeric(age_days)
  terms <- .age_terms(lang)
  vapply(age_days, function(d) {
    if (is.na(d) || d < 0) return("\u2014")
    if (d < 30) return(paste0(round(d), terms$d))
    months <- round(d / DAYS_PER_MONTH)
    if (months < 24) return(paste0(months, terms$mo))
    years <- months %/% 12
    rem <- months %% 12
    if (rem == 0) {
      paste0(years, terms$y)
    } else {
      paste0(years, terms$y, " ", rem, terms$mo)
    }
  }, character(1))
}

#' Formata idade de forma extensa (para tabelas e textos)
#'
#' Exemplos: `"12 dias"`, `"6 meses"`, `"1 ano e 3 meses"` (pt-BR);
#' `"1 year and 3 months"` (en-US); conforme o idioma.
#'
#' @param age_days Idade em dias (vetor).
#' @param lang Código de idioma (padrão `"pt-BR"`).
#' @return Vetor de caractéres; `"—"` para valores inválidos.
#' @export
format_age_long <- function(age_days, lang = "pt-BR") {
  age_days <- as.numeric(age_days)
  terms <- .age_terms(lang)
  vapply(age_days, function(d) {
    if (is.na(d) || d < 0) return("\u2014")
    if (d < 30) {
      n <- round(d)
      if (n == 0) return(paste0(0, " ", terms$days))
      return(if (n == 1) paste(1, terms$day) else paste(n, terms$days))
    }
    months <- round(d / DAYS_PER_MONTH)
    if (months < 12) {
      return(if (months <= 1) {
        paste(1, terms$month)
      } else {
        paste(months, terms$months)
      })
    }
    years <- months %/% 12
    rem <- months %% 12
    y_lab <- if (years == 1) paste(1, terms$year) else paste(years, terms$years)
    if (rem == 0) return(y_lab)
    m_lab <- if (rem == 1) paste(1, terms$month) else paste(rem, terms$months)
    paste(y_lab, terms$and, m_lab)
  }, character(1))
}

#' Formata data no padrão curto do idioma
#'
#' @param date Data (`Date` ou texto ISO/brasileiro).
#' @param lang Código de idioma.
#' @return Texto `dd/mm/aaaa` (padrão) ou `mm/dd/aaaa` para `en-US`; `"—"`
#'   para `NA`.
#' @export
format_date_short <- function(date, lang = "pt-BR") {
  d <- parse_date_flexible(date)
  fmt <- if (identical(normalize_lang(lang), "en-US")) "%m/%d/%Y" else "%d/%m/%Y"
  vapply(d, function(x) {
    if (is.na(x)) "\u2014" else format(x, fmt)
  }, character(1))
}
