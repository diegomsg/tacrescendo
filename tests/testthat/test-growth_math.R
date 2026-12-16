test_that("load_who_curves carrega a estrutura esperada", {
  w <- who_test_data()
  expect_true(is.list(w))
  expect_true(all(c("meta", "curves") %in% names(w)))
  expect_equal(nrow(w$curves), 6 * 1857)
  expect_true(all(c("metric", "sex", "age_days", "measure_type", "L", "M", "S",
                    "P3", "P15", "P50", "P85", "P97") %in% names(w$curves)))
  expect_equal(levels(w$curves$metric), c("weight", "length_height", "bmi"))
  expect_equal(levels(w$curves$sex), c("boys", "girls"))
  expect_match(w$meta$source, "WHO Child Growth Standards")
})

test_that("fórmula LMS confere com valores oficiais da OMS ao nascer", {
  w <- who_test_data()
  # Menino, peso ao nascer: L = 0.3487, M = 3.3464, S = 0.14602
  b <- w$curves[w$curves$metric == "weight" & w$curves$sex == "boys" &
                  w$curves$age_days == 0, ]
  expect_equal(b$L, 0.3487, tolerance = 1e-6)
  expect_equal(b$M, 3.3464, tolerance = 1e-6)
  expect_equal(b$S, 0.14602, tolerance = 1e-6)

  expect_equal(lms_zscore(b$M, b$L, b$M, b$S), 0)
  # -2 DP oficial da tabela OMS = 2.459 kg
  expect_equal(lms_value_for_z(-2, b$L, b$M, b$S), 2.459, tolerance = 0.002)
  # +1 DP oficial = 3.859 kg
  expect_equal(lms_zscore(3.859, b$L, b$M, b$S), 1, tolerance = 0.01)
  expect_equal(lms_zscore(lms_value_for_z(1.5, b$L, b$M, b$S), b$L, b$M, b$S), 1.5)
  expect_equal(lms_value_for_percentile(0.5, b$L, b$M, b$S), b$M)
  expect_equal(b$P50, b$M, tolerance = 1e-3)
  expect_equal(b$P3, lms_value_for_percentile(0.03, b$L, b$M, b$S), tolerance = 1e-3)
  expect_equal(b$P97, lms_value_for_percentile(0.97, b$L, b$M, b$S), tolerance = 1e-3)
})

test_that("LMS trata L = 0 pelo limite logarítmico e valores inválidos", {
  expect_equal(lms_zscore(10, 0, 10, 0.1), 0)
  expect_equal(lms_zscore(10 * exp(0.1), 0, 10, 0.1), 1)
  expect_equal(lms_value_for_z(1, 0, 10, 0.1), 10 * exp(0.1))
  expect_true(is.na(lms_zscore(0, 1, 10, 0.1)))
  expect_true(is.na(lms_zscore(-5, 1, 10, 0.1)))
  expect_true(is.na(lms_zscore(NA, 1, 10, 0.1)))
  # base negativa no inverso -> NA
  expect_true(is.na(lms_value_for_z(-50, 0.5, 10, 0.2)))
})

test_that("bmi_value calcula IMC e protege entradas inválidas", {
  expect_equal(bmi_value(10, 80), 15.625)
  expect_equal(bmi_value(7.8, 65), 18.46154, tolerance = 1e-5)
  expect_true(is.na(bmi_value(0, 65)))
  expect_true(is.na(bmi_value(8, 0)))
  expect_true(is.na(bmi_value(-1, 65)))
  expect_true(is.na(bmi_value(NA, 65)))
  expect_equal(bmi_value(c(10, 8), c(80, 0)), c(15.625, NA))
})

test_that("lookup_lms interpola, busca o dia exato e sinaliza limites", {
  w <- who_test_data()
  cur <- w$curves

  d0 <- lookup_lms(w, "weight", "boys", 0)
  expect_equal(d0$measure_type, "weight")
  expect_equal(d0$M, cur$M[cur$metric == "weight" & cur$sex == "boys" & cur$age_days == 0])
  expect_false(d0$age_clamped)

  # Interpolação linear entre dias inteiros
  dhalf <- lookup_lms(w, "weight", "boys", 0.5)
  d1 <- lookup_lms(w, "weight", "boys", 1)
  expect_equal(dhalf$M, mean(c(d0$M, d1$M)))

  # Transição comprimento -> altura aos 24 meses
  l730 <- lookup_lms(w, "length_height", "boys", 730)
  l731 <- lookup_lms(w, "length_height", "boys", 731)
  expect_equal(l730$measure_type, "length")
  expect_equal(l731$measure_type, "height")
  expect_true(l731$M < l730$M)  # altura em pé é ~0,7 cm menor

  # Limites de idade são sinalizados (clamp), não geram erro silencioso
  expect_true(lookup_lms(w, "weight", "boys", -10)$age_clamped)
  expect_true(lookup_lms(w, "weight", "boys", 2000)$age_clamped)
  expect_true(is.na(lookup_lms(w, "weight", "boys", NA)$M))

  # IMC também usa comprimento até 730 e altura a partir de 731
  expect_equal(lookup_lms(w, "bmi", "girls", 730)$measure_type, "length")
  expect_equal(lookup_lms(w, "bmi", "girls", 731)$measure_type, "height")
})

test_that("evaluate_measurement devolve Z e percentil coerentes", {
  w <- who_test_data()
  e0 <- evaluate_measurement(w, "weight", "boys", 0, 3.3464)
  expect_equal(e0$z, 0, tolerance = 1e-6)
  expect_equal(e0$percentile, 50, tolerance = 1e-6)
  expect_equal(e0$measure_type, "weight")
  expect_equal(e0$value, 3.3464)

  e6 <- evaluate_measurement(w, "weight", "boys", 182, 7.8)
  expect_true(is.finite(e6$z))
  expect_true(e6$percentile > 0 && e6$percentile < 100)
  # Inverso pela fórmula LMS
  back <- lms_value_for_z(e6$z, e6$L, e6$M, e6$S)
  expect_equal(back, 7.8, tolerance = 1e-8)

  # 24 meses completos (730,5 dias informados em meses => dia 731)
  e24 <- evaluate_measurement(w, "length_height", "boys", 731, 87.1303)
  expect_equal(e24$measure_type, "height")
  expect_equal(e24$z, 0, tolerance = 1e-3)

  e_na <- evaluate_measurement(w, "weight", "boys", NA, 7)
  expect_true(is.na(e_na$z))
  expect_true(is.na(e_na$percentile))
})

test_that("zscore_to_percentile e formatação pt-BR", {
  expect_equal(zscore_to_percentile(c(-1.96, 0, 1.96)), c(2.5, 50, 97.5),
               tolerance = 0.05)
  expect_true(is.na(zscore_to_percentile(NA)))

  expect_equal(format_num_pt(7.8), "7,8")
  expect_equal(format_num_pt(-0.04, digits = 1), "0,0")
  expect_equal(format_num_pt(c(3.1415, NA), digits = 2), c("3,14", "—"))
  expect_equal(format_num_pt(1.2, digits = 1, sign = TRUE), "+1,2")
  expect_equal(format_num_pt(-1.2, digits = 1, sign = TRUE), "-1,2")

  expect_equal(format_z(c(0.12, -1.5, 0, NA)), c("+0,12", "-1,50", "0,00", "—"))
  expect_equal(format_percentile(c(0.2, 3, 49.6, 50, 97.4, 99.8, NA)),
               c("<P1", "P3", "P50", "P50", "P97", ">P99", "—"))
})

test_that("classify_z usa cortes descritivos e não alarmistas", {
  w <- classify_z(c(-3.5, -2.5, 0, 2.5), "weight")
  expect_equal(w$level, c("atencao", "atencao", "ok", "atencao"))
  expect_match(w$label[1], "muito abaixo")
  expect_match(w$label[2], "abaixo")
  expect_match(w$label[3], "dentro")
  expect_match(w$label[4], "acima")

  b <- classify_z(c(-2.5, 0, 1.5, 2.5), "bmi")
  expect_equal(b$level, c("atencao", "ok", "atencao", "atencao"))
  expect_match(b$label[3], "acima da faixa")
  expect_match(b$label[4], "muito acima")

  h <- classify_z(1, "length_height")
  expect_equal(h$level, "ok")
  expect_true(all(is.na(classify_z(NA_real_, "weight"))))
})

test_that("latest_measurement_summary escolhe a medição mais recente válida", {
  w <- who_test_data()
  df <- data.frame(
    id = c("a", "b"), date = as.Date(NA),
    age_value = c(6, 12), age_unit = c("months", "months"),
    weight_kg = c(7.8, 9.2), height_cm = c(65, 72)
  )
  p <- prepare_measurements(df, dob = NULL, sex = "boys", lms_data = w,
                            today = test_today)
  s <- latest_measurement_summary(p, "weight")
  expect_equal(s$age_short, "12m")
  expect_equal(s$value, 9.2)
  expect_match(s$text, "Última medição \\(12m\\): Peso 9,2 kg")
  expect_match(s$text, "percentil ~P")
  expect_equal(s$classification, "dentro da faixa de referência")

  s_bmi <- latest_measurement_summary(p, "bmi")
  expect_match(s_bmi$text, "IMC")

  p_empty <- prepare_measurements(list(), dob = NULL, sex = "boys", lms_data = w)
  expect_null(latest_measurement_summary(p_empty, "weight"))

  # Medição com erro de unidade não entra no resumo
  df_bad <- data.frame(
    id = "a", date = as.Date(NA), age_value = 6, age_unit = "months",
    weight_kg = 3500, height_cm = 65
  )
  p_bad <- prepare_measurements(df_bad, sex = "boys", lms_data = w,
                                today = test_today)
  expect_null(latest_measurement_summary(p_bad, "weight"))
})

test_that("metric_info e growth_plot_filename", {
  expect_equal(metric_info("weight")$unit, "kg")
  expect_equal(metric_info("length_height")$unit, "cm")
  expect_match(metric_info("bmi")$axis_label, "kg/m")
  expect_equal(growth_plot_filename("boys", "weight", "0-2"),
               "tacrescendo-peso-menino-0a2anos.png")
  expect_equal(growth_plot_filename("girls", "length_height", "0-5"),
               "tacrescendo-comprimento-altura-menina-0a5anos.png")
  expect_equal(growth_plot_filename("boys", "bmi", "0-5"),
               "tacrescendo-imc-menino-0a5anos.png")
})

test_that("growth_plot_data filtra janela etária, ordena e rotula pontos", {
  w <- who_test_data()
  df <- data.frame(
    id = c("b", "a", "c"), date = as.Date(NA),
    age_value = c(12, 6, 30), age_unit = "months",
    weight_kg = c(9.2, 7.8, 12.5), height_cm = c(72, 65, 88)
  )
  p <- prepare_measurements(df, dob = NULL, sex = "girls", lms_data = w,
                            today = test_today)

  pd02 <- growth_plot_data(w, p, "girls", "weight", "0-2")
  expect_equal(pd02$points$label, c("6m \u2022 7,8 kg", "12m \u2022 9,2 kg"))
  expect_equal(pd02$max_months, 24)
  expect_true(all(pd02$curves$age_days <= 730))

  pd05 <- growth_plot_data(w, p, "girls", "weight", "0-5")
  expect_equal(nrow(pd05$points), 3)
  expect_equal(pd05$points$label[3], "2a 6m \u2022 12,5 kg")
  expect_true(pd05$max_months >= 60)

  # IMC só aparece quando peso e altura estão válidos na mesma linha
  pdbmi <- growth_plot_data(w, p, "girls", "bmi", "0-2")
  expect_equal(nrow(pdbmi$points), 2)
  expect_match(pdbmi$points$label[1], "kg/m")
  expect_equal(pdbmi$points$value[1], bmi_value(7.8, 65))

  # Sem medições: apenas curvas
  pnone <- growth_plot_data(w, NULL, "boys", "weight", "0-2")
  expect_equal(nrow(pnone$points), 0)
  expect_true(nrow(pnone$curves) > 0)
})

test_that("build_growth_plot gera ggplot com rodapé clínico para todas as combinações", {
  w <- who_test_data()
  p <- build_growth_plot(w, NULL, "boys", "weight", "0-2")
  expect_s3_class(p, "ggplot")
  expect_match(p$labels$caption, "pediatra")
  expect_match(p$labels$caption, "OMS")
  expect_match(p$labels$title, "Peso por idade")

  # Combinações principais não devem falhar
  for (metric in c("weight", "length_height", "bmi")) {
    for (sex in c("boys", "girls")) {
      for (win in c("0-2", "0-5")) {
        g <- build_growth_plot(w, NULL, sex, metric, win)
        expect_s3_class(g, "ggplot")
      }
    }
  }

  # Exportação PNG local (mesmo dispositivo usado no downloadHandler)
  df <- data.frame(
    id = c("a", "b"), date = as.Date(NA),
    age_value = c(6, 12), age_unit = "months",
    weight_kg = c(7.8, 9.2), height_cm = c(65, 72)
  )
  prep <- prepare_measurements(df, sex = "boys", lms_data = w, today = test_today)
  g <- build_growth_plot(w, prep, "boys", "weight", "0-2", for_export = TRUE)
  f <- tempfile(fileext = ".png")
  on.exit(unlink(f), add = TRUE)
  ggplot2::ggsave(f, g, width = 9, height = 6.6, units = "in", dpi = 120,
                  bg = "white", device = "png")
  expect_true(file.exists(f))
  expect_gt(file.info(f)$size, 20000)
  sig <- readBin(f, "raw", n = 8)
  expect_equal(as.integer(sig[1:4]), c(0x89, 0x50, 0x4e, 0x47))
})
