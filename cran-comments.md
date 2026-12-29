## Resubmission of archived package dyncomp

dyncomp 0.0.2-1 was archived on 2024-12-04 because email to the maintainer
(Tim.Kaiser@sbg.ac.at) was undeliverable. The maintainer address has changed
to tim@tkaiser.science (confirmed working). The maintainer is aware of this
resubmission and will respond to CRAN correspondence.

## Changes in 0.1.0 relative to 0.0.2-1

- Fixed a silent correctness bug: windows containing NA previously produced
  garbage values (sort() dropped NAs via its na.last = NA default, so diff()
  vectors of mismatched length were recycled). NA windows now return NA.
- Invalid inputs (width < 2, width > length(x), scaleMin >= scaleMax,
  non-finite values in x, constant x with default scale bounds) now raise
  informative errors instead of silently returning NaN/NA.
- Removed the zoo dependency (base-R rolling windows); the package now has
  no hard dependencies. Values for complete data are unchanged (identical to
  0.0.2-1, locked by regression tests against reference values generated
  with the released code).
- roxygen2 documentation; testthat suite (95 expectations; the logistic-map
  reproduction test is skipped on CRAN); new vignette "dyncomp-validity"
  reproducing the published validation (Table 1 of Kaiser 2017) exactly.
- Maintainer email updated.

## Notes

- inst/extdata/ESMdata.csv (used by the vignette) is a published open
  dataset: Kossakowski et al. (2017), Journal of Open Psychology Data,
  doi:10.5334/jopd.29, CC-BY 4.0; single-case ESM data without direct
  identifiers. Attribution and license are documented in
  inst/extdata/README.md.
- The vignette documents a discrepancy between the 2017 preprint text and
  the implemented (and validated) formulas; the package documentation is
  self-consistent.
- R CMD check --as-cran on R 4.6.1 (macOS arm64): 0 errors, 0 warnings,
  1 NOTE (the expected incoming-feasibility note about the previous
  archival).
