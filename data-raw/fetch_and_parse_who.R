# fetch_and_parse_who.R ------------------------------------------------------
# Download, leitura e validação das planilhas públicas da OMS (WHO Child
# Growth Standards, 2006) usadas pelo Tacrescendo.
#
# Este arquivo é usado apenas em tempo de build (data-raw/); não é carregado
# pelo aplicativo em execução no navegador.

suppressPackageStartupMessages({
  library(readxl)
  library(yaml)
  library(digest)
})

who_abort <- function(...) {
  stop(paste0(...), call. = FALSE)
}

# Lê e valida minimamente o arquivo de fontes versionado.
read_who_sources <- function(path = "data-raw/sources.yml") {
  if (!file.exists(path)) who_abort("Arquivo de fontes não encontrado: ", path)
  src <- yaml::read_yaml(path)
  if (is.null(src$datasets) || length(src$datasets) == 0) {
    who_abort("sources.yml não contém 'datasets'.")
  }
  required <- c("id", "metric", "sex", "zscore", "percentiles")
  for (ds in src$datasets) {
    missing <- setdiff(required, names(ds))
    if (length(missing) > 0) {
      who_abort("Dataset '", ds$id %||% "?", "' sem campos: ",
                paste(missing, collapse = ", "))
    }
    if (!ds$metric %in% c("weight", "length_height", "bmi")) {
      who_abort("Métrica desconhecida em sources.yml: ", ds$metric)
    }
    if (!ds$sex %in% c("boys", "girls")) {
      who_abort("Sexo desconhecido em sources.yml: ", ds$sex)
    }
    for (kind in c("zscore", "percentiles")) {
      if (is.null(ds[[kind]]$url) || !nzchar(ds[[kind]]$url)) {
        who_abort("URL ausente para ", ds$id, " / ", kind)
      }
    }
  }
  src
}

`%||%` <- function(x, y) if (is.null(x) || length(x) == 0 || is.na(x)) y else x

sha256_file <- function(path) {
  digest::digest(file = path, algo = "sha256")
}

# Baixa um arquivo e confere o checksum SHA-256 versionado em sources.yml.
# Retorna list(path = ..., sha256 = ..., checksum_ok = TRUE/NA).
download_who_file <- function(url, destdir, expected_sha256 = NULL,
                              label = basename(url), quiet = TRUE) {
  dir.create(destdir, showWarnings = FALSE, recursive = TRUE)
  safe_name <- gsub("[^A-Za-z0-9._-]", "_", sub("\\?.*$", "", basename(url)))
  dest <- file.path(destdir, paste0(label, "_", safe_name))
  old_timeout <- getOption("timeout")
  on.exit(options(timeout = old_timeout), add = TRUE)
  options(timeout = max(120, old_timeout))
  ok <- tryCatch(
    utils::download.file(url, destfile = dest, mode = "wb", quiet = quiet),
    error = function(e) e, warning = function(w) w
  )
  if (inherits(ok, "error") || inherits(ok, "warning")) {
    who_abort("Falha ao baixar ", label, " (", url, "): ", conditionMessage(ok))
  }
  if (!file.exists(dest) || file.info(dest)$size < 1000) {
    who_abort("Download suspeito (arquivo vazio ou muito pequeno): ", label)
  }
  actual <- sha256_file(dest)
  checksum_ok <- if (is.null(expected_sha256) || is.na(expected_sha256)) {
    NA
  } else {
    identical(tolower(actual), tolower(expected_sha256))
  }
  list(path = dest, sha256 = actual, checksum_ok = checksum_ok)
}

# Lê a planilha de escores-Z/LMS e devolve data.frame(age_days, L, M, S).
parse_lms_workbook <- function(path, id = basename(path)) {
  df <- readxl::read_excel(path)
  names(df) <- trimws(names(df))
  day_col <- intersect(c("Day", "Age"), names(df))
  if (length(day_col) == 0) {
    who_abort("Planilha LMS sem coluna 'Day' ou 'Age': ", id)
  }
  missing <- setdiff(c("L", "M", "S"), names(df))
  if (length(missing) > 0) {
    who_abort("Planilha LMS '", id, "' sem colunas: ", paste(missing, collapse = ", "))
  }
  out <- data.frame(
    age_days = as.integer(round(as.numeric(df[[day_col[[1]]]]))),
    L = as.numeric(df$L),
    M = as.numeric(df$M),
    S = as.numeric(df$S)
  )
  out
}

# Lê a planilha oficial de percentis e devolve data.frame(age_days, P3..P97).
parse_percentile_workbook <- function(path, id = basename(path)) {
  df <- readxl::read_excel(path)
  names(df) <- trimws(names(df))
  day_col <- intersect(c("Day", "Age"), names(df))
  if (length(day_col) == 0) {
    who_abort("Planilha de percentis sem coluna 'Day' ou 'Age': ", id)
  }
  want <- c("P3", "P15", "P50", "P85", "P97")
  missing <- setdiff(want, names(df))
  if (length(missing) > 0) {
    who_abort("Planilha de percentis '", id, "' sem colunas: ",
              paste(missing, collapse = ", "))
  }
  out <- data.frame(age_days = as.integer(round(as.numeric(df[[day_col[[1]]]]))))
  for (col in want) out[[col]] <- as.numeric(df[[col]])
  out
}

# ---------------------------------------------------------------------------
# Fórmula LMS (mesma implementada em R/growth_math.R)
# ---------------------------------------------------------------------------
lms_value_for_z <- function(L, M, S, z) {
  ifelse(
    abs(L) < 1e-9,
    M * exp(S * z),
    M * (1 + L * S * z)^(1 / L)
  )
}

lms_value_for_percentile <- function(L, M, S, p) {
  lms_value_for_z(L, M, S, stats::qnorm(p))
}

validate_lms_table <- function(lms, id, src) {
  expected_rows <- src$expected$rows_per_dataset %||% 1857L
  first_day <- src$expected$first_day %||% 0L
  last_day <- src$expected$last_day %||% 1856L
  if (nrow(lms) != expected_rows) {
    who_abort("'", id, "': esperadas ", expected_rows, " linhas, encontradas ", nrow(lms))
  }
  if (anyNA(lms$age_days) || anyDuplicated(lms$age_days)) {
    who_abort("'", id, "': dias ausentes ou duplicados.")
  }
  if (min(lms$age_days) != first_day || max(lms$age_days) != last_day ||
      !identical(sort(lms$age_days), seq.int(first_day, last_day))) {
    who_abort("'", id, "': intervalo de dias diferente de ", first_day, "..", last_day)
  }
  for (col in c("L", "M", "S")) {
    if (anyNA(lms[[col]]) || any(!is.finite(lms[[col]]))) {
      who_abort("'", id, "': valores ausentes/não finitos em ", col)
    }
  }
  if (any(lms$M <= 0) || any(lms$S <= 0)) {
    who_abort("'", id, "': M e S precisam ser positivos.")
  }
  if (any(abs(lms$L) > 10)) {
    who_abort("'", id, "': valores de L fora do intervalo plausível.")
  }
  lms[order(lms$age_days), , drop = FALSE]
}

# Confere os percentis calculados pela fórmula LMS contra a planilha oficial
# de percentis da OMS. Divergência acima da tolerância indica planilha trocada,
# corrompida ou mudança de metodologia.
validate_percentile_consistency <- function(lms, official, id,
                                            tolerance = 0.02) {
  if (nrow(official) != nrow(lms) ||
      !identical(sort(official$age_days), sort(lms$age_days))) {
    who_abort("'", id, "': planilhas LMS e de percentis com dias diferentes.")
  }
  official <- official[order(official$age_days), , drop = FALSE]
  if (!identical(as.integer(lms$age_days), as.integer(official$age_days))) {
    who_abort("'", id, "': eixos de idade desalinhados entre as planilhas.")
  }
  probs <- c(P3 = 0.03, P15 = 0.15, P50 = 0.50, P85 = 0.85, P97 = 0.97)
  diffs <- vapply(names(probs), function(col) {
    calc <- lms_value_for_percentile(lms$L, lms$M, lms$S, probs[[col]])
    max(abs(calc - official[[col]]), na.rm = TRUE)
  }, numeric(1))
  if (any(!is.finite(diffs)) || max(diffs) > tolerance) {
    who_abort(
      "'", id, "': percentis calculados divergem da planilha oficial da OMS (",
      paste(sprintf("%s=%.4f", names(diffs), diffs), collapse = ", "),
      "; tolerância ", tolerance, ")."
    )
  }
  diffs
}

# Percentis precisam ser estritamente crescentes em todas as idades.
validate_percentile_order <- function(pct, id) {
  cols <- c("P3", "P15", "P50", "P85", "P97")
  ok <- Reduce(`&`, lapply(seq_len(length(cols) - 1), function(i) {
    pct[[cols[i]]] < pct[[cols[i + 1]]]
  }))
  if (!all(ok)) who_abort("'", id, "': percentis fora de ordem crescente.")
  invisible(TRUE)
}

# Faixas de sanidade para detectar planilhas trocadas (ex.: meninos/meninas
# ou métricas invertidas) mesmo que o checksum seja atualizado por engano.
validate_plausibility <- function(curves, src) {
  at <- function(metric, sex, day) {
    row <- curves[curves$metric == metric & curves$sex == sex &
                    curves$age_days == day, , drop = FALSE]
    if (nrow(row) != 1) who_abort("Curva ausente: ", metric, "/", sex, "/dia ", day)
    row
  }
  check_between <- function(value, lo, hi, label) {
    if (!is.finite(value) || value < lo || value > hi) {
      who_abort("Valor implausível para ", label, ": ", value,
                " (esperado entre ", lo, " e ", hi, ")")
    }
  }
  for (sex in c("boys", "girls")) {
    check_between(at("weight", sex, 0)$M, 2.5, 4.5, paste("peso ao nascer", sex))
    check_between(at("weight", sex, 1856)$M, 14, 26, paste("peso aos 60m", sex))
    check_between(at("length_height", sex, 0)$M, 45, 55, paste("comprimento ao nascer", sex))
    check_between(at("length_height", sex, 1856)$M, 100, 125, paste("altura aos 60m", sex))
    check_between(at("bmi", sex, 0)$M, 11, 16, paste("IMC ao nascer", sex))
    check_between(at("bmi", sex, 1856)$M, 13, 18, paste("IMC aos 60m", sex))
    # A transição de comprimento para altura precisa existir aos 731 dias.
    l0 <- at("length_height", sex, 730)$M
    l1 <- at("length_height", sex, 731)$M
    if (!(l1 < l0)) {
      who_abort("Transição comprimento->altura ausente aos 24 meses (", sex, ").")
    }
  }
  invisible(TRUE)
}
