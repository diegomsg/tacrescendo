# utils.R --------------------------------------------------------------------
# Utilitários internos do app/pacote.

# Operador de fallback: usa `y` quando `x` é NULL ou tem comprimento zero.
`%||%` <- function(x, y) {
  if (is.null(x) || length(x) == 0) y else x
}
