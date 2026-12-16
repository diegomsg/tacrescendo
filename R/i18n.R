# i18n.R ---------------------------------------------------------------------
# Internacionalização leve: dicionários JSON em inst/translations, resolução de
# idioma e função de tradução com fallback para pt-BR.

.translations_cache <- new.env(parent = emptyenv())

#' Idiomas suportados pelo app
#'
#' @return Vetor nomeado (nomes = rótulos nativos, valores = códigos de idioma).
#' @export
supported_languages <- function() {
  c(
    "Portugu\u00eas (Brasil)" = "pt-BR",
    "English (US)" = "en-US",
    "Espa\u00f1ol" = "es",
    "Italiano" = "it",
    "Fran\u00e7ais" = "fr",
    "Deutsch" = "de"
  )
}

#' Normaliza um código/rótulo de idioma para um dos códigos suportados
#'
#' Aceita variações como `"pt"`, `"pt-BR"`, `"en"`, `"en-US"`, `"es"`, `"it"`,
#' `"fr"`, `"de"`. Valores desconhecidos caem para `"pt-BR"`.
#'
#' @param lang Código ou rótulo de idioma.
#' @return Código canônico (`"pt-BR"`, `"en-US"`, `"es"`, `"it"`, `"fr"`,
#'   `"de"`).
#' @export
normalize_lang <- function(lang = "pt-BR") {
  if (is.null(lang) || length(lang) == 0) return("pt-BR")
  key <- tolower(trimws(as.character(lang[[1]])))
  if (!nzchar(key)) return("pt-BR")
  if (key %in% c("pt", "pt-br", "pt_br", "ptbr", "portugues", "portugu\u00eas")) {
    return("pt-BR")
  }
  if (key %in% c("en", "en-us", "en_us", "enus", "english", "eng")) {
    return("en-US")
  }
  if (key %in% c("es", "es-es", "es_es", "spa", "spanish", "espa\u00f1ol", "espanol")) {
    return("es")
  }
  if (key %in% c("it", "it-it", "ita", "italian", "italiano")) {
    return("it")
  }
  if (key %in% c("fr", "fr-fr", "fra", "fre", "french", "francais", "fran\u00e7ais")) {
    return("fr")
  }
  if (key %in% c("de", "de-de", "ger", "deu", "german", "deutsch")) {
    return("de")
  }
  "pt-BR"
}

#' Localiza o diretório de traduções
#'
#' @return Caminho absoluto de `inst/translations`.
#' @export
translations_dir <- function() {
  opt <- getOption("tacrescendo.translations_dir")
  if (!is.null(opt) && length(opt) == 1 && nzchar(opt) && dir.exists(opt)) {
    return(normalizePath(opt))
  }
  rel <- c(file.path("inst", "translations"), "translations")
  dir <- normalizePath(getwd(), mustWork = TRUE)
  for (i in seq_len(8)) {
    for (r in rel) {
      candidate <- file.path(dir, r)
      if (dir.exists(candidate)) return(normalizePath(candidate))
    }
    parent <- dirname(dir)
    if (identical(parent, dir)) break
    dir <- parent
  }
  for (lib in .libPaths()) {
    candidate <- file.path(lib, "tacrescendo", "translations")
    if (dir.exists(candidate)) return(normalizePath(candidate))
  }
  stop(
    "N\u00e3o encontrei o diret\u00f3rio de tradu\u00e7\u00f5es (inst/translations).",
    call. = FALSE
  )
}

#' Carrega o dicionário de um idioma (com cache em memória)
#'
#' @param lang Código de idioma.
#' @return Lista nomeada com as strings traduzidas.
#' @export
translations_for <- function(lang = "pt-BR") {
  lang <- normalize_lang(lang)
  if (exists(lang, envir = .translations_cache, inherits = FALSE)) {
    return(get(lang, envir = .translations_cache))
  }
  path <- file.path(translations_dir(), paste0(lang, ".json"))
  dict <- if (file.exists(path)) {
    jsonlite::fromJSON(path, simplifyVector = TRUE)
  } else {
    list()
  }
  if (!is.list(dict)) dict <- list()
  assign(lang, dict, envir = .translations_cache)
  dict
}

#' Traduz uma chave para o idioma escolhido
#'
#' Faz fallback para `pt-BR` quando a chave não existe no idioma pedido e
#' devolve a própria chave se ela não existir em nenhum dicionário (o que
#' facilita detectar chaves ausentes em testes).
#'
#' @param key Chave de tradução.
#' @param lang Código de idioma (padrão `"pt-BR"`).
#' @param ... Argumentos opcionais para [base::sprintf()] no template.
#' @return Texto traduzido.
#' @export
tr <- function(key, lang = "pt-BR", ...) {
  lang <- normalize_lang(lang)
  dict <- translations_for(lang)
  value <- dict[[key]]
  if (is.null(value) || length(value) == 0 || is.na(value)) {
    value <- translations_for("pt-BR")[[key]]
  }
  if (is.null(value) || length(value) == 0 || is.na(value)) {
    return(key)
  }
  dots <- list(...)
  if (length(dots) > 0) {
    return(do.call(base::sprintf, c(list(as.character(value)), dots)))
  }
  as.character(value)
}
