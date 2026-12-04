## Synthetic data in the layout of the 2019-2020 ECA-MENA extract
gem_like <- function(n = 400, seed = 1) {
  set.seed(seed)
  d <- data.frame(a = stats::rbinom(n, 1, 0.9), b = stats::rbinom(n, 1, 0.4), c = stats::rbinom(n, 1, 0.5),
                  Region2 = sample(c("Europe", "MENA", "Central Asia"), n, TRUE))
  d$IDX <- paste(d$a, d$b, d$c, sep = "_")
  d
}

test_that("configurations follow binary counting with the first component leftmost", {
  expect_equal(so_configurations(3), c("0_0_0", "0_0_1", "0_1_0", "0_1_1",
                                       "1_0_0", "1_0_1", "1_1_0", "1_1_1"))
  expect_length(so_configurations(4), 16L)
  s <- so_index("X", c(A = "a", B = "b"))
  expect_equal(unname(s$labels), c("None", "B only", "A only", "A + B"))
  expect_error(so_index("X", c(A = "a")), "at least 2")
  expect_error(so_index("X", c("a", "b")), "named")
  expect_error(so_index("X", c(A = "a", B = "b"), labels = c(x = "y")), "configuration codes")
})

test_that("so_build codes, checks consistency and recodes 1/2 items", {
  d <- gem_like()
  s <- so_index("IDX", c(A = "a", B = "b", C = "c"))
  b <- so_build(d, s)
  expect_s3_class(b$IDX, "factor")
  expect_equal(levels(b$IDX), so_configurations(3))
  expect_equal(attr(b, "so_build")$share_consistent, 1)
  bad <- d; bad$IDX[1] <- if (bad$IDX[1] == "1_1_1") "0_0_0" else "1_1_1"
  expect_error(so_build(bad, s), "disagree")
  w <- d; w$b <- ifelse(w$b == 1, 1, 2); w$b[3] <- -9; w$IDX <- NULL
  bw <- so_build(w, s)
  expect_true(is.na(bw$IDX[3]))
  expect_equal(as.character(bw$IDX[-3]), d$IDX[-3])
})

test_that("code_digits indices decode components and honour check_cols", {
  d <- gem_like(); d$WebOrAPP <- d$c
  s <- so_index("IDX", c(F1 = "f1", F2 = "f2", F3 = "f3"), source = "code_digits",
                check_cols = c(F3 = "WebOrAPP"))
  b <- so_build(d, s)
  expect_equal(b$f1, d$a); expect_equal(b$f3, d$c)
  d$WebOrAPP[1] <- 1 - d$WebOrAPP[1]
  expect_error(so_build(d, s), "disagrees with column 'WebOrAPP'")
  d$IDX[2] <- "1_2_0"
  expect_error(so_build(d, s), "configuration codes")
})

test_that("not-asked WBES components give NA configurations", {
  s <- so_index("MGT", c(KPI = "PerfIndMonitorg", TGT = "xtionProvisTarg", BON = "PerfBonusTarg"))
  b <- so_build(wbes_example, s)
  expect_true(all(is.na(b$MGT[b$year < 2018])))
  expect_false(all(is.na(b$MGT[b$year >= 2018])))
  b2 <- so_build(wbes_example, s, require_asked = FALSE)
  expect_false(anyNA(b2$MGT))
})

test_that("superadditivity contrasts are those of the original studies", {
  sa <- so_contrast_superadditivity(3)
  expect_equal(sa$coef, c("1_1_1" = 1, "1_0_0" = -1, "0_1_0" = -1, "0_0_1" = -1))
  expect_equal(sa$baseline, "0_0_0")
  ia <- so_contrast_superadditivity(3, given = 1)
  expect_equal(ia$coef, c("1_1_1" = 1, "1_1_0" = -1, "1_0_1" = -1))
  expect_equal(ia$baseline, "1_0_0")
  expect_error(so_contrast(c("0_0_0" = 1), "0_0_0"), "baseline")
  expect_output(print(sa), "tau\\(1_1_1\\) - tau\\(1_0_0\\)")
})

test_that("design rules reproduce the series' choices on stylised cell counts", {
  s <- so_index("IDX", c(A = "a", B = "b", C = "c"))
  mk <- function(n, groups = list(Full = n)) {
    out <- do.call(rbind, lapply(names(groups), function(g)
      data.frame(group = g, configuration = so_configurations(3), label = "", n = groups[[g]],
                 share = groups[[g]] / sum(groups[[g]]), wshare = NA, small = groups[[g]] < 100)))
    attr(out, "small") <- 100L; out
  }
  ## FIVI full sample and Europe (0_0_0 = 35 in Europe)
  fivi <- c(547, 51, 58, 36, 3810, 1418, 1772, 2018)
  eur <- c(35, 10, 12, 8, 1900, 700, 900, 813)
  d <- so_choose_design(mk(fivi, list(Full = fivi, Europe = eur)), s)
  expect_equal(d$type, "alternative_baseline")
  expect_equal(d$interaction$baseline, "1_0_0")
  expect_equal(d$interaction$arms, c("1_0_1", "1_1_0", "1_1_1"))
  ## CO2MSI: three small partial cells
  co2 <- c(8035, 63, 90, 68, 974, 205, 103, 172)
  expect_equal(so_choose_design(mk(co2), s)$type, "rare_adoption")
  expect_equal(so_choose_design(mk(co2), s)$interaction$baseline, "1_0_0")
  ## UMSI and SGPII: standard
  expect_equal(so_choose_design(mk(c(4612, 1638, 203, 308, 676, 888, 312, 1073)), s)$type, "standard")
  sg <- so_choose_design(mk(c(3964, 111, 1118, 88, 1795, 85, 2298, 251)), s)
  expect_equal(sg$type, "standard"); expect_null(sg$interaction)
  ## GSVI: standard with the optional interaction panel (75% adopt nothing)
  gs <- so_choose_design(mk(c(7291, 446, 160, 108, 676, 301, 344, 384)), s)
  expect_equal(gs$type, "standard"); expect_equal(gs$interaction$baseline, "1_0_0")
})

test_that("so_cells counts by group and flags small cells", {
  d <- so_build(gem_like(), so_index("IDX", c(A = "a", B = "b", C = "c")))
  s <- so_index("IDX", c(A = "a", B = "b", C = "c"))
  cl <- so_cells(d, s, by = "Region2", small = 20)
  expect_equal(sort(unique(cl$group)), sort(c("Full", "Central Asia", "Europe", "MENA")))
  expect_equal(sum(cl$n[cl$group == "Full"]), 400L)
  expect_equal(cl$small, cl$n < 20)
  expect_equal(sum(cl$share[cl$group == "Europe"]), 1)
})

test_that("the eight legacy specifications are complete and valid", {
  tab <- so_legacy_indices()
  expect_equal(nrow(tab), 8L)
  for (i in tab$index) {
    s <- so_legacy_index(i)
    expect_s3_class(s, "so_index")
    expect_equal(s$K, 3L)
    expect_length(s$labels, 8L)
    expect_s3_class(s$design, "so_design")
    expect_true(length(s$contrasts) >= 1)
    expect_equal(s$settings$weight, "wmedian")
  }
  expect_equal(so_legacy_index("FIVI")$design$interaction$baseline, "1_0_0")
  expect_equal(so_legacy_index("SGPII")$check_cols, c(POLT = "WebOrAPP"))
  expect_equal(so_legacy_index("EMSI")$source, "code_digits")
  expect_equal(names(so_legacy_index("GSVI")$contrasts), c("Three-way", "MRECCI x CRCAES | objectives"))
  expect_equal(so_legacy_index("ISVI")$linked_outcomes, c("ProdServInnov", "ProcessInnov"))
})

test_that("catalogue specifications and coverage", {
  cat <- so_catalogue()
  expect_equal(cat$index, c("S-FIN", "S-MKT", "S-TECH", "S-GOV", "S-MGT", "S-GRN"))
  expect_gt(cat$surveys_all_asked[cat$index == "S-FIN"], 350L)
  expect_gte(cat$first_year[cat$index == "S-MGT"], 2018L)
  p <- so_catalogue_prepare(data.frame(d3c = c(0, 10, 50, -9), legalStat = c(1, 3, 2, NA)))
  expect_equal(p$exporter10, c(0L, 1L, 1L, NA))
  expect_equal(p$incorporated, c(1L, 0L, 1L, NA))
  expect_equal(so_catalogue_index("S-GRN")$K, 2L)
})

test_that("scores and typologies", {
  s <- so_index("TECH", c(RND = "RnDSpendgly", FLT = "ForgLicenTechUse", TRN = "formTraining"))
  cnt <- so_score(wbes_example, s, "count")
  expect_true(all(cnt %in% 0:3))
  z <- so_score(wbes_example, s, "normalized")
  expect_equal(mean(z), 0, tolerance = 1e-10)
  e <- so_score(wbes_example, s, "entropy")
  expect_equal(sum(attr(e, "weights")), 1)
  p <- so_score(wbes_example, s, "pca")
  expect_gt(stats::cor(p, cnt), 0.5)
  t1 <- so_typology(wbes_example, s, k = 3)
  t2 <- so_typology(wbes_example, s, k = 3)
  expect_identical(t1, t2)
  prof <- attr(t1, "profile")
  expect_true(all(diff(rowSums(prof[, c("RND", "FLT", "TRN")])) >= 0))
})
