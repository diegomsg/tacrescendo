test_that("conjunto consolidado tem 6 curvas completas de 0 a 1856 dias", {
  w <- who_test_data()
  cur <- w$curves

  expect_equal(nrow(cur), 6 * 1857)
  expect_false(anyNA(cur))
  expect_equal(w$meta$age_days, c(0L, 1856L))

  keys <- split(cur, list(cur$metric, cur$sex), drop = TRUE)
  expect_length(keys, 6)
  for (k in keys) {
    expect_equal(nrow(k), 1857)
    expect_equal(min(k$age_days), 0L)
    expect_equal(max(k$age_days), 1856L)
    expect_identical(sort(unique(k$age_days)), 0:1856)
    expect_true(all(k$M > 0))
    expect_true(all(k$S > 0))
    expect_true(all(k$P3 < k$P15 & k$P15 < k$P50 & k$P50 < k$P85 & k$P85 < k$P97))
    expect_equal(k$P50, k$M, tolerance = 1e-3)
    expect_equal(k$age_months, k$age_days / 30.4375, tolerance = 1e-3)
  }
})

test_that("measure_type marca comprimento até 730 dias e altura a partir de 731", {
  w <- who_test_data()
  cur <- w$curves

  expect_true(all(cur$measure_type[cur$metric == "weight"] == "weight"))

  lh <- cur[cur$metric == "length_height", ]
  expect_true(all(lh$measure_type[lh$age_days <= 730] == "length"))
  expect_true(all(lh$measure_type[lh$age_days >= 731] == "height"))
  expect_equal(as.character(lh$measure_type[lh$age_days == 730 & lh$sex == "boys"]), "length")
  expect_equal(as.character(lh$measure_type[lh$age_days == 731 & lh$sex == "boys"]), "height")

  bmi <- cur[cur$metric == "bmi", ]
  expect_true(all(bmi$measure_type[bmi$age_days <= 730] == "length"))
  expect_true(all(bmi$measure_type[bmi$age_days >= 731] == "height"))

  # Queda esperada de ~0,7 cm na transição (comprimento deitado -> altura em pé)
  m730 <- lh$M[lh$sex == "boys" & lh$age_days == 730]
  m731 <- lh$M[lh$sex == "boys" & lh$age_days == 731]
  expect_true(m731 < m730)
  expect_lt(m730 - m731, 1.0)
})

test_that("valores de referência ao nascer e aos 5 anos batem com as tabelas OMS", {
  w <- who_test_data()
  cur <- w$curves
  at <- function(metric, sex, day) {
    cur[cur$metric == metric & cur$sex == sex & cur$age_days == day, ]
  }

  # Valores oficiais das planilhas expandidas da OMS (2006)
  wb0 <- at("weight", "boys", 0)
  expect_equal(wb0$M, 3.3464, tolerance = 1e-6)
  expect_equal(wb0$L, 0.3487, tolerance = 1e-6)
  expect_equal(wb0$P3, 2.507, tolerance = 0.002)

  wg0 <- at("weight", "girls", 0)
  expect_equal(wg0$M, 3.2322, tolerance = 1e-6)
  expect_equal(wg0$P97, 4.166, tolerance = 0.002)

  lb0 <- at("length_height", "boys", 0)
  expect_equal(lb0$M, 49.8842, tolerance = 1e-6)
  expect_equal(lb0$M, 49.8842, tolerance = 1e-6)

  bg0 <- at("bmi", "girls", 0)
  expect_equal(bg0$M, 13.3363, tolerance = 1e-6)

  # Aos 1856 dias (fim da tabela expandida 0-5 anos)
  lb_end <- at("length_height", "boys", 1856)
  expect_equal(lb_end$M, 110.4969, tolerance = 1e-4)
})
