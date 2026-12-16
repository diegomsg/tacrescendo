# Testes de ponta a ponta com shinytest2 -------------------------------------
# Mapeiam os pontos essenciais do app: avisos, fluxo guiado, entrada reativa,
# validações, gráfico, download de PNG/CSV e persistência local.
# Os IDs refletem os módulos Shiny: profile-*, curve-*, measurements-*,
# draft-* e plot-*.

skip_app_if_no_browser <- function() {
  skip_on_cran()
  skip_if_not_installed("shinytest2")
  skip_if_not_installed("chromote")
  if (!nzchar(Sys.getenv("CHROMOTE_CHROME"))) {
    candidates <- c(
      Sys.which("chromium"), Sys.which("chromium-browser"),
      Sys.which("google-chrome"), Sys.which("google-chrome-stable")
    )
    candidates <- candidates[nzchar(candidates)]
    if (length(candidates) == 0) {
      skip("Nenhum navegador Chromium/Chrome disponível para shinytest2.")
    }
    Sys.setenv(CHROMOTE_CHROME = unname(candidates[[1]]))
  }
}

test_that("app tacrescendo: fluxo guiado, validação, gráfico e downloads", {
  skip_app_if_no_browser()
  app_dir <- find_app_root()

  app <- shinytest2::AppDriver$new(
    app_dir = app_dir, name = "tacrescendo-fluxo",
    load_timeout = 90000, timeout = 30000
  )
  withr::defer(app$stop(), teardown_env())

  row_count <- function() {
    app$get_js(
      "document.querySelectorAll('#measurements-measurement_rows .tcr-measure-row').length"
    )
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
  wait_text <- function(selector, pattern, timeout = 20000) {
    js <- sprintf(
      "document.querySelector('%s') && document.querySelector('%s').innerText.includes(%s)",
      selector, selector, jsonlite::toJSON(pattern, auto_unbox = TRUE)
    )
    app$wait_for_js(js, timeout = timeout)
  }

  # ---- 1. Estado inicial: avisos permanentes e curva de referência ---------
  body_text <- app$get_text("body")
  expect_match(body_text, "pediatra")
  expect_match(body_text, "visão geral de acompanhamento")
  expect_match(body_text, "Perímetro encefálico não incluído")
  expect_match(body_text, "fita inextensível")
  expect_match(body_text, "Peso \\(kg\\)")
  expect_match(body_text, "Pesando em casa com mais precisão")
  expect_match(body_text, "Comprimento até 2 anos")
  expect_match(body_text, "Altura a partir de 2 anos")
  expect_equal(row_count(), 1)
  expect_null(app$get_value(input = "profile-dob"))
  wait_plot()
  expect_match(app$get_text("#plot-latest_summary"), "Ainda não há medição")

  # ---- 2. Perfil e primeira medição (modo idade, sem data de nascimento) ---
  app$set_inputs(
    "profile-sex" = "girls", "profile-no_dob" = TRUE,
    "curve-metric" = "weight", "curve-window" = "0-2",
    wait_ = TRUE
  )
  app$wait_for_idle(timeout = 30000)
  expect_false(app$get_js("document.body.classList.contains('tcr-use-dates')"))

  app$set_inputs(
    "measurements-age_r1" = 6, "measurements-age_unit_r1" = "months",
    "measurements-weight_r1" = 7.8, "measurements-height_r1" = 65,
    wait_ = TRUE
  )
  app$wait_for_idle(timeout = 30000)
  wait_text("#measurements-summary_table", "7,8 kg")
  summary_text <- app$get_text("#measurements-summary_table")
  expect_match(summary_text, "6 meses")
  expect_match(summary_text, "65,0 cm")
  expect_match(summary_text, "18,5 kg/m")  # IMC = 7.8 / 0.65^2
  expect_match(summary_text, "Sem alertas")
  latest <- app$get_text("#plot-latest_summary")
  expect_match(latest, "Última medição \\(6m\\): Peso 7,8 kg")
  expect_match(latest, "percentil ~P")
  expect_match(latest, "Dentro da faixa de referência")
  wait_plot()

  # ---- 3. Segunda medição e gráfico com dois pontos ------------------------
  app$click("measurements-add_row", wait_ = TRUE)
  app$wait_for_idle(timeout = 30000)
  expect_equal(row_count(), 2)
  app$set_inputs(
    "measurements-age_r2" = 12, "measurements-age_unit_r2" = "months",
    "measurements-weight_r2" = 9.2, "measurements-height_r2" = 72,
    wait_ = TRUE
  )
  app$wait_for_idle(timeout = 30000)
  wait_text("#measurements-summary_table", "9,2 kg")
  expect_match(app$get_text("#measurements-summary_table"), "1 ano")
  expect_match(app$get_text("#plot-latest_summary"), "Última medição \\(12m\\)")
  wait_plot()

  # ---- 4. Validações visuais (unidade, negativo, idade, estatura) ----------
  app$set_inputs("measurements-weight_r1" = 3500, wait_ = TRUE)
  app$wait_for_idle(timeout = 30000)
  wait_text("#measurements-validation_messages", "gramas")
  msg <- app$get_text("#measurements-validation_messages")
  expect_match(msg, "3,50 kg")
  expect_match(msg, "Revisar")
  expect_match(app$get_text("#measurements-summary_table"), "Vale conferir|Revisar")

  app$set_inputs("measurements-weight_r1" = -3, wait_ = TRUE)
  app$wait_for_idle(timeout = 30000)
  wait_text("#measurements-validation_messages", "maior que zero")

  app$set_inputs(
    "measurements-weight_r1" = 7.8, "measurements-height_r1" = 0.65,
    wait_ = TRUE
  )
  app$wait_for_idle(timeout = 30000)
  wait_text("#measurements-validation_messages", "metros")
  expect_match(app$get_text("#measurements-validation_messages"), "65,0 cm")

  app$set_inputs("measurements-height_r1" = 65, wait_ = TRUE)
  app$wait_for_idle(timeout = 30000)
  wait_text("#measurements-summary_table", "7,8 kg")

  app$set_inputs("measurements-age_r2" = 61, wait_ = TRUE)
  app$wait_for_idle(timeout = 30000)
  wait_text("#measurements-validation_messages", "60 meses")

  app$set_inputs(
    "measurements-age_r2" = 12, "measurements-height_r2" = 60,
    wait_ = TRUE
  )
  app$wait_for_idle(timeout = 30000)
  wait_text("#measurements-validation_messages", "menor que a medição anterior")
  expect_match(
    app$get_text("#measurements-validation_messages"), "nada foi apagado"
  )

  app$set_inputs("measurements-height_r2" = 72, wait_ = TRUE)
  app$wait_for_idle(timeout = 30000)
  wait_text("#measurements-summary_table", "9,2 kg")

  # ---- 5. Métrica IMC e janela 0-5 -----------------------------------------
  app$set_inputs("curve-metric" = "bmi", "curve-window" = "0-5", wait_ = TRUE)
  app$wait_for_idle(timeout = 30000)
  expect_match(app$get_text("#plot-latest_summary"), "IMC")
  expect_match(app$get_text("#plot-latest_summary"), "kg/m")
  expect_match(app$get_text("#curve-curve_note_ui"), "comprimento/altura")
  wait_plot()

  # ---- 6. Download do PNG em alta resolução com rodapé clínico -------------
  png_file <- tempfile(fileext = ".png")
  on.exit(unlink(png_file), add = TRUE)
  got <- app$get_download("plot-download_plot", filename = png_file)
  expect_true(file.exists(got))
  expect_gt(file.info(got)$size, 20000)
  raw <- readBin(got, "raw", n = 24)
  expect_equal(as.integer(raw[1:4]), c(0x89, 0x50, 0x4e, 0x47))
  width <- sum(as.integer(raw[17:20]) * 256^(3:0))
  height <- sum(as.integer(raw[21:24]) * 256^(3:0))
  expect_gt(width, 1000)
  expect_gt(height, 700)

  # ---- 7. Modo datas: data de nascimento + data da medição ---------------
  app$set_inputs(
    "curve-metric" = "weight", "curve-window" = "0-2",
    "profile-no_dob" = FALSE, "profile-dob" = "2023-09-01",
    wait_ = TRUE
  )
  app$wait_for_idle(timeout = 30000)
  wait_text("#measurements-table_mode_help", "data de cada medição")
  expect_true(app$get_js("document.body.classList.contains('tcr-use-dates')"))
  app$set_inputs(
    "measurements-date_r1" = "2024-03-01",
    "measurements-date_r2" = "2024-09-01",
    wait_ = TRUE
  )
  app$wait_for_idle(timeout = 30000)
  wait_text("#measurements-summary_table", "6 meses")
  summary_date <- app$get_text("#measurements-summary_table")
  expect_match(summary_date, "01/03/2024")
  expect_match(summary_date, "01/09/2024")
  expect_match(summary_date, "7,8 kg")  # peso preservado na troca de modo
  expect_match(app$get_text("#plot-latest_summary"), "Última medição \\(12m\\)")

  # ---- 8. Rascunho CSV: baixar no modo datas e reimportar ----------------
  csv_file <- tempfile(fileext = ".csv")
  on.exit(unlink(csv_file), add = TRUE)
  got_csv <- app$get_download("draft-download_draft", filename = csv_file)
  expect_true(file.exists(got_csv))
  draft <- utils::read.csv(got_csv, stringsAsFactors = FALSE,
                           colClasses = "character")
  expect_equal(nrow(draft), 2)
  expect_equal(draft$sex[1], "girls")
  expect_equal(draft$metric[1], "weight")
  expect_equal(draft$dob[1], "2023-09-01")
  expect_equal(draft$date, c("2024-03-01", "2024-09-01"))
  expect_equal(as.numeric(draft$weight_kg), c(7.8, 9.2))

  # Volta ao modo idade (valores preservados) e reimporta o CSV de datas
  app$set_inputs("profile-no_dob" = TRUE, wait_ = TRUE)
  app$wait_for_idle(timeout = 30000)
  expect_false(app$get_js("document.body.classList.contains('tcr-use-dates')"))
  wait_text("#measurements-summary_table", "6 meses")

  app$upload_file("draft-draft_upload" = got_csv)
  app$wait_for_idle(timeout = 30000)
  wait_text("#measurements-summary_table", "01/03/2024")
  expect_equal(row_count(), 2)
  expect_match(app$get_text("#measurements-summary_table"), "7,8 kg")
  expect_true(app$get_js("document.body.classList.contains('tcr-use-dates')"))

  # ---- 9. Rascunho no navegador (localStorage) ----------------------------
  app$click("draft-save_local", wait_ = TRUE)
  app$wait_for_idle(timeout = 30000)
  app$wait_for_js(
    "Boolean(window.localStorage.getItem('tacrescendo_draft_v1'))",
    timeout = 15000
  )
  stored <- app$get_js("window.localStorage.getItem('tacrescendo_draft_v1')")
  expect_match(stored, "\"app\":\"tacrescendo\"")
  expect_match(stored, "2024-03-01")

  weight_ids <- app$get_js(
    "Array.from(document.querySelectorAll('input[id^=\"measurements-weight_\"]')).map(e => e.id)"
  )
  weight_ids <- unlist(weight_ids)
  expect_true(length(weight_ids) >= 2)
  do.call(app$set_inputs, c(stats::setNames(list(6.5), weight_ids[[1]]),
                            list(wait_ = TRUE)))
  app$wait_for_idle(timeout = 30000)
  wait_text("#measurements-summary_table", "6,5 kg")

  app$click("draft-load_local", wait_ = TRUE)
  app$wait_for_idle(timeout = 30000)
  wait_text("#measurements-summary_table", "7,8 kg")
  expect_true(app$get_js("document.body.classList.contains('tcr-use-dates')"))

  # ---- 10. CSV no modo idade (sem data de nascimento) ---------------------
  age_csv <- tempfile(fileext = ".csv")
  on.exit(unlink(age_csv), add = TRUE)
  writeLines(c(
    "sex,no_dob,dob,metric,window,row_order,date,age_value,age_unit,weight_kg,height_cm",
    "boys,1,,length_height,0-2,1,,6,months,7.9,66",
    "boys,1,,length_height,0-2,2,,12,months,9.4,74"
  ), age_csv, useBytes = TRUE)
  app$upload_file("draft-draft_upload" = age_csv)
  app$wait_for_idle(timeout = 30000)
  wait_text("#measurements-summary_table", "66,0 cm")
  age_summary <- app$get_text("#measurements-summary_table")
  expect_match(age_summary, "6 meses")
  expect_match(age_summary, "74,0 cm")
  expect_equal(row_count(), 2)
  expect_match(
    app$get_text("#plot-latest_summary"), "Comprimento/Altura 74,0 cm"
  )
  wait_plot()

  # ---- 11. Remover linha dinamicamente ------------------------------------
  app$run_js(
    "document.querySelectorAll('#measurements-measurement_rows .tcr-remove-btn')[1].click();"
  )
  app$wait_for_idle(timeout = 30000)
  app$wait_for_js(
    "document.querySelectorAll('#measurements-measurement_rows .tcr-measure-row').length === 1",
    timeout = 15000
  )
  expect_equal(row_count(), 1)
  expect_false(grepl("74,0 cm",
                     app$get_text("#measurements-summary_table"), fixed = TRUE))
})
