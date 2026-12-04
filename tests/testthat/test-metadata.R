test_that("metadata tables are consistent", {
  expect_equal(nrow(wbes_surveys), 471L)
  expect_equal(length(unique(wbes_surveys$iso3)), 181L)
  expect_false(anyDuplicated(paste(wbes_surveys$iso3, wbes_surveys$year)) > 0)
  expect_true(all(wbes_surveys$wb_region %in% c("AFR", "EAP", "ECA", "LAC", "MNA", "SAR", "NA")))
  expect_true(all(wbes_availability$share_asked > 0 & wbes_availability$share_asked <= 1))
  expect_true(all(paste(wbes_availability$iso3, wbes_availability$year) %in%
                    paste(wbes_surveys$iso3, wbes_surveys$year)))
  src <- unlist(strsplit(wbes_derived$items, "+", fixed = TRUE))
  expect_true(all(src %in% wbes_items$item))
  expect_true(all(wbes_countries$iso3 %in% wbes_surveys$iso3))
})

test_that("the legacy ECA-MENA rates equal the shipped WDI rates", {
  for (y in 2017:2019) {
    leg <- fx_gem_legacy[[paste0("fx_", y)]]
    new <- fx_wdi$fx[match(paste(fx_gem_legacy$iso3, y), paste(fx_wdi$iso3, fx_wdi$year))]
    expect_equal(new, leg, tolerance = 1e-12)
  }
})

test_that("known coverage facts hold", {
  cov <- wbes_coverage(c("ge7", "r2", "k6"))
  expect_equal(cov$first_year[cov$item == "ge7"], 2021L)
  expect_gt(cov$share_surveys[cov$item == "k6"], 0.99)
  expect_false(wbes_asked("ge7", "KEN", 2018))
  expect_true(wbes_asked("k6", "KEN", 2018))
  byreg <- wbes_coverage("r2", by = "wb_region")
  expect_equal(sum(byreg$surveys), nrow(wbes_surveys))
})
