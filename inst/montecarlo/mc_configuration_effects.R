## ============================================================================
## mc_configuration_effects.R  -  Monte Carlo study of configuration effects
##
## Usage:  Rscript mc_configuration_effects.R [reps] [cores] [outdir]
##         defaults: reps = 200, cores = 2, outdir = "mc_results"
##
## Data from so_sim() (K = 3 components, known effects tau(s) and known
## superadditivity), five scenarios:
##   A baseline        n = 3000, confounding 0.8, balanced cells
##   B strong          n = 3000, confounding 1.6 (more overlap problems)
##   C rare_adoption   n = 3000, adoption intercepts (-1.5, -2, -2): small cells
##   D large_n         n = 8000, as A (consistency)
##   E nonlinear       n = 3000, as A plus nonlinear confounding (linear nuisances
##                     misspecified)
## Estimators, for each arm versus 0_0_0 and for the superadditivity contrast:
##   naive       difference in weighted means (SE from Kish SEs, independent cells)
##   ols         weighted OLS on configuration dummies and covariates (HC1 SE)
##   dr_lm       cross-fitted AIPW, linear/logistic nuisances (so_learner_lm)
##   dml_lm      cross-fitted DML, linear/logistic nuisances
##   dr_rf       cross-fitted AIPW, ranger outcome models (depth 4), logistic
##               propensity: the setting of the WBES strategy-index series
##   dml_rf      cross-fitted DML, ranger depth 4 (series setting)
##   dml_rf_deep cross-fitted DML, ranger with 300 unrestricted trees
## Truths (both stored for every row): so_truth(population = "pair"), the
## weighted average effect over each two-arm subsample (the DR and OLS target;
## tau(s) for y, whose effects are homogeneous), and so_truth(population =
## "overlap"), the clip-aware overlap-weighted effect that partialling-out DML
## targets. Each estimator is judged against its own estimand; coverage is
## reported with the series SE and with the design-based SE_design, with Monte
## Carlo standard errors (see mc_summarise.R). Revised after the independent
## review of 30 Nov 2026.
## Outcomes: continuous y and binary y_bin.
## Writes: <outdir>/mc_summary.csv (bias, RMSE, 95% coverage, mean SE / SD,
##         seconds per fit) and <outdir>/raw/mc_raw.rds (all estimates).
## ============================================================================
args <- commandArgs(trailingOnly = TRUE)
reps <- if (length(args) >= 1) as.integer(args[1]) else 200L
cores <- if (length(args) >= 2) as.integer(args[2]) else 2L
outdir <- if (length(args) >= 3) args[3] else "mc_results"
dir.create(file.path(outdir, "raw"), recursive = TRUE, showWarnings = FALSE)

## fixed seed bases per scenario (independent of the order of the list)
scenarios <- list(
  A_baseline      = list(n = 3000, confounding = 0.8, alpha = 0, seed = 100000L),
  B_strong        = list(n = 3000, confounding = 1.6, alpha = 0, seed = 200000L),
  C_rare_adoption = list(n = 3000, confounding = 0.8, alpha = c(-1.5, -2, -2), seed = 300000L),
  D_large_n       = list(n = 8000, confounding = 0.8, alpha = 0, seed = 400000L),
  E_nonlinear     = list(n = 3000, confounding = 0.8, alpha = 0, nonlinear = TRUE, seed = 500000L))

## truths of one simulated data set, both estimands, keyed "outcome target"
mc_truths <- function(s) {
  one <- function(tr) c(stats::setNames(tr$ATE_y, paste("y", tr$configuration)),
                        stats::setNames(tr$ATE_y_bin, paste("y_bin", tr$configuration)),
                        `y superadditivity` = attr(tr, "superadditivity")[["y"]],
                        `y_bin superadditivity` = attr(tr, "superadditivity")[["y_bin"]])
  list(pair = one(StratOrient::so_truth(s, "pair")), overlap = one(StratOrient::so_truth(s, "overlap")))
}

one_rep <- function(r, scen, sname) {
  library(StratOrient)
  s <- so_sim(n = scen$n, confounding = scen$confounding, alpha = scen$alpha,
              nonlinear = isTRUE(scen$nonlinear), seed = scen$seed + r)
  spec <- attr(s, "spec"); K <- 3
  sa <- so_contrast_superadditivity(K)
  outs <- c("y", "y_bin")
  arms <- spec$configurations[-1]
  res <- list()
  add <- function(est, o, arm, ate, se, sec, se_d = se) res[[length(res) + 1]] <<-
    data.frame(scenario = sname, rep = r, estimator = est, outcome = o, target = arm,
               estimate = ate, se = se, se_design = se_d, seconds = sec, stringsAsFactors = FALSE)
  ## naive and OLS
  t0 <- proc.time()[["elapsed"]]
  wm <- so_wmeans(s, spec, outs, weights = "w", small = 0)
  sec <- (proc.time()[["elapsed"]] - t0) / 2
  for (o in outs) {
    m <- wm[[paste0(o, "_mean")]]; e <- wm[[paste0(o, "_se")]]
    for (j in seq_along(arms)) add("naive", o, arms[j], m[j + 1] - m[1], sqrt(e[j + 1]^2 + e[1]^2), sec)
    k <- match(names(sa$coef), wm$config)
    L <- sum(sa$coef * (m[k] - m[1]))
    ## L = m111 - m100 - m010 - m001 + 2 m000 (independent cells)
    add("naive", o, "superadditivity", L, sqrt(sum(e[k]^2) + 4 * e[1]^2), sec)
  }
  for (o in outs) {
    t0 <- proc.time()[["elapsed"]]
    f <- stats::lm(stats::as.formula(paste(o, "~ config + x1 + x2 + x3 + sector + country")), data = s, weights = w)
    b <- stats::coef(f)
    ## HC1 heteroskedasticity-robust covariance of weighted least squares
    Xm <- stats::model.matrix(f); e <- stats::residuals(f); wt <- stats::weights(f)
    bread <- solve(crossprod(Xm * sqrt(wt)))
    meat <- crossprod(Xm * (wt * e))
    V <- bread %*% meat %*% bread * nrow(Xm) / (nrow(Xm) - ncol(Xm))
    dimnames(V) <- list(names(b), names(b))
    sec <- proc.time()[["elapsed"]] - t0
    for (a in arms) { nm <- paste0("config", a); add("ols", o, a, b[[nm]], sqrt(V[nm, nm]), sec) }
    cv <- stats::setNames(sa$coef, paste0("config", names(sa$coef)))
    add("ols", o, "superadditivity", sum(cv * b[names(cv)]), sqrt(drop(t(cv) %*% V[names(cv), names(cv)] %*% cv)), sec)
  }
  ## cross-fitted estimators
  fits <- list(dr_lm = list("dr", so_learner_lm()), dml_lm = list("dml", so_learner_lm()),
               dr_rf = list("dr", so_learner_ranger()), dml_rf = list("dml", so_learner_ranger()),
               dml_rf_deep = list("dml", so_learner_ranger(num.trees = 300L, max.depth = 0L)))
  for (fn in names(fits)) {
    t0 <- proc.time()[["elapsed"]]
    fit <- so_ate(s, spec, outs, method = fits[[fn]][[1]], learner = fits[[fn]][[2]], weights = "w")
    sec <- (proc.time()[["elapsed"]] - t0) / length(outs)
    for (i in seq_len(nrow(fit$results)))
      with(fit$results[i, ], add(fn, outcome, as.character(config), ATE, SE, sec, SE_design))
    ct <- so_contrast_test(fit, sa)
    for (i in seq_len(nrow(ct)))
      add(fn, ct$outcome[i], "superadditivity", ct$Surplus[i], ct$SE[i], sec, ct$SE_design[i])
  }
  out <- do.call(rbind, res)
  tv <- mc_truths(s)
  out$truth <- unname(tv$pair[paste(out$outcome, out$target)])
  out$truth_overlap <- unname(tv$overlap[paste(out$outcome, out$target)])
  out
}

library(parallel)
t_start <- Sys.time()
raw <- list()
for (sn in names(scenarios)) {
  message(format(Sys.time()), "  scenario ", sn, ": ", reps, " replications on ", cores, " cores")
  if (cores > 1) {
    cl <- makeCluster(cores)
    clusterExport(cl, c("one_rep", "scenarios", "mc_truths"))
    raw[[sn]] <- parLapply(cl, seq_len(reps), function(r, sc, sn) one_rep(r, sc, sn),
                           sc = scenarios[[sn]], sn = sn)
    stopCluster(cl)
  } else {
    raw[[sn]] <- lapply(seq_len(reps), one_rep, scen = scenarios[[sn]], sname = sn)
  }
}
raw <- do.call(rbind, unlist(raw, recursive = FALSE))
saveRDS(raw, file.path(outdir, "raw", "mc_raw.rds"))

## summary (shared with mc_resummarise.R): each estimator against its own estimand
here <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])))
source(file.path(here, "mc_summarise.R"))
summ <- mc_summarise(raw)
utils::write.csv(summ, file.path(outdir, "mc_summary.csv"), row.names = FALSE)
info <- c(reps = reps, cores = cores, started = format(t_start), finished = format(Sys.time()),
          R = R.version.string, StratOrient = as.character(utils::packageVersion("StratOrient")),
          ranger = as.character(utils::packageVersion("ranger")))
writeLines(paste(names(info), info, sep = ": "), file.path(outdir, "mc_info.txt"))
message("done: ", nrow(raw), " estimates; summary in ", file.path(outdir, "mc_summary.csv"))
