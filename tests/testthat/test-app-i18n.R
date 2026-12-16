# Teste de ponta a ponta da troca de idioma (shinytest2) ---------------------
# Verifica que a interface inteira acompanha o idioma escolhido, preservando
# os dados já preenchidos, e que os handlers dinâmicos continuam funcionando.

test_that("app tacrescendo: troca de idioma traduz a interface e preserva dados", {
  skip_app_if_no_browser()
  app_dir <- find_app_root()

  app <- shinytest2::AppDriver$new(
    app_dir = app_dir, name = "tacrescendo-i18n",
    load_timeout = 90000, timeout = 30000
  )
  withr::defer(app$stop(), teardown_env())

  wait_js <- function(js, timeout = 20000) {
    app$wait_for_js(js, timeout = timeout)
  }
  wait_text <- function(selector, pattern, timeout = 20000) {
    js <- sprintf(
      "document.querySelector('%s') && document.querySelector('%s').innerText.includes(%s)",
      selector, selector, jsonlite::toJSON(pattern, auto_unbox = TRUE)
    )
    app$wait_for_js(js, timeout = timeout)
  }
  text_of <- function(selector) {
    app$get_text(selector)
  }
  set_language <- function(lang) {
    app$set_inputs(language = lang, wait_ = TRUE)
    app$wait_for_idle(timeout = 30000)
  }
  wait_plot <- function() {
    app$wait_for_js(
      paste0(
        "Boolean(document.querySelector('#plot-growth_plot img') && ",
        "document.querySelector('#plot-growth_plot img').naturalWidth > 0)"
      ),
      timeout = 30000
    )
  }

  # ---- Estado inicial em pt-BR ---------------------------------------------
  expect_equal(
    app$get_js("document.querySelectorAll('#language option').length"), 6L
  )
  expect_equal(app$get_value(input = "language"), "pt-BR")
  app$set_inputs(
    "measurements-age_r1" = 6, "measurements-age_unit_r1" = "months",
    "measurements-weight_r1" = 7.8, "measurements-height_r1" = 65,
    wait_ = TRUE
  )
  app$wait_for_idle(timeout = 30000)
  wait_text("#measurements-summary_table", "7,8 kg")
  wait_plot()

  # ---- English (en-US) ------------------------------------------------------
  set_language("en-US")
  wait_text("#step_title_1", "Basic profile")
  expect_equal(text_of("#header_tag"), "Child growth tracking from 0 to 5 years \u2022 WHO curves (2006)")
  expect_match(text_of("#disclaimer_ui"), "Important notice")
  expect_match(text_of("#disclaimer_ui"), "pediatrician")
  expect_equal(text_of("#step_title_2"), "Choose the curve")
  expect_equal(text_of("#step_title_3"), "Your measurements")
  expect_equal(text_of("#step_title_4"), "Growth chart")
  expect_equal(text_of("#step_title_5"), "Understanding and measuring better")
  expect_match(text_of("#footer_ui"), "open WHO data")
  expect_equal(app$get_js("document.title"),
               "Tacrescendo | Child growth from 0 to 5 years")

  # Textos dos campos estáticos (profile/curve/linhas)
  body <- text_of("body")
  expect_match(body, "Biological sex for the reference curve")
  expect_match(body, "I don't know the date of birth")
  expect_match(body, "What would you like to track?")
  expect_match(body, "Chart age window")
  expect_match(body, "Weight \\(kg\\)")
  expect_match(body, "Length/Height \\(cm\\)")
  expect_match(body, "Remove")
  expect_match(body, "Add measurement")
  expect_match(body, "Weighing at home more accurately")
  age_unit_opts <- unlist(app$get_js(
    "Array.from(document.querySelectorAll('select[id^=\"measurements-age_unit_\"] option')).map(e => e.textContent)"
  ))
  expect_equal(age_unit_opts, c("Days", "Months", "Years"))
  expect_match(body, "Head circumference not included in this app")

  # Resumo, classificação e rodapé do gráfico em inglês
  wait_text("#measurements-summary_table", "7.8 kg")
  sum_en <- text_of("#measurements-summary_table")
  expect_match(sum_en, "Age")
  expect_match(sum_en, "Weight")
  expect_match(sum_en, "Status")
  expect_match(sum_en, "6 months")
  expect_match(sum_en, "65.0 cm")
  expect_match(sum_en, "No alerts")
  expect_match(sum_en, "LMS method, WHO 2006")
  latest_en <- text_of("#plot-latest_summary")
  expect_match(latest_en, "Last measurement \\(6mo\\): Weight 7.8 kg")
  expect_match(latest_en, "Within the reference range")
  expect_match(text_of("#plot-plot_help"), "The PNG is generated in your browser")
  expect_match(text_of("#plot-download_plot"), "Download chart \\(PNG\\)")
  expect_match(text_of("#draft-draft_panel"), "Draft on your device")
  expect_match(text_of("#draft-draft_panel"), "Download draft \\(CSV\\)")
  expect_match(text_of("#draft-draft_panel"), "Load CSV")
  expect_match(text_of("#draft-draft_panel"), "Save in this browser")
  expect_match(text_of("#draft-draft_panel"), "Restore from browser")
  wait_plot()

  # Valores preservados após a reconstrução das linhas
  expect_equal(
    app$get_js(
      "document.querySelector('input[id^=\"measurements-weight_\"]').value"
    ),
    "7.8"
  )

  # Validação traduzida em inglês
  weight_ids <- unlist(app$get_js(
    "Array.from(document.querySelectorAll('input[id^=\"measurements-weight_\"]')).map(e => e.id)"
  ))
  expect_true(length(weight_ids) >= 1)
  do.call(app$set_inputs, c(stats::setNames(list(3500), weight_ids[[1]]),
                            list(wait_ = TRUE)))
  app$wait_for_idle(timeout = 30000)
  wait_text("#measurements-validation_messages", "grams")
  expect_match(text_of("#measurements-validation_messages"), "3.50 kg")
  expect_match(text_of("#measurements-validation_messages"),
               "Review before using these values")
  do.call(app$set_inputs, c(stats::setNames(list(7.8), weight_ids[[1]]),
                            list(wait_ = TRUE)))
  app$wait_for_idle(timeout = 30000)
  wait_text("#measurements-summary_table", "7.8 kg")

  # ---- Deutsch --------------------------------------------------------------
  set_language("de")
  wait_text("#step_title_1", "Basisprofil")
  expect_match(text_of("#disclaimer_ui"), "Wichtiger Hinweis")
  expect_match(text_of("#disclaimer_ui"), "Kinderarzt")
  expect_match(text_of("#guide_ui"), "Zu Hause genauer wiegen")
  expect_match(text_of("#footer_ui"), "offene WHO-Daten")
  wait_text("#measurements-summary_table", "7,8 kg")
  sum_de <- text_of("#measurements-summary_table")
  expect_match(sum_de, "Alter")
  expect_match(sum_de, "Gewicht")
  expect_match(sum_de, "6 Monate")
  expect_match(sum_de, "65,0 cm")
  expect_match(sum_de, "Keine Hinweise")
  expect_match(sum_de, "LMS-Methode, WHO 2006")
  expect_match(text_of("#plot-latest_summary"),
               "Letzte Messung \\(6M\\): Gewicht 7,8 kg")
  expect_match(text_of("#plot-download_plot"), "Grafik herunterladen \\(PNG\\)")
  expect_match(text_of("#draft-draft_panel"), "Entwurf auf Ihrem Ger\u00e4t")
  expect_match(text_of("body"), "Geburtsdatum")
  expect_equal(app$get_js("document.title"),
               "Tacrescendo | Wachstum von Kindern von 0 bis 5 Jahren")
  wait_plot()

  # Handlers dinâmicos continuam funcionando depois da troca de idioma
  app$click("draft-save_local", wait_ = TRUE)
  app$wait_for_idle(timeout = 30000)
  app$wait_for_js(
    "Boolean(window.localStorage.getItem('tacrescendo_draft_v1'))",
    timeout = 15000
  )
  stored <- app$get_js("window.localStorage.getItem('tacrescendo_draft_v1')")
  expect_match(stored, "\"app\":\"tacrescendo\"")

  png_file <- tempfile(fileext = ".png")
  on.exit(unlink(png_file), add = TRUE)
  got <- app$get_download("plot-download_plot", filename = png_file)
  expect_true(file.exists(got))
  expect_gt(file.info(got)$size, 20000)
  expect_equal(as.integer(readBin(got, "raw", 4)), c(0x89, 0x50, 0x4e, 0x47))

  # ---- Español / Italiano / Français --------------------------------------
  set_language("es")
  wait_text("#step_title_1", "Perfil b\u00e1sico")
  expect_match(text_of("#disclaimer_ui"), "Aviso importante")
  expect_equal(text_of("#step_title_3"), "Sus mediciones")
  wait_text("#measurements-summary_table", "6 meses")
  expect_match(text_of("#measurements-summary_table"), "7,8 kg")
  expect_match(text_of("#plot-latest_summary"),
               "\u00daltima medici\u00f3n \\(6m\\): Peso 7,8 kg")

  set_language("it")
  wait_text("#step_title_1", "Profilo di base")
  expect_match(text_of("#disclaimer_ui"), "Avviso importante")
  expect_equal(text_of("#step_title_3"), "Le tue misurazioni")
  wait_text("#measurements-summary_table", "6 mesi")
  expect_match(text_of("#measurements-summary_table"), "7,8 kg")
  expect_match(text_of("#plot-latest_summary"),
               "Ultima misurazione \\(6m\\): Peso 7,8 kg")

  set_language("fr")
  wait_text("#step_title_1", "Profil de base")
  expect_match(text_of("#disclaimer_ui"), "Avis important")
  expect_equal(text_of("#step_title_3"), "Vos mesures")
  wait_text("#measurements-summary_table", "6 mois")
  expect_match(text_of("#measurements-summary_table"), "7,8 kg")
  expect_match(text_of("#plot-latest_summary"),
               "Derni\u00e8re mesure \\(6m\\) : Poids 7,8 kg")

  wait_plot()
})
