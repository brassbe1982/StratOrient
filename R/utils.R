## Internal helpers ---------------------------------------------------------------

.need <- function(pkg, why) {
  if (!requireNamespace(pkg, quietly = TRUE))
    stop("Package '", pkg, "' is needed ", why, ". Install it with install.packages(\"",
         pkg, "\").", call. = FALSE)
}

## First column of `candidates` present in `data` (NULL if none)
.pick_col <- function(data, candidates) {
  hit <- candidates[candidates %in% names(data)]
  if (length(hit)) hit[1] else NULL
}

.survey_key <- function(iso3, year) paste(iso3, as.integer(year), sep = "_")

## Monetary WBES items: raw codes and the ComprehData5 names derived from them
.monetary_items <- c("d2", "n3", "n2a", "n2a2", "n2b", "n2k", "n2l", "n5a", "n5b",
                     "Sales", "Sales3", "laborCost", "SSEmplyTaxCost", "ElectyCost",
                     "WaterCost", "HsFixbrodBIntrntCost", "EquipExpendly",
                     "LandBuildgExpendly", "FixAsetExpendly")
## Items measured three fiscal years before the reference fiscal year
.lag3_items <- c("n3", "Sales3")

#' Winsorise a numeric vector
#'
#' Caps values below and above the given quantiles, optionally within groups
#' (for example within each estimation sample, as in the legacy studies).
#'
#' @param x Numeric vector.
#' @param probs Lower and upper quantile probabilities, default `c(0.01, 0.99)`.
#' @param by Optional grouping vector of the same length as `x`; quantiles are
#'   computed within each group.
#' @return Numeric vector of the same length as `x`, with attribute `"limits"`
#'   (a matrix of lower and upper limits, one row per group).
#' @examples
#' x <- c(-100, 1:98, 1000)
#' range(so_winsorize(x))
#' @export
so_winsorize <- function(x, probs = c(0.01, 0.99), by = NULL) {
  stopifnot(is.numeric(x), length(probs) == 2, probs[1] < probs[2])
  if (is.null(by)) by <- rep("all", length(x))
  stopifnot(length(by) == length(x))
  out <- x
  groups <- unique(by)
  lim <- matrix(NA_real_, length(groups), 2, dimnames = list(as.character(groups),
                                                             c("lower", "upper")))
  for (g in groups) {
    i <- which(by == g)
    q <- stats::quantile(x[i], probs, na.rm = TRUE, names = FALSE, type = 7)
    out[i] <- pmin(pmax(x[i], q[1]), q[2])
    lim[as.character(g), ] <- q
  }
  attr(out, "limits") <- lim
  out
}
