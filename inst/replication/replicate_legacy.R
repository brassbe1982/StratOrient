## ============================================================================
## replicate_legacy.R  -  replicate the eight WBES ECA-MENA strategy-index studies
##
## Usage:  Rscript replicate_legacy.R <data_dir> [out_dir] [INDEX ...]
##   data_dir  folder with WBES_ECA_MENA_datF.csv, ..._Europe.csv, ..._MENASIA.csv
##             (World Bank Enterprise Surveys 2019-2020, Europe, Central Asia and
##             MENA; not distributed with the package)
##   out_dir   output folder (default "replication_tables"); one sub-folder per study
##   INDEX     any of EVMSSI ISVI FIVI EMSI UMSI CO2MSI GSVI SGPII (default: all)
##
## Each study takes a few minutes (single-threaded random forests, deterministic).
## Tables use the file names of the original replication packages, so they can
## be compared with them, e.g. StratOrient::so_compare_tables(new, original).
## ============================================================================
args <- commandArgs(trailingOnly = TRUE)
if (!length(args)) stop("Usage: Rscript replicate_legacy.R <data_dir> [out_dir] [INDEX ...]")
data_dir <- args[1]
out_dir <- if (length(args) >= 2) args[2] else "replication_tables"
ids <- if (length(args) >= 3) args[-(1:2)] else StratOrient::so_legacy_indices()$index
for (i in ids) {
  t0 <- Sys.time()
  StratOrient::so_replicate_legacy(i, data_dir, out_dir = file.path(out_dir, i))
  message(i, ": done in ", round(difftime(Sys.time(), t0, units = "mins"), 1), " min")
}
utils::sessionInfo()
