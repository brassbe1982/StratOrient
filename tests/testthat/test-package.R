test_that("package loads and reports its version", {
  expect_true(is.character(as.character(utils::packageVersion("StratOrient"))))
})
