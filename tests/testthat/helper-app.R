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
