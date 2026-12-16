# growth_math.R --------------------------------------------------------------
# Núcleo matemático: carregamento das curvas OMS, IMC, escore-Z e percentil
# pelo método LMS, além de utilitários de formatação em pt-BR.

#' Localiza o arquivo de curvas OMS embutido no projeto
#'
#' Procura em `inst/extdata/who_curves_0_60m.rds` a partir do diretório atual
#' (e diretórios superiores), na opção `tacrescendo.who_curves` e na instalação
#' do pacote, o que funciona tanto no Shiny local quanto no Shinylive/WebR.
#'
#' @param path Caminho explícito opcional.
#' @return Caminho absoluto do arquivo `.rds`.
#' @export
who_curves_path <- function(path = NULL) {
  if (!is.null(path) && length(path) == 1 && !is.na(path) && nzchar(path)) {
    if (file.exists(path)) return(normalizePath(path))
    stop("Arquivo de curvas não encontrado: ", path, call. = FALSE)
  }
  opt <- getOption("tacrescendo.who_curves")
  if (!is.null(opt) && length(opt) == 1 && nzchar(opt) && file.exists(opt)) {
    return(normalizePath(opt))
  }
  # Procura também em bibliotecas R onde o pacote possa estar instalado,
  # sem referenciar o nome do pacote como dependência (evita que o runtime
  # do Shinylive tente baixar o próprio app do repositório WebR).
  for (lib in .libPaths()) {
    candidate <- file.path(lib, "tacrescendo", "extdata",
                           "who_curves_0_60m.rds")
    if (file.exists(candidate)) return(normalizePath(candidate))
  }

  rel <- c(file.path("inst", "extdata", "who_curves_0_60m.rds"),
           file.path("extdata", "who_curves_0_60m.rds"))
  dir <- normalizePath(getwd(), mustWork = TRUE)
  for (i in seq_len(8)) {
    for (r in rel) {
      candidate <- file.path(dir, r)
      if (file.exists(candidate)) return(normalizePath(candidate))
    }
    parent <- dirname(dir)
    if (identical(parent, dir)) break
    dir <- parent
  }
  stop(
    "Não encontrei inst/extdata/who_curves_0_60m.rds. ",
    "Rode data-raw/build_who_lms.R ou defina options(tacrescendo.who_curves = ...).",
    call. = FALSE
  )
}

#' Carrega as curvas de crescimento da OMS (0 a 60 meses)
#'
#' @param path Caminho opcional do arquivo `.rds` pré-processado.
#' @return Lista com `meta` (metadados e referências) e `curves` (data.frame
#'   com `metric`, `sex`, `age_days`, `age_months`, `measure_type`, `L`, `M`,
#'   `S`, `P3`, `P15`, `P50`, `P85`, `P97`).
#' @export
load_who_curves <- function(path = NULL) {
  obj <- readRDS(who_curves_path(path))
  if (!is.list(obj) || is.null(obj$curves)) {
    stop("Arquivo de curvas inválido: esperava uma lista com 'curves'.", call. = FALSE)
  }
  required <- c("metric", "sex", "age_days", "measure_type", "L", "M", "S",
                "P3", "P15", "P50", "P85", "P97")
  missing_cols <- setdiff(required, names(obj$curves))
  if (length(missing_cols) > 0) {
    stop("Curvas sem colunas obrigatórias: ", paste(missing_cols, collapse = ", "),
         call. = FALSE)
  }
  obj
}

curves_df <- function(lms_data) {
  if (is.data.frame(lms_data)) return(lms_data)
  if (is.list(lms_data) && !is.null(lms_data$curves)) return(lms_data$curves)
  stop("`lms_data` deve ser o data.frame de curvas ou a lista retornada por load_who_curves().",
       call. = FALSE)
}

#' Metadados de exibição de cada métrica
#'
#' @param metric `"weight"`, `"length_height"` ou `"bmi"`.
#' @param lang Código de idioma (padrão `"pt-BR"`).
#' @return Lista com `label`, `axis_label`, `unit` e `unit_short`.
#' @export
metric_info <- function(metric, lang = "pt-BR") {
  switch(metric,
    weight = list(
      label = tr("metric.weight.label", lang),
      axis_label = tr("metric.weight.axis", lang),
      unit = "kg",
      unit_short = "kg"
    ),
    length_height = list(
      label = tr("metric.length_height.label", lang),
      axis_label = tr("metric.length_height.axis", lang),
      unit = "cm",
      unit_short = "cm"
    ),
    bmi = list(
      label = tr("metric.bmi.label", lang),
      axis_label = tr("metric.bmi.axis", lang),
      unit = "kg/m\u00b2",
      unit_short = ""
    ),
    stop("Métrica desconhecida: ", metric, call. = FALSE)
  )
}

#' Calcula o IMC (kg/m²) a partir de peso (kg) e estatura (cm)
#'
#' @param weight_kg Peso em quilogramas.
#' @param height_cm Comprimento ou altura em centímetros.
#' @return IMC em kg/m², ou `NA` para entradas inválidas.
#' @export
bmi_value <- function(weight_kg, height_cm) {
  weight_kg <- suppressWarnings(as.numeric(weight_kg))
  height_cm <- suppressWarnings(as.numeric(height_cm))
  out <- weight_kg / (height_cm / 100)^2
  out[is.na(out) | !is.finite(out) | weight_kg <= 0 | height_cm <= 0] <- NA_real_
  out
}

#' Escore-Z pelo método LMS
#'
#' @param x Valor medido (mesma unidade de `M`).
#' @param L,M,S Parâmetros LMS da curva de referência (vetorizados).
#' @return Escore-Z. Para `L` próximo de zero usa o limite logarítmico.
#' @export
lms_zscore <- function(x, L, M, S) {
  x <- suppressWarnings(as.numeric(x))
  L <- suppressWarnings(as.numeric(L))
  M <- suppressWarnings(as.numeric(M))
  S <- suppressWarnings(as.numeric(S))
  n <- max(length(x), length(L), length(M), length(S), 0L)
  if (n == 0) return(numeric(0))
  x <- rep_len(x, n)
  L <- rep_len(L, n)
  M <- rep_len(M, n)
  S <- rep_len(S, n)
  out <- rep(NA_real_, n)
  ok <- is.finite(x) & x > 0 & is.finite(L) & is.finite(M) & is.finite(S) &
    M > 0 & S > 0
  if (any(ok)) {
    xx <- x[ok]
    ll <- L[ok]
    mm <- M[ok]
    ss <- S[ok]
    small <- abs(ll) < 1e-8
    z <- numeric(length(ll))
    if (any(small)) z[small] <- log(xx[small] / mm[small]) / ss[small]
    if (any(!small)) {
      z[!small] <- ((xx[!small] / mm[!small])^ll[!small] - 1) /
        (ll[!small] * ss[!small])
    }
    out[ok] <- z
  }
  out
}

#' Valor correspondente a um escore-Z (inverso do método LMS)
#'
#' @param z Escore-Z (vetor).
#' @param L,M,S Parâmetros LMS da curva de referência.
#' @return Valor na mesma unidade de `M`.
#' @export
lms_value_for_z <- function(z, L, M, S) {
  z <- suppressWarnings(as.numeric(z))
  L <- suppressWarnings(as.numeric(L))
  M <- suppressWarnings(as.numeric(M))
  S <- suppressWarnings(as.numeric(S))
  n <- max(length(z), length(L), length(M), length(S), 0L)
  if (n == 0) return(numeric(0))
  z <- rep_len(z, n)
  L <- rep_len(L, n)
  M <- rep_len(M, n)
  S <- rep_len(S, n)
  out <- rep(NA_real_, n)
  ok <- is.finite(z) & is.finite(L) & is.finite(M) & is.finite(S) & M > 0 & S > 0
  if (any(ok)) {
    zz <- z[ok]
    ll <- L[ok]
    mm <- M[ok]
    ss <- S[ok]
    small <- abs(ll) < 1e-8
    val <- rep(NA_real_, length(zz))
    if (any(small)) val[small] <- mm[small] * exp(ss[small] * zz[small])
    if (any(!small)) {
      base <- 1 + ll[!small] * ss[!small] * zz[!small]
      val[!small] <- ifelse(base <= 0, NA_real_,
                            mm[!small] * base^(1 / ll[!small]))
    }
    out[ok] <- val
  }
  out
}

#' Valor correspondente a um percentil (método LMS)
#'
#' @param p Percentil em proporção (ex.: `0.5` para P50) ou vetorizado.
#' @param L,M,S Parâmetros LMS da curva de referência.
#' @return Valor na mesma unidade de `M`.
#' @export
lms_value_for_percentile <- function(p, L, M, S) {
  lms_value_for_z(stats::qnorm(p), L, M, S)
}

#' Converte escore-Z em percentil estimado
#' @param z Escore-Z (vetor).
#' @return Percentil de 0 a 100.
#' @export
zscore_to_percentile <- function(z) {
  100 * stats::pnorm(z)
}

#' Formata número no padrão brasileiro (vírgula decimal)
#'
#' @param x Valor numérico (vetorizado).
#' @param digits Casas decimais.
#' @param sign Se `TRUE`, prefixa `+` em valores positivos.
#' @param lang Código de idioma (decidir separador decimal: `.` em `en-US`,
#'   `,` nos demais).
#' @return Vetor de texto; `"—"` para `NA`/não finitos.
#' @export
format_num_pt <- function(x, digits = 1, sign = FALSE, lang = "pt-BR") {
  x <- suppressWarnings(as.numeric(x))
  decimal <- if (identical(normalize_lang(lang), "en-US")) "." else ","
  vapply(x, function(v) {
    if (is.na(v) || !is.finite(v)) return("\u2014")
    if (abs(v) < 0.5 * 10^-digits) v <- 0
    s <- formatC(v, format = "f", digits = digits, decimal.mark = decimal,
                 big.mark = "")
    if (isTRUE(sign) && v > 0) s <- paste0("+", s)
    s
  }, character(1))
}

#' Formata escore-Z para exibição
#' @param z Escore-Z.
#' @param lang Código de idioma.
#' @return Texto com sinal e duas casas decimais (ex.: `"+0,12"`, `"+0.12"`).
#' @export
format_z <- function(z, lang = "pt-BR") {
  format_num_pt(z, digits = 2, sign = TRUE, lang = lang)
}

#' Formata percentil estimado para exibição (ex.: `"P50"`)
#'
#' @param p Percentil de 0 a 100.
#' @return Texto `"<P1"`, `"P3"` ... `"P97"`, `">P99"` ou `"—"`.
#' @export
format_percentile <- function(p) {
  p <- suppressWarnings(as.numeric(p))
  vapply(p, function(v) {
    if (is.na(v) || !is.finite(v)) return("\u2014")
    if (v < 0.5) return("<P1")
    if (v > 99.5) return(">P99")
    n <- floor(v + 0.5)
    paste0("P", max(1, min(99, n)))
  }, character(1))
}

#' Classificação textual e nível de atenção a partir do escore-Z
#'
#' As faixas seguem os pontos de corte usuais da OMS/SBP para triagem, mas o
#' texto é intencionalmente descritivo e não diagnóstico. Nunca substitui a
#' avaliação do pediatra.
#'
#' @param z Escore-Z (vetor).
#' @param metric `"weight"`, `"length_height"` ou `"bmi"`.
#' @param lang Código de idioma (padrão `"pt-BR"`).
#' @return `data.frame` com `label` e `level` (`"ok"` ou `"atencao"`).
#' @export
classify_z <- function(z, metric = c("weight", "length_height", "bmi"),
                       lang = "pt-BR") {
  metric <- match.arg(metric)
  z <- suppressWarnings(as.numeric(z))
  label <- rep(NA_character_, length(z))
  level <- rep(NA_character_, length(z))
  for (i in seq_along(z)) {
    if (is.na(z[i]) || !is.finite(z[i])) next
    zi <- z[i]
    if (zi < -3) {
      label[i] <- tr("classify.far_below", lang)
      level[i] <- "atencao"
    } else if (zi < -2) {
      label[i] <- tr("classify.below", lang)
      level[i] <- "atencao"
    } else if (metric == "bmi") {
      if (zi <= 1) {
        label[i] <- tr("classify.within", lang)
        level[i] <- "ok"
      } else if (zi <= 2) {
        label[i] <- tr("classify.above", lang)
        level[i] <- "atencao"
      } else {
        label[i] <- tr("classify.far_above", lang)
        level[i] <- "atencao"
      }
    } else {
      if (zi <= 2) {
        label[i] <- tr("classify.within", lang)
        level[i] <- "ok"
      } else {
        label[i] <- tr("classify.above", lang)
        level[i] <- "atencao"
      }
    }
  }
  data.frame(label = label, level = level, stringsAsFactors = FALSE)
}

#' Busca os parâmetros LMS para uma idade (com interpolação linear)
#'
#' A idade é resolvida para o dia exato quando inteira. Para idades
#' fracionárias (ex.: 6,5 meses convertidos em dias) interpola linearmente
#' dentro do mesmo tipo de medida, sem cruzar a transição de 24 meses.
#'
#' @param lms_data Curvas (`data.frame`) ou lista retornada por
#'   [load_who_curves()].
#' @param metric `"weight"`, `"length_height"` ou `"bmi"`.
#' @param sex `"boys"` ou `"girls"`.
#' @param age_days Idade em dias (escalar).
#' @return `data.frame` de uma linha com `age_days`, `age_clamped`,
#'   `measure_type`, `L`, `M`, `S`.
#' @export
lookup_lms <- function(lms_data, metric, sex, age_days) {
  curves <- curves_df(lms_data)
  metric <- match.arg(metric, c("weight", "length_height", "bmi"))
  sex <- match.arg(sex, c("boys", "girls"))
  age_days <- suppressWarnings(as.numeric(age_days))
  na_row <- data.frame(
    age_days = NA_real_, age_clamped = NA,
    measure_type = NA_character_, L = NA_real_, M = NA_real_, S = NA_real_,
    stringsAsFactors = FALSE
  )
  if (length(age_days) != 1 || is.na(age_days) || !is.finite(age_days)) {
    return(na_row)
  }
  age_clamped <- age_days < 0 || age_days > 1856
  age_use <- min(max(age_days, 0), 1856)
  mt <- measure_type_for_age(age_use, metric)
  sub <- curves[curves$metric == metric & curves$sex == sex &
                  curves$measure_type == mt, , drop = FALSE]
  if (nrow(sub) == 0) {
    stop("Curva não encontrada para metric=", metric, ", sex=", sex,
         ", measure_type=", mt, call. = FALSE)
  }
  sub <- sub[order(sub$age_days), , drop = FALSE]
  xs <- as.numeric(sub$age_days)
  age_seg <- min(max(age_use, min(xs)), max(xs))
  if (!isTRUE(all.equal(age_seg, age_use))) age_clamped <- TRUE
  interp <- function(v) {
    stats::approx(x = xs, y = as.numeric(v), xout = age_seg, rule = 2,
                  ties = "ordered")$y
  }
  data.frame(
    age_days = age_days,
    age_clamped = age_clamped,
    measure_type = mt,
    L = interp(sub$L),
    M = interp(sub$M),
    S = interp(sub$S),
    stringsAsFactors = FALSE
  )
}

#' Avalia uma medição (escore-Z e percentil) pelo método LMS
#'
#' @param lms_data Curvas ou lista retornada por [load_who_curves()].
#' @param metric `"weight"`, `"length_height"` ou `"bmi"`.
#' @param sex `"boys"` ou `"girls"`.
#' @param age_days Idade em dias.
#' @param value Valor medido na unidade da métrica (kg, cm ou kg/m²).
#' @return `data.frame` de uma linha com parâmetros LMS, valor, escore-Z e
#'   percentil estimado.
#' @export
evaluate_measurement <- function(lms_data, metric, sex, age_days, value) {
  metric <- match.arg(metric, c("weight", "length_height", "bmi"))
  sex <- match.arg(sex, c("boys", "girls"))
  lk <- lookup_lms(lms_data, metric, sex, age_days)
  value <- suppressWarnings(as.numeric(value))
  z <- lms_zscore(value, lk$L, lk$M, lk$S)
  data.frame(
    metric = metric,
    sex = sex,
    age_days = lk$age_days,
    age_months = age_in_months(lk$age_days),
    measure_type = lk$measure_type,
    L = lk$L,
    M = lk$M,
    S = lk$S,
    value = value,
    z = z,
    percentile = zscore_to_percentile(z),
    stringsAsFactors = FALSE
  )
}

#' Resumo textual da última medição válida para a métrica escolhida
#'
#' @param prepared Tabela retornada por [prepare_measurements()].
#' @param metric Métrica selecionada.
#' @param lang Código de idioma (padrão `"pt-BR"`).
#' @return Lista com `text` e metadados da última medição, ou `NULL` se não
#'   houver medição válida.
#' @export
latest_measurement_summary <- function(prepared, metric, lang = "pt-BR") {
  metric <- match.arg(metric, c("weight", "length_height", "bmi"))
  if (is.null(prepared) || nrow(prepared) == 0) return(NULL)
  cols <- switch(metric,
    weight = c("weight_kg", "weight_z", "weight_pct", "weight_valid"),
    length_height = c("height_cm", "height_z", "height_pct", "height_valid"),
    bmi = c("bmi", "bmi_z", "bmi_pct", "bmi_valid")
  )
  value_col <- cols[[1]]
  z_col <- cols[[2]]
  p_col <- cols[[3]]
  valid_col <- cols[[4]]
  ok <- prepared[[valid_col]] %in% TRUE &
    !is.na(prepared$age_days) &
    is.finite(suppressWarnings(as.numeric(prepared[[value_col]]))) &
    is.finite(suppressWarnings(as.numeric(prepared[[z_col]])))
  if (!any(ok)) return(NULL)
  idx <- which(ok)[which.max(prepared$age_days[ok])]
  info <- metric_info(metric, lang)
  value <- as.numeric(prepared[[value_col]][idx])
  z <- as.numeric(prepared[[z_col]][idx])
  p <- as.numeric(prepared[[p_col]][idx])
  cls <- classify_z(z, metric, lang)
  value_str <- paste(format_num_pt(value, 1, lang = lang), info$unit)
  text <- tr(
    "latest.text", lang,
    prepared$age_short[idx], info$label, value_str,
    format_percentile(p), format_z(z, lang)
  )
  list(
    text = text,
    metric = metric,
    value = value,
    z = z,
    percentile = p,
    percentile_label = format_percentile(p),
    classification = cls$label[[1]],
    level = cls$level[[1]],
    age_days = prepared$age_days[idx],
    age_short = prepared$age_short[idx],
    row_id = prepared$id[idx]
  )
}
