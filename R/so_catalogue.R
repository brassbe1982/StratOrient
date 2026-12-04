#' Orientation indices for the WBES Standardized Dataset
#'
#' Proposed orientation indices built from items of the periodic WBES
#' Standardized Dataset (so that they can be studied across many economies and
#' years, unlike the one-off Green Economy Module). `so_catalogue()` lists them
#' with their item coverage; `so_catalogue_index()` returns one specification;
#' `so_catalogue_prepare()` creates the component columns that are not stored in
#' `ComprehData5`.
#'
#' @param index Catalogue code: `"S-FIN"`, `"S-MKT"`, `"S-TECH"`, `"S-GOV"`,
#'   `"S-MGT"` or `"S-GRN"`.
#' @return `so_catalogue_index()`: an [so_index()] specification.
#'   `so_catalogue()`: a data frame with one row per index (components, raw items,
#'   surveys in which all items were asked, first and last year).
#' @details The catalogue is a proposal to be confirmed in applied work. Notes:
#' * S-FIN needs the yes/no credit item `k8` from the raw file (join it with
#'   [wbes_join_raw()]): the `ComprehData5` column `LineCredORLoanFinInst` holds
#'   `k82`, a different item.
#' * S-MKT and S-GOV use columns made by `so_catalogue_prepare()`: `exporter10`
#'   (direct exports at least 10% of sales, `d3c`) and `incorporated`
#'   (shareholding company, legal status `b1` codes 1-2).
#' * S-MGT items were asked from 2018 and S-GRN items from 2021-2023 only;
#'   [so_build()] sets the index to `NA` in surveys that did not ask them.
#' @examples
#' so_catalogue()[, c("index", "components", "surveys_all_asked", "first_year")]
#' so_catalogue_index("S-FIN")
#' @export
so_catalogue_index <- function(index = c("S-FIN", "S-MKT", "S-TECH", "S-GOV", "S-MGT", "S-GRN")) {
  index <- match.arg(index)
  note <- "Proposal (StratOrient catalogue); confirm components before use."
  switch(index,
    `S-FIN` = so_index("S_FIN", c(ACC = "ChecAndORSavAccOwnshp", OVD = "OverDraftFacility", LOAN = "k8"),
      description = paste("Formal financial inclusion: checking or savings account (k6), overdraft (k7),",
                          "credit line or loan from a financial institution (raw k8).", note)),
    `S-MKT` = so_index("S_MKT", c(CERT = "iCert", WEB = "web", EXP = "exporter10"),
      description = paste("Market visibility and signalling: international quality certification (b8),",
                          "own website (c22b), direct exporter (d3c >= 10%).", note)),
    `S-TECH` = so_index("S_TECH", c(RND = "RnDSpendgly", FLT = "ForgLicenTechUse", TRN = "formTraining"),
      description = paste("Technology and knowledge absorption: R&D spending (h8), foreign licensed",
                          "technology (e6), formal training (l10).", note)),
    `S-GOV` = so_index("S_GOV", c(AUD = "extAudit", CERT = "iCert", INC = "incorporated"),
      description = paste("Transparency and formal governance: external audit (k21), international",
                          "certification (b8), incorporation as a shareholding company (b1).", note)),
    `S-MGT` = so_index("S_MGT", c(KPI = "PerfIndMonitorg", TGT = "xtionProvisTarg", BON = "PerfBonusTarg"),
      description = paste("Management practices: performance indicators monitored (r2), production",
                          "targets (r4), bonuses tied to targets (r8); asked from 2018.", note)),
    `S-GRN` = so_index("S_GRN", c(CO2 = "C02Monitoring", ENM = "EnergMgtMeas3y"),
      description = paste("Green practices: CO2 emissions monitoring (ge7), energy management",
                          "measures (ge8d); asked from 2021-2023.", note))
  )
}

#' @rdname so_catalogue_index
#' @param threshold Share of firms answering for an item to count as asked in a
#'   survey (see [wbes_asked()]). Default 0.5.
#' @export
so_catalogue <- function(threshold = 0.5) {
  ids <- c("S-FIN", "S-MKT", "S-TECH", "S-GOV", "S-MGT", "S-GRN")
  raw_of <- c(ChecAndORSavAccOwnshp = "k6", OverDraftFacility = "k7", k8 = "k8", iCert = "b8",
              web = "c22b", exporter10 = "d3c", RnDSpendgly = "h8", ForgLicenTechUse = "e6",
              formTraining = "l10", extAudit = "k21", incorporated = "b1", PerfIndMonitorg = "r2",
              xtionProvisTarg = "r4", PerfBonusTarg = "r8", C02Monitoring = "ge7",
              EnergMgtMeas3y = "ge8d")
  s <- StratOrient::wbes_surveys
  do.call(rbind, lapply(ids, function(i) {
    sp <- so_catalogue_index(i)
    items <- unname(raw_of[sp$components])
    all_asked <- Reduce(`&`, lapply(items, function(it) wbes_asked(it, s$iso3, s$year, threshold)))
    yrs <- s$year[all_asked]
    data.frame(index = i, name = sp$name,
               components = paste(paste0(names(sp$components), "=", sp$components), collapse = "; "),
               raw_items = paste(items, collapse = "+"),
               surveys_all_asked = sum(all_asked), economies = length(unique(s$iso3[all_asked])),
               firms = sum(s$n_firms[all_asked]),
               first_year = if (length(yrs)) min(yrs) else NA_integer_,
               last_year = if (length(yrs)) max(yrs) else NA_integer_, stringsAsFactors = FALSE)
  }))
}

#' @rdname so_catalogue_index
#' @param data A WBES data frame (treated or raw item names).
#' @return `so_catalogue_prepare()`: `data` with `exporter10` and `incorporated`
#'   added when their source items (`d3c`, `legalStat` or `b1`) are present.
#' @export
so_catalogue_prepare <- function(data) {
  if ("d3c" %in% names(data)) {
    x <- suppressWarnings(as.numeric(data$d3c)); x[x < 0 | x > 100] <- NA
    data$exporter10 <- as.integer(x >= 10)
  }
  v <- .pick_col(data, c("legalStat", "b1"))
  if (!is.null(v)) {
    x <- suppressWarnings(as.numeric(as.character(data[[v]]))); x[x < 0] <- NA
    data$incorporated <- as.integer(x %in% c(1, 2)); data$incorporated[is.na(x)] <- NA
  }
  data
}
