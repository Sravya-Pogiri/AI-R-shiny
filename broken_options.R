# Finds options a package function offers but cannot run: branches such as
# `if (side == 1) ... else ...` that use a misspelled variable. An unknown name
# counts only when it is one character away from a variable the function does
# define; others may be package data or compiled code that we cannot see here.
# Only parses the source; never runs it.
# Usage: Rscript broken_options.R <folder of .R files, one function each>
# Prints: function <TAB> undefined variable <TAB> condition <TAB> TRUE/FALSE
defs <- list()
for (f in list.files(commandArgs(TRUE)[1], pattern = "[.]R$", full.names = TRUE)) {
  for (e in tryCatch(as.list(parse(f, keep.source = FALSE)), error = function(e) list())) {
    if (is.call(e) && as.character(e[[1]])[1] %in% c("=", "<-") && is.call(e[[3]]) && identical(e[[3]][[1]], quote(`function`)))
      defs[[as.character(e[[2]])[1]]] <- e[[3]]
  }
}

# Calls whose arguments can name data columns, so an unknown name is normal.
data_calls <- c("~", "quote", "bquote", "substitute", "expression", "aes", "aes_", "with", "within", "subset",
                "transform", "filter", "mutate", "select", "summarise", "summarize", "group_by", "arrange", "vars", "library", "require",
                ".Call", ".C", ".Fortran", ".External")
# The parts of a call, without empty ones such as the gap in x[, 1].
parts_of <- function(e) { l <- as.list(e); l[!vapply(seq_along(l), function(i) identical(l[[i]], quote(expr = )), NA)] }
head_of <- function(e) if (is.symbol(e[[1]])) as.character(e[[1]]) else ""

for (fn in names(defs)) {
  def <- defs[[fn]]
  if (any(c("attach", "load", "data", "assign", "list2env", "source") %in% all.names(def))) next
  known <- c(names(defs), "T", "F", "...")
  package_names <- length(known)
  collect <- function(e) {
    if (!is.call(e)) return(invisible())
    h <- head_of(e)
    if (h == "function") {
      known <<- c(known, names(e[[2]]))
      for (d in parts_of(e[[2]])) collect(d)
      return(collect(e[[3]]))
    }
    if (h %in% c("<-", "=", "<<-")) { t <- e[[2]]; while (is.call(t)) t <- t[[2]]; known <<- c(known, as.character(t)) }
    if (h == "->") known <<- c(known, as.character(e[[3]]))
    if (h == "for") known <<- c(known, as.character(e[[2]]))
    for (x in parts_of(e)) collect(x)
  }
  collect(def)
  args <- names(def[[2]])
  # Is this `argument == constant`, for one of the function's own arguments?
  option_test <- function(cond) is.call(cond) && head_of(cond) == "==" && is.symbol(cond[[2]]) &&
    as.character(cond[[2]]) %in% args && (is.numeric(cond[[3]]) || is.character(cond[[3]]) || is.logical(cond[[3]]))
  walk <- function(e, cond, truth) {
    if (is.symbol(e)) {
      v <- as.character(e)
      if (!is.null(cond) && !v %in% known && !exists(v) && any(adist(v, known[-seq_len(package_names)]) == 1)) cat(paste(fn, v, cond, truth, sep = "\t"), "\n", sep = "")
      return(invisible())
    }
    if (!is.call(e)) return(invisible())
    h <- head_of(e)
    if (h %in% data_calls) return(invisible())
    if (h %in% c("$", "@", "::", ":::")) { if (h %in% c("$", "@")) walk(e[[2]], cond, truth); return(invisible()) }
    if (h == "function") return(walk(e[[3]], cond, truth))
    if (h == "if") {
      walk(e[[2]], cond, truth)
      own <- option_test(e[[2]])
      text <- if (own) paste(deparse(e[[2]]), collapse = " ") else cond
      walk(e[[3]], text, if (own) TRUE else truth)
      if (length(e) == 4) walk(e[[4]], text, if (own) FALSE else truth)
      return(invisible())
    }
    if (!is.symbol(e[[1]])) walk(e[[1]], cond, truth)
    for (x in parts_of(e)[-1]) walk(x, cond, truth)
  }
  walk(def[[3]], NULL, NA)
}
