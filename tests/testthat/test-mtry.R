test_that("so_learner_ranger(mtry =) validates its argument and keeps the default", {
  expect_null(so_learner_ranger()$mtry)
  expect_equal(so_learner_ranger(mtry = 3)$mtry, 3)
  expect_true(is.function(so_learner_ranger(mtry = function(p) p)$mtry))
  expect_error(so_learner_ranger(mtry = 0), "mtry")
  expect_error(so_learner_ranger(mtry = 2.5), "mtry")
  expect_error(so_learner_ranger(mtry = "all"), "mtry")
  expect_output(print(so_learner_ranger()), "mtry default")
  expect_output(print(so_learner_ranger(mtry = 4)), "mtry 4")
  expect_equal(StratOrient:::.ranger_mtry(so_learner_ranger(mtry = 50), 6), 6L)
  expect_equal(StratOrient:::.ranger_mtry(so_learner_ranger(mtry = function(p) p / 3), 9), 3L)
  expect_null(StratOrient:::.ranger_mtry(list(type = "ranger"), 9))   # learner stored before 0.1.1
})

test_that("mtry = NULL reproduces fits with learners stored before 0.1.1", {
  skip_if_not_installed("ranger")
  set.seed(3); X <- matrix(rnorm(600), 200, 3, dimnames = list(NULL, c("a", "b", "c"))); y <- X[, 1] + rnorm(200); t <- rbinom(200, 1, 0.5)
  new <- so_learner_ranger(num.trees = 30L)
  old <- new; old$mtry <- NULL; old <- unclass(old)[setdiff(names(old), "mtry")]; class(old) <- "so_learner"
  expect_false("mtry" %in% names(old))
  expect_identical(StratOrient:::.fit_reg(new, X, y, X), StratOrient:::.fit_reg(old, X, y, X))
  expect_identical(StratOrient:::.fit_prob(new, X, t, X), StratOrient:::.fit_prob(old, X, t, X))
  ## and a different mtry changes the forest
  all3 <- so_learner_ranger(num.trees = 30L, mtry = 3)
  expect_false(identical(StratOrient:::.fit_reg(all3, X, y, X), StratOrient:::.fit_reg(new, X, y, X)))
})

test_that("so_ate_joint runs with a forest that considers every column", {
  skip_on_cran()
  skip_if_not_installed("ranger")
  s <- so_sim(n = 1500, seed = 7, het = 0, complementarity = 0, weights = FALSE)
  spec <- attr(s, "spec")
  jt <- so_ate_joint(s, spec, "y", learner = so_learner_ranger(num.trees = 50L, mtry = function(p) p))
  expect_true(all(is.finite(jt$results$ATE)))
  expect_equal(nrow(jt$results), 7)
})
