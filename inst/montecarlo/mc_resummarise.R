## ============================================================================
## mc_resummarise.R  -  add the overlap-weighted (DML) truths to existing Monte
## Carlo draws and rebuild the summary, without re-estimating.
##
## Usage:  Rscript mc_resummarise.R <run_dir> [cores]
##   run_dir contains raw/mc_raw.rds written by mc_configuration_effects.R.
## Every simulated data set is regenerated from its seed (scenario seed base +
## replication); the regenerated pair truths are checked against those stored.
## Writes <run_dir>/mc_summary.csv (the previous summary is kept as
## mc_summary_v1.csv) and <run_dir>/raw/mc_raw_truths.rds.
## ============================================================================
args <- commandArgs(trailingOnly = TRUE)
run_dir <- args[1]
cores <- if (length(args) >= 2) as.integer(args[2]) else 2L
here <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])))
source(file.path(here, "mc_summarise.R"))
scen <- list(
  A_baseline      = list(n = 3000, confounding = 0.8, alpha = 0, seed = 100000L),
  B_strong        = list(n = 3000, confounding = 1.6, alpha = 0, seed = 200000L),
  C_rare_adoption = list(n = 3000, confounding = 0.8, alpha = c(-1.5, -2, -2), seed = 300000L),
  D_large_n       = list(n = 8000, confounding = 0.8, alpha = 0, seed = 400000L),
  E_nonlinear     = list(n = 3000, confounding = 0.8, alpha = 0, nonlinear = TRUE, seed = 500000L))
raw <- readRDS(file.path(run_dir, "raw", "mc_raw.rds"))
jobs <- unique(raw[, c("scenario", "rep")])
truths_of <- function(j) {
  sc <- scen[[jobs$scenario[j]]]
  s <- StratOrient::so_sim(n = sc$n, confounding = sc$confounding, alpha = sc$alpha,
                           nonlinear = isTRUE(sc$nonlinear), seed = sc$seed + jobs$rep[j])
  one <- function(tr) c(stats::setNames(tr$ATE_y, paste("y", tr$configuration)),
                        stats::setNames(tr$ATE_y_bin, paste("y_bin", tr$configuration)),
                        `y superadditivity` = attr(tr, "superadditivity")[["y"]],
                        `y_bin superadditivity` = attr(tr, "superadditivity")[["y_bin"]])
  p <- one(StratOrient::so_truth(s, "pair")); o <- one(StratOrient::so_truth(s, "overlap"))
  data.frame(scenario = jobs$scenario[j], rep = jobs$rep[j], key = names(p), truth_pair_regen = unname(p),
             truth_overlap = unname(o[names(p)]), stringsAsFactors = FALSE)
}
t0 <- Sys.time()
if (cores > 1) {
  cl <- parallel::makeCluster(cores)
  parallel::clusterExport(cl, c("scen", "jobs"))
  tt <- parallel::parLapply(cl, seq_len(nrow(jobs)), truths_of)
  parallel::stopCluster(cl)
} else tt <- lapply(seq_len(nrow(jobs)), truths_of)
tt <- do.call(rbind, tt)
saveRDS(tt, file.path(run_dir, "raw", "mc_raw_truths.rds"))
k <- match(paste(raw$scenario, raw$rep, paste(raw$outcome, raw$target)), paste(tt$scenario, tt$rep, tt$key))
stopifnot(!anyNA(k))
check <- max(abs(raw$truth - tt$truth_pair_regen[k]))
message("regenerated data sets: ", nrow(jobs), " | max |stored - regenerated pair truth| = ", signif(check, 3),
        " | ", round(difftime(Sys.time(), t0, units = "mins"), 1), " min")
stopifnot(check < 1e-12)
raw$truth_overlap <- tt$truth_overlap[k]
old <- file.path(run_dir, "mc_summary.csv")
if (file.exists(old) && !file.exists(file.path(run_dir, "mc_summary_v1.csv")))
  file.copy(old, file.path(run_dir, "mc_summary_v1.csv"))
summ <- mc_summarise(raw)
utils::write.csv(summ, old, row.names = FALSE)
cat(c(paste("resummarised:", format(Sys.time())), "truths: pair (DR, OLS, naive) and overlap (DML)",
      paste("max |stored - regenerated pair truth|:", signif(check, 3))),
    file = file.path(run_dir, "mc_info.txt"), sep = "\n", append = TRUE)
message("summary written: ", old)
