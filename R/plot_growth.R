# plot_growth.R --------------------------------------------------------------
# Gráfico de crescimento com faixas de percentis da OMS, medições da criança
# e rótulos diretos. Determinístico e compatível com WebR/Shinylive.

.plot_palette <- list(
  central = "#CDE7DD",
  outer = "#F6D8A8",
  median = "#1F6F68",
  p3p97 = "#C98A3C",
  child = "#B7472A",
  child_label = "#8A2C1B",
  text = "#1F2937",
  muted = "#4B5563",
  grid = "#E5E7EB"
)

# Posiciona os rótulos dos pontos de forma determinística, evitando sobreposição
# entre rótulos e pontos. Usa estimativa de largura do texto em meses.
.place_point_labels <- function(pts, max_months, ylim, yspan) {
  n <- nrow(pts)
  if (n == 0) return(pts)
  widths <- pmax(nchar(pts$label) * 0.62 * 9 / 540 * max_months, 1.6)
  label_h <- 0.045 * yspan
  pad_x <- 0.35 * max_months / 60 + 0.2
  pad_y <- 0.028 * yspan

  boxes <- vector("list", n)
  label_x <- numeric(n)
  label_y <- numeric(n)
  label_hjust <- numeric(n)

  box_of <- function(lx, ly, hjust, w) {
    x0 <- if (hjust == 0) lx else if (hjust == 1) lx - w else lx - w / 2
    list(x0 = x0, x1 = x0 + w, y0 = ly - label_h / 2, y1 = ly + label_h / 2)
  }
  intersects <- function(a, b) {
    !(a$x1 < b$x0 || a$x0 > b$x1 || a$y1 < b$y0 || a$y0 > b$y1)
  }
  hits_any_point <- function(box) {
    any(
      pts$age_months > box$x0 - 0.25 & pts$age_months < box$x1 + 0.25 &
        pts$value > box$y0 - 0.015 * yspan & pts$value < box$y1 + 0.015 * yspan
    )
  }

  for (i in seq_len(n)) {
    x <- pts$age_months[i]
    y <- pts$value[i]
    w <- widths[i]
    candidates <- list(
      list(hjust = 0, lx = x + pad_x, ly = y + pad_y + label_h / 2),
      list(hjust = 1, lx = x - pad_x, ly = y + pad_y + label_h / 2),
      list(hjust = 0, lx = x + pad_x, ly = y - pad_y - label_h / 2),
      list(hjust = 1, lx = x - pad_x, ly = y - pad_y - label_h / 2),
      list(hjust = 0.5, lx = x, ly = y + pad_y + 1.3 * label_h),
      list(hjust = 0.5, lx = x, ly = y - pad_y - 1.3 * label_h),
      list(hjust = 0, lx = x + 0.55 * w, ly = y + 2.2 * label_h),
      list(hjust = 1, lx = x - 0.55 * w, ly = y + 2.2 * label_h),
      list(hjust = 0.5, lx = x, ly = y + pad_y + 2.8 * label_h),
      list(hjust = 0.5, lx = x, ly = y - pad_y - 2.8 * label_h)
    )
    chosen <- NULL
    for (cnd in candidates) {
      box <- box_of(cnd$lx, cnd$ly, cnd$hjust, w)
      if (box$x0 < 0.3 || box$x1 > max_months - 0.3) next
      if (box$y0 < ylim[[1]] + 0.004 * yspan || box$y1 > ylim[[2]] - 0.004 * yspan) next
      if (i > 1 && any(vapply(boxes[seq_len(i - 1)], intersects, logical(1), a = box))) next
      if (hits_any_point(box)) next
      chosen <- cnd
      break
    }
    if (is.null(chosen)) {
      ly <- min(ylim[[2]] - 0.06 * yspan, y + pad_y + 2.2 * label_h)
      lx <- min(max(x, w / 2 + 0.3), max_months - w / 2 - 0.3)
      chosen <- list(hjust = 0.5, lx = lx, ly = ly)
    }
    boxes[[i]] <- box_of(chosen$lx, chosen$ly, chosen$hjust, w)
    label_x[i] <- chosen$lx
    label_y[i] <- chosen$ly
    label_hjust[i] <- chosen$hjust
  }
  pts$label_x <- label_x
  pts$label_y <- label_y
  pts$hjust <- label_hjust
  pts
}

#' Prepara os dados exibidos no gráfico de crescimento
#'
#' @param lms_data Curvas da OMS (lista de [load_who_curves()] ou data.frame).
#' @param prepared Tabela retornada por [prepare_measurements()] (opcional).
#' @param sex `"boys"` ou `"girls"`.
#' @param metric `"weight"`, `"length_height"` ou `"bmi"`.
#' @param window Janela etária: `"0-2"` (0 a 24 meses) ou `"0-5"` (0 a 60 meses).
#' @param lang Código de idioma (padrão `"pt-BR"`).
#' @return Lista com `curves`, `points` e metadados do gráfico.
#' @export
growth_plot_data <- function(lms_data, prepared = NULL, sex, metric,
                             window = c("0-2", "0-5"), lang = "pt-BR") {
  window <- match.arg(window)
  metric <- match.arg(metric, c("weight", "length_height", "bmi"))
  sex <- match.arg(sex, c("boys", "girls"))
  curves <- curves_df(lms_data)
  max_days <- if (window == "0-2") 730 else 1856
  info <- metric_info(metric, lang)

  cur <- curves[curves$metric == metric & curves$sex == sex &
                  curves$age_days <= max_days, , drop = FALSE]
  cur <- cur[order(cur$age_days), , drop = FALSE]

  empty_points <- data.frame(
    id = character(0), age_days = numeric(0), age_months = numeric(0),
    value = numeric(0), label = character(0), age_short = character(0),
    date_label = character(0), stringsAsFactors = FALSE
  )
  pts <- empty_points
  if (!is.null(prepared) && nrow(prepared) > 0) {
    cols <- switch(metric,
      weight = c("weight_kg", "weight_valid"),
      length_height = c("height_cm", "height_valid"),
      bmi = c("bmi", "bmi_valid")
    )
    ok <- prepared[[cols[[2]]]] %in% TRUE &
      !is.na(prepared$age_days) & is.finite(suppressWarnings(as.numeric(prepared[[cols[[1]]]]))) &
      prepared$age_days >= 0 & prepared$age_days <= max_days
    if (any(ok)) {
      sub <- prepared[ok, , drop = FALSE]
      sub <- sub[order(sub$age_days), , drop = FALSE]
      value <- as.numeric(sub[[cols[[1]]]])
      unit <- info$unit
      label <- paste0(
        format_age_short(sub$age_days, lang), " \u2022 ",
        format_num_pt(value, 1, lang = lang),
        if (nzchar(unit)) paste0(" ", unit) else ""
      )
      date_label <- ifelse(
        is.na(sub$date), "",
        format_date_short(sub$date, lang)
      )
      pts <- data.frame(
        id = sub$id,
        age_days = sub$age_days,
        age_months = age_in_months(sub$age_days),
        value = value,
        label = label,
        age_short = sub$age_short,
        date_label = date_label,
        stringsAsFactors = FALSE
      )
    }
  }

  list(
    curves = cur,
    points = pts,
    metric = metric,
    sex = sex,
    window = window,
    max_days = max_days,
    max_months = if (window == "0-2") 24 else ceiling(max(cur$age_months, na.rm = TRUE)),
    lang = normalize_lang(lang),
    info = info
  )
}

#' Constrói o gráfico de crescimento (ggplot2)
#'
#' @inheritParams growth_plot_data
#' @param for_export Se `TRUE`, usa tipografia ligeiramente maior (exportação).
#' @return Objeto `ggplot`.
#' @export
build_growth_plot <- function(lms_data, prepared = NULL, sex, metric,
                              window = c("0-2", "0-5"), for_export = FALSE,
                              lang = "pt-BR") {
  pd <- growth_plot_data(lms_data, prepared, sex, metric, window, lang)
  cur <- pd$curves
  pts <- pd$points
  info <- pd$info
  pal <- .plot_palette
  lang <- pd$lang
  window_key <- gsub("-", "_", pd$window, fixed = TRUE)

  sex_label <- tr(paste0("common.", if (sex == "boys") "boy" else "girl"), lang)
  window_label <- tr(paste0("plot.window.", window_key), lang)
  title <- tr(paste0("plot.title.", metric), lang)
  subtitle <- paste(
    sex_label, "\u2022", window_label, "\u2022", tr("plot.reference", lang)
  )

  # ---- Limites do eixo Y incluindo as medições -----------------------------
  y_vals <- c(cur$P3, cur$P97, if (nrow(pts) > 0) pts$value)
  y_vals <- y_vals[is.finite(y_vals)]
  ylo <- min(y_vals)
  yhi <- max(y_vals)
  yspan <- max(yhi - ylo, 1e-6)
  ylim <- c(ylo - 0.10 * yspan, yhi + 0.12 * yspan)
  y_breaks <- pretty(ylim, n = 5)
  y_breaks <- y_breaks[y_breaks >= ylim[[1]] & y_breaks <= ylim[[2]]]

  # ---- Posicionamento inteligente dos rótulos ------------------------------
  if (nrow(pts) > 0) {
    pts <- .place_point_labels(pts, pd$max_months, ylim, yspan)
  }

  x_breaks <- if (pd$max_days <= 730) {
    seq(0, 24, by = 3)
  } else {
    seq(0, 60, by = 6)
  }

  p <- ggplot2::ggplot(cur, ggplot2::aes(x = age_months)) +
    ggplot2::geom_ribbon(
      ggplot2::aes(ymin = P3, ymax = P15, group = measure_type,
                   fill = "faixa_externa"),
      alpha = 0.55
    ) +
    ggplot2::geom_ribbon(
      ggplot2::aes(ymin = P15, ymax = P85, group = measure_type,
                   fill = "faixa_central"),
      alpha = 0.90
    ) +
    ggplot2::geom_ribbon(
      ggplot2::aes(ymin = P85, ymax = P97, group = measure_type,
                   fill = "faixa_externa"),
      alpha = 0.55
    ) +
    ggplot2::geom_line(
      ggplot2::aes(y = P50, group = measure_type, color = "mediana"),
      linewidth = 0.75
    ) +
    ggplot2::geom_line(
      ggplot2::aes(y = P3, group = measure_type), color = pal$p3p97,
      linewidth = 0.3, linetype = "dashed"
    ) +
    ggplot2::geom_line(
      ggplot2::aes(y = P97, group = measure_type), color = pal$p3p97,
      linewidth = 0.3, linetype = "dashed"
    )

  # Transição comprimento (deitado) -> altura (em pé) aos 24 meses
  if (pd$window == "0-5" && metric %in% c("length_height", "bmi")) {
    cutoff_months <- LENGTH_HEIGHT_CUTOFF_DAYS / DAYS_PER_MONTH
    p <- p +
      ggplot2::geom_vline(
        xintercept = cutoff_months, linetype = "dotted",
        color = "#6B7280", linewidth = 0.5
      ) +
      ggplot2::annotate(
        "text", x = cutoff_months + 0.7, y = ylim[[2]] - 0.02 * yspan,
        label = tr("plot.transition", lang),
        hjust = 0, vjust = 1, size = 2.9, color = pal$muted
      )
  }

  if (nrow(pts) > 0) {
    if (nrow(pts) >= 2) {
      p <- p + ggplot2::geom_line(
        data = pts,
        ggplot2::aes(x = age_months, y = value, group = 1, color = "medicoes"),
        linewidth = 0.85, na.rm = TRUE, inherit.aes = FALSE
      )
    }
    p <- p +
      ggplot2::geom_point(
        data = pts,
        ggplot2::aes(x = age_months, y = value, color = "medicoes"),
        size = 2.9, na.rm = TRUE, inherit.aes = FALSE
      ) +
      ggplot2::geom_label(
        data = pts,
        ggplot2::aes(x = label_x, y = label_y, label = label, hjust = hjust),
        size = 3, color = pal$child_label, fill = "white", alpha = 0.9,
        label.padding = grid::unit(0.12, "lines"),
        label.r = grid::unit(0.08, "lines"),
        linewidth = 0, show.legend = FALSE, na.rm = TRUE,
        inherit.aes = FALSE
      )
  }

  p +
    ggplot2::scale_fill_manual(
      name = NULL,
      breaks = c("faixa_central", "faixa_externa"),
      labels = c(tr("plot.legend.central", lang),
                 tr("plot.legend.outer", lang)),
      values = c(faixa_central = pal$central, faixa_externa = pal$outer)
    ) +
    ggplot2::scale_color_manual(
      name = NULL,
      breaks = c("mediana", "medicoes"),
      labels = c(tr("plot.legend.median", lang),
                 tr("plot.legend.measurements", lang)),
      values = c(mediana = pal$median, medicoes = pal$child)
    ) +
    ggplot2::scale_x_continuous(
      limits = c(0, pd$max_months),
      breaks = x_breaks,
      expand = ggplot2::expansion(mult = c(0.005, 0.01))
    ) +
    ggplot2::scale_y_continuous(
      limits = ylim,
      breaks = y_breaks,
      expand = c(0, 0)
    ) +
    ggplot2::labs(
      title = title,
      subtitle = subtitle,
      x = tr("plot.x_label", lang),
      y = info$axis_label,
      caption = paste0(
        tr("plot.caption.line1", lang), "\n",
        tr("plot.caption.line2", lang)
      )
    ) +
    ggplot2::guides(
      fill = ggplot2::guide_legend(order = 1, nrow = 1),
      color = ggplot2::guide_legend(order = 2, nrow = 1)
    ) +
    ggplot2::theme_minimal(base_size = if (for_export) 13 else 12) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(face = "bold", size = 16,
                                         color = pal$text),
      plot.subtitle = ggplot2::element_text(size = 10.5, color = pal$muted,
                                            margin = ggplot2::margin(b = 10)),
      plot.caption = ggplot2::element_text(size = 8.2, color = pal$muted,
                                           hjust = 0, lineheight = 1.15,
                                           margin = ggplot2::margin(t = 10)),
      plot.caption.position = "plot",
      axis.title = ggplot2::element_text(size = 11, color = "#374151"),
      axis.text = ggplot2::element_text(size = 9.5, color = pal$muted),
      panel.grid.minor = ggplot2::element_blank(),
      panel.grid.major = ggplot2::element_line(color = pal$grid,
                                               linewidth = 0.3),
      legend.position = "bottom",
      legend.box = "vertical",
      legend.text = ggplot2::element_text(size = 9, color = pal$muted),
      legend.key.height = grid::unit(0.8, "lines"),
      legend.margin = ggplot2::margin(0, 0, 0, 0),
      plot.background = ggplot2::element_rect(fill = "white", color = NA),
      plot.margin = ggplot2::margin(14, 16, 12, 14)
    )
}

#' Nome de arquivo sugerido para o PNG exportado
#'
#' @inheritParams growth_plot_data
#' @return Nome de arquivo sem diretório, com slugs no idioma escolhido.
#' @export
growth_plot_filename <- function(sex, metric, window = c("0-2", "0-5"),
                                 lang = "pt-BR") {
  window <- match.arg(window)
  metric <- match.arg(metric, c("weight", "length_height", "bmi"))
  sex <- match.arg(sex, c("boys", "girls"))
  lang <- normalize_lang(lang)
  slug <- tr(paste0("plot.filename.metric.", metric), lang)
  sex_slug <- tr(paste0("plot.filename.sex.", sex), lang)
  window_key <- gsub("-", "_", window, fixed = TRUE)
  win_slug <- tr(paste0("plot.filename.window.", window_key), lang)
  tr("plot.filename.template", lang, slug, sex_slug, win_slug)
}
