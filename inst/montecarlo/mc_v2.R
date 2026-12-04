## ============================================================================
## mc_v2.R  -  second Monte Carlo study of configuration effects (WP-9)
##
## Usage:  Rscript mc_v2.R [reps] [cores] [outdir] [set] [cells]
##   reps   replications per cell (default 1000)
##   cores  parallel workers (default 2)
##   outdir output folder (default "mc_v2_results")
##   set    "linear" (OLS, DR, DML and joint AIPW with linear nuisances),
##          "forest" (forest-based estimators) or "all" (default "linear")
##   cells  optional comma-separated cell names (default: all cells of the set)
##
## Follows the design changes recommended by the independent review of
## 30 Nov 2026 (MC_FINDINGS.md): 1,000 replications, a sample-size grid with
## bias * sqrt(n), informative weights correlated with size, heterogeneous
## effects on the continuous outcome, and a survey layer with survey-level
## effect heterogeneity, so that survey-clustered standard errors
## (SE_cluster, StratOrient >= 0.0.0.9008) can be assessed.
##
## DGP (so_sim(), StratOrient >= 0.0.0.9009), "WBES-like" W:
##   K = 3, tau(s) = 0.30 c1 + 0.15 c2 + 0.10 c3 + 0.20 c1 c2 c3, confounding 0.8,
##   weights = "informative" (gamma x exp(-0.5 x1)), het = 0.3 (effects x (1 + 0.3 x1)),
##   60 surveys nested in 10 countries, survey intercepts sd 0.3, survey-level
##   effect heterogeneity tau_sd = 0.5.
## Cells: W_n1000, W_n3000, W_n8000, W_n20000 (n-grid); R_n3000, R_n8000 (rare
##   adoption, intercepts -1.5, -2, -2); N_n3000, N_n8000 (nonlinear confounding);
##   H_n3000 (homogeneous control: gamma weights, no heterogeneity, no surveys).
## Estimators and their estimands (each judged against its own truth):
##   ols        weighted OLS, controls + sector + country dummies; HC1 and CR1(survey) SEs; pair truth
##   dr_lm      AIPW, linear/logistic nuisances; pair truth
##   dml_lm     partialling-out DML, linear nuisances; overlap truth
##   joint_lm   joint multi-valued AIPW (multinomial GPS), linear outcomes; all-firm truth
##   dr_rf      AIPW, forest depth 4 + logistic PS (series setting); pair truth      [forest]
##   dml_deep   DML, 300 unrestricted trees; overlap truth                             [forest]
##   dr_stack   AIPW, stacked lm + deep forest for outcomes and PS, trim 0.05;
##              truth over the firms kept by trimming                                 [forest]
## Outcome: continuous y. Targets: every arm against 0_0_0 and the superadditivity contrast.
## SEs: SE (series), SE_design, SE_cluster (survey; country for H).
## Writes <outdir>/raw/<cell>_<set>.rds per cell (resumable: existing cells are skipped)
## and, at the end, <outdir>/mc_v2_summary.csv (via mc_v2_summarise.R) and mc_v2_info.txt.
## ============================================================================
args <- commandArgs(trailingOnly = TRUE)
reps <- if (length(args) >= 1) as.integer(args[1]) else 1000L
cores <- if (length(args) >= 2) as.integer(args[2]) else 2L
outdir <- if (length(args) >= 3) args[3] else "mc_v2_results"
set <- if (length(args) >= 4) args[4] else "linear"
only <- if (length(args) >= 5 && nzchar(args[5])) strsplit(args[5], ",")[[1]] else NULL
dir.create(file.path(outdir, "raw"), recursive = TRUE, showWarnings = FALSE)

W <- list(weights = "informative", het = 0.3, n_survey = 60L, survey_sd = 0.3, tau_sd = 0.5, cluster = "survey")
cells <- list(
  W_n1000  = c(W, n = 1000,  seed = 1100000L),
  W_n3000  = c(W, n = 3000,  seed = 1200000L),
  W_n8000  = c(W, n = 8000,  seed = 1300000L),
  W_n20000 = c(W, n = 20000, seed = 1400000L),
  R_n3000  = c(W, n = 3000,  seed = 2100000L, list(alpha = c(-1.5, -2, -2))),
  R_n8000  = c(W, n = 8000,  seed = 2200000L, list(alpha = c(-1.5, -2, -2))),
  N_n3000  = c(W, n = 3000,  seed = 3100000L, nonlinear = TRUE),
  N_n8000  = c(W, n = 8000,  seed = 3200000L, nonlinear = TRUE),
  H_n3000  = list(weights = TRUE, n = 3000, seed = 4100000L, cluster = "country"))
forest_max_n <- 8000
est_sets <- list(linear = c("ols", "dr_lm", "dml_lm", "joint_lm"), forest = c("dr_rf", "dml_deep", "dr_stack"))
est_sets$all <- unlist(est_sets)

one_rep <- function(r, cell, cname, estimators) {
  suppressPackageStartupMessages(library(StratOrient))
  sim_args <- cell[setdiff(names(cell), c("seed", "cluster"))]
  s <- do.call(so_sim, c(sim_args, list(seed = cell$seed + r)))
  spec <- attr(s, "spec"); sa <- so_contrast_superadditivity(3)
  arms <- spec$configurations[-1]; cl <- cell$cluster
  tr <- list(pair = so_truth(s, "pair"), overlap = so_truth(s, "overlap"), all = so_truth(s, "all"))
  tv <- function(pop, a) if (a == "superadditivity") attr(tr[[pop]], "superadditivity")[["y"]] else
    tr[[pop]]$ATE_y[tr[[pop]]$configuration == a]
  dm <- attr(s, "dgp")[["m"]]; if (is.null(dm)) dm <- rep(1, nrow(s))
  tau <- attr(s, "dgp")$tau
  res <- list()
  add <- function(est, target, estimate, se, se_d, se_c, truth, sec, n_used = NA_real_)
    res[[length(res) + 1]] <<- data.frame(cell = cname, n = nrow(s), rep = r, estimator = est, target = target,
                                          estimate = estimate, se = se, se_design = se_d, se_cluster = se_c,
                                          truth = truth, seconds = sec, n_used = n_used, stringsAsFactors = FALSE)
  from_fit <- function(est, fit, pop, sec) {
    rr <- fit$results
    arm_truth <- numeric(0)
    for (i in seq_len(nrow(rr))) {
      a <- as.character(rr$config[i])
      ## "kept": weighted mean of the firm-level effect over the firms the trimmed fit kept
      arm_truth[[a]] <- if (pop == "kept") {
        k <- match(fit$psi[[paste("y", a, sep = "|")]]$id, s$firm_id)
        (tau[[a]] - tau[["0_0_0"]]) * stats::weighted.mean(dm[k], s$w[k])
      } else tv(pop, a)
      add(est, a, rr$ATE[i], rr$SE[i], rr$SE_design[i], rr$SE_cluster[i], arm_truth[[a]], sec, rr$n[i])
    }
    ct <- so_contrast_test(fit, sa)
    truth_sa <- if (pop == "kept") sum(sa$coef * arm_truth[names(sa$coef)]) else tv(pop, "superadditivity")
    add(est, "superadditivity", ct$Surplus, ct$SE, ct$SE_design, ct$SE_cluster, truth_sa, sec)
  }
  timed <- function(expr) { t0 <- proc.time()[["elapsed"]]; v <- force(expr); list(v = v, sec = proc.time()[["elapsed"]] - t0) }
  if ("ols" %in% estimators) {
    t <- timed({
      f <- stats::lm(y ~ config + x1 + x2 + x3 + sector + country, data = s, weights = w)
      b <- stats::coef(f); Xm <- stats::model.matrix(f); e <- stats::residuals(f); wt <- stats::weights(f)
      bread <- solve(crossprod(Xm * sqrt(wt))); sc <- Xm * (wt * e); k <- nrow(Xm) / (nrow(Xm) - ncol(Xm))
      V <- bread %*% crossprod(sc) %*% bread * k
      G <- rowsum(sc, s[[cl]]); g <- nrow(G)
      Vc <- bread %*% crossprod(G) %*% bread * (g / (g - 1)) * ((nrow(Xm) - 1) / (nrow(Xm) - ncol(Xm)))
      list(b = b, V = V, Vc = Vc)
    })
    for (a in arms) { nm <- paste0("config", a)
      add("ols", a, t$v$b[[nm]], sqrt(t$v$V[nm, nm]), sqrt(t$v$V[nm, nm]), sqrt(t$v$Vc[nm, nm]), tv("pair", a), t$sec) }
    cv <- stats::setNames(sa$coef, paste0("config", names(sa$coef)))
    q <- function(V) sqrt(drop(t(cv) %*% V[names(cv), names(cv)] %*% cv))
    add("ols", "superadditivity", sum(cv * t$v$b[names(cv)]), q(t$v$V), q(t$v$V), q(t$v$Vc), tv("pair", "superadditivity"), t$sec)
  }
  common <- list(data = s, spec = spec, outcomes = "y", weights = "w", cluster = cl)
  defs <- list(
    dr_lm    = list(fun = so_ate, args = list(method = "dr", learner = so_learner_lm()), pop = "pair"),
    dml_lm   = list(fun = so_ate, args = list(method = "dml", learner = so_learner_lm()), pop = "overlap"),
    joint_lm = list(fun = so_ate_joint, args = list(learner = so_learner_lm()), pop = "all"),
    dr_rf    = list(fun = so_ate, args = list(method = "dr", learner = so_learner_ranger()), pop = "pair"),
    dml_deep = list(fun = so_ate, args = list(method = "dml", learner = so_learner_ranger(num.trees = 300L, max.depth = 0L)),
                    pop = "overlap"),
    dr_stack = list(fun = so_ate, args = list(method = "dr", learner = so_learner_stack(), ps_dr = "learner", trim = 0.05),
                    pop = "kept"))
  for (est in intersect(names(defs), estimators)) {
    d <- defs[[est]]
    t <- timed(tryCatch(do.call(d$fun, c(common, d$args)), error = function(e) NULL))
    if (!is.null(t$v)) from_fit(est, t$v, d$pop, t$sec)
  }
  do.call(rbind, res)
}

library(parallel)
t_start <- Sys.time()
todo <- if (is.null(only)) names(cells) else intersect(only, names(cells))
for (cn in todo) {
  ests <- est_sets[[set]]
  if (cells[[cn]]$n > forest_max_n) ests <- intersect(ests, est_sets$linear)
  if (!length(ests)) next
  f_out <- file.path(outdir, "raw", sprintf("%s_%s.rds", cn, set))
  if (file.exists(f_out)) { message("skip ", cn, " (done)"); next }
  message(format(Sys.time()), "  cell ", cn, " [", paste(ests, collapse = ", "), "]: ", reps, " reps on ", cores, " cores")
  if (cores > 1) {
    clu <- makeCluster(cores)
    clusterExport(clu, c("one_rep", "cells"))
    raw <- parLapplyLB(clu, seq_len(reps), function(r, cell, cn, ests) one_rep(r, cell, cn, ests),
                       cell = cells[[cn]], cn = cn, ests = ests)
    stopCluster(clu)
  } else raw <- lapply(seq_len(reps), one_rep, cell = cells[[cn]], cname = cn, estimators = ests)
  saveRDS(do.call(rbind, raw), f_out)
  message(format(Sys.time()), "  saved ", f_out)
}
here <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])))
source(file.path(here, "mc_v2_summarise.R"))
raw <- do.call(rbind, lapply(list.files(file.path(outdir, "raw"), "\\.rds$", full.names = TRUE), readRDS))
utils::write.csv(mc_v2_summarise(raw), file.path(outdir, "mc_v2_summary.csv"), row.names = FALSE)
info <- c(reps = reps, cores = cores, set = set, cells = paste(todo, collapse = ","), started = format(t_start),
          finished = format(Sys.time()), R = R.version.string,
          StratOrient = as.character(utils::packageVersion("StratOrient")),
          ranger = as.character(utils::packageVersion("ranger")))
cat(paste(names(info), info, sep = ": "), file = file.path(outdir, sprintf("mc_v2_info_%s.txt", set)), sep = "\n")
message("done")
