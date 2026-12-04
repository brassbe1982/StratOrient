## Submission

This is the first submission of StratOrient (version 0.1.1). Version 0.1.0 was a release
candidate that was never submitted.

## Test environments

* Local: Windows 11 x64, R 4.6.2 (2026-10-29 ucrt) — run 4 Dec 2026.
* GitHub Actions (windows-latest, macos-latest, ubuntu-latest × R release, devel and
  oldrel-1): 9/9 OK, 4 Dec 2026 (https://github.com/brassbe1982/StratOrient/actions).
* win-builder, R-devel (2026-11-17 r90926 ucrt): 1 NOTE (below), 4 Dec 2026.
* win-builder, R-release (4.6.2): 1 NOTE (the same as R-devel), 4 Dec 2026.
* macOS builder (r-release-macosx-arm64, R 4.6.1 Patched, macOS 26.6): Status OK, 4 Dec 2026.

## R CMD check results

Local (`R CMD check --as-cran` on StratOrient_0.1.1.tar.gz, with the remote incoming
checks on):

0 errors | 0 warnings | 1 note

* checking CRAN incoming feasibility ... NOTE
  Maintainer: 'Ibrahim Niankara <Ibrahim.niankara@aau.ac.ae>'
  New submission

This is the first submission of the package.

win-builder (R-devel and R-release) gives the same NOTE and also lists possibly misspelled words in
DESCRIPTION: Ain, Cattaneo, Chernozhukov, Complementarity, Configurational, Crump, Niankara,
Oster, al, et. These are spelled correctly: author names (Cattaneo, Chernozhukov, Crump,
Oster, Niankara), "et al.", the place name Al Ain, and the technical terms "configurational"
and "complementarity".

## Timing

Examples 14-22 s in total depending on machine load; the slowest example, `so_bootstrap`
(6.5-11 s), is in `\donttest{}`. Tests 38-46 s (CRAN mode). Long-running tests use
`skip_on_cran()`; the full suite (548 expectations)
passes with `NOT_CRAN = "true"`.

## Other

* No compiled code. Examples, tests and vignettes use one core and write only to `tempdir()`.
* Suggested packages are used conditionally with `requireNamespace()`. The optional copula
  model uses the author's 'TriCopula' package from GitHub; it is not in Suggests and is looked
  up at run time only when installed.
* No survey microdata are included; `wbes_example` is simulated.

## Downstream dependencies

None (first submission).
