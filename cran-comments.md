## Resubmission of archived package dyncomp

dyncomp 0.0.2-1 was archived on 2024-12-04 because email to the maintainer
(Tim.Kaiser@sbg.ac.at) was undeliverable. The maintainer address has changed
to tim@tkaiser.science (confirmed working). The maintainer is aware of this
resubmission and will respond to CRAN correspondence.

A first resubmission (0.1.0) was uploaded on 2026-12-29, but the maintainer
confirmation link returned HTTP 500 and the submission could not be
confirmed. This submission (0.2.0) supersedes it.

## Changes in 0.2.0 relative to 0.1.0

- No changes to the measure itself; values are identical to 0.1.0 (and to
  CRAN 0.0.2-1 for complete data, locked by regression tests against
  reference values generated with the released code).
- Added structural invariance/property tests (69 assertions) and analytic
  ground-truth tests (AR(1) fluctuation formula, random-walk RMSSD,
  logistic map r = 4, distribution-coefficient nulls).
- Vignette expanded: analytic ground truth, relation to Schiepek & Strunk
  (2010), and an ESM surrogate test (iid-shuffle and phase-randomized
  nulls, B = 499).
- README: validation section (exact Table 1 reproduction of Kaiser 2017,
  head-to-head comparison against casnet 0.6.0, caveats).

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
- roxygen2 documentation; testthat suite; new vignette "dyncomp-validity"
  reproducing the published validation (Table 1 of Kaiser 2017) exactly.
- Maintainer email updated.

## Notes

- testthat suite: 177 assertions, 0 failures locally; the Table 1
  reproduction test is skipped on CRAN (skip_on_cran).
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
