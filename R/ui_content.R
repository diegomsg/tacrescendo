# ui_content.R ---------------------------------------------------------------
# Textos educativos, dicas de medição doméstica, avisos e opções de interface.
# Conteúdo educativo licenciado em CC BY 4.0 (código em MIT).

#' Opções de sexo para a curva de referência
#' @return Vetor nomeado para `radioButtons`/`selectInput`.
#' @export
sex_choices <- function() {
  c("Menino" = "boys", "Menina" = "girls")
}

#' Opções de métrica acompanhada
#' @return Vetor nomeado.
#' @export
metric_choices <- function() {
  c(
    "Peso (kg)" = "weight",
    "Comprimento/Altura (cm)" = "length_height",
    "IMC (kg/m\u00b2)" = "bmi"
  )
}

#' Opções de janela etária do gráfico
#' @return Vetor nomeado.
#' @export
window_choices <- function() {
  c(
    "0 a 2 anos (0\u201324 meses)" = "0-2",
    "0 a 5 anos (0\u201360 meses)" = "0-5"
  )
}

#' Opções de unidade de idade
#' @return Vetor nomeado.
#' @export
age_unit_choices <- function() {
  c("Dias" = "days", "Meses" = "months", "Anos" = "years")
}

#' Aviso permanente de interpretação pediátrica
#' @return Elemento HTML.
#' @export
disclaimer_ui <- function() {
  htmltools::tags$div(
    class = "tcr-disclaimer",
    role = "note",
    htmltools::tags$strong("Aviso importante: "),
    "este gr\u00e1fico oferece apenas uma vis\u00e3o geral de acompanhamento. ",
    "Toda interpreta\u00e7\u00e3o diagn\u00f3stica deve ser feita pelo ",
    htmltools::tags$strong("pediatra"),
    ". Uma medi\u00e7\u00e3o isolada raramente diz algo por si s\u00f3: ",
    "o que mais importa \u00e9 a tend\u00eancia ao longo do tempo."
  )
}

#' Nota explicativa sobre a exclusão do perímetro encefálico
#' @return Elemento HTML.
#' @export
dbe_note_ui <- function() {
  htmltools::tags$div(
    class = "tcr-note tcr-note-dbe",
    htmltools::tags$h6("Per\u00edmetro encef\u00e1lico n\u00e3o inclu\u00eddo neste app"),
    htmltools::tags$p(
      "O per\u00edmetro (ou di\u00e2metro) encef\u00e1lico exige uma fita ",
      "inextens\u00edvel padronizada e pontos anat\u00f4micos espec\u00edficos ",
      "(glabela e protuber\u00e2ncia occipital externa). Pequenos desvios ",
      "t\u00e9cnicos alteram significativamente a interpreta\u00e7\u00e3o cl\u00ednica. ",
      "Por isso, essa medida deve ser feita e avaliada na consulta ",
      "pedi\u00e1trica."
    )
  )
}

#' Texto de apoio para a métrica escolhida
#' @param metric `"weight"`, `"length_height"` ou `"bmi"`.
#' @return Texto em português.
#' @export
metric_help <- function(metric) {
  switch(metric,
    weight = paste(
      "O peso varia com alimenta\u00e7\u00e3o, sono e doen\u00e7as recentes.",
      "A tend\u00eancia ao longo dos meses diz mais do que um \u00fanico valor."
    ),
    length_height = paste(
      "At\u00e9 2 anos (24 meses), medimos o comprimento com a crian\u00e7a deitada.",
      "Depois dos 2 anos, medimos a altura com a crian\u00e7a em p\u00e9.",
      "Por isso a curva tem uma pequena transi\u00e7\u00e3o aos 24 meses."
    ),
    bmi = paste(
      "O IMC (\u00e9 o peso dividido pela altura ao quadrado) \u00e9 calculado",
      "quando peso e comprimento/altura s\u00e3o informados na mesma medi\u00e7\u00e3o.",
      "Ele ajuda a acompanhar a rela\u00e7\u00e3o entre peso e estatura."
    ),
    ""
  )
}

#' Explicação sobre percentis e escore-Z
#' @return Texto em português.
#' @export
percentile_help_text <- function() {
  paste(
    "Os percentis (P3, P15, P50, P85, P97) e o escore-Z mostram como uma medida",
    "se compara \u00e0s crian\u00e7as da mesma idade e sexo. S\u00e3o uma refer\u00eancia",
    "de acompanhamento, n\u00e3o uma nota nem um diagn\u00f3stico. O mais importante",
    "\u00e9 observar a tend\u00eancia da crian\u00e7a ao longo do tempo."
  )
}

#' Dica sobre a transição de comprimento para altura aos 24 meses
#' @return Texto em português.
#' @export
transition_help_text <- function() {
  paste(
    "Aos 24 meses a OMS muda a refer\u00eancia de comprimento deitado para altura",
    "em p\u00e9 (a altura em p\u00e9 costuma ser cerca de 0,7 cm menor).",
    "Se a crian\u00e7a foi medida deitada antes dos 2 anos e em p\u00e9 depois,",
    "uma pequena queda nesse ponto pode ser esperada."
  )
}

#' Guia doméstico de medição (painel recolhível)
#' @return Elemento HTML (`bslib::accordion`).
#' @export
measurement_guide_ui <- function() {
  bslib::accordion(
    id = "measure_guide",
    open = FALSE,
    multiple = TRUE,
    bslib::accordion_panel(
      title = "Pesando em casa com mais precis\u00e3o",
      htmltools::tags$ul(
        htmltools::tags$li("Use sempre a mesma balança, nivelada sobre uma superf\u00edcie firme (piso ou bancada)."),
        htmltools::tags$li("Pese no mesmo hor\u00e1rio do dia, de prefer\u00eancia antes da primeira refei\u00e7\u00e3o."),
        htmltools::tags$li("Pese a crian\u00e7a sem roupa ou com fralda seca e roupa leve."),
        htmltools::tags$li("Se usar a balança de adulto, pese-se segurando a crian\u00e7a e subtraia o seu peso."),
        htmltools::tags$li("Informe o peso em quilogramas, com uma casa decimal (ex.: 7,8 kg).")
      )
    ),
    bslib::accordion_panel(
      title = "Comprimento at\u00e9 2 anos (crian\u00e7a deitada)",
      htmltools::tags$ul(
        htmltools::tags$li("Deite a crian\u00e7a em superf\u00edcie firme e plana, sem sapatos, toucas ou enfeites no cabelo."),
        htmltools::tags$li("Encoste a cabe\u00e7a na marca zero, com o olhar voltado para cima e o queixo alinhado."),
        htmltools::tags$li("Estenda os joelhos com cuidado e mantenha os p\u00e9s em \u00e2ngulo reto, apoiando uma r\u00e9gua nos calcanhares."),
        htmltools::tags$li("Use fita inextens\u00edvel ou uma r\u00e9gua r\u00edgida e anote em cent\u00edmetros, com 0,5 cm de precis\u00e3o (ex.: 65,0 cm).")
      )
    ),
    bslib::accordion_panel(
      title = "Altura a partir de 2 anos (crian\u00e7a em p\u00e9)",
      htmltools::tags$ul(
        htmltools::tags$li("Encoste a crian\u00e7a em uma parede lisa, descal\u00e7a, com calcanhares juntos e bra\u00e7os ao lado do corpo."),
        htmltools::tags$li("Mantenha a cabe\u00e7a nivelada, com o olhar para a frente."),
        htmltools::tags$li("Apoie um esquadro ou objeto reto sobre a cabe\u00e7a, formando 90\u00b0 com a parede, e fa\u00e7a uma marquinha."),
        htmltools::tags$li("Me\u00e7a a dist\u00e2ncia do ch\u00e3o at\u00e9 a marca com fita inextens\u00edvel e anote em cent\u00edmetros (ex.: 95,5 cm).")
      )
    ),
    bslib::accordion_panel(
      title = "Entendendo percentis e escore-Z",
      htmltools::tags$p(percentile_help_text()),
      htmltools::tags$p(transition_help_text())
    ),
    bslib::accordion_panel(
      title = "Por que n\u00e3o inclu\u00edmos o per\u00edmetro encef\u00e1lico",
      htmltools::tags$p(
        paste(
          "O per\u00edmetro encef\u00e1lico precisa de t\u00e9cnica padronizada e pontos",
          "anat\u00f4micos espec\u00edficos. Pequenas diferen\u00e7as na fita ou na posi\u00e7\u00e3o",
          "mudam bastante o resultado, por isso ele deve ser medido e avaliado",
          "pelo pediatra, e n\u00e3o em casa."
        )
      )
    ),
    bslib::accordion_panel(
      title = "Privacidade e uso dos dados",
      htmltools::tags$p(
        paste(
          "Tudo acontece no seu navegador: as medi\u00e7\u00f5es e o gr\u00e1fico n\u00e3o s\u00e3o",
          "enviados para nenhum servidor. Voc\u00ea pode salvar um rascunho no",
          "seu pr\u00f3prio dispositivo (arquivo CSV ou armazenamento local do navegador)",
          "e apagar quando quiser."
        )
      )
    )
  )
}

#' Cartão de uma etapa do fluxo guiado
#'
#' @param number Número exibido no círculo da etapa.
#' @param title Título da etapa.
#' @param ... Conteúdo do cartão (tags ou módulos de UI).
#' @return Elemento HTML.
#' @noRd
card_step <- function(number, title, ...) {
  htmltools::tags$div(
    class = "tcr-card",
    htmltools::tags$h2(
      class = "tcr-step-title",
      htmltools::tags$span(class = "tcr-step-num", as.character(number)),
      title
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
#' @return Elemento HTML.
#' @noRd
date_native_input <- function(id, label, value = NULL) {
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
  htmltools::tags$div(
    class = "form-group shiny-input-container",
    htmltools::tags$label(`for` = id, class = "control-label", label),
    do.call(htmltools::tags$input, attrs)
  )
}

#' Rodapé do app
#' @return Elemento HTML.
#' @noRd
app_footer <- function() {
  htmltools::tags$div(
    class = "tcr-footer",
    "Tacrescendo \u2022 dados abertos da OMS (WHO Child Growth Standards, 2006) \u2022 c\u00f3digo MIT \u2022 conte\u00fado educativo CC BY 4.0",
    htmltools::tags$br(),
    "Curvas adotadas pela SBP e pelo Minist\u00e9rio da Sa\u00fade (Caderneta da Crian\u00e7a)."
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
    .tcr-header { display: flex; align-items: baseline; gap: 10px; flex-wrap: wrap; margin-bottom: 12px; }
    .tcr-header h1 { font-size: 1.9rem; font-weight: 700; margin: 0; color: var(--tcr-primary-dark); letter-spacing: -0.02em; }
    .tcr-header .tcr-tag { color: var(--tcr-muted); font-size: 0.95rem; }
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
      .tcr-card { padding: 13px 12px; }
      .tcr-field { flex: 1 1 45%; }
      .tcr-field-btn { flex: 1 1 100%; }
      .tcr-remove-btn { width: 100%; margin-bottom: 4px; }
    }
  "))
}
