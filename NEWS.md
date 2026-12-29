# dyncomp 0.2.0.9000 (development version)

- `complexity()` now warns when observed values fall outside the supplied
  `scaleMin`/`scaleMax`: `f` is bounded in [0, 1] only within the scale
  range (`d` stays in [0, 1] by construction).
- Vignette: Table 1 re-correlated with uncensored Lyapunov exponents;
  new tent-map ground-truth section (exact lambda = ln a, no periodic
  windows, no censoring); new scaling-sensitivity analysis showing the
  negative f~lambda of Table 1 is an artifact of z-scaling with
  per-window bounds.
- Vignette/README: detection-power (ROC) study — injected variance, mean,
  and dynamics shifts scored with the preprint's threshold rule, plus an
  item-level network simulation with a between-item correlation shift
  (detectable in the aggregate score, invisible in single items).

# dyncomp 0.2.0

- Added `tests/testthat/test-analytic-nulls.R`: f against the AR(1)
  analytic formula, random-walk RMSSD = increment SD, logistic map r = 4
  f -> 0.5 (arcsine invariant density), and d nulls at window 100
  (iid uniform 0.633 +/- 0.025, arcsine 0.578 +/- 0.030, uniform >
  arcsine). All numbers re-verified independently before encoding.
- Vignette: new sections on analytic ground truth, the relation to
  Schiepek & Strunk (2010) (including their defective printed eq. 2 and
  lambda censoring), the lossless one-sided penalty under per-window
  bounds, and an ESM surrogate test (iid-shuffle and phase-randomized
  nulls, B = 499).
- Added `tests/testthat/test-invariance.R`: 69 exact structural-property
  assertions — shuffle invariance of `d` vs order sensitivity of `f`,
  affine equivariance (positive/negative scale factors, fixed and
  per-window bounds), sign-flip and time-reversal invariance of `f`,
  exact [0,1] bounds with attainment (f = 1 alternating extremes, f = 0
  constant, d = 1 uniform grid, d = 0 constant window), and the lossless
  one-sided penalty under per-window bounds (d = 1 - mean|dev|/(2I)
  exactly, because the deviations then sum to zero).
- README: new validation section (exact Table 1 reproduction of Kaiser
  2017, head-to-head comparison against casnet 0.6.0, caveats).
- The measure itself is unchanged relative to 0.1.0; values are identical
  (locked by the regression tests).

# dyncomp 0.1.0

## Behavior changes (validity fixes)

- Windows containing `NA` now return `NA` instead of silently computed
  values. Previously `sort()` dropped `NA`s (default `na.last = NA`), so
  `diff()` vectors of mismatched length were recycled, producing garbage
  distribution values with at most a warning.
- Invalid inputs now raise informative errors instead of silently returning
  `NaN`/`NA`: non-numeric `x`, `width < 2` or `width > length(x)`,
  `scaleMin >= scaleMax` (e.g. constant `x` with default bounds),
  non-finite values in `x`, all-`NA` `x` without explicit scale bounds,
  invalid `measure`/`rescale`.
- `rescale = TRUE` on constant or all-`NA` output raises an error instead of
  returning `NaN`.
- The measure itself is unchanged for complete data: values are identical to
  CRAN 0.0.2-1 (locked by regression tests against reference values
  generated with the released code).
- Note: with the default `scaleMin`/`scaleMax` (observed min/max of the
  whole series), values at earlier positions depend on later observations
  through the scale bounds. Pass fixed theoretical bounds for real-time
  use (documented in `?complexity`).

## Documentation

- roxygen2 documentation; `?complexity` documents the formulas, right-aligned
  windows, and the `NA` policy.
- New vignette `dyncomp-validity` reproducing Table 1 of Kaiser (2017)
  exactly and documenting discrepancies between the preprint text, the
  released code, and the published figures.
- The preprint text describes different formulas (MSSD-based fluctuation,
  `d = mean(...)`) than the implemented and validated measure (RMSSD-based,
  `d = 1 - mean(...)`); see the vignette for details.

## Packaging

- Dropped the `zoo` dependency entirely (previously `Depends`): rolling
  windows are computed in base R (`.roll_apply`), producing identical values
  (locked by the backward-compatibility regression tests against the
  zoo-based CRAN 0.0.2-1 reference values). The package now has zero hard
  dependencies.
- Explicit `export(complexity)` instead of `exportPattern()`.
- testthat (edition 3) suite, including a Table 1 reproduction regression
  test (skipped on CRAN).
- ESM case-study data shipped in `inst/extdata` (CC-BY 4.0; attribution in
  `inst/extdata/README.md`).
