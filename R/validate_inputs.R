# validate_inputs.R ----------------------------------------------------------
# Validação lógica com mensagens acolhedoras e não alarmistas. Nada é apagado
# silenciosamente: valores suspeitos são mantidos e sinalizados para revisão.
# Todas as mensagens passam por [tr()] e aceitam `lang` (padrão "pt-BR").

.vlevel_rank <- c(ok = 0L, warning = 1L, error = 2L)

.vres <- function(level = "ok", messages = character(0), z = NA_real_) {
  list(
    ok = level != "error",
    level = level,
    messages = as.character(messages),
    z = z
  )
}

.vadd <- function(res, level, messages) {
  if (length(messages) == 0) return(res)
  res$messages <- c(res$messages, as.character(messages))
  if (.vlevel_rank[[level]] > .vlevel_rank[[res$level]]) res$level <- level
  res$ok <- res$level != "error"
  res
}

.vmerge <- function(res, other) {
  if (is.null(other) ||
      (length(other$messages) == 0 && identical(other$level, "ok"))) {
    return(res)
  }
  res <- .vadd(res, other$level, other$messages)
  if (is.finite(other$z) && !is.finite(res$z)) res$z <- other$z
  res
}

#' Valida o código de sexo usado nas curvas
#'
#' @param sex Valor informado (`"boys"` ou `"girls"`).
#' @param lang Código de idioma (padrão `"pt-BR"`).
#' @return Lista de validação (`ok`, `level`, `messages`).
#' @export
validate_sex <- function(sex, lang = "pt-BR") {
  if (!is.character(sex) || length(sex) != 1 || is.na(sex) ||
      !sex %in% c("boys", "girls")) {
    return(.vres("error", tr("val.sex_invalid", lang)))
  }
  .vres("ok")
}

#' Valida a idade em dias dentro do escopo do app (0 a 60 meses)
#'
#' @param age_days Idade em dias.
#' @param min_days,max_days Limites aceitos (padrão 0 e 1856 dias).
#' @param lang Código de idioma (padrão `"pt-BR"`).
#' @return Lista de validação (`ok`, `level`, `messages`).
#' @export
validate_age_days <- function(age_days, min_days = 0, max_days = 1856,
                              lang = "pt-BR") {
  if (length(age_days) == 0 || is.null(age_days) || is.na(age_days) ||
      !is.finite(suppressWarnings(as.numeric(age_days)))) {
    return(.vres("error", tr("val.age_missing", lang)))
  }
  age_days <- as.numeric(age_days)
  if (age_days < min_days) {
    return(.vres("error", tr("val.age_negative", lang)))
  }
  if (age_days > max_days) {
    meses <- format_num_pt(age_days / DAYS_PER_MONTH, 1, lang = lang)
    return(.vres("error", tr("val.age_out_of_range", lang, meses)))
  }
  .vres("ok")
}

#' Valida a coerência temporal entre nascimento e medição
#'
#' @param dob Data de nascimento.
#' @param measure_date Data da medição.
#' @param today Data de referência para checar datas futuras.
#' @param lang Código de idioma (padrão `"pt-BR"`).
#' @return Lista de validação (`ok`, `level`, `messages`).
#' @export
validate_dates <- function(dob, measure_date, today = Sys.Date(),
                           lang = "pt-BR") {
  dob_parsed <- parse_date_flexible(dob)
  md_parsed <- parse_date_flexible(measure_date)
  today <- as.Date(today)

  dob_given <- !is.null(dob) && length(dob) > 0 && !all(is.na(dob)) &&
    !all(!nzchar(trimws(as.character(dob))))
  md_given <- !is.null(measure_date) && length(measure_date) > 0 &&
    !all(is.na(measure_date)) &&
    !all(!nzchar(trimws(as.character(measure_date))))

  if (dob_given && (length(dob_parsed) == 0 || is.na(dob_parsed))) {
    return(.vres("error", tr("val.date_dob_invalid", lang)))
  }
  if (md_given && (length(md_parsed) == 0 || is.na(md_parsed))) {
    return(.vres("error", tr("val.date_measure_invalid", lang)))
  }

  res <- .vres("ok")
  if (dob_given && dob_parsed > today) {
    res <- .vadd(res, "error", tr("val.date_dob_future", lang))
  }
  if (md_given && md_parsed > today) {
    res <- .vadd(res, "error", tr("val.date_measure_future", lang))
  }
  if (dob_given && md_given && md_parsed < dob_parsed) {
    res <- .vadd(res, "error", tr("val.date_measure_before_dob", lang))
  }
  res
}

.measurement_limits <- function(metric, limits = NULL) {
  if (!is.null(limits)) return(as.numeric(limits))
  switch(metric,
    weight = c(-6, 5),
    length_height = c(-6, 6),
    bmi = c(-5, 5)
  )
}

#' Valida uma medição isolada (valor, unidade e plausibilidade)
#'
#' Bloqueia valores negativos/zero e unidades trocadas (ex.: peso em gramas,
#' estatura em metros). Valores fora dos limites biológicos de escore-Z da OMS
#' (`weight` -6/+5; `length_height` -6/+6; `bmi` -5/+5) geram aviso de revisão,
#' nunca remoção silenciosa.
#'
#' @param metric `"weight"`, `"length_height"` ou `"bmi"`.
#' @param value Valor numérico na unidade da métrica.
#' @param age_days Idade em dias (para o cálculo do escore-Z).
#' @param sex `"boys"` ou `"girls"`.
#' @param lms_data Curvas da OMS (opcional; sem elas, pula a checagem de Z).
#' @param limits Limites de escore-Z `c(min, max)`; padrão conforme a métrica.
#' @param check_age Se `TRUE`, valida também a idade em dias.
#' @param lang Código de idioma (padrão `"pt-BR"`).
#' @return Lista de validação (`ok`, `level`, `messages`, `z`).
#' @export
validate_measurement <- function(metric, value, age_days, sex = NULL,
                                 lms_data = NULL, limits = NULL,
                                 check_age = TRUE, lang = "pt-BR") {
  metric <- match.arg(metric, c("weight", "length_height", "bmi"))
  res <- .vres("ok")

  value_num <- suppressWarnings(as.numeric(value))
  if (length(value_num) != 1 || is.na(value_num) || !is.finite(value_num)) {
    return(.vadd(res, "error", tr("val.value_invalid", lang)))
  }
  if (value_num <= 0) {
    return(.vadd(res, "error", tr("val.value_nonpositive", lang)))
  }

  # ---- Checagens de unidade e faixa plausível ------------------------------
  if (metric == "weight") {
    if (value_num >= 100 && value_num <= 70000) {
      res <- .vadd(res, "error", tr(
        "val.weight_grams", lang, value_num, value_num,
        format_num_pt(value_num / 1000, 2, lang = lang)
      ))
    } else if (value_num > 60) {
      res <- .vadd(res, "error", tr("val.weight_too_high", lang))
    } else if (value_num < 0.5) {
      res <- .vadd(res, "warning", tr("val.weight_too_low", lang))
    }
  } else if (metric == "length_height") {
    if (value_num <= 1.5) {
      res <- .vadd(res, "error", tr(
        "val.height_meters", lang, value_num, value_num,
        format_num_pt(value_num * 100, 1, lang = lang)
      ))
    } else if (value_num < 20) {
      res <- .vadd(res, "error", tr("val.height_too_low", lang))
    } else if (value_num > 140) {
      res <- .vadd(res, "error", tr("val.height_too_high", lang))
    } else if (value_num < 40) {
      res <- .vadd(res, "warning", tr("val.height_low_warn", lang))
    } else if (value_num > 130) {
      res <- .vadd(res, "warning", tr("val.height_high_warn", lang))
    }
  } else if (metric == "bmi") {
    if (value_num < 8 || value_num > 35) {
      res <- .vadd(res, "warning", tr("val.bmi_unusual", lang))
    }
  }

  # ---- Idade ----------------------------------------------------------------
  age_valid <- FALSE
  if (check_age && !is.null(age_days) && length(age_days) == 1 &&
      !is.na(age_days)) {
    ares <- validate_age_days(age_days, lang = lang)
    res <- .vmerge(res, ares)
    age_valid <- ares$ok
  } else if (!is.null(age_days) && length(age_days) == 1 && !is.na(age_days)) {
    age_valid <- validate_age_days(age_days, lang = lang)$ok
  } else if (is.null(age_days) || length(age_days) == 0 || is.na(age_days)) {
    age_valid <- FALSE
  } else {
    age_valid <- TRUE
  }

  # ---- Plausibilidade pelo escore-Z (OMS/igrowup) ---------------------------
  if (res$level != "error" && age_valid && !is.null(lms_data) &&
      !is.null(sex) && sex %in% c("boys", "girls")) {
    limits <- .measurement_limits(metric, limits)
    ev <- evaluate_measurement(
      lms_data, metric, sex, as.numeric(age_days), value_num
    )
    z <- ev$z
    res$z <- z
    if (is.finite(z) && (z < limits[[1]] || z > limits[[2]])) {
      what <- tr(paste0("val.subject.", metric), lang)
      res <- .vadd(res, "warning", tr(
        "val.z_extreme", lang, what,
        format_num_pt(z, 1, lang = lang)
      ))
    }
  }
  res
}

# ---------------------------------------------------------------------------
# Preparação da tabela de medições (usada pela interface e pelos testes)
# ---------------------------------------------------------------------------

.as_measurements_df <- function(df) {
  empty <- data.frame(
    id = character(0), date = as.Date(character(0)),
    age_value = numeric(0), age_unit = character(0),
    weight_kg = numeric(0), height_cm = numeric(0),
    stringsAsFactors = FALSE
  )
  if (is.null(df)) return(empty)
  if (is.list(df) && !is.data.frame(df)) {
    if (length(df) == 0) return(empty)
    getv <- function(el, name, default = NA) {
      if (is.null(el[[name]]) || length(el[[name]]) == 0) default else el[[name]]
    }
    out <- data.frame(
      id = vapply(df, function(el) as.character(getv(el, "id", NA_character_)), character(1)),
      date = as.Date(vapply(df, function(el) {
        as.character(getv(el, "date", NA_character_))
      }, character(1))),
      age_value = vapply(df, function(el) suppressWarnings(as.numeric(getv(el, "age_value", NA_real_))), numeric(1)),
      age_unit = vapply(df, function(el) as.character(getv(el, "age_unit", "months")), character(1)),
      weight_kg = vapply(df, function(el) suppressWarnings(as.numeric(getv(el, "weight_kg", NA_real_))), numeric(1)),
      height_cm = vapply(df, function(el) suppressWarnings(as.numeric(getv(el, "height_cm", NA_real_))), numeric(1)),
      stringsAsFactors = FALSE
    )
    return(out)
  }
  df <- as.data.frame(df, stringsAsFactors = FALSE)
  n <- nrow(df)
  if (n == 0) return(empty)
  if (is.null(df$id)) df$id <- paste0("r", seq_len(n))
  if (is.null(df$date)) df$date <- as.Date(rep(NA_character_, n))
  if (is.null(df$age_value)) df$age_value <- rep(NA_real_, n)
  if (is.null(df$age_unit)) df$age_unit <- rep("months", n)
  if (is.null(df$weight_kg)) df$weight_kg <- rep(NA_real_, n)
  if (is.null(df$height_cm)) df$height_cm <- rep(NA_real_, n)
  df$id <- as.character(df$id)
  df$date <- parse_date_flexible(df$date)
  df$age_value <- suppressWarnings(as.numeric(df$age_value))
  df$age_unit <- as.character(df$age_unit)
  df$age_unit[is.na(df$age_unit) | !nzchar(df$age_unit)] <- "months"
  df$weight_kg <- suppressWarnings(as.numeric(df$weight_kg))
  df$height_cm <- suppressWarnings(as.numeric(df$height_cm))
  df[, c("id", "date", "age_value", "age_unit", "weight_kg", "height_cm")]
}

.row_add_msg <- function(tbl, i, level, msg) {
  if (length(msg) == 0) return(tbl)
  tbl$messages[[i]] <- c(tbl$messages[[i]], as.character(msg))
  if (.vlevel_rank[[level]] > .vlevel_rank[[tbl$level[i]]]) {
    tbl$level[i] <- level
  }
  tbl
}

#' Prepara e valida todas as medições de uma criança
#'
#' Resolve a idade (datas ou idade informada), valida peso e
#' comprimento/altura, calcula IMC quando possível, avalia escore-Z/percentil
#' de cada medida e aplica checagens temporais (datas, medições duplicadas e
#' redução brusca de estatura). Linhas completamente vazias são ignoradas.
#'
#' @param df `data.frame` (ou lista de linhas) com colunas `id`, `date`,
#'   `age_value`, `age_unit` (`"days"`, `"months"`, `"years"`), `weight_kg` e
#'   `height_cm`. Colunas ausentes são tratadas como `NA`.
#' @param dob Data de nascimento (opcional). Quando presente e a linha tiver
#'   `date`, a idade vem das datas.
#' @param sex `"boys"` ou `"girls"`.
#' @param lms_data Curvas da OMS (lista de [load_who_curves()] ou data.frame).
#' @param today Data de referência para checagem de datas futuras.
#' @param lang Código de idioma (padrão `"pt-BR"`).
#' @return `data.frame` com uma linha por medição e colunas de idade,
#'   valores, escore-Z, percentil, validade, nível (`ok`/`warning`/`error`) e
#'   `messages` (lista de textos).
#' @export
prepare_measurements <- function(df, dob = NULL, sex = "boys", lms_data,
                                 today = Sys.Date(), lang = "pt-BR") {
  raw <- .as_measurements_df(df)
  curves <- curves_df(lms_data)
  dob_d <- parse_date_flexible(dob)
  if (length(dob_d) == 0) dob_d <- as.Date(NA)
  dob_d <- dob_d[[1]]
  today <- as.Date(today)
  sex_res <- validate_sex(sex, lang = lang)
  sex_ok <- sex_res$ok

  n <- nrow(raw)
  if (n == 0) {
    return(data.frame(
      id = character(0), date = as.Date(character(0)),
      age_days = numeric(0), age_short = character(0), age_long = character(0),
      measure_type = character(0),
      weight_kg = numeric(0), weight_z = numeric(0), weight_pct = numeric(0),
      weight_valid = logical(0),
      height_cm = numeric(0), height_z = numeric(0), height_pct = numeric(0),
      height_valid = logical(0),
      bmi = numeric(0), bmi_z = numeric(0), bmi_pct = numeric(0),
      bmi_valid = logical(0),
      empty = logical(0), level = character(0),
      messages = I(list()),
      stringsAsFactors = FALSE
    ))
  }

  rows <- vector("list", n)
  for (i in seq_len(n)) {
    id <- raw$id[i]
    date_i <- raw$date[i]
    age_value_i <- raw$age_value[i]
    age_unit_i <- raw$age_unit[i]
    weight <- raw$weight_kg[i]
    height <- raw$height_cm[i]

    is_empty <- is.na(date_i) && is.na(age_value_i) &&
      is.na(weight) && is.na(height)
    if (is_empty) {
      rows[[i]] <- data.frame(
        id = id, date = date_i, age_days = NA_real_,
        age_short = "\u2014", age_long = "\u2014", measure_type = NA_character_,
        weight_kg = NA_real_, weight_z = NA_real_, weight_pct = NA_real_,
        weight_valid = FALSE,
        height_cm = NA_real_, height_z = NA_real_, height_pct = NA_real_,
        height_valid = FALSE,
        bmi = NA_real_, bmi_z = NA_real_, bmi_pct = NA_real_,
        bmi_valid = FALSE,
        empty = TRUE, level = "ok",
        stringsAsFactors = FALSE
      )
      rows[[i]]$messages <- list(character(0))
      next
    }

    row_res <- .vres("ok")
    weight_z <- NA_real_; weight_pct <- NA_real_; weight_ok <- FALSE
    height_z <- NA_real_; height_pct <- NA_real_; height_ok <- FALSE
    bmi <- NA_real_; bmi_z <- NA_real_; bmi_pct <- NA_real_; bmi_ok <- FALSE

    # ---- Idade -------------------------------------------------------------
    age_days <- NA_real_
    if (!is.na(dob_d) && !is.na(date_i)) {
      dres <- validate_dates(dob_d, date_i, today, lang = lang)
      row_res <- .vmerge(row_res, dres)
      if (dres$ok) {
        age_days <- age_days_from_dates(dob_d, date_i)
      }
    } else if (!is.na(age_value_i)) {
      if (!age_unit_i %in% c("days", "months", "years")) {
        row_res <- .vadd(row_res, "error", tr("val.invalid_unit", lang))
      } else {
        age_days <- floor(age_days_from_value(age_value_i, age_unit_i) + 0.5)
      }
    } else if (!is.na(dob_d) && is.na(date_i)) {
      row_res <- .vadd(row_res, "error", tr("val.need_date", lang))
    } else if (!is.na(date_i) && is.na(dob_d)) {
      row_res <- .vadd(row_res, "error", tr("val.need_dob_or_age", lang))
    } else {
      row_res <- .vadd(row_res, "error", tr("val.need_date_or_age", lang))
    }

    age_valid <- FALSE
    if (!is.na(age_days)) {
      ares <- validate_age_days(age_days, lang = lang)
      if (ares$ok) {
        age_valid <- TRUE
      } else {
        row_res <- .vadd(row_res, ares$level, ares$messages)
      }
    }

    # ---- Peso --------------------------------------------------------------
    if (!is.na(weight)) {
      wres <- validate_measurement(
        "weight", weight,
        age_days = if (age_valid) age_days else NA_real_,
        sex = sex, lms_data = curves, check_age = FALSE, lang = lang
      )
      row_res <- .vmerge(row_res, wres)
      if (wres$ok && age_valid && sex_ok) {
        ev <- evaluate_measurement(curves, "weight", sex, age_days, weight)
        weight_z <- ev$z
        weight_pct <- ev$percentile
        weight_ok <- is.finite(weight_z)
      }
    }

    # ---- Comprimento/Altura ------------------------------------------------
    if (!is.na(height)) {
      hres <- validate_measurement(
        "length_height", height,
        age_days = if (age_valid) age_days else NA_real_,
        sex = sex, lms_data = curves, check_age = FALSE, lang = lang
      )
      row_res <- .vmerge(row_res, hres)
      if (hres$ok && age_valid && sex_ok) {
        ev <- evaluate_measurement(curves, "length_height", sex, age_days, height)
        height_z <- ev$z
        height_pct <- ev$percentile
        height_ok <- is.finite(height_z)
      }
    }

    # ---- IMC (quando peso e estatura válidos na mesma linha) ---------------
    if (weight_ok && height_ok) {
      bmi <- bmi_value(weight, height)
      bres <- validate_measurement(
        "bmi", bmi, age_days = age_days, sex = sex, lms_data = curves,
        check_age = FALSE, lang = lang
      )
      row_res <- .vmerge(row_res, bres)
      if (bres$ok) {
        ev <- evaluate_measurement(curves, "bmi", sex, age_days, bmi)
        bmi_z <- ev$z
        bmi_pct <- ev$percentile
        bmi_ok <- is.finite(bmi_z)
      }
    }

    row <- data.frame(
      id = id,
      date = date_i,
      age_days = if (age_valid) age_days else NA_real_,
      age_short = if (age_valid) format_age_short(age_days, lang) else "\u2014",
      age_long = if (age_valid) format_age_long(age_days, lang) else "\u2014",
      measure_type = if (age_valid) {
        measure_type_for_age(age_days, "length_height")
      } else {
        NA_character_
      },
      weight_kg = weight,
      weight_z = weight_z,
      weight_pct = weight_pct,
      weight_valid = weight_ok,
      height_cm = height,
      height_z = height_z,
      height_pct = height_pct,
      height_valid = height_ok,
      bmi = bmi,
      bmi_z = bmi_z,
      bmi_pct = bmi_pct,
      bmi_valid = bmi_ok,
      empty = FALSE,
      level = row_res$level,
      stringsAsFactors = FALSE
    )
    row$messages <- list(unique(row_res$messages))
    rows[[i]] <- row
  }

  tbl <- do.call(rbind, rows)
  rownames(tbl) <- NULL

  if (!sex_ok) {
    for (i in seq_len(nrow(tbl))) {
      if (isTRUE(tbl$empty[i])) next
      tbl <- .row_add_msg(tbl, i, sex_res$level, sex_res$messages)
    }
  }

  # ---- Checagem temporal: medições duplicadas -----------------------------
  non_empty <- which(!tbl$empty & !is.na(tbl$age_days))
  if (length(non_empty) > 0) {
    ages <- tbl$age_days[non_empty]
    dup <- duplicated(ages) | duplicated(ages, fromLast = TRUE)
    for (idx in non_empty[dup]) {
      tbl <- .row_add_msg(
        tbl, idx, "warning", tr("val.duplicate_age", lang)
      )
    }
  }

  # ---- Checagem temporal: redução brusca de estatura ----------------------
  cand <- which(tbl$height_valid & is.finite(tbl$height_cm) &
                  !is.na(tbl$age_days))
  if (length(cand) >= 2) {
    cand <- cand[order(tbl$age_days[cand])]
    prev_height <- tbl$height_cm[cand[1]]
    for (k in 2:length(cand)) {
      idx <- cand[k]
      curr <- tbl$height_cm[idx]
      if (is.finite(curr) && is.finite(prev_height) &&
          curr < prev_height - 2) {
        tbl <- .row_add_msg(
          tbl, idx, "warning",
          tr(
            "val.height_decreased", lang,
            format_num_pt(curr, 1, lang = lang),
            format_num_pt(prev_height, 1, lang = lang)
          )
        )
      }
      prev_height <- curr
    }
  }

  tbl
}
