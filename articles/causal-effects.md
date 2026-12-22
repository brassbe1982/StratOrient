# Configuration effects, complementarity and sensitivity

This vignette estimates the effects of strategy configurations on
performance and tests whether the components are complements. It uses
[`so_sim()`](https://brassbe1982.github.io/StratOrient/reference/so_sim.md),
which simulates firms with known effects, so every estimate can be
checked against the truth. Fast linear learners keep the vignette quick;
with real data use random forests
([`so_learner_ranger()`](https://brassbe1982.github.io/StratOrient/reference/so_learner_ranger.md))
or a stacked learner.

``` r

library(StratOrient)
s <- so_sim(n = 3000, seed = 21)
spec <- attr(s, "spec")
truth <- so_truth(s, "all")
truth[, c("configuration", "ATE_y")]
#>   configuration ATE_y
#> 1         0_0_0  0.00
#> 2         0_0_1  0.10
#> 3         0_1_0  0.15
#> 4         0_1_1  0.25
#> 5         1_0_0  0.30
#> 6         1_0_1  0.40
#> 7         1_1_0  0.45
#> 8         1_1_1  0.75
attr(truth, "superadditivity")
#>          y      y_bin 
#> 0.20000000 0.07365794
```

The true effects are 0.30, 0.15 and 0.10 for each component alone, and
the three together add a complementarity surplus of 0.20.

## 1. Pairwise effects: DR and DML

[`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
estimates the effect of each configuration against the baseline on the
subsample of firms in those two configurations. `method = "dr"` is the
cross-fitted augmented inverse-probability (doubly robust) estimator;
`method = "dml"` is double machine learning (partialling out).

``` r

dr <- so_ate(s, spec, "y", method = "dr", learner = so_learner_lm())
dml <- so_ate(s, spec, "y", method = "dml", learner = so_learner_lm())
dr
#> <so_ate> DR effects vs 0_0_0 (primary panel)
#>  config outcome     ATE     SE  tstat    n SE_design clipped stars
#>   0_0_1       y -0.1543 0.0998 -1.546  885     0.117  0.0147      
#>   0_1_0       y  0.1553 0.0969  1.603  931     0.108  0.0000      
#>   0_1_1       y  0.0361 0.0943  0.383  912     0.105  0.0581      
#>   1_0_0       y  0.3159 0.0906  3.486  931     0.100  0.0000   ***
#>   1_0_1       y  0.5068 0.1005  5.043  901     0.127  0.0844   ***
#>   1_1_0       y  0.4441 0.1024  4.336  944     0.118  0.0752   ***
#>   1_1_1       y  0.6119 0.1036  5.906 1306     0.131  0.1769   ***
so_agreement(dr, dml)
#> $sign_agreement
#> [1] 100
#> 
#> $correlation
#> [1] 0.9903807
#> 
#> $table
#>   config outcome          DR        DML agree
#> 1  0_0_1       y -0.15426171 -0.1025258  TRUE
#> 2  0_1_0       y  0.15527618  0.1560394  TRUE
#> 3  0_1_1       y  0.03612719  0.1407960  TRUE
#> 4  1_0_0       y  0.31591653  0.3074305  TRUE
#> 5  1_0_1       y  0.50681334  0.4530662  TRUE
#> 6  1_1_0       y  0.44413574  0.4472997  TRUE
#> 7  1_1_1       y  0.61187064  0.5915121  TRUE
```

Two standard errors are reported. `SE` treats the weights as fixed;
`SE_design` adds the Kish design effect of unequal weights. The
package’s Monte Carlo study finds that `SE` understates the sampling
variability when weights are unequal, so use `SE_design` for inference
with survey weights.

**Cluster by survey.** The World Bank Enterprise Surveys sample firms
survey by survey (one economy and year at a time), so firms of the same
survey share the sampling frame, the fieldwork and economy-wide shocks.
`SE_design` treats firms as independent and misses this correlation.
With `cluster = "survey"`,
[`so_ate()`](https://brassbe1982.github.io/StratOrient/reference/so_ate.md)
and
[`so_ate_joint()`](https://brassbe1982.github.io/StratOrient/reference/so_ate_joint.md)
add `SE_cluster`, which sums the firm-level influence terms within
clusters;
[`so_cluster_se()`](https://brassbe1982.github.io/StratOrient/reference/so_cluster_se.md)
adds it to an existing fit without re-estimating it. In the
Standardized-Dataset application (231,270 firms in 407 surveys), a
survey-cluster bootstrap gave standard errors 1.16 to 1.79 times
`SE_design`, and `SE_cluster` was within 0.83 to 1.14 of the bootstrap.
Report `SE_cluster` with WBES data. The simulated data here have no
surveys, so the example clusters by country.

``` r

dr <- so_cluster_se(dr, s, cluster = "country")
dr$results[, c("config", "ATE", "SE_design", "SE_cluster")]
#>   config         ATE SE_design SE_cluster
#> 1  0_0_1 -0.15426171 0.1165958 0.14233058
#> 2  0_1_0  0.15527618 0.1075097 0.08725650
#> 3  0_1_1  0.03612719 0.1054682 0.08968944
#> 4  1_0_0  0.31591653 0.1001559 0.09028814
#> 5  1_0_1  0.50681334 0.1270270 0.10259639
#> 6  1_1_0  0.44413574 0.1177824 0.09624594
#> 7  1_1_1  0.61187064 0.1309956 0.07760993
```

## 2. Complementarity

[`so_contrast_test()`](https://brassbe1982.github.io/StratOrient/reference/so_contrast_test.md)
tests linear contrasts of the effects. Because the arm-specific
estimators share the baseline firms, the standard error is built from
firm-level influence values.

``` r

so_contrast_test(dr, so_contrast_superadditivity(3))[, c("outcome", "Surplus", "SE_design", "SE_cluster", "z_cluster")]
#>   outcome   Surplus SE_design SE_cluster z_cluster
#> 1       y 0.2949396 0.2035697   0.156479  1.884851
```

## 3. One population for all arms: joint AIPW

Pairwise effects each refer to their own two-arm subsample, so a
contrast mixes populations.
[`so_ate_joint()`](https://brassbe1982.github.io/StratOrient/reference/so_ate_joint.md)
estimates the mean potential outcome of every configuration on the same
population (all firms), with a generalised propensity score (multinomial
logit, or one-versus-rest probabilities from any learner), following
Cattaneo (2010).

``` r

jt <- so_ate_joint(s, spec, "y", learner = so_learner_lm())
jt$means[, c("config", "mean", "SE_design")]
#>   config      mean  SE_design
#> 1  0_0_0 10.081215 0.09325171
#> 2  0_0_1  9.931273 0.12583770
#> 3  0_1_0 10.127160 0.08357865
#> 4  0_1_1 10.103658 0.09321879
#> 5  1_0_0 10.431540 0.08088875
#> 6  1_0_1 10.345146 0.13602154
#> 7  1_1_0 10.484501 0.08321915
#> 8  1_1_1 10.636836 0.06662971
so_contrast_test(jt, so_contrast_superadditivity(3))[, c("outcome", "Surplus", "SE_design")]
#>   outcome   Surplus SE_design
#> 1       y 0.3092924 0.2537467
```

## 4. Flexible propensity scores, stacking and trimming

The default DR propensity model is a logit. `ps_dr = "learner"`
estimates it with the outcome learner instead.
[`so_learner_stack()`](https://brassbe1982.github.io/StratOrient/reference/so_learner_ranger.md)
combines several learners with convex weights chosen by inner
cross-validation, so the data can choose between a linear model and a
forest. `trim` drops firms whose estimated propensity lies outside
`[trim, 1 - trim]` (Crump et al., 2009); the estimates then refer to the
population with overlap.

``` r

st <- so_learner_stack(list(so_learner_lm(), so_learner_ranger(num.trees = 100L, max.depth = 0L)))
st
#> <so_learner> stack of 2 learners (lm, ranger); weights by 3-fold inner cross-validation
```

``` r

fs <- so_ate(s, spec, "y", method = "dr", arms = c("1_0_0", "1_1_1"), learner = st,
             ps_dr = "learner", trim = 0.05)
fs$results
#>   config outcome       ATE         SE    tstat    n  SE_design   clipped
#> 1  1_0_0       y 0.3146945 0.08772685 3.587208  931 0.09605624 0.0000000
#> 2  1_1_1       y 0.5518995 0.10989379 5.022117 1133 0.14203510 0.1324655
```

## 5. Bootstrap standard errors

Influence-function standard errors can miss the variance from estimating
the nuisance models when cells are small.
[`so_bootstrap()`](https://brassbe1982.github.io/StratOrient/reference/so_bootstrap.md)
re-runs the whole estimation on resampled firms, or resampled clusters
such as surveys. Contrasts are bootstrapped too. Use `B = 199` or more
in practice; the vignette uses 20.

``` r

bt <- so_bootstrap(s, spec, "y", B = 20, method = "dr", learner = so_learner_lm(),
                   arms = c("1_0_0", "0_1_0", "0_0_1", "1_1_1"),
                   contrasts = list(Superadditivity = so_contrast_superadditivity(3)))
bt$estimates
#>   outcome          target   estimate    SE_boot       lower      upper B_valid
#> 1       y           1_0_0  0.3159165 0.07798965  0.13193043 0.42335289      20
#> 2       y           0_1_0  0.1552762 0.09497335  0.04060110 0.34613858      20
#> 3       y           0_0_1 -0.1542617 0.11032506 -0.34424872 0.01758104      20
#> 4       y           1_1_1  0.6118706 0.10472056  0.39649431 0.73929951      20
#> 5       y Superadditivity  0.2949396 0.12301308  0.04120756 0.46365979      20
```

## 6. Sensitivity

**Oster bounds.**
[`so_oster()`](https://brassbe1982.github.io/StratOrient/reference/so_oster.md)
applies Oster’s (2019) coefficient-stability bound. It compares the
treatment coefficient and R-squared without and with the controls, and
returns `beta_star`, the effect if unobserved confounders were as
important as the observed ones (`delta = 1`) and the maximum R-squared
were 1.3 times the controlled R-squared. `delta_zero` is the `delta`
that would drive the effect to zero.

``` r

so_oster(s, spec, "y", arms = c("1_0_0", "1_1_1"))
#>     arm baseline outcome    n beta_short   R2_short beta_controls R2_controls
#> 1 1_0_0    0_0_0       y  931  0.7698303 0.06744655     0.2937912   0.5200830
#> 2 1_1_1    0_0_0       y 1306  1.7447683 0.29041191     0.6520979   0.6335223
#>        Rmax  beta_star delta_zero robust
#> 1 0.6761079 0.12969931   1.790407   TRUE
#> 2 0.8235790 0.04684283   1.077394   TRUE
```

**E-values**
([`so_evalue()`](https://brassbe1982.github.io/StratOrient/reference/so_evalue.md))
give the strength of association an unmeasured confounder would need to
explain an effect away. **Placebo outcomes**
([`so_placebo()`](https://brassbe1982.github.io/StratOrient/reference/so_overlap.md))
re-estimate effects on a pre-determined variable. **Overlap and
balance** are checked with
[`so_overlap()`](https://brassbe1982.github.io/StratOrient/reference/so_overlap.md)
and
[`so_balance()`](https://brassbe1982.github.io/StratOrient/reference/so_overlap.md).

``` r

so_placebo(s, spec, "x3", method = "dr", arms = "1_1_1", learner = so_learner_lm(),
           controls = c("x1", "x2"))
#>   config outcome         ATE         SE     tstat    n SE_design  clipped  flag
#> 1  1_1_1      x3 0.004383203 0.03799287 0.1153691 1306    0.0446 0.176876 FALSE
```

## 7. Report tables

[`so_effects_table()`](https://brassbe1982.github.io/StratOrient/reference/so_effects_table.md)
stacks fits into a long table with confidence limits, or a wide table
with one formatted column per estimator (the layout of published
tables). Each fit’s cell shows `SE_cluster` when the fit has it and
`SE_design` otherwise;
[`so_export_table()`](https://brassbe1982.github.io/StratOrient/reference/so_effects_table.md)
writes CSV, LaTeX, Markdown, HTML or Word files, with a note naming the
standard errors shown.

``` r

tab <- so_effects_table(DR = dr, DML = dml, Joint = jt, wide = TRUE)
tab
#>   outcome target               DR              DML            Joint
#> 1       y  0_0_1   -0.154 (0.142)   -0.103 (0.094)   -0.150 (0.153)
#> 2       y  0_1_0   0.155* (0.087)   0.156* (0.083)    0.046 (0.121)
#> 3       y  0_1_1    0.036 (0.090)    0.141 (0.091)    0.022 (0.128)
#> 4       y  1_0_0 0.316*** (0.090) 0.307*** (0.080) 0.350*** (0.119)
#> 5       y  1_0_1 0.507*** (0.103) 0.453*** (0.099)    0.264 (0.162)
#> 6       y  1_1_0 0.444*** (0.096) 0.447*** (0.095) 0.403*** (0.120)
#> 7       y  1_1_1 0.612*** (0.078) 0.592*** (0.083) 0.556*** (0.110)
f <- file.path(tempdir(), "effects.tex")
so_export_table(tab, f, caption = "Effects of FIN configurations on y")
cat(head(readLines(f), 8), sep = "\n")
#> \begin{table}[htbp]
#> \centering
#> \caption{Effects of FIN configurations on y}
#> \begin{tabular}{llccc}
#> \hline
#> outcome & target & DR & DML & Joint \\
#> \hline
#> y & 0\_0\_1 & -0.154 (0.142) & -0.103 (0.094) & -0.150 (0.153) \\
```

## References

- Cattaneo, M. D. (2010). Efficient semiparametric estimation of
  multi-valued treatment effects under ignorability. *Journal of
  Econometrics*, 155(2), 138-154.
- Chernozhukov, V., et al. (2018). Double/debiased machine learning for
  treatment and structural parameters. *The Econometrics Journal*,
  21(1), C1-C68.
- Crump, R. K., Hotz, V. J., Imbens, G. W., & Mitnik, O. A. (2009).
  Dealing with limited overlap in estimation of average treatment
  effects. *Biometrika*, 96(1), 187-199.
- Oster, E. (2019). Unobservable selection and coefficient stability:
  Theory and evidence. *Journal of Business & Economic Statistics*,
  37(2), 187-204.
- VanderWeele, T. J., & Ding, P. (2017). Sensitivity analysis in
  observational research: Introducing the E-value. *Annals of Internal
  Medicine*, 167(4), 268-274.
