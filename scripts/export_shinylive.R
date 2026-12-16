#!/usr/bin/env Rscript
# export_shinylive.R ---------------------------------------------------------
# Gera o site estático do Tacrescendo com Shinylive/WebR.
#
# Uso (na raiz do repositório):
#   Rscript scripts/export_shinylive.R [destdir]
#
# Por que um diretório temporário de staging?
#   `shinylive::export()` empacota TODOS os arquivos do appdir e usa
#   `renv::dependencies()` para descobrir pacotes. Se apontássemos para a raiz
#   do repositório, os testes (shinytest2/testthat), data-raw (readxl, yaml) e
#   scripts seriam incluídos no bundle WebAssembly, aumentando o download e
#   adicionando dependências que o app não usa no navegador. O staging copia
#   apenas o necessário para executar o app: app.R, R/ e inst/extdata/.
#
# Saída: docs/ (HTML + WebAssembly + service worker), pronta para GitHub Pages.

options(timeout = max(1800, getOption("timeout")))

args <- commandArgs(trailingOnly = TRUE)
root <- normalizePath(getwd(), mustWork = TRUE)

if (!file.exists(file.path(root, "app.R"))) {
  stop("Rode este script a partir da raiz do repositório (app.R não encontrado).",
       call. = FALSE)
}
if (!requireNamespace("shinylive", quietly = TRUE)) {
  stop("Instale o pacote 'shinylive': install.packages('shinylive')",
       call. = FALSE)
}

destdir <- if (length(args) >= 1 && nzchar(args[[1]])) {
  args[[1]]
} else {
  file.path(root, "docs")
}
destdir <- normalizePath(destdir, mustWork = FALSE)

# Exportação determinística: remove o destino anterior
if (dir.exists(destdir)) unlink(destdir, recursive = TRUE)

staging <- tempfile("tacrescendo-shinylive-")
dir.create(staging, recursive = TRUE)
on.exit(unlink(staging, recursive = TRUE), add = TRUE)

# Arquivos estritamente necessários ao app em execução no navegador
file.copy(file.path(root, "app.R"), file.path(staging, "app.R"), overwrite = TRUE)

dir.create(file.path(staging, "R"))
r_files <- list.files(file.path(root, "R"), pattern = "\\.R$", full.names = TRUE)
if (length(r_files) == 0) stop("Nenhum arquivo R encontrado em R/.", call. = FALSE)
file.copy(r_files, file.path(staging, "R"), overwrite = TRUE)

curves <- file.path(root, "inst", "extdata", "who_curves_0_60m.rds")
if (!file.exists(curves)) {
  stop("inst/extdata/who_curves_0_60m.rds ausente. ",
       "Rode data-raw/build_who_lms.R antes de exportar.", call. = FALSE)
}
# Copia inst/extdata (curvas) e inst/translations (dicionários de idioma)
for (sub in c("extdata", "translations")) {
  src_dir <- file.path(root, "inst", sub)
  if (!dir.exists(src_dir)) {
    stop("Diret\u00f3rio inst/", sub, " ausente.", call. = FALSE)
  }
  dir.create(file.path(staging, "inst", sub), recursive = TRUE,
             showWarnings = FALSE)
  file.copy(
    list.files(src_dir, full.names = TRUE),
    file.path(staging, "inst", sub),
    overwrite = TRUE
  )
}

message("Exportando Shinylive de ", staging, " para ", destdir, " ...")
shinylive::export(staging, destdir)

# GitHub Pages: evita processamento Jekyll
file.create(file.path(destdir, ".nojekyll"))

total_bytes <- sum(file.info(list.files(destdir, recursive = TRUE,
                                         full.names = TRUE,
                                         all.files = TRUE))$size, na.rm = TRUE)
message(sprintf(
  "Exportação concluída: %s (%.1f MB). Sirva localmente com:\n  httpuv::runStaticServer(\"%s\")",
  destdir, total_bytes / 1024^2, destdir
))
