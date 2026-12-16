test_that("parse_date_flexible aceita ISO, formato brasileiro e Date", {
  expect_equal(parse_date_flexible("2024-03-15"), as.Date("2024-03-15"))
  expect_equal(parse_date_flexible("15/03/2024"), as.Date("2024-03-15"))
  expect_equal(parse_date_flexible(as.Date("2024-03-15")), as.Date("2024-03-15"))
  expect_true(is.na(parse_date_flexible("data inválida")))
  expect_true(is.na(parse_date_flexible("")))
  expect_true(is.na(parse_date_flexible(NULL)))
})

test_that("age_days_from_dates calcula dias exatos, inclusive em ano bissexto", {
  expect_equal(
    age_days_from_dates(as.Date("2024-01-01"), as.Date("2024-01-31")),
    30
  )
  # 2024 é bissexto: 28/02 -> 01/03 = 2 dias
  expect_equal(
    age_days_from_dates(as.Date("2024-02-28"), as.Date("2024-03-01")),
    2
  )
  expect_equal(
    age_days_from_dates("2023-09-01", "2024-03-01"),
    182
  )
  expect_true(is.na(age_days_from_dates(NA, "2024-03-01")))
  expect_true(is.na(age_days_from_dates("2024-01-01", NA)))
  # datas invertidas retornam negativo para a validação sinalizar
  expect_equal(
    age_days_from_dates(as.Date("2024-02-01"), as.Date("2024-01-01")),
    -31
  )
})

test_that("age_days_from_value usa a convenção OMS de meses e anos", {
  expect_equal(age_days_from_value(10, "days"), 10)
  expect_equal(age_days_from_value(6, "months"), 6 * 30.4375)
  expect_equal(age_days_from_value(1, "years"), 365.25)
  expect_equal(age_days_from_value(c(1, 2), "months"), c(30.4375, 60.875))
  expect_true(is.na(age_days_from_value(NA, "months")))
  expect_error(age_days_from_value(1, "semanas"))
})

test_that("resolve_age_days prioriza datas e cai para idade informada", {
  expect_equal(
    resolve_age_days(dob = "2023-09-01", measure_date = "2024-03-01",
                     age_value = 99, age_unit = "months"),
    182
  )
  expect_equal(
    resolve_age_days(dob = NA, measure_date = NA,
                     age_value = 6, age_unit = "months"),
    6 * 30.4375
  )
  expect_true(is.na(resolve_age_days()))
})

test_that("measure_type_for_age respeita a transição aos 24 meses (dia 731)", {
  expect_equal(measure_type_for_age(c(0, 730), "length_height"), c("length", "length"))
  expect_equal(measure_type_for_age(c(731, 1856), "length_height"), c("height", "height"))
  expect_equal(measure_type_for_age(c(731, 1856), "bmi"), c("height", "height"))
  expect_equal(measure_type_for_age(c(0, 1856), "weight"), c("weight", "weight"))
  expect_true(is.na(measure_type_for_age(NA, "length_height")))
})

test_that("formatação de idade em curto e longo formato", {
  days <- c(0, 1, 15, 182, 365, 731, 900, NA, -1)
  expect_equal(
    format_age_short(days),
    c("0d", "1d", "15d", "6m", "12m", "2a", "2a 6m", "—", "—")
  )
  expect_equal(
    format_age_long(c(0, 1, 15, 182, 365, 731, 900)),
    c("0 dias", "1 dia", "15 dias", "6 meses", "1 ano", "2 anos",
      "2 anos e 6 meses")
  )
  expect_equal(format_age_long(c(NA, -3)), c("—", "—"))
})

test_that("age_in_months converte dias em meses OMS", {
  expect_equal(age_in_months(1826.25), 60)
  expect_equal(age_in_months(0), 0)
  expect_equal(age_in_months(c(30.4375, 60.875)), c(1, 2))
})
