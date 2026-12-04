#' Tables of configuration effects for reports
#'
#' `so_effects_table()` stacks one or more effect fits ([so_ate()],
#' [so_ate_joint()] or the `estimates` of [so_bootstrap()]) into one table, with
#' confidence limits and significance stars, either long (one row per fit, arm
#' and outcome) or wide (one formatted cell `"estimate stars (SE)"` per fit, the
#' layout of the published tables). `so_export_table()` writes a table to a file
#' whose format follows the extension: `.csv`, `.tex` (a LaTeX `tabular`), `.md`
#' (Markdown), `.html`, or `.docx` (with 'flextable' and 'officer').
#'
#' @param ... Named fits (the names label the columns of the wide table), or one
#'   named list of fits.
#' @param se Standard error used for the limits and stars: `"SE_cluster"`
#'   (cluster-robust, see [so_cluster_se()]), `"SE_design"` (includes the Kish
#'   design effect of the weights) or `"SE"`. By default each fit uses
#'   `SE_cluster` when it has one and `SE_design` otherwise. When `"SE_cluster"`
#'   is requested for a fit without clusters, `SE_design` is used with a warning.
#'   For a bootstrap result the bootstrap standard error is always used.
#' @param level Confidence level. Default 0.95.
#' @param wide Return the wide, formatted table? Default `FALSE`.
#' @param digits Digits of the formatted cells. Default 3.
#' @return `so_effects_table()`: a data frame. Long: `fit`, `outcome`, `target`
#'   (configuration), `estimate`, `SE`, `lower`, `upper`, `stars`, `n`,
#'   `se_type` (the standard error used). Wide: `outcome`, `target` and one
#'   character column per fit. Both carry the attributes `se_type` (by fit) and
#'   `cluster` (cluster column by fit, for fits with `SE_cluster`), which
#'   `so_export_table()` uses for its default note.
#' @examples
#' s <- so_sim(n = 2000, seed = 4)
#' spec <- attr(s, "spec")
#' dr <- so_ate(s, spec, "y", method = "dr", learner = so_learner_lm())
#' jt <- so_ate_joint(s, spec, "y", learner = so_learner_lm())
#' so_effects_table(DR = dr, Joint = jt, wide = TRUE)
#' f <- tempfile(fileext = ".tex")
#' so_export_table(so_effects_table(DR = dr, Joint = jt, wide = TRUE), f,
#'                 caption = "Configuration effects")
#' cat(readLines(f), sep = "\n")
#' @export
so_effects_table <- function(..., se = c("SE_cluster", "SE_design", "SE"), level = 0.95, wide = FALSE,
                             digits = 3L) {
  se_auto <- missing(se)
  se <- match.arg(se)
  fits <- list(...)
  if (length(fits) == 1 && is.null(names(fits)) && is.list(fits[[1]]) && !inherits(fits[[1]], "so_ate") &&
      is.null(fits[[1]]$estimates)) fits <- fits[[1]]
  if (is.null(names(fits))) names(fits) <- paste0("fit", seq_along(fits))
  names(fits)[!nzchar(names(fits))] <- paste0("fit", which(!nzchar(names(fits))))
  z <- stats::qnorm(1 - (1 - level) / 2)
  pick <- function(r, k) {
    has <- function(s) s %in% names(r)
    if (se_auto) return(if (has("SE_cluster")) "SE_cluster" else if (has("SE_design")) "SE_design" else "SE")
    if (has(se)) return(se)
    if (se == "SE_cluster")
      warning("Fit '", k, "' has no SE_cluster (see so_cluster_se()); SE_design is used.", call. = FALSE)
    if (has("SE_design")) "SE_design" else "SE"
  }
  long <- do.call(rbind, lapply(names(fits), function(k) {
    f <- fits[[k]]
    if (inherits(f, "so_ate")) {
      r <- f$results
      st <- pick(r, k)
      s_ <- r[[st]]
      data.frame(fit = k, outcome = r$outcome, target = as.character(r[[f$spec$name]]), estimate = r$ATE,
                 SE = s_, lower = r$ATE - z * s_, upper = r$ATE + z * s_, stars = so_stars(r$ATE / s_),
                 n = r$n, se_type = st, stringsAsFactors = FALSE)
    } else if (!is.null(f$estimates)) {
      e <- f$estimates
      data.frame(fit = k, outcome = e$outcome, target = e$target, estimate = e$estimate, SE = e$SE_boot,
                 lower = e$lower, upper = e$upper, stars = so_stars(e$estimate / e$SE_boot), n = NA_real_,
                 se_type = "SE_boot", stringsAsFactors = FALSE)
    } else stop("Fit '", k, "' is not an so_ate or so_bootstrap result.", call. = FALSE)
  }))
  rownames(long) <- NULL
  se_type <- long$se_type[match(names(fits), long$fit)]; names(se_type) <- names(fits)
  cl <- unlist(lapply(names(fits), function(k)
    if (identical(se_type[[k]], "SE_cluster")) stats::setNames(fits[[k]]$settings$cluster, k)))
  tag <- function(x) { attr(x, "se_type") <- se_type; attr(x, "cluster") <- cl; x }
  if (!wide) return(tag(long))
  fmt <- function(x) formatC(x, format = "f", digits = digits)
  long$cell <- ifelse(is.na(long$estimate), "",
                      paste0(fmt(long$estimate), long$stars, " (", fmt(long$SE), ")"))
  keys <- unique(long[, c("outcome", "target")])
  out <- keys
  for (k in names(fits)) {
    sub <- long[long$fit == k, ]
    out[[k]] <- sub$cell[match(paste(keys$outcome, keys$target), paste(sub$outcome, sub$target))]
    out[[k]][is.na(out[[k]])] <- ""
  }
  rownames(out) <- NULL
  tag(out)
}

#' @rdname so_effects_table
#' @param x A data frame (for example from `so_effects_table()`).
#' @param file Output file; its extension sets the format.
#' @param caption Optional caption (LaTeX, HTML, Markdown and Word).
#' @param note Optional note printed under the table (`NULL` for none). Default:
#'   for a table from `so_effects_table()`, a sentence naming the standard errors
#'   shown in parentheses (for example "Standard errors in parentheses:
#'   cluster-robust, clustered by survey."), followed by the significance legend.
#' @return `so_export_table()`: the file path, invisibly.
#' @export
so_export_table <- function(x, file, caption = NULL, note = .table_note(x), digits = 3L) {
  force(note)
  x <- as.data.frame(x, stringsAsFactors = FALSE)
  ext <- tolower(tools::file_ext(file))
  num <- vapply(x, is.numeric, TRUE)
  xs <- x
  xs[num] <- lapply(x[num], function(v) ifelse(is.na(v), "", formatC(v, format = "f", digits = digits)))
  xs[] <- lapply(xs, function(v) ifelse(is.na(v), "", as.character(v)))
  switch(ext,
    csv = utils::write.csv(x, file, row.names = FALSE),
    tex = writeLines(.tab_tex(xs, caption, note), file),
    md = writeLines(.tab_md(xs, caption, note), file),
    html = writeLines(.tab_html(xs, caption, note), file),
    docx = .tab_docx(xs, file, caption, note),
    stop("Unknown table format '.", ext, "' (use csv, tex, md, html or docx).", call. = FALSE))
  invisible(file)
}

## Default table note: which standard errors are in parentheses, then the star legend
.table_note <- function(x) {
  legend <- "* p < 0.10, ** p < 0.05, *** p < 0.01."
  st <- attr(x, "se_type")
  if (is.null(st)) return(legend)
  cl <- attr(x, "cluster")
  lab <- function(k) switch(st[[k]],
    SE_cluster = paste0("cluster-robust, clustered by ", if (is.null(cl[k]) || is.na(cl[k])) "cluster" else cl[[k]]),
    SE_design = "design-based (linearisation, with the design effect of the weights)",
    SE = "influence-function (weights treated as fixed)",
    SE_boot = "bootstrap",
    st[[k]])
  labs <- vapply(names(st), lab, "")
  txt <- if (length(unique(labs)) == 1L) labs[[1]] else paste(paste0(names(st), ": ", labs), collapse = "; ")
  paste0("Standard errors in parentheses: ", txt, ". ", legend)
}

.esc_tex <- function(v) {
  v <- gsub("\\", "\\textbackslash{}", v, fixed = TRUE)
  v <- gsub("([&%$#_{}])", "\\\\\\1", v)
  v <- gsub("~", "\\textasciitilde{}", v, fixed = TRUE)
  gsub("^", "\\textasciicircum{}", v, fixed = TRUE)
}
.esc_html <- function(v) {
  v <- gsub("&", "&amp;", v, fixed = TRUE); v <- gsub("<", "&lt;", v, fixed = TRUE); gsub(">", "&gt;", v, fixed = TRUE)
}

.tab_tex <- function(x, caption, note) {
  lead <- seq_along(x) == 1 | names(x) %in% c("fit", "outcome", "target", "configuration")
  al <- paste(ifelse(lead, "l", "c"), collapse = "")
  row <- function(v) paste0(paste(.esc_tex(v), collapse = " & "), " \\\\")
  c("\\begin{table}[htbp]", "\\centering",
    if (!is.null(caption)) paste0("\\caption{", .esc_tex(caption), "}"),
    paste0("\\begin{tabular}{", al, "}"), "\\hline", row(names(x)), "\\hline",
    vapply(seq_len(nrow(x)), function(i) row(unlist(x[i, ])), ""), "\\hline", "\\end{tabular}",
    if (!is.null(note)) paste0("\\par\\smallskip{\\footnotesize ", .esc_tex(note), "}"),
    "\\end{table}")
}

.tab_md <- function(x, caption, note) {
  esc <- function(v) gsub("|", "\\|", gsub("*", "\\*", v, fixed = TRUE), fixed = TRUE)
  row <- function(v) paste0("| ", paste(esc(v), collapse = " | "), " |")
  c(if (!is.null(caption)) c(paste0("**", caption, "**"), ""), row(names(x)),
    paste0("|", paste(rep("---", ncol(x)), collapse = "|"), "|"),
    vapply(seq_len(nrow(x)), function(i) row(unlist(x[i, ])), ""),
    if (!is.null(note)) c("", esc(note)))
}

.tab_html <- function(x, caption, note) {
  cell <- function(v, tag) paste0("<", tag, ">", .esc_html(v), "</", tag, ">", collapse = "")
  c("<table>", if (!is.null(caption)) paste0("<caption>", .esc_html(caption), "</caption>"),
    paste0("<thead><tr>", cell(names(x), "th"), "</tr></thead>"), "<tbody>",
    vapply(seq_len(nrow(x)), function(i) paste0("<tr>", cell(unlist(x[i, ]), "td"), "</tr>"), ""),
    "</tbody>", if (!is.null(note)) paste0("<tfoot><tr><td colspan=\"", ncol(x), "\">", .esc_html(note),
                                           "</td></tr></tfoot>"), "</table>")
}

.tab_docx <- function(x, file, caption, note) {
  if (!requireNamespace("flextable", quietly = TRUE) || !requireNamespace("officer", quietly = TRUE))
    stop("Writing .docx tables needs the 'flextable' and 'officer' packages.", call. = FALSE)
  ft <- flextable::flextable(x)
  if (!is.null(caption)) ft <- flextable::set_caption(ft, caption)
  if (!is.null(note)) ft <- flextable::add_footer_lines(ft, note)
  ft <- flextable::autofit(ft)
  flextable::save_as_docx(ft, path = file)
}
