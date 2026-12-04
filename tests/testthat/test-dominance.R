## A 2-component index with hand-checkable means
toy <- function() {
  spec <- so_index("T", c(A = "a", B = "b"))
  d <- data.frame(a = c(0, 0, 0, 1, 1, 1, 0, 1), b = c(0, 0, 1, 0, 0, 1, 1, 1),
                  y1 = c(1, 3, 5, 4, 4, 9, 5, 9), y2 = c(0, 0, 1, 1, 1, 0, 1, 0),
                  w = c(1, 1, 2, 1, 1, 1, 2, 1))
  list(spec = spec, d = so_build(d, spec))
}

test_that("weighted means and Kish standard errors", {
  t <- toy()
  wm <- so_wmeans(t$d, t$spec, c("y1", "y2"), weights = "w", small = 2)
  expect_s3_class(wm, "so_wmeans")
  expect_equal(wm$n, c(2L, 2L, 2L, 2L))
  expect_equal(wm$y1_mean, c(2, 5, 4, 9))
  ## Kish SE for 0_0: values 1, 3, weights 1, 1: v = 1, n_eff = 2
  expect_equal(wm$y1_se[1], sqrt(1 / 2))
  expect_equal(wm$y1_se[3], 0)
  expect_false(any(wm$small))
  u <- so_wmeans(t$d, t$spec, "y1", weights = NULL)
  expect_equal(u$y1_mean, c(2, 5, 4, 9))
  expect_error(so_wmeans(t$d, t$spec, "nope"), "not found")
})

test_that("dominance, MDS, wins and Pareto", {
  t <- toy()
  wm <- so_wmeans(t$d, t$spec, c("y1", "y2"), weights = "w")
  dom <- so_dominance(wm)
  expect_equal(dom$y1$D["1_1", ], c("0_0" = 1L, "0_1" = 1L, "1_0" = 1L, "1_1" = 0L))
  expect_equal(dom$y1$Delta["1_1", "0_0"], 7)
  ## y2 means: 0, 1, 1, 0 -> 0_1 and 1_0 beat 0_0 and 1_1 on y2
  m <- so_mds(dom)
  expect_equal(unname(m["1_1"]), 3 / 6)
  expect_equal(unname(m["0_1"]), (2 + 2) / 6)
  w <- so_wins(dom)
  expect_equal(w$Total[w$T == "0_0"], 0)
  expect_equal(w$MDS, sort(w$MDS, decreasing = TRUE))
  p <- so_pareto(wm)
  expect_equal(p$frontier, c("0_1", "1_1"))
  expect_true(all(c("0_0", "1_0") %in% p$dominated))
  expect_equal(so_pareto(wm, exclude = "1_1")$frontier, "0_1")
})

test_that("entropy CEI and PCA composite", {
  t <- toy()
  wm <- so_wmeans(t$d, t$spec, c("y1", "y2"), weights = "w")
  cei <- so_cei(wm)
  expect_equal(sum(cei$weights), 1)
  expect_true(all(cei$Y_norm >= 0 & cei$Y_norm <= 1))
  ## y2 (means 0, 1, 1, 0) has lower entropy than y1, so it carries most weight
  expect_gt(cei$weights[["y2"]], cei$weights[["y1"]])
  expect_equal(unname(cei$CEI[rownames(cei$Y_norm)]), as.vector(cei$Y_norm %*% cei$weights))
  expect_equal(names(cei$CEI)[1], "0_1")
  pc <- so_pca(wm)
  expect_gt(pc$loadings[["y1"]], 0)
  expect_equal(sum(pc$EVR), 1)
  expect_equal(length(pc$PC1), 4L)
  ## the sign follows the chosen outcome
  expect_gt(so_pca(wm, sign_outcome = "y2")$loadings[["y2"]], 0)
})

test_that("dominance network and threshold sensitivity", {
  t <- toy()
  wm <- so_wmeans(t$d, t$spec, c("y1", "y2"), weights = "w")
  dom <- so_dominance(wm)
  net <- so_network(dom, threshold = 1)
  expect_equal(net$win_counts["0_1", "0_0"], 2)
  cen <- net$centrality
  expect_equal(cen$out_degree[cen$T == "1_1"], 3)
  expect_equal(cen$in_degree[cen$T == "0_0"], 3)
  s <- so_network_sensitivity(dom, 1:2)
  expect_equal(names(s), c("T", "out_degree_>=1", "out_degree_>=2", "in_degree_>=1", "in_degree_>=2"))
  expect_equal(s[["out_degree_>=2"]][s$T == "0_1"], 1)
  skip_if_not_installed("igraph")
  expect_true(all(is.finite(cen$eigenvector)))
})

test_that("so_dominance_tables assembles the series' tables", {
  spec <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility", LOAN = "k8"))
  d <- so_build(wbes_outcomes(wbes_example), spec)
  tabs <- so_dominance_tables(list(Full = d, AFR = d[d$wb_region == "AFR", ]), spec,
                              c("lnSales_usd", "sales_growth", "emp_growth"), weights = "wt_rs",
                              small = 30)
  expect_equal(names(tabs$mds), c("FIN", "Label", "Full", "AFR"))
  expect_equal(nrow(tabs$composite), 8L)
  expect_equal(tabs$composite$Rank, sort(tabs$composite$Rank))
  expect_equal(tabs$pareto$Region, c("Full", "AFR"))
  expect_equal(unique(tabs$wmeans_by_sample$Region), "AFR")
  expect_equal(dim(tabs$pairwise_first_outcome), c(8L, 8L))
  ## the simulated truth: more financial instruments, higher log sales
  wm <- tabs$wm$Full
  expect_gt(wm$lnSales_usd_mean[wm$FIN == "1_1_1"], wm$lnSales_usd_mean[wm$FIN == "0_0_0"])
  expect_error(so_dominance_tables(d, spec, "lnSales_usd"), "named list")
})

test_that("descriptives and correlations", {
  s <- so_describe(data.frame(x = c(1, 2, 3, NA), y = c(10, 20, 30, 40)), c("x", "y"),
                   labels = c("X", "Y"), scale = c(1, 10))
  expect_equal(s$Mean, c(2, 2.5)); expect_equal(s$N, c(3L, 4L)); expect_equal(s$Max[2], 4)
  C <- so_correlations(data.frame(x = 1:5, y = c(2, 4, 6, 8, 10)), c("x", "y"))
  expect_equal(C[1, 2], 1)
})
