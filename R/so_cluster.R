#' Cluster-robust (survey-clustered) standard errors for configuration effects
#'
#' Adds cluster-robust standard errors to an effect fit from [so_ate()] or
#' [so_ate_joint()], computed from the firm-level influence values the fit
#' already stores, so no model is re-estimated. With clusters `g` (for example
#' the survey, i.e. economy and year, of each firm),
#' `SE_cluster = sqrt(sum_g (sum_{i in g} W_i psi_i)^2) / n`, the linearisation
#' variance of the weighted moment with the firm terms summed within clusters.
#' When every firm is its own cluster it equals `SE_design`.
#'
#' Firms in the same survey share the sampling frame, the fieldwork and
#' economy-wide shocks, so their influence values are correlated and `SE_design`,
#' which treats firms as independent, understates the uncertainty. In the
#' Standardized-Dataset application (231,270 firms in 407 surveys) a
#' survey-cluster bootstrap gave standard errors 1.16 to 1.79 times
#' `SE_design`, and `SE_cluster` was within 0.83 to 1.14 of the bootstrap.
#'
#' The fit keeps the firm-to-cluster map (element `cluster`) and the cluster
#' column (`settings$cluster`), so [so_contrast_test()] also reports `SE_cluster`
#' for contrasts and [so_effects_table()] uses it by default.
#'
#' @param fit An [so_ate()] or [so_ate_joint()] result.
#' @param data The data the fit was estimated on (or any data frame with the
#'   same firm identifiers), containing `id` and `cluster`.
#' @param cluster Cluster column. Default `"survey"`.
#' @param id Firm identifier column, as used in the fit. Default `"firm_id"`.
#' @return `fit`, with a `SE_cluster` column added to `results`, the element
#'   `cluster` (named character vector: cluster of each firm in the fit) and
#'   `settings$cluster`.
#' @seealso [so_bootstrap()] with `cluster` for the cluster bootstrap, which
#'   also re-estimates the nuisance models.
#' @examples
#' s <- so_sim(n = 2000, seed = 4)
#' spec <- attr(s, "spec")
#' dr <- so_ate(s, spec, "y", method = "dr", learner = so_learner_lm())
#' dr <- so_cluster_se(dr, s, cluster = "country")
#' dr$results[, c("config", "ATE", "SE_design", "SE_cluster")]
#' so_contrast_test(dr, so_contrast_superadditivity(3))[, c("Surplus", "SE_design", "SE_cluster")]
#' @export
so_cluster_se <- function(fit, data, cluster = "survey", id = "firm_id") {
  stopifnot(inherits(fit, "so_ate"), is.data.frame(data))
  if (!is.character(cluster) || length(cluster) != 1L) stop("`cluster` must be one column name.", call. = FALSE)
  miss <- setdiff(c(id, cluster), names(data))
  if (length(miss)) stop("Columns not found: ", paste(miss, collapse = ", "), call. = FALSE)
  used <- unique(unlist(lapply(fit$psi, function(p) if (!is.null(p)) as.character(p$id)), use.names = FALSE))
  ids <- as.character(data[[id]])
  sel <- ids %in% used
  u <- unique(data.frame(id = ids[sel], g = as.character(data[[cluster]][sel]), stringsAsFactors = FALSE))
  absent <- setdiff(used, u$id)
  if (length(absent)) stop(length(absent), " firm(s) of the fit are not in `data` (check `id`).", call. = FALSE)
  if (anyDuplicated(u$id)) stop("Some firm identifiers belong to more than one cluster.", call. = FALSE)
  if (anyNA(u$g)) stop(sum(is.na(u$g)), " firm(s) have a missing cluster.", call. = FALSE)
  map <- stats::setNames(u$g, u$id)
  r <- fit$results
  key <- paste(r$outcome, r[[fit$spec$name]], sep = "|")
  r$SE_cluster <- vapply(key, function(k) {
    p <- fit$psi[[k]]
    if (is.null(p) || !nrow(p)) NA_real_ else .se_cluster(p$W * p$psi / p$n[1], map[as.character(p$id)])
  }, numeric(1), USE.NAMES = FALSE)
  fit$results <- r
  fit$cluster <- map
  fit$settings$cluster <- cluster
  fit
}

## sqrt of the sum over clusters of the squared within-cluster sums of v
.se_cluster <- function(v, g) sqrt(sum(rowsum(v, g, reorder = FALSE)^2))
