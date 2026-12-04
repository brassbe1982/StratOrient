#' Continuous scores and typologies of an orientation index
#'
#' `so_score()` summarises the components of an index in one number per firm;
#' `so_typology()` groups firms into orientation types with k-means, with types
#' ordered and labelled by adoption so that results are reproducible.
#' `so_typology()` returns `NA` for firms with a missing component.
#'
#' @param data A data frame with the component columns (after [so_build()] for
#'   `source = "code_digits"` indices).
#' @param spec An [so_index()] specification.
#' @param method `"count"` (number of components adopted), `"share"` (count / K),
#'   `"normalized"` (count standardised to mean 0 and SD 1 over the data, the
#'   form of the `DSI` index in `ComprehData5`), `"entropy"` (components weighted
#'   by 1 minus their binary Shannon entropy, so rarer practices weigh more) or
#'   `"pca"` (first principal component of the standardised components, signed to
#'   increase with the count).
#' @param weights Optional weight column for the moments used by `"normalized"`,
#'   `"entropy"` and `"pca"`.
#' @return `so_score()`: numeric vector with attribute `"weights"` for
#'   `"entropy"` and `"pca"` (component weights or loadings).
#' @examples
#' spec <- so_index("TECH", c(RND = "RnDSpendgly", FLT = "ForgLicenTechUse",
#'                            TRN = "formTraining"))
#' summary(so_score(wbes_example, spec, "entropy"))
#' ty <- so_typology(wbes_example, spec, k = 3)
#' attr(ty, "profile")
#' @export
so_score <- function(data, spec, method = c("count", "share", "normalized", "entropy", "pca"),
                     weights = NULL) {
  method <- match.arg(method)
  B <- .bits(data, spec)
  w <- if (is.null(weights)) rep(1, nrow(B)) else as.numeric(data[[weights]])
  ok <- stats::complete.cases(B) & !is.na(w)
  cnt <- rowSums(B)
  wm <- function(x) sum(w[ok] * x[ok]) / sum(w[ok])
  switch(method,
    count = cnt,
    share = cnt / spec$K,
    normalized = { m <- wm(cnt); s <- sqrt(wm((cnt - m)^2)); (cnt - m) / s },
    entropy = {
      p <- apply(B, 2, wm)
      H <- ifelse(p <= 0 | p >= 1, 0, -(p * log2(p) + (1 - p) * log2(1 - p)))
      wt <- (1 - H) / sum(1 - H)
      out <- as.vector(B %*% wt)
      attr(out, "weights") <- stats::setNames(wt, names(spec$components))
      out
    },
    pca = {
      m <- apply(B, 2, wm); s <- sqrt(apply(sweep(B, 2, m)^2, 2, wm))
      Z <- sweep(sweep(B, 2, m), 2, s, "/")
      C <- stats::cov.wt(Z[ok, , drop = FALSE], wt = w[ok] / sum(w[ok]), method = "ML")$cov
      v <- eigen(C, symmetric = TRUE)$vectors[, 1]
      if (sum(v) < 0) v <- -v
      out <- as.vector(Z %*% v)
      attr(out, "weights") <- stats::setNames(v, names(spec$components))
      out
    })
}

#' @rdname so_score
#' @param k Number of types. Default 4.
#' @return `so_typology()`: a factor of types `T1` (lowest adoption) to `Tk`, with
#'   attribute `"profile"` (adoption rates of each component and size by type).
#' @details `so_typology()` needs no random numbers: k-means starts from the `k`
#'   most frequent distinct component patterns, so results do not depend on a
#'   seed (the `digital_cluster` typology of `ComprehData5` depended on
#'   `set.seed(123)` and on the order of its clusters).
#' @export
so_typology <- function(data, spec, k = 4L) {
  B <- .bits(data, spec)
  ok <- stats::complete.cases(B)
  X <- B[ok, , drop = FALSE]
  pat <- apply(X, 1, paste, collapse = "")
  freq <- sort(table(pat), decreasing = TRUE)
  if (length(freq) < k) stop("Only ", length(freq), " distinct patterns: use k <= ", length(freq), ".",
                             call. = FALSE)
  init <- X[match(names(freq)[seq_len(k)], pat), , drop = FALSE]
  km <- stats::kmeans(X, centers = init, iter.max = 100L)
  ord <- order(rowSums(km$centers), km$centers[, 1])
  type <- rep(NA_integer_, nrow(B))
  type[ok] <- match(km$cluster, ord)
  f <- factor(type, levels = seq_len(k), labels = paste0("T", seq_len(k)))
  prof <- as.data.frame(km$centers[ord, , drop = FALSE])
  names(prof) <- names(spec$components)
  prof <- cbind(type = levels(f), n = as.vector(table(f)), round(prof, 3))
  attr(f, "profile") <- prof
  f
}

## Component matrix (0/1, NA)
.bits <- function(data, spec) {
  stopifnot(inherits(spec, "so_index"))
  miss <- setdiff(spec$components, names(data))
  if (length(miss)) stop("Component columns not found: ", paste(miss, collapse = ", "),
                         ". For code_digits indices run so_build() first.", call. = FALSE)
  B <- vapply(spec$components, function(v) .as01(data[[v]]), numeric(nrow(data)))
  if (is.null(dim(B))) B <- matrix(B, nrow = nrow(data))
  colnames(B) <- names(spec$components)
  B
}
