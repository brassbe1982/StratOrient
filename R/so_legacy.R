#' Specifications of the eight WBES ECA-MENA strategy-index studies
#'
#' Returns the [so_index()] specification of one of the eight ECA-MENA strategy-index studies
#' on the 2019-2020 WBES surveys of Europe, Central Asia and MENA (41 economies,
#' 9,710 firms, Green Economy Module): components, configuration labels, the
#' original causal design and contrasts, and the analysis settings of the
#' replication packages (outcomes, controls, weights, cross-fitting, samples).
#'
#' @param index One of `"EVMSSI"`, `"ISVI"`, `"FIVI"`, `"EMSI"`, `"UMSI"`,
#'   `"CO2MSI"`, `"GSVI"`, `"SGPII"`.
#' @return `so_legacy_index()`: an `so_index` object. `so_legacy_indices()`: a data
#'   frame summarising the eight studies.
#' @details The designs are those of the original studies, which follow the cell-size rules of
#'   [so_choose_design()] with one judgement call: ISVI (77% of firms with no
#'   component) used the standard design without the optional interaction panel
#'   that GSVI (75%) added. EMSI and SGPII components are decoded from the
#'   digits of the stored index; SGPII bit 3 (political ties, WBES item OCTMBEAPP)
#'   is stored in the extract as `WebOrAPP`, and the two must agree.
#' @examples
#' so_legacy_index("FIVI")
#' so_legacy_indices()[, c("index", "components", "design")]
#' @export
so_legacy_index <- function(index = c("EVMSSI", "ISVI", "FIVI", "EMSI", "UMSI",
                                      "CO2MSI", "GSVI", "SGPII")) {
  index <- match.arg(index)
  sa <- so_contrast_superadditivity(3)
  ia <- so_contrast_superadditivity(3, given = 1)
  inter <- list(baseline = "1_0_0", arms = c("1_0_1", "1_1_0", "1_1_1"))
  innov <- c("ProdServInnov", "ProcessInnov")
  L <- function(...) { x <- c(...); names(x) <- so_configurations(3); x }
  ref <- function(title) paste0("Niankara, I. ", title, ". WBES 2019-2020 ECA-MENA surveys.")
  switch(index,
    EVMSSI = so_index("EVMSSI",
      c(MBOTA = "inBusMembOrgaTraAssoc", IRQC = "iQCert", OWMA = "Web"),
      labels = L("No Signaling", "Digital Only", "Certification Only", "Cert + Digital",
                 "Network Only", "Network + Digital", "Network + Cert", "Full Multi-Channel"),
      design = so_design("standard", K = 3, rationale = "original design"),
      contrasts = list(`Three-way` = sa), contrast_outcomes = innov,
      settings = .legacy_settings(),
      description = "External validation and market signalling: business association membership, international quality certification, own website.",
      reference = ref("Comparative Effectiveness Analysis of Firms' External Validation and Market Signaling Strategies in Europe, Central Asia and MENA Markets")),
    ISVI = so_index("ISVI",
      c(CIR = "ClosedRnDInnov", OIR = "OpenRnDInnov", OIK = "OpenKnownlgInnov"),
      labels = L("No Knowledge Sourcing", "External Knowledge Only", "Contracted R&D Only",
                 "Contracted R&D + Knowledge", "In-house R&D Only", "In-house R&D + Knowledge",
                 "In-house + Contracted R&D", "Full Portfolio"),
      design = so_design("standard", K = 3,
                         rationale = "original design; 77% of firms adopt nothing and the optional interaction panel was not used"),
      contrasts = list(`Three-way` = sa), contrast_outcomes = innov, linked_outcomes = innov,
      settings = .legacy_settings(),
      description = "Open versus closed innovation sourcing: in-house R&D, contracted R&D, external knowledge.",
      reference = ref("Open versus Closed Innovation Strategies and Firm Performance in Europe, Central Asia and MENA: A Multidimensional Causal Dominance Analysis of Innovation Strategy Portfolios")),
    FIVI = so_index("FIVI",
      c(CSAO = "ChecAndORSavAccOwnshp", OF = "OverDraftFacility", CLLFI = "CredLineLoanFInst"),
      labels = L("Financially Excluded", "Loan Only (No Account)", "Overdraft Only (No Account)",
                 "Overdraft + Loan (No Account)", "Account Only", "Account + Loan",
                 "Account + Overdraft", "Full Inclusion"),
      design = so_design("alternative_baseline", K = 3, interaction = inter,
                         rationale = "original design: 92.9% hold an account; 0_0_0 has 35 firms in Europe"),
      contrasts = list(`OF x CLLFI | account` = ia),
      settings = .legacy_settings(interaction_label = "banked"),
      description = "Formal financial inclusion: checking or savings account, overdraft facility, credit line or loan from a financial institution.",
      reference = ref("Formal Financial Inclusion Strategies and Firm Performance in Europe, Central Asia and MENA: Account, Overdraft and Credit Portfolios in a Causal Multidimensional Dominance Framework")),
    EMSI = so_index("EMSI", c(ECM3Y = "ECM3Y", ECT3Y = "ECT3Y", AEEM = "AEEM"),
      labels = L("No Energy Management", "Efficiency Measures Only", "Targets Only",
                 "Targets + Measures", "Monitoring Only", "Monitoring + Measures",
                 "Monitoring + Targets", "Full Energy Management"),
      source = "code_digits", code_col = "EMSI",
      design = so_design("standard", K = 3, rationale = "original design"),
      contrasts = list(`Three-way` = sa,
                       MxT = so_contrast(c("1_1_0" = 1, "1_0_0" = -1, "0_1_0" = -1), "0_0_0",
                                         "monitoring x targets: do targets need monitoring?")),
      settings = .legacy_settings(),
      description = "Energy management: energy consumption monitoring, energy targets, energy-efficiency measures (last 3 years).",
      reference = ref("Energy Management Strategies and Firm Performance in Europe, Central Asia and MENA: Monitoring, Targets and Efficiency Measures in a Causal Multidimensional Dominance Framework")),
    UMSI = so_index("UMSI", c(EM = "Enrgy_Mgt", WM = "Water_MGT", WR = "WasteMinMGt_Recycling"),
      labels = L("No Resource Management", "Waste Only", "Water Only", "Water + Waste",
                 "Energy Only", "Energy + Waste", "Energy + Water", "Full Resource Management"),
      design = so_design("standard", K = 3, rationale = "original design; all cells >= 200"),
      contrasts = list(`Three-way` = sa),
      settings = .legacy_settings(evalue_continuous = "lnSales"),
      description = "Resource-efficiency management: energy, water, and waste minimisation and recycling.",
      reference = ref("Resource-Efficiency Management Strategies and Firm Performance in Europe, Central Asia and MENA: Energy, Water and Waste Portfolios in a Causal Multidimensional Dominance Framework")),
    CO2MSI = so_index("CO2MSI",
      c(CE3Y = "CO2Emit3y", CMSC3Y = "CO2MonitSupChain3y", CET3Y = "CO2EmissionTargt3y"),
      labels = L("No Carbon Management", "Targets Only", "Supply-Chain Monitoring Only",
                 "Supply Chain + Targets", "Emissions Measurement Only", "Measurement + Targets",
                 "Measurement + Supply Chain", "Full Carbon Management"),
      design = so_design("rare_adoption", K = 3, interaction = inter,
                         rationale = "original design: 82.7% adopt nothing; 0_0_1, 0_1_0, 0_1_1 < 100; measuring-firm panel (baseline 1_0_0)"),
      contrasts = list(`CMSC3Y x CET3Y | measuring` = ia),
      settings = .legacy_settings(interaction_label = "measuring"),
      description = "Carbon management: CO2 emissions measurement, supply-chain emissions monitoring, emission targets (last 3 years).",
      reference = ref("Carbon Management Strategies and Firm Performance in Europe, Central Asia and MENA: Emissions Measurement, Supply-Chain Monitoring and Targets in a Causal Multidimensional Dominance Framework")),
    GSVI = so_index("GSVI",
      c(SOMECCI = "ClimateStratObj", MRECCI = "ManagRespEnvClimChg", CRCAES = "CustomReqCertAdhEnvStd"),
      labels = L("No Green Governance", "Customer Requirements Only", "Climate Manager Only",
                 "Manager + Requirements", "Climate Objectives Only", "Objectives + Requirements",
                 "Objectives + Manager", "Full Green Governance"),
      design = so_design("standard", K = 3, interaction = inter,
                         rationale = "original design: 75.1% adopt nothing; three-way test vs 0_0_0 plus objective-setter panel (baseline 1_0_0)"),
      contrasts = list(`Three-way` = sa, `MRECCI x CRCAES | objectives` = ia),
      settings = .legacy_settings(evalue_interaction = FALSE),
      description = "Green strategic governance: climate strategic objectives, management responsibility for environment and climate, customer environmental certification requirements.",
      reference = ref("Green Strategic Governance and Firm Performance in Europe, Central Asia and MENA: Climate Objectives, Management Accountability and Customer Environmental Requirements in a Causal Multidimensional Dominance Framework")),
    SGPII = so_index("SGPII", c(FWBS = "FWBS", BDSB = "BDSB", POLT = "POLT"),
      labels = L("Minimal Governance", "Political Ties Only", "Board Only", "Board + Political Ties",
                 "Strategy Only", "Strategy + Political Ties", "Formal Governance",
                 "Full Governance-Political Hybrid"),
      source = "code_digits", code_col = "SGPII", check_cols = c(POLT = "WebOrAPP"),
      design = so_design("standard", K = 3, rationale = "original design"),
      contrasts = list(`Three-way` = sa,
                       SxB = so_contrast(c("1_1_0" = 1, "1_0_0" = -1, "0_1_0" = -1), "0_0_0",
                                         "written strategy x board"),
                       `P|SB` = so_contrast(c("1_1_1" = 1, "1_1_0" = -1), "0_0_0",
                                            "political increment on formal governance"),
                       `P|S` = so_contrast(c("1_0_1" = 1, "1_0_0" = -1), "0_0_0",
                                           "political increment on strategy only (1_0_1 small)")),
      settings = .legacy_settings(),
      description = "Formal governance and political embeddedness: formal written business strategy, board of directors, political ties (bit 3 = WBES OCTMBEAPP, stored as WebOrAPP).",
      reference = ref("Formal Governance, Political Embeddedness and Firm Performance in Europe, Central Asia and MENA: Written Strategy, Boards and Political Ties in a Causal Multidimensional Dominance Framework"))
  )
}

#' @rdname so_legacy_index
#' @export
so_legacy_indices <- function() {
  ids <- c("EVMSSI", "ISVI", "FIVI", "EMSI", "UMSI", "CO2MSI", "GSVI", "SGPII")
  do.call(rbind, lapply(ids, function(i) {
    s <- so_legacy_index(i)
    data.frame(index = i,
               components = paste(paste0(names(s$components), "=", s$components), collapse = "; "),
               source = s$source, design = format(s$design),
               contrasts = paste(names(s$contrasts), collapse = "; "),
               contrast_outcomes = if (is.null(s$contrast_outcomes)) "all" else
                 paste(s$contrast_outcomes, collapse = ", "),
               stringsAsFactors = FALSE)
  }))
}

## Shared settings of the eight replication packages (00_setup.R)
.legacy_settings <- function(interaction_label = NULL, evalue_continuous = NULL, evalue_interaction = TRUE) {
  list(data = "gem",
       files = c(Full = "WBES_ECA_MENA_datF.csv", Europe = "WBES_ECA_MENA_datF_Europe.csv",
                 `MENA & CA` = "WBES_ECA_MENA_datF_MENASIA.csv"),
       outcomes = c("lnSales", "RevGrwthRate3", "ProdServInnov", "ProcessInnov"),
       outcome_short = c("ln Sales", "Rev. Gr.", "P. Inn.", "Pr. Inn."),
       outcome_labels = c("Log sales (USD)", "Revenue Growth (%)", "Product Innovation",
                          "Process Innovation"),
       controls = c("nyearsOper", "nFulTimEmplyLFY", "femOwner", "MangYrExpSect"),
       sector = "stratificationsectorcodex", top_sectors = 20L,
       country = "CNTname", top_countries = 15L,
       weight = "wmedian", alt_weights = c("wstrict", "wweak"),
       winsorize = list(var = "RevGrwthRate3", probs = c(0.01, 0.99), within = "sample"),
       sales = "Sales", fx_table = "fx_gem_legacy",
       small_cell = 100L, folds = 3L, ps_clip = 0.05, seed = 42L,
       learner = list(num.trees = 100L, max.depth = 4L, min.node.size = 5L),
       interaction_label = interaction_label, evalue_continuous = evalue_continuous,
       evalue_interaction = evalue_interaction)
}

#' Replicate one of the eight ECA-MENA strategy-index studies
#'
#' Reads the three 2019-2020 extracts, applies the study's specification
#' ([so_legacy_index()]) and runs [so_pipeline()] with the study's settings;
#' optionally writes all tables with [so_write_tables()].
#'
#' @param index Study code, see [so_legacy_index()].
#' @param data_dir Folder with the three `WBES_ECA_MENA_datF*.csv` extracts.
#' @param out_dir Optional folder for the tables.
#' @param causal Run the causal estimators (a few minutes). Default `TRUE`.
#' @param ... Passed to [so_pipeline()].
#' @return The [so_pipeline()] result, invisibly when `out_dir` is given.
#' @examples
#' \dontrun{
#' res <- so_replicate_legacy("FIVI", "path/to/Before_upgraded-Full_Length",
#'                            out_dir = "FIVI_tables")
#' res$dominance$mds
#' }
#' @export
so_replicate_legacy <- function(index, data_dir, out_dir = NULL, causal = TRUE, ...) {
  spec <- so_legacy_index(index)
  samples <- lapply(so_gem_samples(data_dir, weight = spec$settings$weight), function(d)
    so_build(d, spec, require_asked = FALSE))
  res <- so_pipeline(samples, spec, causal = causal, ...)
  if (!is.null(out_dir)) {
    so_write_tables(res, out_dir)
    return(invisible(res))
  }
  res
}

#' Read the 2019-2020 ECA-MENA samples of the legacy studies
#'
#' Reads the three extracts (full sample, Europe, MENA and Central Asia), converts
#' sales to US dollars with the legacy exchange-rate table ([fx_gem_legacy]) and
#' adds `lnSales`, as in the replication packages. With `preprocess = TRUE` it also
#' applies the rest of their `01_data_prep.R`: revenue growth winsorised at the
#' 1st/99th percentiles within each sample (raw values kept in
#' `RevGrwthRate3_raw`), the analysis weight `w` (`wmedian` by default) and
#' missing controls filled with the sample median.
#'
#' @param dir Folder with `WBES_ECA_MENA_datF.csv`, `..._Europe.csv` and
#'   `..._MENASIA.csv`.
#' @param preprocess Apply the legacy preprocessing. Default `TRUE`.
#' @param weight Weight column copied to `w`. Default `"wmedian"`.
#' @return A named list of three data frames (`Full`, `Europe`, `MENA & CA`), each
#'   with `firm_id`, `Sales_LCU`, `fx_rate`, `SalesUSD` and `lnSales` (and, with
#'   `preprocess = TRUE`, `RevGrwthRate3_raw` and `w`; attribute `"winsor"`).
#' @examples
#' \dontrun{
#' s <- so_gem_samples("path/to/Before_upgraded-Full_Length")
#' sapply(s, nrow)
#' }
#' @export
so_gem_samples <- function(dir, preprocess = TRUE, weight = "wmedian") {
  st <- .legacy_settings()
  files <- st$files
  paths <- file.path(dir, files)
  if (!all(file.exists(paths)))
    stop("Missing files in `dir`: ", paste(files[!file.exists(paths)], collapse = ", "), call. = FALSE)
  fx <- StratOrient::fx_gem_legacy
  out <- lapply(paths, function(p) {
    d <- .read_any(p)
    k <- match(d$CNTname, fx$CNTname)
    if (anyNA(k)) stop("No legacy exchange rate for: ", paste(unique(d$CNTname[is.na(k)]), collapse = ", "),
                       call. = FALSE)
    fy <- as.integer(d$year) - 1L
    d$fx_rate <- ifelse(fy == 2017, fx$fx_2017[k], ifelse(fy == 2018, fx$fx_2018[k],
                        ifelse(fy == 2019, fx$fx_2019[k], NA_real_)))
    if (anyNA(d$fx_rate)) stop("Fiscal year outside 2017-2019 in ", basename(p), call. = FALSE)
    d$firm_id <- seq_len(nrow(d))
    d$Sales_LCU <- d$Sales
    d$SalesUSD <- d$Sales_LCU / d$fx_rate
    d$lnSales <- log(d$SalesUSD)
    if (preprocess) {
      d$RevGrwthRate3_raw <- d$RevGrwthRate3
      wz <- so_winsorize(as.numeric(d$RevGrwthRate3), st$winsorize$probs)
      d$RevGrwthRate3 <- as.numeric(wz)
      attr(d, "winsor") <- attr(wz, "limits")[1, ]
      if (!weight %in% names(d)) stop("Weight column '", weight, "' not found.", call. = FALSE)
      d$w <- d[[weight]]
      for (v in st$controls) {
        x <- suppressWarnings(as.numeric(d[[v]]))
        x[is.na(x)] <- stats::median(x, na.rm = TRUE)
        d[[v]] <- x
      }
      for (v in st$outcomes) d[[v]] <- suppressWarnings(as.numeric(d[[v]]))
    }
    d
  })
  names(out) <- names(files)
  out
}
