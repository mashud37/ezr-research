# Resubmission

This is a resubmission. Thank you for the review. Each point is addressed below.

* **References.** The Description field now cites the methods the package
  implements: Deming and Stephan (1940) for raking, Kish (1965) for the design
  effect, Johnson (2000) for relative weights, Breiman (2001) for random
  forests, Reichheld (2003) for the Net Promoter Score, and Carbonell and
  Goldstein (1998) for the maximal-marginal-relevance comment selection, with
  DOIs where they exist.
* **Missing `\value`.** `ezrsurvey_palettes.Rd` now documents the palettes as
  named character vectors of hex colours. A package test now requires `\value`
  on every exported object, not only on functions.
* **Commented-out example code.** Removed from `clear_checkpoints.Rd`,
  `report_deck.Rd`, `report_new.Rd`, `report_save.Rd` and `scaffold_report.Rd`;
  the `report_new()` template example now runs against a template shipped with
  the package. `pipe.Rd` has no examples section and `report_add_slide.Rd` has
  no commented code in this version. A package test fails on any example line
  that is a commented-out call.
* **`\dontrun{}`.** Gone from every example. The four profile functions now run
  their examples against a file in `tempdir()`.
* **Writing to the user's filespace.** No function writes by default any more:
  `save_plot()`, `save_data()`, `save_output()`, `export_xlsx()`,
  `export_summary_xlsx()`, `report_save()`, `report_deck()`, `scaffold_report()`
  and `example_report()` all require the caller to name the file or folder.
  Examples, tests and vignettes write only to `tempdir()`. The one default
  location left is `tools::R_user_dir("ezrsurvey")`: profile files the user
  asks to create, and the opt-in `crosstab_banner(checkpoint = TRUE)` cache,
  which a finished run deletes and `clear_checkpoints()` empties.
* **Modifying `.GlobalEnv`.** The `seed` argument of `sample_comments()` and
  `sample_comments_diverse()` now uses `withr::local_seed()`; no code in the
  package touches the global environment.

## Test environments

* Windows 11, R 4.6.0 (local)
* ubuntu-latest, macos-latest, windows-latest on R release, devel and oldrel-1
  (GitHub Actions)

## R CMD check results

0 errors | 0 warnings | 1 note

* Maintainer: 'Andreas Schellewald <aschellewald@acm.org>'
  New submission

## Notes for the reviewer

The check reports that `Depends` puts seven packages on the search path. That is
deliberate and is the package's purpose. ezrsurvey exists so that research and
insights professionals with limited coding experience can do a survey analysis
in single lines; it wraps dplyr, ggplot2, tidyr, tibble, readr, stringr and
purrr, and its users are expected to work in those packages alongside it, so
`library(ezrsurvey)` attaches them rather than asking a beginner to attach each
one. The seven are the packages the code itself calls, listed individually in
preference to the `tidyverse` meta-package. `rlang` and `withr`, which are used
only internally, are in `Imports`.
