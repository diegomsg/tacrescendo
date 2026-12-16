test_that("validate_sex só aceita boys/girls", {
  expect_true(validate_sex("boys")$ok)
  expect_true(validate_sex("girls")$ok)
  expect_false(validate_sex("M")$ok)
  expect_false(validate_sex(NA)$ok)
  expect_false(validate_sex(NULL)$ok)
})

test_that("validate_age_days cobre o intervalo 0 a 1856 dias", {
  expect_true(validate_age_days(0)$ok)
  expect_true(validate_age_days(1856)$ok)
  expect_true(validate_age_days(730)$ok)

  neg <- validate_age_days(-1)
  expect_false(neg$ok)
  expect_equal(neg$level, "error")
  expect_match(neg$messages[1], "negativa")

  old <- validate_age_days(1857)
  expect_false(old$ok)
  expect_match(old$messages[1], "60 meses")

  expect_false(validate_age_days(NA)$ok)
  expect_false(validate_age_days(Inf)$ok)
})

test_that("validate_dates detecta datas futuras e medição antes do nascimento", {
  today <- as.Date("2025-06-15")
  expect_true(validate_dates("2023-09-01", "2024-03-01", today = today)$ok)

  fut_dob <- validate_dates("2025-12-01", NA, today = today)
  expect_false(fut_dob$ok)
  expect_match(fut_dob$messages, "futuro")

  fut_meas <- validate_dates("2023-09-01", "2025-12-01", today = today)
  expect_false(fut_meas$ok)
  expect_match(fut_meas$messages, "futuro")

  before <- validate_dates("2024-03-01", "2024-02-01", today = today)
  expect_false(before$ok)
  expect_match(before$messages, "anterior")

  bad <- validate_dates("não é data", NA, today = today)
  expect_false(bad$ok)
  expect_match(bad$messages, "reconhecida")
})

test_that("validate_measurement valida peso, unidades e limites de Z", {
  w <- who_test_data()

  ok <- validate_measurement("weight", 7.8, 182, "boys", w)
  expect_true(ok$ok)
  expect_equal(ok$level, "ok")
  expect_length(ok$messages, 0)
  expect_true(is.finite(ok$z))

  expect_false(validate_measurement("weight", 0, 182, "boys", w)$ok)
  expect_false(validate_measurement("weight", -5, 182, "boys", w)$ok)

  grams <- validate_measurement("weight", 3500, 182, "boys", w)
  expect_false(grams$ok)
  expect_match(paste(grams$messages, collapse = " "), "gramas")
  expect_match(paste(grams$messages, collapse = " "), "3,50 kg")

  heavy <- validate_measurement("weight", 70, 182, "boys", w)
  expect_false(heavy$ok)
  expect_match(heavy$messages[1], "acima do esperado")

  light <- validate_measurement("weight", 0.3, 0, "boys", w)
  expect_true(light$ok)
  expect_equal(light$level, "warning")
  expect_match(light$messages[1], "muito baixo")

  # Valor extremo: avisa mas não apaga (ok = TRUE)
  extreme <- validate_measurement("weight", 30, 30, "boys", w)
  expect_true(extreme$ok)
  expect_equal(extreme$level, "warning")
  expect_match(paste(extreme$messages, collapse = " "), "muito distante")
  expect_gt(extreme$z, 5)
})

test_that("validate_measurement valida comprimento/altura e IMC", {
  w <- who_test_data()

  ok <- validate_measurement("length_height", 65, 182, "girls", w)
  expect_true(ok$ok)
  expect_equal(ok$level, "ok")

  meters <- validate_measurement("length_height", 0.65, 182, "girls", w)
  expect_false(meters$ok)
  expect_match(paste(meters$messages, collapse = " "), "metros")
  expect_match(paste(meters$messages, collapse = " "), "65,0 cm")

  tiny <- validate_measurement("length_height", 10, 182, "girls", w)
  expect_false(tiny$ok)
  expect_match(tiny$messages[1], "muito abaixo")

  huge <- validate_measurement("length_height", 150, 182, "boys", w)
  expect_false(huge$ok)
  expect_match(huge$messages[1], "acima do esperado")

  low <- validate_measurement("length_height", 35, 30, "boys", w)
  expect_true(low$ok)
  expect_equal(low$level, "warning")

  extreme_h <- validate_measurement("length_height", 80, 0, "boys", w)
  expect_true(extreme_h$ok)
  expect_equal(extreme_h$level, "warning")
  expect_match(paste(extreme_h$messages, collapse = " "), "muito distante")

  bmi_ok <- validate_measurement("bmi", 16, 365, "boys", w)
  expect_true(bmi_ok$ok)
  expect_equal(bmi_ok$level, "ok")

  bmi_low <- validate_measurement("bmi", 6, 365, "boys", w)
  expect_equal(bmi_low$level, "warning")
  expect_match(bmi_low$messages[1], "fora da faixa usual")

  # Limites de Z configuráveis (usados nos testes e na documentação)
  custom <- validate_measurement("weight", 7.8, 182, "boys", w,
                                 limits = c(-0.1, 0.1))
  expect_equal(custom$level, "warning")
  expect_match(paste(custom$messages, collapse = " "), "muito distante")
})

test_that("prepare_measurements lida com linhas vazias e listas do app", {
  w <- who_test_data()

  empty <- prepare_measurements(list(), sex = "boys", lms_data = w)
  expect_equal(nrow(empty), 0)
  expect_true(all(c("age_days", "weight_valid", "messages") %in% names(empty)))

  # Linha totalmente vazia é ignorada, sem erro
  rows <- list(
    list(id = "r1", date = as.Date(NA), age_value = NA_real_,
         age_unit = "months", weight_kg = NA_real_, height_cm = NA_real_)
  )
  p <- prepare_measurements(rows, sex = "boys", lms_data = w)
  expect_equal(nrow(p), 1)
  expect_true(p$empty[1])
  expect_equal(p$level[1], "ok")
  expect_length(p$messages[[1]], 0)
})

test_that("prepare_measurements calcula idade por datas, Z, percentil e IMC", {
  w <- who_test_data()

  rows <- list(
    list(id = "r1", date = as.Date("2024-03-01"), age_value = NA_real_,
         age_unit = "months", weight_kg = 7.8, height_cm = 65),
    list(id = "r2", date = as.Date("2024-09-01"), age_value = NA_real_,
         age_unit = "months", weight_kg = 9.2, height_cm = 72)
  )
  p <- prepare_measurements(rows, dob = as.Date("2023-09-01"), sex = "girls",
                            lms_data = w, today = as.Date("2025-06-15"))
  expect_equal(p$age_days, c(182, 366))
  expect_equal(p$age_short, c("6m", "12m"))
  expect_equal(p$age_long, c("6 meses", "1 ano"))
  expect_true(all(p$weight_valid))
  expect_true(all(p$height_valid))
  expect_true(all(p$bmi_valid))
  expect_equal(p$bmi, c(bmi_value(7.8, 65), bmi_value(9.2, 72)))
  expect_true(all(is.finite(p$weight_z)))
  expect_true(all(is.finite(p$height_z)))
  expect_true(all(is.finite(p$bmi_z)))
  expect_equal(p$level, c("ok", "ok"))

  # Peso e altura em linhas separadas: IMC fica NA (não mistura linhas)
  rows2 <- list(
    list(id = "r1", date = as.Date(NA), age_value = 6,
         age_unit = "months", weight_kg = 7.8, height_cm = NA_real_),
    list(id = "r2", date = as.Date(NA), age_value = 12,
         age_unit = "months", weight_kg = NA_real_, height_cm = 72)
  )
  p2 <- prepare_measurements(rows2, sex = "boys", lms_data = w,
                             today = test_today)
  expect_true(all(is.na(p2$bmi)))
  expect_true(all(!p2$bmi_valid))
  expect_true(p2$weight_valid[1])
  expect_true(!p2$weight_valid[2])
  expect_true(p2$height_valid[2])
  expect_true(all(p2$level == "ok"))
})

test_that("prepare_measurements usa 24 meses (730,5 dias) como altura em pé", {
  w <- who_test_data()
  rows <- list(list(
    id = "r1", date = as.Date(NA), age_value = 24, age_unit = "months",
    weight_kg = 12.2, height_cm = 87.1
  ))
  p <- prepare_measurements(rows, sex = "boys", lms_data = w, today = test_today)
  expect_equal(p$age_days, 731)
  expect_equal(p$measure_type, "height")
  expect_equal(p$age_short, "2a")
  expect_true(p$height_valid)
})

test_that("prepare_measurements bloqueia unidades trocadas sem apagar o valor", {
  w <- who_test_data()
  rows <- list(
    list(id = "r1", date = as.Date(NA), age_value = 6, age_unit = "months",
         weight_kg = 3500, height_cm = 65),
    list(id = "r2", date = as.Date(NA), age_value = 6, age_unit = "months",
         weight_kg = 7.8, height_cm = 0.65)
  )
  p <- prepare_measurements(rows, sex = "boys", lms_data = w, today = test_today)
  expect_equal(p$level, c("error", "error"))
  expect_equal(p$weight_kg[1], 3500)  # valor preservado para revisão
  expect_false(p$weight_valid[1])
  expect_true(p$height_valid[1])      # altura continua válida na linha 1
  expect_true(is.na(p$bmi[1]))
  expect_match(paste(p$messages[[1]], collapse = " "), "gramas")

  expect_false(p$height_valid[2])
  expect_true(p$weight_valid[2])
  expect_match(paste(p$messages[[2]], collapse = " "), "metros")
})

test_that("prepare_measurements sinaliza idade fora do escopo e dados ausentes", {
  w <- who_test_data()

  rows <- list(
    list(id = "r1", date = as.Date(NA), age_value = 61, age_unit = "months",
         weight_kg = 18, height_cm = 110),
    list(id = "r2", date = as.Date(NA), age_value = NA_real_,
         age_unit = "months", weight_kg = 8, height_cm = NA_real_),
    list(id = "r3", date = as.Date("2024-01-01"), age_value = NA_real_,
         age_unit = "months", weight_kg = 8, height_cm = NA_real_)
  )
  p <- prepare_measurements(rows, sex = "boys", lms_data = w, today = test_today)
  expect_equal(p$level, c("error", "error", "error"))
  expect_true(is.na(p$age_days[1]))
  expect_false(p$weight_valid[1])
  expect_match(paste(p$messages[[1]], collapse = " "), "60 meses")
  expect_match(paste(p$messages[[2]], collapse = " "), "Informe a data ou a idade")
  expect_match(paste(p$messages[[3]], collapse = " "), "data de nascimento")

  # Datas incoerentes
  rows_date <- list(
    list(id = "r1", date = as.Date("2023-08-01"), age_value = NA_real_,
         age_unit = "months", weight_kg = 3.3, height_cm = 50),
    list(id = "r2", date = as.Date("2026-01-01"), age_value = NA_real_,
         age_unit = "months", weight_kg = 7.8, height_cm = 65)
  )
  pd <- prepare_measurements(rows_date, dob = as.Date("2023-09-01"),
                             sex = "boys", lms_data = w, today = test_today)
  expect_equal(pd$level, c("error", "error"))
  expect_match(paste(pd$messages[[1]], collapse = " "), "anterior")
  expect_match(paste(pd$messages[[2]], collapse = " "), "futuro")
})

test_that("prepare_measurements checa redução de estatura e medições duplicadas", {
  w <- who_test_data()
  rows <- list(
    list(id = "r1", date = as.Date(NA), age_value = 6, age_unit = "months",
         weight_kg = 7.8, height_cm = 68),
    list(id = "r2", date = as.Date(NA), age_value = 12, age_unit = "months",
         weight_kg = 9.2, height_cm = 65)
  )
  p <- prepare_measurements(rows, sex = "boys", lms_data = w, today = test_today)
  expect_equal(p$level[1], "ok")
  expect_equal(p$level[2], "warning")
  expect_match(paste(p$messages[[2]], collapse = " "),
               "menor que a medição anterior")
  # valor não foi apagado nem invalidado
  expect_equal(p$height_cm[2], 65)
  expect_true(p$height_valid[2])

  # Queda pequena (<= 2 cm) não dispara aviso
  rows_ok <- list(
    list(id = "r1", date = as.Date(NA), age_value = 6, age_unit = "months",
         weight_kg = 7.8, height_cm = 68),
    list(id = "r2", date = as.Date(NA), age_value = 12, age_unit = "months",
         weight_kg = 9.2, height_cm = 66.5)
  )
  p_ok <- prepare_measurements(rows_ok, sex = "boys", lms_data = w,
                               today = test_today)
  expect_true(all(p_ok$level == "ok"))

  # Duas medições na mesma idade
  rows_dup <- list(
    list(id = "r1", date = as.Date(NA), age_value = 6, age_unit = "months",
         weight_kg = 7.8, height_cm = 65),
    list(id = "r2", date = as.Date(NA), age_value = 183, age_unit = "days",
         weight_kg = 7.9, height_cm = 65.5)
  )
  p_dup <- prepare_measurements(rows_dup, sex = "boys", lms_data = w,
                                today = test_today)
  expect_equal(p_dup$level, c("warning", "warning"))
  expect_match(paste(p_dup$messages[[1]], collapse = " "), "mesma idade")
})

test_that("prepare_measurements acolhe avisos sem transformar em erro", {
  w <- who_test_data()
  rows <- list(list(
    id = "r1", date = as.Date(NA), age_value = 1, age_unit = "months",
    weight_kg = 15, height_cm = 55
  ))
  p <- prepare_measurements(rows, sex = "boys", lms_data = w, today = test_today)
  expect_equal(p$level, "warning")
  expect_true(p$weight_valid)  # continua plotável
  expect_true(is.finite(p$weight_z))
  expect_match(paste(p$messages[[1]], collapse = " "), "muito distante")
})
