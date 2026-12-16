#!/usr/bin/env Rscript
# build_who_lms.R ------------------------------------------------------------
# Gera inst/extdata/who_curves_0_60m.rds a partir das planilhas públicas da
# OMS (WHO Child Growth Standards, 2006).
#
# Uso (na raiz do repositório):
#   Rscript data-raw/build_who_lms.R
#
# Variáveis de ambiente:
#   TACRESCENDO_UPDATE_CHECKSUMS=true  aceita e regrava novos checksums SHA-256
#                                      após revisão manual das novas planilhas.
#   TACRESCENDO_SOURCES=<arquivo>      caminho alternativo para sources.yml.
#
# O script:
#   1. baixa as 12 planilhas oficiais (LMS e percentis por sexo/indicador);
#   2. confere checksum SHA-256, esquema e intervalo de dias;
#   3. recalcula P3/P15/P50/P85/P97 via LMS e compara com a planilha oficial;
#   4. grava um RDS compacto com parâmetros LMS + percentis prontos.

script_dir <- function() {
  args <- commandArgs(trailingOnly = FALSE)
  file_arg <- grep("^--file=", args, value = TRUE)
  if (length(file_arg) > 0) {
    return(dirname(normalizePath(sub("^--file=", "", file_arg[[1]]))))
  }
  "data-raw"
}

root <- normalizePath(file.path(script_dir(), ".."), mustWork = TRUE)
if (!file.exists(file.path(root, "data-raw", "fetch_and_parse_who.R"))) {
  root <- normalizePath(getwd(), mustWork = TRUE)
}
source(file.path(root, "data-raw", "fetch_and_parse_who.R"))

sources_path <- Sys.getenv("TACRESCENDO_SOURCES", unset = "")
if (!nzchar(sources_path)) {
  sources_path <- file.path(root, "data-raw", "sources.yml")
}
update_checksums <- tolower(Sys.getenv("TACRESCENDO_UPDATE_CHECKSUMS", "false")) %in%
  c("1", "true", "yes")

src <- read_who_sources(sources_path)
out_path <- file.path(root, "inst", "extdata", "who_curves_0_60m.rds")
dir.create(dirname(out_path), showWarnings = FALSE, recursive = TRUE)

cache_dir <- Sys.getenv("TACRESCENDO_CACHE_DIR", unset = "")
if (!nzchar(cache_dir)) cache_dir <- tempfile("who-download-")
dir.create(cache_dir, showWarnings = FALSE, recursive = TRUE)
message("Cache de download: ", cache_dir)

checksums_changed <- FALSE
all_curves <- vector("list", length(src$datasets))
consistency <- list()

for (i in seq_along(src$datasets)) {
  ds <- src$datasets[[i]]
  message("== [", i, "/", length(src$datasets), "] ", ds$id, " (", ds$metric, " / ", ds$sex, ")")

  z_file <- download_who_file(ds$zscore$url, cache_dir,
                              expected_sha256 = ds$zscore$sha256,
                              label = paste0(ds$id, "_zscore"))
  if (isFALSE(z_file$checksum_ok)) {
    if (!update_checksums) {
      who_abort(
        "Checksum SHA-256 divergente para ", ds$id, " (zscore).\n",
        "  esperado: ", ds$zscore$sha256, "\n",
        "  obtido:   ", z_file$sha256, "\n",
        "Se a atualização da OMS foi revisada, rode novamente com ",
        "TACRESCENDO_UPDATE_CHECKSUMS=true."
      )
    }
    src$datasets[[i]]$zscore$sha256 <- z_file$sha256
    checksums_changed <- TRUE
    message("  checksum atualizado (zscore): ", z_file$sha256)
  }

  p_file <- download_who_file(ds$percentiles$url, cache_dir,
                              expected_sha256 = ds$percentiles$sha256,
                              label = paste0(ds$id, "_percentiles"))
  if (isFALSE(p_file$checksum_ok)) {
    if (!update_checksums) {
      who_abort(
        "Checksum SHA-256 divergente para ", ds$id, " (percentis).\n",
        "  esperado: ", ds$percentiles$sha256, "\n",
        "  obtido:   ", p_file$sha256, "\n",
        "Se a atualização da OMS foi revisada, rode novamente com ",
        "TACRESCENDO_UPDATE_CHECKSUMS=true."
      )
    }
    src$datasets[[i]]$percentiles$sha256 <- p_file$sha256
    checksums_changed <- TRUE
    message("  checksum atualizado (percentis): ", p_file$sha256)
  }

  lms <- parse_lms_workbook(z_file$path, ds$id)
  lms <- validate_lms_table(lms, ds$id, src)

  pct_official <- parse_percentile_workbook(p_file$path, ds$id)
  validate_percentile_order(pct_official, ds$id)
  consistency[[ds$id]] <- validate_percentile_consistency(lms, pct_official, ds$id)

  probs <- c(P3 = 0.03, P15 = 0.15, P50 = 0.50, P85 = 0.85, P97 = 0.97)
  curves <- data.frame(
    metric = ds$metric,
    sex = ds$sex,
    age_days = lms$age_days,
    age_months = round(lms$age_days / (365.25 / 12), 4),
    measure_type = if (ds$metric == "weight") {
      "weight"
    } else ifelse(lms$age_days < 731L, "length", "height"),
    L = lms$L,
    M = lms$M,
    S = lms$S,
    stringsAsFactors = FALSE
  )
  for (col in names(probs)) {
    curves[[col]] <- round(lms_value_for_percentile(lms$L, lms$M, lms$S, probs[[col]]), 4)
  }
  all_curves[[i]] <- curves
  message("  ok: ", nrow(curves), " dias; maior desvio vs. percentis oficiais = ",
          sprintf("%.4f", max(consistency[[ds$id]])))
}

curves <- do.call(rbind, all_curves)
rownames(curves) <- NULL
curves$metric <- factor(curves$metric, levels = c("weight", "length_height", "bmi"))
curves$sex <- factor(curves$sex, levels = c("boys", "girls"))
curves$measure_type <- factor(curves$measure_type,
                              levels = c("weight", "length", "height"))

# ---- Validações finais do conjunto consolidado -----------------------------
stopifnot(
  nrow(curves) == length(src$datasets) * (src$expected$rows_per_dataset %||% 1857L),
  !anyNA(curves),
  all(curves$M > 0), all(curves$S > 0)
)
validate_plausibility(curves, src)
for (key in split(curves, list(curves$metric, curves$sex), drop = TRUE)) {
  validate_percentile_order(key, paste(unique(key$metric), unique(key$sex)))
}
weight_keys <- unique(paste(curves$metric[curves$metric == "weight"],
                            curves$sex[curves$metric == "weight"]))
stopifnot(length(weight_keys) == 2)

who_curves <- list(
  meta = list(
    title = "WHO Child Growth Standards (2006) - parametros LMS e percentis (0-60 meses)",
    source = src$source,
    release_year = src$release_year,
    reference_url = src$reference_url,
    methods_url = src$methods_url,
    indicator_pages = src$indicator_pages,
    generated = format(Sys.Date()),
    age_days = c(0L, 1856L),
    length_height_cutoff_days = src$length_height_cutoff_days %||% 731L,
    days_per_month = src$expected$days_per_month %||% (365.25 / 12),
    percentiles = c(P3 = 0.03, P15 = 0.15, P50 = 0.50, P85 = 0.85, P97 = 0.97),
    zscore_limits = src$zscore_limits,
    max_abs_diff_vs_official_percentiles = consistency,
    note = paste(
      "Dia 0..730: comprimento deitado (length); dia 731..1856: altura em pe (height).",
      "Curvas de peso nao dependem de comprimento/altura."
    )
  ),
  curves = curves
)

saveRDS(who_curves, out_path, compress = "xz", version = 3)

if (checksums_changed) {
  yaml::write_yaml(src, sources_path)
  message("sources.yml atualizado com os novos checksums.")
}

message("RDS gravado em: ", out_path,
        " (", format(file.info(out_path)$size / 1024, digits = 5), " KB)")
