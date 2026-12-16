# Helpers compartilhados pelos testes ---------------------------------------

who_test_data <- local({
  cache <- NULL
  function() {
    if (is.null(cache)) cache <<- load_who_curves()
    cache
  }
})

find_app_root <- function(start = getwd()) {
  dir <- normalizePath(start, mustWork = TRUE)
  for (i in seq_len(8)) {
    if (file.exists(file.path(dir, "app.R"))) return(dir)
    parent <- dirname(dir)
    if (identical(parent, dir)) break
    dir <- parent
  }
  stop("Raiz do app (app.R) não encontrada a partir de ", start)
}

# Data fixa para testes de coerência temporal
test_today <- as.Date("2025-06-15")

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

