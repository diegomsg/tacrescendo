# Testes de internacionalização ----------------------------------------------

lang_codes <- c("pt-BR", "en-US", "es", "it", "fr", "de")

test_that("todos os idiomas têm o mesmo conjunto de chaves e traduções preenchidas", {
  expect_equal(unname(supported_languages()), lang_codes)
  expect_equal(names(supported_languages()),
               c("Português (Brasil)", "English (US)", "Español",
                 "Italiano", "Français", "Deutsch"))

  pt <- translations_for("pt-BR")
  expect_gt(length(pt), 150)
  expect_equal(anyDuplicated(names(pt)), 0L)

  for (lang in lang_codes) {
    dict <- translations_for(lang)
    expect_setequal(names(dict), names(pt))
    expect_true(all(vapply(dict, function(x) {
      is.character(x) && length(x) == 1 && !is.na(x) && nzchar(x)
    }, logical(1))), info = lang)
    for (key in names(pt)) {
      expect_false(identical(tr(key, lang), key), info = paste(lang, key))
    }
  }
})

test_that("templates preservam os marcadores de formatação em todos os idiomas", {
  placeholders <- function(x) {
    regmatches(x, gregexpr("%[-0-9.]*[sdif]", x))[[1]]
  }
  pt <- translations_for("pt-BR")
  for (lang in setdiff(lang_codes, "pt-BR")) {
    dict <- translations_for(lang)
    for (key in names(pt)) {
      expect_identical(
        placeholders(dict[[key]]), placeholders(pt[[key]]),
        info = paste(lang, key)
      )
    }
  }
})

test_that("normalize_lang aceita variações e cai para pt-BR", {
  expect_equal(normalize_lang("pt"), "pt-BR")
  expect_equal(normalize_lang("pt-BR"), "pt-BR")
  expect_equal(normalize_lang("en"), "en-US")
  expect_equal(normalize_lang("EN_us"), "en-US")
  expect_equal(normalize_lang("es-ES"), "es")
  expect_equal(normalize_lang("it-IT"), "it")
  expect_equal(normalize_lang("fr"), "fr")
  expect_equal(normalize_lang("de-DE"), "de")
  expect_equal(normalize_lang("xx"), "pt-BR")
  expect_equal(normalize_lang(NULL), "pt-BR")
  expect_equal(normalize_lang(NA), "pt-BR")
})

test_that("tr traduz chaves e faz sprintf", {
  expect_equal(tr("profile.dob_label", "pt-BR"), "Data de nascimento")
  expect_equal(tr("profile.dob_label", "en-US"), "Date of birth")
  expect_equal(tr("profile.dob_label", "es"), "Fecha de nacimiento")
  expect_equal(tr("profile.dob_label", "it"), "Data di nascita")
  expect_equal(tr("profile.dob_label", "fr"), "Date de naissance")
  expect_equal(tr("profile.dob_label", "de"), "Geburtsdatum")

  expect_match(tr("val.weight_grams", "en-US", 3500, 3500, "3.50"),
               "3500 g = 3.50 kg")
  expect_match(tr("val.weight_grams", "de", 3500, 3500, "3,50"),
               "3500 g = 3,50 kg")
  expect_equal(tr("chave.inexistente", "en-US"), "chave.inexistente")
  expect_equal(tr("profile.dob_label", "idioma-desconhecido"),
               "Data de nascimento")
})

test_that("idade, números e datas são formatados por idioma", {
  expect_equal(format_age_short(182, "pt-BR"), "6m")
  expect_equal(format_age_short(182, "en-US"), "6mo")
  expect_equal(format_age_short(900, "en-US"), "2y 6mo")
  expect_equal(format_age_short(15, "de"), "15T")
  expect_equal(format_age_short(900, "de"), "2J 6M")

  expect_equal(format_age_long(182, "en-US"), "6 months")
  expect_equal(format_age_long(900, "en-US"), "2 years and 6 months")
  expect_equal(format_age_long(365, "es"), "1 año")
  expect_equal(format_age_long(900, "it"), "2 anni e 6 mesi")
  expect_equal(format_age_long(365, "fr"), "1 an")
  expect_equal(format_age_long(900, "de"), "2 Jahre und 6 Monate")

  expect_equal(format_num_pt(7.8, 1, lang = "pt-BR"), "7,8")
  expect_equal(format_num_pt(7.8, 1, lang = "en-US"), "7.8")
  expect_equal(format_num_pt(7.8, 1, lang = "de"), "7,8")
  expect_equal(format_z(0.5, "en-US"), "+0.50")
  expect_equal(format_z(-1.2, "fr"), "-1,20")

  expect_equal(format_date_short(as.Date("2024-03-01"), "pt-BR"), "01/03/2024")
  expect_equal(format_date_short(as.Date("2024-03-01"), "en-US"), "03/01/2024")
  expect_equal(format_date_short(as.Date(NA), "de"), "—")
})

test_that("domínio (métricas, classificação, validação, resumo) é traduzido", {
  expect_equal(metric_info("weight", "en-US")$label, "Weight")
  expect_equal(metric_info("weight", "en-US")$axis_label, "Weight (kg)")
  expect_equal(metric_info("length_height", "de")$label, "Länge/Größe")
  expect_equal(metric_info("bmi", "fr")$axis_label, "IMC (kg/m²)")

  expect_equal(classify_z(0, "weight", "en-US")$label,
               "within the reference range")
  expect_equal(classify_z(0, "weight", "fr")$label,
               "dans la plage de référence")
  expect_equal(classify_z(3, "bmi", "de")$label,
               "deutlich oberhalb des Referenzbereichs")

  w <- who_test_data()
  grams_en <- validate_measurement("weight", 3500, 182, "boys", w,
                                   lang = "en-US")
  expect_false(grams_en$ok)
  expect_match(paste(grams_en$messages, collapse = " "), "grams")
  expect_match(paste(grams_en$messages, collapse = " "), "3.50 kg")

  meters_de <- validate_measurement("length_height", 0.65, 182, "girls", w,
                                    lang = "de")
  expect_false(meters_de$ok)
  expect_match(paste(meters_de$messages, collapse = " "), "Metern")
  expect_match(paste(meters_de$messages, collapse = " "), "65,0 cm")

  df <- data.frame(
    id = c("a", "b"), date = as.Date(NA),
    age_value = c(6, 12), age_unit = "months",
    weight_kg = c(7.8, 9.2), height_cm = c(65, 72)
  )
  p_en <- prepare_measurements(df, sex = "boys", lms_data = w,
                               today = test_today, lang = "en-US")
  expect_equal(p_en$age_long, c("6 months", "1 year"))
  expect_true(all(p_en$level == "ok"))

  s_en <- latest_measurement_summary(p_en, "weight", "en-US")
  expect_match(s_en$text, "Last measurement \\(12mo\\): Weight 9.2 kg")
  expect_match(s_en$text, "percentile ~P")
  expect_match(s_en$text, "Z-score -0\\.")
  expect_equal(s_en$classification, "within the reference range")

  df_bad <- data.frame(
    id = "a", date = as.Date(NA), age_value = 6, age_unit = "months",
    weight_kg = 3500, height_cm = 65
  )
  p_bad_es <- prepare_measurements(df_bad, sex = "boys", lms_data = w,
                                   today = test_today, lang = "es")
  expect_equal(p_bad_es$level, "error")
  expect_match(paste(p_bad_es$messages[[1]], collapse = " "), "gramos")
  expect_match(paste(p_bad_es$messages[[1]], collapse = " "), "3,50 kg")
})

test_that("gráfico e textos de UI são traduzidos", {
  w <- who_test_data()
  df <- data.frame(
    id = c("a", "b"), date = as.Date(NA),
    age_value = c(6, 12), age_unit = "months",
    weight_kg = c(7.8, 9.2), height_cm = c(65, 72)
  )
  p_en <- prepare_measurements(df, sex = "boys", lms_data = w,
                               today = test_today, lang = "en-US")
  pd <- growth_plot_data(w, p_en, "boys", "weight", "0-2", lang = "en-US")
  expect_equal(pd$points$label,
               c("6mo \u2022 7.8 kg", "12mo \u2022 9.2 kg"))

  g_en <- build_growth_plot(w, p_en, "boys", "weight", "0-2", lang = "en-US")
  expect_equal(g_en$labels$title, "Weight for age")
  expect_match(g_en$labels$subtitle, "Boy")
  expect_match(g_en$labels$subtitle, "WHO \\(2006\\) reference")
  expect_equal(g_en$labels$x, "Age (months)")
  expect_match(g_en$labels$caption, "Source: WHO Child Growth Standards")
  expect_match(g_en$labels$caption, "pediatrician")

  g_de <- build_growth_plot(w, NULL, "girls", "length_height", "0-5",
                            lang = "de")
  expect_equal(g_de$labels$title, "Länge/Größe nach Alter")
  expect_match(g_de$labels$subtitle, "Mädchen")
  expect_match(g_de$labels$caption, "Kinderarzt")

  expect_equal(growth_plot_filename("boys", "weight", "0-2", "en-US"),
               "tacrescendo-weight-boy-0to2years.png")
  expect_equal(growth_plot_filename("girls", "length_height", "0-5", "es"),
               "tacrescendo-longitud-talla-nina-0a5anos.png")
  expect_equal(growth_plot_filename("boys", "bmi", "0-5", "de"),
               "tacrescendo-bmi-junge-0bis5jahre.png")
  expect_equal(growth_plot_filename("boys", "weight", "0-2"),
               "tacrescendo-peso-menino-0a2anos.png")

  expect_match(as.character(disclaimer_ui("es")), "Aviso importante")
  expect_match(as.character(disclaimer_ui("en-US")), "Important notice")
  expect_match(as.character(disclaimer_ui("de")), "Kinderarzt")
  expect_equal(names(sex_choices("fr")), c("Garçon", "Fille"))
  expect_equal(names(age_unit_choices("de")), c("Tage", "Monate", "Jahre"))
  expect_equal(names(metric_choices("it"))[1], "Peso (kg)")
  expect_match(metric_help("bmi", "en-US"), "BMI")
  expect_match(transition_help_text("fr"), "24 mois")
  expect_match(as.character(measurement_guide_ui("es")),
               "Pesando en casa con más precisión")
})

test_that("erro de CSV de rascunho é traduzido", {
  path <- tempfile(fileext = ".csv")
  on.exit(unlink(path), add = TRUE)
  writeLines(c("a,b,c", "1,2,3"), path)
  expect_error(draft_from_csv(path, lang = "en-US"),
               "does not look like a Tacrescendo draft")
  expect_error(draft_from_csv(path, lang = "de"),
               "kein Tacrescendo-Entwurf")
})
