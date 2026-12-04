#' Survey weights and clusters for pooled WBES analyses
#'
#' Adds an analysis weight `.w` and a cluster identifier `.cluster`. Weighting
#' schemes:
#' * `"country_equal"`: each survey (country-year) gets the same total weight; the
#'   firms within a survey are weighted by the survey's sampling weights. This is
#'   the scaling of `wt_rs` in the Standardized Dataset, whose weights sum to 1
#'   within every survey.
#' * `"population"`: the original sampling weights (`wt`, the number of
#'   establishments each firm represents), so that larger economies weigh more.
#'   `wt` is not in `ComprehData5`; join it from the raw file by `idstd`.
#' * `"unweighted"`: every firm has weight 1.
#' * the name of any weight column, for example `"wmedian"` in the 2019-2020
#'   ECA-MENA extract.
#'
#' @param data A data frame with `iso3` and `year`.
#' @param weights Weighting scheme or weight column. Default `"country_equal"`.
#' @param cluster `"survey"` (default, country-year), `"country"`, `"none"` or a
#'   column name.
#' @param normalise Rescale `.w` to mean 1 over the rows of `data`. Default `TRUE`.
#' @return `data` with `.w` and `.cluster`, and the attribute `"design"`.
#' @examples
#' d <- wbes_design(wbes_example)
#' tapply(d$.w, d$survey, sum)[1:3]
#' @export
wbes_design <- function(data, weights = "country_equal", cluster = "survey",
                        normalise = TRUE) {
  if (!all(c("iso3", "year") %in% names(data)))
    stop("`data` needs columns iso3 and year; run wbes_prepare() first.", call. = FALSE)
  key <- .survey_key(data$iso3, data$year)
  base_w <- function() {
    v <- .pick_col(data, c("wt", "wt_rs", "wmedian"))
    if (is.null(v)) stop("No sampling-weight column (wt, wt_rs or wmedian) found.", call. = FALSE)
    as.numeric(data[[v]])
  }
  w <- switch(weights,
    country_equal = { b <- base_w(); b / stats::ave(b, key, FUN = function(z) sum(z, na.rm = TRUE)) },
    population = {
      if (!"wt" %in% names(data))
        stop("Population weights need the raw sampling weight `wt`; join it by idstd.",
             call. = FALSE)
      as.numeric(data$wt)
    },
    unweighted = rep(1, nrow(data)),
    {
      if (!weights %in% names(data)) stop("Weight column '", weights, "' not found.", call. = FALSE)
      as.numeric(data[[weights]])
    })
  if (any(w < 0, na.rm = TRUE)) stop("Negative weights.", call. = FALSE)
  if (normalise) w <- w / mean(w, na.rm = TRUE)
  data$.w <- w
  data$.cluster <- switch(cluster,
    survey = key, country = data$iso3, none = seq_len(nrow(data)),
    {
      if (!cluster %in% names(data)) stop("Cluster column '", cluster, "' not found.", call. = FALSE)
      as.character(data[[cluster]])
    })
  attr(data, "design") <- list(weights = weights, cluster = cluster, normalise = normalise,
                               n_clusters = length(unique(data$.cluster)))
  data
}
