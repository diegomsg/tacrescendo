# ui_content.R ---------------------------------------------------------------
# Textos educativos, dicas de medição doméstica, avisos, componentes e opções
# de interface. Todo o conteúdo textual passa por [tr()] e aceita `lang`.
# Conteúdo educativo licenciado em CC BY 4.0 (código em MIT).

#' Opções de sexo para a curva de referência
#' @param lang Código de idioma (padrão `"pt-BR"`).
#' @return Vetor nomeado para `radioButtons`/`selectInput`.
#' @export
sex_choices <- function(lang = "pt-BR") {
  stats::setNames(
    c("boys", "girls"),
    c(tr("common.boy", lang), tr("common.girl", lang))
  )
}

#' Opções de métrica acompanhada
#' @param lang Código de idioma (padrão `"pt-BR"`).
#' @return Vetor nomeado.
#' @export
metric_choices <- function(lang = "pt-BR") {
  stats::setNames(
    c("weight", "length_height", "bmi"),
    c(
      tr("metric.choice.weight", lang),
      tr("metric.choice.length_height", lang),
      tr("metric.choice.bmi", lang)
    )
  )
}

#' Opções de janela etária do gráfico
#' @param lang Código de idioma (padrão `"pt-BR"`).
#' @return Vetor nomeado.
#' @export
window_choices <- function(lang = "pt-BR") {
  stats::setNames(
    c("0-2", "0-5"),
    c(tr("window.0_2", lang), tr("window.0_5", lang))
  )
}

#' Opções de unidade de idade
#' @param lang Código de idioma (padrão `"pt-BR"`).
#' @return Vetor nomeado.
#' @export
age_unit_choices <- function(lang = "pt-BR") {
  stats::setNames(
    c("days", "months", "years"),
    c(
      tr("age_unit.days", lang),
      tr("age_unit.months", lang),
      tr("age_unit.years", lang)
    )
  )
}

#' Aviso permanente de interpretação pediátrica
#' @param lang Código de idioma (padrão `"pt-BR"`).
#' @return Elemento HTML.
#' @export
disclaimer_ui <- function(lang = "pt-BR") {
  htmltools::tags$div(
    class = "tcr-disclaimer",
    role = "note",
    htmltools::tags$strong(tr("disclaimer.label", lang)),
    tr("disclaimer.text", lang),
    htmltools::tags$strong(tr("disclaimer.highlight", lang)),
    tr("disclaimer.tail", lang)
  )
}

#' Nota explicativa sobre a exclusão do perímetro encefálico
#' @param lang Código de idioma (padrão `"pt-BR"`).
#' @return Elemento HTML.
#' @export
dbe_note_ui <- function(lang = "pt-BR") {
  htmltools::tags$div(
    class = "tcr-note tcr-note-dbe",
    htmltools::tags$h6(tr("dbe.title", lang)),
    htmltools::tags$p(tr("dbe.text", lang))
  )
}

#' Texto de apoio para a métrica escolhida
#' @param metric `"weight"`, `"length_height"` ou `"bmi"`.
#' @param lang Código de idioma (padrão `"pt-BR"`).
#' @return Texto no idioma escolhido.
#' @export
metric_help <- function(metric, lang = "pt-BR") {
  switch(metric,
    weight = tr("metric_help.weight", lang),
    length_height = tr("metric_help.length_height", lang),
    bmi = tr("metric_help.bmi", lang),
    ""
  )
}

#' Explicação sobre percentis e escore-Z
#' @param lang Código de idioma (padrão `"pt-BR"`).
#' @return Texto no idioma escolhido.
#' @export
percentile_help_text <- function(lang = "pt-BR") {
  tr("percentile_help", lang)
}

#' Dica sobre a transição de comprimento para altura aos 24 meses
#' @param lang Código de idioma (padrão `"pt-BR"`).
#' @return Texto no idioma escolhido.
#' @export
transition_help_text <- function(lang = "pt-BR") {
  tr("transition_help", lang)
}

#' Guia doméstico de medição (painel recolhível)
#' @param lang Código de idioma (padrão `"pt-BR"`).
#' @return Elemento HTML (`bslib::accordion`).
#' @export
measurement_guide_ui <- function(lang = "pt-BR") {
  items <- function(prefix, n) {
    lapply(seq_len(n), function(i) {
      htmltools::tags$li(tr(paste0(prefix, ".item", i), lang))
    })
  }
  bslib::accordion(
    id = "measure_guide",
    open = FALSE,
    multiple = TRUE,
    bslib::accordion_panel(
      title = tr("guide.weight.title", lang),
      htmltools::tags$ul(items("guide.weight", 5))
    ),
    bslib::accordion_panel(
      title = tr("guide.length.title", lang),
      htmltools::tags$ul(items("guide.length", 4))
    ),
    bslib::accordion_panel(
      title = tr("guide.height.title", lang),
      htmltools::tags$ul(items("guide.height", 4))
    ),
    bslib::accordion_panel(
      title = tr("guide.percentiles.title", lang),
      htmltools::tags$p(percentile_help_text(lang)),
      htmltools::tags$p(transition_help_text(lang))
    ),
    bslib::accordion_panel(
      title = tr("guide.dbe.title", lang),
      htmltools::tags$p(tr("guide.dbe.text", lang))
    ),
    bslib::accordion_panel(
      title = tr("guide.privacy.title", lang),
      htmltools::tags$p(tr("guide.privacy.text", lang))
    )
  )
}

#' Cartão de uma etapa do fluxo guiado
#'
#' @param number Número exibido no círculo da etapa.
#' @param title Título da etapa.
#' @param ... Conteúdo do cartão (tags ou módulos de UI).
#' @param title_id Identificador opcional do `<span>` do título (para
#'   atualização dinâmica quando o idioma muda).
#' @return Elemento HTML.
#' @noRd
card_step <- function(number, title, ..., title_id = NULL) {
  title_tag <- if (is.null(title_id)) {
    title
  } else {
    htmltools::tags$span(id = title_id, title)
  }
  htmltools::tags$div(
    class = "tcr-card",
    htmltools::tags$h2(
      class = "tcr-step-title",
      htmltools::tags$span(class = "tcr-step-num", as.character(number)),
      title_tag
    ),
    ...
  )
}

#' Campo de data nativo (input type=date) com binding Shiny próprio
#'
#' Usado no lugar de `shiny::dateInput()` porque o binding padrão envia a data
#' de hoje mesmo quando nenhuma data foi informada, o que atrapalharia o modo
#' "sem data de nascimento". O binding `tacrescendo.nativeDate` (em
#' `js_handlers()`) envia `null` para o campo vazio.
#'
#' @param id Identificador do input (já com namespace, quando em módulo).
#' @param label Rótulo exibido.
#' @param value Data inicial (`Date`, "YYYY-MM-DD" ou `NULL`).
#' @param label_id Identificador opcional do `<label>` (para tradução dinâmica).
#' @return Elemento HTML.
#' @noRd
date_native_input <- function(id, label, value = NULL, label_id = NULL) {
  if (inherits(value, "Date")) {
    value <- if (length(value) == 1 && is.na(value)) NULL else format(value, "%Y-%m-%d")
  }
  if (!is.null(value) &&
      (length(value) == 0 || is.na(value) || !nzchar(as.character(value)))) {
    value <- NULL
  }
  attrs <- list(
    type = "date", id = id,
    class = "form-control tcr-date-native"
  )
  if (!is.null(value)) attrs$value <- as.character(value)
  label_attrs <- list(`for` = id, class = "control-label")
  if (!is.null(label_id)) label_attrs$id <- label_id
  htmltools::tags$div(
    class = "form-group shiny-input-container",
    do.call(htmltools::tags$label, c(label_attrs, list(label))),
    do.call(htmltools::tags$input, attrs)
  )
}

#' Rodapé do app
#' @param lang Código de idioma (padrão `"pt-BR"`).
#' @return Elemento HTML.
#' @noRd
app_footer <- function(lang = "pt-BR") {
  htmltools::tags$div(
    class = "tcr-footer",
    tr("app.footer_line1", lang),
    htmltools::tags$br(),
    tr("app.footer_line2", lang)
  )
}

#' Scripts JS do app (binding de data nativa e handlers de mensagens)
#'
#' @return Elemento `<script>`.
#' @noRd
js_handlers <- function() {
  htmltools::tags$script(htmltools::HTML("
    (function() {
      function registerTcrNativeDate() {
        if (!window.Shiny || !Shiny.inputBindings || window.__tcrNativeDate) return;
        window.__tcrNativeDate = true;
        function NativeDateBinding() {}
        NativeDateBinding.prototype = new Shiny.InputBinding();
        NativeDateBinding.prototype.find = function(scope) {
          return $(scope).find('input[type=\"date\"].tcr-date-native');
        };
        NativeDateBinding.prototype.getId = function(el) { return el.id; };
        NativeDateBinding.prototype.getValue = function(el) {
          return el.value ? el.value : null;
        };
        NativeDateBinding.prototype.setValue = function(el, value) {
          el.value = value || '';
        };
        NativeDateBinding.prototype.subscribe = function(el, callback) {
          $(el).on('change.tcrDate input.tcrDate', function() { callback(); });
        };
        NativeDateBinding.prototype.unsubscribe = function(el) {
          $(el).off('.tcrDate');
        };
        NativeDateBinding.prototype.receiveMessage = function(el, data) {
          if (data && Object.prototype.hasOwnProperty.call(data, 'value')) {
            el.value = data.value || '';
          }
        };
        Shiny.inputBindings.register(new NativeDateBinding(), 'tacrescendo.nativeDate');
      }
      if (window.Shiny && Shiny.inputBindings) {
        registerTcrNativeDate();
      }
      document.addEventListener('DOMContentLoaded', registerTcrNativeDate);
      document.addEventListener('shiny:sessioninitialized', registerTcrNativeDate);
    })();
    Shiny.addCustomMessageHandler('tcr_mode', function(msg) {
      document.body.classList.toggle('tcr-use-dates', !!(msg && msg.use_dates));
    });
    Shiny.addCustomMessageHandler('tcr_set_dob', function(msg) {
      var el = document.getElementById(msg && msg.id ? msg.id : 'dob');
      if (!el) return;
      el.value = (msg && msg.value) ? msg.value : '';
      el.dispatchEvent(new Event('change', {bubbles: true}));
    });
    Shiny.addCustomMessageHandler('tcr_set_text', function(msg) {
      if (msg && msg.title) { document.title = msg.title; }
      var items = (msg && msg.items) ? msg.items : [];
      items.forEach(function(it) {
        var el = document.getElementById(it.id);
        if (el) { el.textContent = it.text; }
      });
    });
    Shiny.addCustomMessageHandler('tcr_translate_rows', function(msg) {
      var labels = (msg && msg.labels) || {};
      var titles = (msg && msg.titles) || {};
      var units = (msg && msg.units) || {};
      document.querySelectorAll('.tcr-measure-row').forEach(function(row) {
        var map = {
          '.tcr-date-field': [labels.date, titles.date],
          '.tcr-field-age': [labels.age, titles.age],
          '.tcr-field-unit': [labels.unit, titles.unit],
          '.tcr-field-weight': [labels.weight, titles.weight],
          '.tcr-field-height': [labels.height, titles.height]
        };
        Object.keys(map).forEach(function(sel) {
          var box = row.querySelector(sel);
          if (!box) return;
          var lab = box.querySelector('label');
          if (lab && map[sel][0]) lab.textContent = map[sel][0];
          if (map[sel][1]) box.setAttribute('title', map[sel][1]);
        });
        var select = row.querySelector('.tcr-field-unit select');
        if (select) {
          Array.from(select.options).forEach(function(opt) {
            if (units[opt.value]) opt.textContent = units[opt.value];
          });
        }
        var btn = row.querySelector('.tcr-remove-btn');
        if (btn && labels.remove) btn.textContent = labels.remove;
      });
    });
    Shiny.addCustomMessageHandler('tcr_save_local', function(msg) {
      var target = (msg && msg.input_id) ? msg.input_id : 'local_saved';
      try {
        window.localStorage.setItem('tacrescendo_draft_v1', msg.json);
        Shiny.setInputValue(target, Date.now(), {priority: 'event'});
      } catch (err) {
        Shiny.setInputValue(target, -1, {priority: 'event'});
      }
    });
  "))
}

#' Folha de estilo do app
#'
#' CSS leve e sem dependências externas, com atenção a telas pequenas.
#' @return Elemento `<style>`.
#' @export
app_css <- function() {
  htmltools::tags$style(htmltools::HTML("
    :root {
      --tcr-primary: #1f6f68;
      --tcr-primary-dark: #15564f;
      --tcr-accent: #b7472a;
      --tcr-bg: #f6f8f7;
      --tcr-card: #ffffff;
      --tcr-border: #dfe7e5;
      --tcr-text: #1f2937;
      --tcr-muted: #4b5563;
    }
    body {
      background: var(--tcr-bg);
      color: var(--tcr-text);
    }
    .tcr-shell { max-width: 1180px; margin: 0 auto; padding: 18px 14px 40px; }
    .tcr-header { display: flex; align-items: center; gap: 10px; flex-wrap: wrap; margin-bottom: 12px; }
    .tcr-header h1 { font-size: 1.9rem; font-weight: 700; margin: 0; color: var(--tcr-primary-dark); letter-spacing: -0.02em; }
    .tcr-header .tcr-tag { color: var(--tcr-muted); font-size: 0.95rem; }
    .tcr-lang-wrap { margin-left: auto; min-width: 180px; }
    .tcr-lang-wrap .form-group { margin-bottom: 0; }
    .tcr-lang-wrap select.form-control {
      padding: 4px 8px; font-size: 0.85rem; height: auto; border-radius: 8px;
      border: 1px solid var(--tcr-border); background: #fff; color: var(--tcr-text);
    }
    .tcr-disclaimer {
      background: #fff7e6; border: 1px solid #f0c36d; border-left: 5px solid #d99a2b;
      border-radius: 10px; padding: 12px 14px; margin-bottom: 16px;
      font-size: 0.94rem; line-height: 1.45; color: #4a3a17;
    }
    .tcr-card {
      background: var(--tcr-card); border: 1px solid var(--tcr-border);
      border-radius: 14px; padding: 16px 18px; margin-bottom: 16px;
      box-shadow: 0 1px 2px rgba(16, 24, 40, 0.04);
    }
    .tcr-step-title { display: flex; align-items: center; gap: 8px; font-size: 1.08rem; font-weight: 700; margin: 0 0 10px; color: var(--tcr-primary-dark); }
    .tcr-step-num {
      display: inline-flex; align-items: center; justify-content: center;
      width: 26px; height: 26px; border-radius: 50%;
      background: var(--tcr-primary); color: #fff; font-size: 0.82rem; font-weight: 700;
    }
    .tcr-help { color: var(--tcr-muted); font-size: 0.88rem; line-height: 1.45; margin: 4px 0 10px; }
    .tcr-note {
      border-radius: 10px; padding: 12px 14px; margin: 10px 0;
      font-size: 0.9rem; line-height: 1.45;
    }
    .tcr-note h6 { font-weight: 700; margin: 0 0 4px; font-size: 0.94rem; }
    .tcr-note p { margin: 0; }
    .tcr-note-dbe { background: #eef4fb; border: 1px solid #c8dbf2; color: #243b53; }
    .tcr-note-info { background: #eef6f4; border: 1px solid #cfe6e1; color: #1c453f; }
    .tcr-measure-row {
      border: 1px solid var(--tcr-border); border-radius: 10px;
      padding: 10px 10px 4px; margin-bottom: 10px; background: #fbfcfc;
    }
    .tcr-row-fields {
      display: flex; flex-wrap: wrap; gap: 10px; align-items: flex-end;
    }
    .tcr-field { flex: 1 1 130px; min-width: 110px; }
    .tcr-field-narrow { flex: 0 1 110px; }
    .tcr-field-btn { flex: 0 0 auto; min-width: 0; }
    .tcr-field .form-group { margin-bottom: 6px; }
    .tcr-field label { font-size: 0.82rem; font-weight: 600; color: var(--tcr-muted); margin-bottom: 2px; }
    .tcr-date-field { display: none; }
    body.tcr-use-dates .tcr-date-field { display: block; }
    body.tcr-use-dates .tcr-age-field { display: none; }
    .tcr-remove-btn { margin-bottom: 6px; }
    .tcr-table-wrap { overflow-x: auto; margin-top: 10px; }
    .tcr-table { width: 100%; border-collapse: collapse; font-size: 0.86rem; }
    .tcr-table th { text-align: left; padding: 7px 8px; border-bottom: 2px solid var(--tcr-border); color: var(--tcr-muted); font-weight: 600; white-space: nowrap; }
    .tcr-table td { padding: 7px 8px; border-bottom: 1px solid #edf1f0; vertical-align: top; }
    .tcr-badge { display: inline-block; padding: 2px 8px; border-radius: 999px; font-size: 0.76rem; font-weight: 600; white-space: nowrap; }
    .tcr-badge-ok { background: #e6f4ea; color: #1e6b3a; }
    .tcr-badge-warning { background: #fff4dc; color: #8a5a06; }
    .tcr-badge-error { background: #fdecea; color: #9b2c1f; }
    .tcr-msg-list { margin: 0; padding-left: 18px; }
    .tcr-msg-list li { margin-bottom: 4px; }
    .tcr-alert { border-radius: 10px; padding: 10px 12px; margin-top: 10px; font-size: 0.88rem; line-height: 1.45; }
    .tcr-alert-error { background: #fdecea; border: 1px solid #f5c2bc; color: #7f2318; }
    .tcr-alert-warning { background: #fff7e6; border: 1px solid #f0d39a; color: #6f4a08; }
    .tcr-latest { background: #eef6f4; border: 1px solid #cfe6e1; border-radius: 10px; padding: 10px 12px; margin-bottom: 10px; font-size: 0.94rem; }
    .tcr-latest.tcr-latest-atencao { background: #fff7e6; border-color: #f0d39a; }
    .tcr-latest .tcr-class { color: var(--tcr-muted); font-size: 0.84rem; display: block; margin-top: 3px; }
    .tcr-draft-actions { display: flex; flex-wrap: wrap; gap: 8px; align-items: flex-end; margin-top: 12px; }
    .tcr-draft-actions .form-group { margin-bottom: 0; }
    .tcr-draft-actions .btn { white-space: nowrap; }
    .tcr-download { margin-top: 8px; }
    .tcr-placeholder { color: var(--tcr-muted); font-size: 0.9rem; padding: 8px 0; }
    .accordion-button { font-size: 0.94rem; }
    .tcr-footer { color: var(--tcr-muted); font-size: 0.8rem; text-align: center; margin-top: 20px; line-height: 1.5; }
    .btn-primary { background-color: var(--tcr-primary); border-color: var(--tcr-primary); }
    .btn-primary:hover, .btn-primary:focus { background-color: var(--tcr-primary-dark); border-color: var(--tcr-primary-dark); }
    @media (max-width: 700px) {
      .tcr-shell { padding: 12px 10px 28px; }
      .tcr-header h1 { font-size: 1.55rem; }
      .tcr-lang-wrap { margin-left: 0; width: 100%; }
      .tcr-lang-wrap select.form-control { width: 100%; }
      .tcr-card { padding: 13px 12px; }
      .tcr-field { flex: 1 1 45%; }
      .tcr-field-btn { flex: 1 1 100%; }
      .tcr-remove-btn { width: 100%; margin-bottom: 4px; }
    }
  "))
}
