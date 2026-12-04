## ============================================================================
## data-raw/wbes_metadata.R
## Builds the WBES metadata shipped with StratOrient (no microdata):
##   wbes_items        one row per raw Standardized-Dataset item (label, module, type)
##   wbes_derived      ComprehData5 derived variables and the raw items they use
##   wbes_surveys      one row per country-year survey (iso3, region, firms)
##   wbes_availability share of firms with a non-missing answer, per survey x item
##
## Input: the pre-imputation Standardized Dataset `df.rda` (object `df`) created by
## WBESData_Script2.R step 1. Set STRATORIENT_WBES_RAW to its path.
## Convention verified 29 Nov 2026: an item NOT ASKED in a survey is system missing
## (NA); answered-but-unknown is a negative code (-9 don't know, -8 refused,
## -7 does not apply). "Asked" therefore means "not NA".
## ============================================================================

raw_path <- Sys.getenv(
  "STRATORIENT_WBES_RAW",
  unset = file.path("..", "..", "Initial document files",
                    "July_28_2026_version-Data Treatment", "df.rda"))
stopifnot(file.exists(raw_path))

e <- new.env()
load(raw_path, envir = e)
df <- get(ls(e)[1], envir = e)
rm(e)
message("raw: ", nrow(df), " firms x ", ncol(df), " columns")

## ---- countries: raw spellings -> iso3 (five economies have two spellings) -------
df$year <- as.integer(as.character(df$year))
df$CNTname <- trimws(as.character(df$CNTname))
custom <- c("Kosovo" = "XKX", "West Bank And Gaza" = "PSE", "Micronesia" = "FSM",
            "Eswatini" = "SWZ", "Turkiye" = "TUR", "Türkiye" = "TUR",
            "SouthAfrica" = "ZAF", "DominicanRepublic" = "DOM", "StLucia" = "LCA")
raw_names <- sort(unique(df$CNTname))
iso <- countrycode::countrycode(raw_names, "country.name", "iso3c",
                                custom_match = custom, warn = FALSE)
if (anyNA(iso)) stop("No iso3 for: ", paste(raw_names[is.na(iso)], collapse = ", "))
std_name <- countrycode::countrycode(iso, "iso3c", "country.name.en",
                                     custom_match = c(XKX = "Kosovo",
                                                      PSE = "West Bank and Gaza"))
## Region: the WBES survey's own coding (AFR, EAP, ECA, LAC, MNA, SAR), which is
## what Enterprise Surveys publications use; "High income: OECD" surveys and any
## economy without a WBES code fall back to North America for USA/CAN.
reg_raw <- as.character(haven::as_factor(df$region))
reg_by_iso <- tapply(reg_raw, iso[match(df$CNTname, raw_names)],
                     function(z) names(sort(table(z), decreasing = TRUE))[1])
wb_reg <- unname(reg_by_iso[iso])
wb_reg[!wb_reg %in% c("AFR", "EAP", "ECA", "LAC", "MNA", "SAR") &
         iso %in% c("USA", "CAN")] <- "NA"
if (any(!wb_reg %in% c("AFR", "EAP", "ECA", "LAC", "MNA", "SAR", "NA")))
  stop("Unmapped WBES region for: ",
       paste(iso[!wb_reg %in% c("AFR", "EAP", "ECA", "LAC", "MNA", "SAR", "NA")],
             collapse = ", "))
wbes_countries <- data.frame(raw_name = raw_names, iso3 = iso, country = std_name,
                             wb_region = wb_reg, stringsAsFactors = FALSE)
df$iso3 <- iso[match(df$CNTname, raw_names)]
survey_key <- paste(df$iso3, df$year, sep = "|")

## ---- items -------------------------------------------------------------------
admin <- c("idstd", "id", "CNTname", "iso3", "year", "country", "wt", "wt_BR", "wt_rs",
           "strata", "region", "sector_MS", "sample", "size", "size_num", "panel")
items <- setdiff(names(df), admin)

get_label <- function(x) {
  l <- attr(x, "label")
  if (is.null(l)) NA_character_ else enc2utf8(as.character(l))
}
module_of <- function(v) {
  p <- tolower(v)
  mods <- c(a = "Control information", b = "General information",
            c = "Infrastructure and services", d = "Sales and supplies",
            e = "Degree of competition", f = "Capacity", g = "Land and permits",
            h = "Innovation", i = "Crime", j = "Business-government relations",
            k = "Finance", l = "Labour", m = "Business environment",
            n = "Performance", o = "Other", r = "Management practices",
            t = "Time use of top manager")
  out <- ifelse(grepl("^ge", p), "Green economy (standardized)",
                unname(mods[substr(p, 1, 1)]))
  ifelse(is.na(out), "Other", out)
}
type_of <- function(x) {
  if (is.character(x) || is.factor(x)) return("text")
  v <- suppressWarnings(as.numeric(x))
  v <- unique(v[!is.na(v) & v >= 0])
  if (length(v) == 0) return("empty")
  if (all(v %in% c(1, 2))) return("binary_1yes_2no")
  if (all(v %in% c(0, 1))) return("binary_01")
  if (length(v) <= 15 && all(v == round(v))) return("categorical")
  "numeric"
}

wbes_items <- data.frame(
  item   = items,
  label  = vapply(df[items], get_label, ""),
  module = module_of(items),
  type   = vapply(df[items], type_of, ""),
  share_asked_all = vapply(df[items], function(x) mean(!is.na(x)), 0),
  stringsAsFactors = FALSE
)
## Mojibake in some WBES labels (UTF-8 apostrophes read as latin-1)
wbes_items$label <- gsub("â€™", "'", wbes_items$label, fixed = TRUE)
wbes_items$label <- iconv(wbes_items$label, "UTF-8", "ASCII", sub = "")
rownames(wbes_items) <- NULL

## ---- surveys -----------------------------------------------------------------
first <- !duplicated(survey_key)
wbes_surveys <- data.frame(
  iso3    = df$iso3[first],
  year    = df$year[first],
  region_raw = as.character(haven::as_factor(df$region))[first],
  stringsAsFactors = FALSE
)
k <- paste(wbes_surveys$iso3, wbes_surveys$year, sep = "|")
wbes_surveys$n_firms <- as.integer(table(survey_key)[k])
wbes_surveys$raw_names <- vapply(k, function(z)
  paste(sort(unique(df$CNTname[survey_key == z])), collapse = "; "), "")
wbes_surveys$country   <- std_name[match(wbes_surveys$iso3, iso)]
wbes_surveys$wb_region <- wb_reg[match(wbes_surveys$iso3, iso)]
wbes_surveys <- wbes_surveys[order(wbes_surveys$country, wbes_surveys$year),
                             c("iso3", "country", "year", "wb_region", "region_raw",
                               "n_firms", "raw_names")]
rownames(wbes_surveys) <- NULL

## ---- availability --------------------------------------------------------------
share <- vapply(df[items], function(x) tapply(!is.na(x), survey_key, mean), numeric(length(unique(survey_key))))
keys <- rownames(share)
long <- data.frame(
  iso3    = sub("\\|.*$", "", rep(keys, times = ncol(share))),
  year    = as.integer(sub("^.*\\|", "", rep(keys, times = ncol(share)))),
  item    = rep(colnames(share), each = nrow(share)),
  share_asked = round(as.vector(share), 3),
  stringsAsFactors = FALSE
)
wbes_availability <- long[long$share_asked > 0, ]
wbes_availability <- wbes_availability[order(wbes_availability$item,
                                             wbes_availability$iso3,
                                             wbes_availability$year), ]
rownames(wbes_availability) <- NULL

## ---- derived variables of ComprehData5 (WBESData_Script2.R) ------------------------
d <- function(name, items, rule) data.frame(name = name, items = items, rule = rule,
                                            stringsAsFactors = FALSE)
digital6 <- "c22a+c22b+c24a+c24b+c24c+c24d"
wbes_derived <- rbind(
  d("nyearsOper", "b5", "year - b5"),
  d("MangYrExpSect", "b7", "b7 (manager experience, years)"),
  d("nFulTimEmplySart", "b6", "b6"),
  d("FTSkilledW", "l4a1", "l4a1"), d("FTSemiSkilledW", "l4a2", "l4a2"),
  d("formTraining", "l10", "l10 == 1"),
  d("PercSenManTimGovReg", "j2", "j2"),
  d("largFirm", "a7", "a7 == 1"), d("femOwner", "b4", "b4 == 1"),
  d("iCert", "b8", "b8 == 1"), d("web", "c22b", "c22b == 1"),
  d("EmailComCliSup", "c22a", "c22a == 1"), d("InternetCom", "c24a", "c24a == 1"),
  d("InternetUseOrderPurchase", "c24b", "c24b == 1"),
  d("InternetUseDelivServClient", "c24c", "c24c == 1"),
  d("InternetUseRNDIdeasNewProdServ", "c24d", "c24d == 1"),
  d("Sales", "d2", "d2 (local currency)"), d("Sales3", "n3", "n3 (local currency)"),
  d("SalesGrowtrate", "d2+n3", "(d2 - n3) / ((d2 + n3)/2 + 1)"),
  d("laborCost", "n2a", "n2a (local currency)"), d("SSEmplyTaxCost", "n2a2", "n2a2"),
  d("ElectyCost", "n2b", "n2b"), d("WaterCost", "n2k", "n2k"),
  d("HsFixbrodBIntrntCost", "n2l", "n2l"),
  d("logSales", "d2", "log(d2 + 1), local currency"),
  d("logLabCost", "n2a", "log(n2a + 1)"), d("logSSEmplyTaxCost", "n2a2", "log(n2a2 + 1)"),
  d("logElectyCost", "n2b", "log(n2b + 1)"), d("logWaterCost", "n2k", "log(n2k + 1)"),
  d("logHsFixbrodBIntrntCost", "n2l", "log(n2l + 1)"),
  d("LaborXtvity", "d2+n2a", "log(d2 + 1) - log(n2a + 1)"),
  d("EfftivIncomTaxRate", "n11", "n11"),
  d("PowerOutagExp", "c6", "c6 == 1"),
  d("PerfIndMonitorg", "r2", "r2 == 1"), d("nPerfIndMonitorg", "r3", "r3"),
  d("xtionProvisTarg", "r4", "r4 == 1"), d("PerfBonusTarg", "r8", "r8 == 1"),
  d("MainProdMkt", "e1", "e1: local, national, international"),
  d("MainPMktCharact", "e312", "e312"),
  d("ForgLicenTechUse", "e6", "e6 == 1"), d("InformalComp", "e11", "e11 == 1"),
  d("ChngInComp", "e32", "e32 == 1"), d("DegRelPriCntrol", "e33", "e33 == 1"),
  d("StatOnwdEntComp", "e34", "e34 == 1"),
  d("OutputInnov3y", "h1", "h1 == 1"), d("ProcessInnov3y", "h5", "h5 == 1"),
  d("RnDSpendgly", "h8", "h8 == 1"), d("CapcityUtilzation", "f1", "f1"),
  d("AsetDamgExtrmWeather", "ge3", "ge3 == 1"), d("C02Monitoring", "ge7", "ge7 == 1"),
  d("EnergMgtMeas3y", "ge8d", "ge8d == 1"),
  d("PhyscalAsetPurchly", "k4", "k4 == 1"), d("EquipExpendly", "n5a", "n5a"),
  d("LandBuildgExpendly", "n5b", "n5b"), d("FixAsetExpendly", "n5a+n5b", "n5a + n5b"),
  d("ChecAndORSavAccOwnshp", "k6", "k6 == 1"), d("OverDraftFacility", "k7", "k7 == 1"),
  ## WBESData_Script2.R writes `as.factor(pov14$k8)`, but k8 is not among the
  ## selected columns, so `$` partial-matches k82 (a 4-category item). Verified:
  ## LineCredORLoanFinInst == k82 for all 291,578 firms; raw k8 is not in ComprehData5.
  d("LineCredORLoanFinInst", "k82", "factor(k82) through partial matching of pov14$k8; codes 1-4, NOT the yes/no item k8"),
  d("FinanceAccess", "k7+k82", "8-level factor from k7 and k82"),
  d("extAudit", "k21", "k21 == 1"), d("HlthSaftyInspection", "l40", "l40 == 1"),
  d("ePaymRecPercent", "k33", "k33"), d("ePaymTypeAcptd", "k342", "k342"),
  d("DaysePaymTypeRec", "k35", "k35"), d("ePaymMadPercent", "k38", "k38"),
  d("ePaymTypeUsd", "k392", "k392"), d("ePaymTCosTrnsc", "k40", "k40"),
  d("AccsToFinObstOP", "k30", "k30"), d("BigestObstOP", "m1a", "m1a"),
  d("ElectricObstOP", "c30a", "c30a"), d("PraCompInfSec", "e30", "e30"),
  d("TaxRates", "j30a", "j30a"), d("BusLincPerm", "j30c", "j30c"),
  d("PolInstab", "j30e", "j30e"), d("PolCorupt", "j30f", "j30f"),
  d("TranspObstOP", "d30a", "d30a"), d("CusTradRegObstOP", "d30b", "d30b"),
  d("legalStat", "b1", "b1"),
  d("DSI", digital6, "normalised count of 6 digital items"),
  d("digital_intensity", digital6, "count of 6 digital items"),
  d("digital_cluster", digital6, "k-means (k = 4, set.seed(123)); labels by position"),
  d("digital_strategy", digital6, "operational & customer-facing & innovation use")
)
stopifnot(all(unlist(strsplit(wbes_derived$items, "+", fixed = TRUE)) %in% items))

## How ComprehData5 filled missing values of each source item (WBESData_Script2.R
## steps 3-4): NA set to 0 for f1, n5a, n5b, k35, k392, k40; to 7 for k17; binary
## items to 2 (No); everything else to the median. Firm-level skips inside an asked
## survey (for example f1, asked of manufacturers only) cannot be undone by
## survey-level masking.
fill0 <- c("f1", "n5a", "n5b", "k35", "k392", "k40")
first_item <- vapply(strsplit(wbes_derived$items, "+", fixed = TRUE), `[`, "", 1)
wbes_derived$cd5_fill <- ifelse(first_item %in% fill0, "0 (zero-filled)",
                         ifelse(first_item == "k17", "7",
                         ifelse(wbes_items$type[match(first_item, wbes_items$item)] ==
                                  "binary_1yes_2no", "2 (No)", "median")))

## ---- save ------------------------------------------------------------------------
message("items: ", nrow(wbes_items), " | surveys: ", nrow(wbes_surveys),
        " | availability rows: ", nrow(wbes_availability),
        " | derived: ", nrow(wbes_derived))
save(wbes_items, file = "data/wbes_items.rda", compress = "xz")
save(wbes_derived, file = "data/wbes_derived.rda", compress = "xz")
save(wbes_surveys, file = "data/wbes_surveys.rda", compress = "xz")
save(wbes_countries, file = "data/wbes_countries.rda", compress = "xz")
save(wbes_availability, file = "data/wbes_availability.rda", compress = "xz")
