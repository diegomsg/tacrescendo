test_that("normalize_draft_row tolera entradas ausentes e valida a unidade", {
  empty <- normalize_draft_row(list())
  expect_true(is.na(empty$date))
  expect_true(is.na(empty$age_value))
  expect_equal(empty$age_unit, "months")
  expect_true(is.na(empty$weight_kg))

  row <- normalize_draft_row(list(
    date = "2024-03-01", age_value = "6", age_unit = "years",
    weight_kg = "7.8", height_cm = 65
  ))
  expect_equal(row$date, as.Date("2024-03-01"))
  expect_equal(row$age_value, 6)
  expect_equal(row$age_unit, "years")
  expect_equal(row$weight_kg, 7.8)
  expect_equal(row$height_cm, 65)

  row_br <- normalize_draft_row(list(date = "15/03/2024", age_unit = "semanas"))
  expect_equal(row_br$date, as.Date("2024-03-15"))
  expect_equal(row_br$age_unit, "months")
})

test_that("draft_to_csv_df e draft_from_csv fazem ida e volta preservando dados", {
  draft <- list(
    profile = list(
      sex = "girls", no_dob = FALSE, dob = "2023-09-01",
      metric = "bmi", window = "0-5"
    ),
    rows = list(
      list(date = "2024-03-01", age_value = NA_real_, age_unit = "months",
           weight_kg = 7.8, height_cm = 65),
      list(date = NA_character_, age_value = 6, age_unit = "months",
           weight_kg = 8, height_cm = NA_real_)
    )
  )
  df <- draft_to_csv_df(draft)
  expect_equal(nrow(df), 2)
  expect_true(all(c("sex", "no_dob", "dob", "metric", "window", "row_order",
                    "date", "age_value", "age_unit", "weight_kg",
                    "height_cm") %in% names(df)))
  expect_equal(df$sex, c("girls", "girls"))
  expect_equal(df$row_order, 1:2)
  expect_equal(df$no_dob, c(0L, 0L))

  path <- tempfile(fileext = ".csv")
  on.exit(unlink(path), add = TRUE)
  utils::write.csv(df, path, row.names = FALSE, na = "", fileEncoding = "UTF-8")

  back <- draft_from_csv(path)
  expect_equal(back$profile$sex, "girls")
  expect_false(back$profile$no_dob)
  expect_equal(back$profile$dob, "2023-09-01")
  expect_equal(back$profile$metric, "bmi")
  expect_equal(back$profile$window, "0-5")
  expect_length(back$rows, 2)
  expect_equal(back$rows[[1]]$date, "2024-03-01")
  expect_equal(back$rows[[1]]$weight_kg, 7.8)
  expect_equal(back$rows[[1]]$height_cm, 65)
  expect_true(is.na(back$rows[[2]]$date))
  expect_equal(back$rows[[2]]$age_value, 6)
  expect_equal(back$rows[[2]]$age_unit, "months")
})

test_that("draft_to_csv_df lida com rascunho vazio e draft_from_csv com padrões", {
  empty_df <- draft_to_csv_df(list(
    profile = list(sex = "boys", no_dob = TRUE, dob = NA_character_,
                   metric = "weight", window = "0-2"),
    rows = list()
  ))
  expect_equal(nrow(empty_df), 1)
  expect_true(is.na(empty_df$weight_kg[1]))
  expect_equal(empty_df$no_dob[1], 1L)

  path <- tempfile(fileext = ".csv")
  on.exit(unlink(path), add = TRUE)
  utils::write.csv(empty_df, path, row.names = FALSE, na = "")
  back <- draft_from_csv(path)
  expect_length(back$rows, 0)
  expect_true(back$profile$no_dob)
  expect_true(is.na(back$profile$dob))

  # Valores inválidos no CSV caem para padrões seguros
  bad <- tempfile(fileext = ".csv")
  on.exit(unlink(bad), add = TRUE)
  writeLines(c(
    "sex,no_dob,dob,metric,window,date,age_value,age_unit,weight_kg,height_cm",
    "outro,sim,,invalido,x,01/03/2024,6,months,7.8,65"
  ), bad, useBytes = TRUE)
  parsed <- draft_from_csv(bad)
  expect_equal(parsed$profile$sex, "boys")
  expect_equal(parsed$profile$metric, "weight")
  expect_equal(parsed$profile$window, "0-2")
  expect_true(parsed$profile$no_dob)
  expect_length(parsed$rows, 1)
  expect_equal(parsed$rows[[1]]$date, "01/03/2024")
})

test_that("draft_from_csv rejeita arquivo que não é rascunho do app", {
  path <- tempfile(fileext = ".csv")
  on.exit(unlink(path), add = TRUE)
  writeLines(c("a,b,c", "1,2,3"), path)
  expect_error(draft_from_csv(path), "rascunho do Tacrescendo")
})
