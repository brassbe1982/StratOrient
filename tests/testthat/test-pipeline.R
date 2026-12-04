pipe_data <- function() {
  spec <- so_index("FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility", LOAN = "k8"),
                   design = so_design("alternative_baseline", K = 3,
                                      interaction = list(baseline = "1_0_0", arms = c("1_0_1", "1_1_0", "1_1_1"))),
                   contrasts = list(`Three-way` = so_contrast_superadditivity(3),
                                    Int = so_contrast_superadditivity(3, given = 1)),
                   settings = list(weight = "wt_rs", interaction_label = "banked"))
  d <- so_build(wbes_outcomes(wbes_example), spec)
  d <- d[!is.na(d$FIN), ]
  d$w <- d$wt_rs
  d$w2 <- d$wt_rs * (1 + (d$idstd %% 3) / 10)
  list(spec = spec, samples = list(Full = d, AFR = d[d$wb_region == "AFR", ], Other = d[d$wb_region != "AFR", ]))
}

test_that("so_pipeline runs every step and so_write_tables writes the series' files", {
  p <- pipe_data()
  res <- so_pipeline(p$samples, p$spec, outcomes = c("lnSales_usd", "sales_growth", "product_innov"),
                     alt_weights = "w2", binary = "product_innov", learner = so_learner_lm(),
                     controls = c("nyearsOper", "l1", "femOwner"), factors = c(country = "CNTname"), top = 12)
  expect_s3_class(res, "so_results")
  expect_output(print(res), "so_results")
  expect_equal(sort(unique(res$estimates$panel)), c("interaction", "primary"))
  expect_equal(nrow(res$estimates), 3 * 2 * 3 * (7 + 3))     # samples x methods x outcomes x arms
  expect_equal(unique(res$contrasts$Contrast), c("Three-way", "Int"))
  expect_equal(unique(res$alt_weights$weight), c("wt_rs", "w2"))
  expect_true("DML-banked" %in% res$evalues$Estimator)
  expect_equal(unique(res$heterogeneity$Estimator), c("DR", "DML"))
  expect_equal(rownames(res$correlations)[1:3], c("ACC", "OVD", "LOAN"))
  out <- file.path(tempdir(), "pipe_tables")
  files <- basename(so_write_tables(res, out))
  expect_true(all(c("DR_estimates_all_samples.csv", "DML_estimates_all_samples.csv", "tab02_adoption.csv",
                    "tab04_mds.csv", "tab11_contrasts.csv", "tab12_evalues.csv", "tab14_interaction_contrasts.csv",
                    "tab15_interaction_heterogeneity.csv", "tabA4_alt_weights_summary.csv",
                    "agreement_dr_dml.csv") %in% files))
  cmp <- so_compare_tables(out, out)
  expect_true(all(cmp$status == "PASS"))
})

test_that("so_pipeline without causal estimation and with a single sample", {
  p <- pipe_data()
  res <- so_pipeline(p$samples["Full"], p$spec, outcomes = c("lnSales_usd", "sales_growth"),
                     alt_weights = NULL, causal = FALSE)
  expect_null(res$estimates); expect_null(res$heterogeneity)
  expect_equal(names(res$dominance$mds), c("FIN", "Label", "Full"))
  expect_error(so_pipeline(p$samples$Full, p$spec, "lnSales_usd"), "named list")
})

test_that("so_compare_tables detects differences, renames columns and pairs files", {
  a <- file.path(tempdir(), "cmp_a"); b <- file.path(tempdir(), "cmp_b")
  dir.create(a, showWarnings = FALSE); dir.create(b, showWarnings = FALSE)
  x <- data.frame(cfg = c("0_1", "1_0"), est = c(1, 2), sig = c("*", ""), flag = c(TRUE, FALSE))
  utils::write.csv(x, file.path(a, "t.csv"), row.names = FALSE)
  y <- x[2:1, ]; y$sig <- c("", "**")                # reordered rows; stars differ but are not keys
  utils::write.csv(y, file.path(b, "t.csv"), row.names = FALSE)
  expect_equal(so_compare_tables(a, b)$status, "PASS")
  y$est[1] <- 2.5
  utils::write.csv(y, file.path(b, "t.csv"), row.names = FALSE)
  r <- so_compare_tables(a, b)
  expect_equal(r$status, "FAIL"); expect_equal(r$max_abs_diff, 0.5); expect_equal(r$worst_column, "est")
  names(y)[2] <- "estimate"; y$est <- NULL; y$estimate[1] <- 2
  utils::write.csv(y, file.path(b, "u.csv"), row.names = FALSE)
  r2 <- so_compare_tables(a, b, files = c(t.csv = "u.csv"), rename = c(estimate = "est"))
  expect_equal(r2$file, "u.csv"); expect_equal(r2$status, "PASS")
  expect_equal(so_compare_tables(a, b, files = c(t.csv = "none.csv"))$status, "MISSING")
})

test_that("legacy settings carry the study-specific choices", {
  expect_equal(so_legacy_index("FIVI")$settings$interaction_label, "banked")
  expect_equal(so_legacy_index("CO2MSI")$settings$interaction_label, "measuring")
  expect_false(so_legacy_index("GSVI")$settings$evalue_interaction)
  expect_equal(so_legacy_index("UMSI")$settings$evalue_continuous, "lnSales")
  expect_length(so_legacy_index("EMSI")$settings$outcome_short, 4L)
  expect_error(so_replicate_legacy("FIVI", tempdir()), "Missing files")
})
