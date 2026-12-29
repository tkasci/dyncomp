# dyncomp

Dynamic complexity of short and coarse-grained time series: a moving-window
measure combining fluctuation (RMSSD, standardized by the scale range) and
distribution (deviation of sorted window values from a uniform grid), after
Kaiser (2017).

Current version: **0.1.0** (reworked 2026-12-29; zero hard dependencies;
`R CMD check --as-cran`: 0 errors, 0 warnings). Version 0.0.2-1 was on CRAN
2018–2024 and was archived because the maintainer email bounced, not because
of check failures; 0.1.0 was resubmitted in December 2026.

## Installation

```r
devtools::install_github("tkasci/dyncomp")
library(dyncomp)
```

## Usage

```r
x <- c(3, 3, 5, 10, 6, 1, 4, 3, 2, 7)
complexity(x, scaleMin = 1, scaleMax = 10, width = 10)
# fluctuation / distribution components separately:
complexity(x, scaleMin = 1, scaleMax = 10, width = 10, measure = "fluctuation")
complexity(x, scaleMin = 1, scaleMax = 10, width = 10, measure = "distribution")
```

Windows are right-aligned (the value at position `i` uses
`x[(i - width + 1):i]`), so no future data enters any window. Windows
containing `NA` yield `NA`. Note: with the default `scaleMin`/`scaleMax`
(observed min/max of the whole series), earlier values depend on later
observations through the scale bounds — pass fixed theoretical bounds for
real-time use.

## Validation

Full details and reproduction code: `vignette("dyncomp-validity")` and
`tests/testthat/test-table1.R` (skipped on CRAN).

### Worked example (preprint p. 3 vector)

For `x = c(3, 3, 5, 10, 6, 1, 4, 3, 2, 7)` with bounds [1, 10], width 10:

| measure | value |
|---|---|
| fluctuation f | 0.3813196 |
| distribution d | 0.7777778 |
| compound f × d | 0.2965819 |

Note: the preprint *text* (pp. 2–4) describes different formulas — MSSD-based
fluctuation and `d = mean(...)` instead of `1 - mean(...)` — which give
f = 0.1454, d = 0.2222, compound = 0.0323 for the same vector. All released
code (CRAN 0.0.2-1, the OSF supplement, this package) implements the values
above, and the preprint's own Table 1 was computed with them. See the
vignette for a full discussion.

### Table 1 of Kaiser (2017) — reproduced exactly

Logistic map r = 3.1…4 (901 sequences, z-transformed), Lyapunov exponent λ
(censored at 0, as in the preprint), permutation entropy (PE, word length 6)
via statcomp. Correlations with λ, per-window min/max scale bounds:

| window | d ~ λ | f ~ λ | PE ~ λ |
|---|---|---|---|
| 5 | .688 | −.748 | – |
| 7 | .769 | −.769 | – |
| 10 | .817 | −.811 | .661 |
| 20 | .886 | −.853 | .842 |
| 40 | .915 | −.864 | .901 |
| 60 | .928 | −.867 | .920 |
| 80 | .931 | −.869 | .928 |
| 100 | .932 | −.869 | .931 |

All 40 correlations in the preprint's Table 1 reproduce to ~3 decimals
(including the PE columns). This reproduction is locked in as a regression
test.

### Head-to-head: dyncomp vs casnet vs PE vs rolling SD

Same validation setup; casnet 0.6.0 (`dc_win`: Schiepek & Strunk fluctuation
intensity F × distribution uniformity D), statcomp PE, and a naive rolling-SD
baseline (sd / range). Correlations with λ:

| window | dyn f | dyn d | dyn compound | casnet F | casnet D | casnet DC | PE | roll SD |
|---|---|---|---|---|---|---|---|---|
| 5 | −.747 | .688 | .538 | −.745 | .612 | −.596 | – | −.687 |
| 10 | −.811 | .817 | .705 | −.816 | .563 | −.725 | .661 | −.752 |
| 20 | −.853 | .886 | .810 | −.852 | .700 | −.789 | .842 | −.812 |
| 100 | −.869 | .932 | .883 | −.869 | .810 | −.825 | .931 | −.824 |

Findings (audit of 2026-12-29):

- `d` is the strongest small-window measure: beats casnet D at every window
  and PE at every window ≤ 80 (ties at 100). The preprint's small-window
  advantage over PE holds up.
- `f` and casnet's F (the Schiepek & Strunk coefficient) are a statistical
  tie — the preprint summary's claim that S&S "surpassed" dyncomp's f is not
  supported by this head-to-head.
- The compound (f × d) is consistently weaker than `d` alone; the preprint
  never validated the compound.
- casnet's compound correlates *negatively* with λ (opposite sign to
  dyncomp's compound).
- A naive rolling SD (sd/range per window) is competitive in magnitude
  (ties `d` at w = 5; with uncensored λ at w = 100, |r| = .77 vs `d`'s .76,
  with opposite sign) — the preprint's λ censoring flattered all measures.
- On the ESM case-study data (negative affect, width 7) dyncomp and casnet
  agree strongly (r = .91 between compounds; nearly identical spike days).

### Beyond the logistic map: tent map, uncensored λ, scaling sensitivity

- **Tent map** (`T_a(x) = a·min(x, 1−x)`; exact λ = ln a, monotone, no
  periodic windows, no censoring; raw orbits, fixed bounds [0, 1]): within
  the chaotic regime (a > 1) f and d track λ almost perfectly at large
  windows (r ≈ .96–.98 at w = 100; compound ≈ .92–.93), while the naive
  sd/range baseline anti-correlates (≈ −.87). In the ordered regime
  (a ≤ 1) all measures are exactly 0.
- **Uncensored λ (Table 1 setup):** keeping negative exponents weakens the
  correlations — d ~ λ at w = 100: .932 → .764; f ~ λ: −.869 → −.782;
  compound: .883 → .751.
- **Scaling sensitivity (2×2: system × scaling):** the negative f ~ λ of
  Table 1 is an artifact of z-scaling with per-window min/max bounds. With
  raw orbits and fixed natural bounds, f ~ λ is positive in both systems
  (weakly for the logistic map, strongly for the tent map at ≈ +.93 or
  higher at w = 100, positive-λ subgrid); d ~ λ stays positive in all
  four cells.

Reproduction code: `vignette("dyncomp-validity")` (section "Ground truth
beyond the logistic map: the tent map").

### Detection power (injected events and an item-level network)

Threshold rule as in the preprint's Figure 4 (baseline mean + k·SD,
operating point k = 1.645; ROC by sweeping k; event at day 128, post
window days 128–140, 238-day series):

- **Variance shifts** (innovation SD 1→2): detected well by all measures,
  best at small windows (AUC ≈ .87–.98 at w = 7–20).
- **Mean (level) shifts**: nearly invisible to f (AUC ≈ .5); d detects
  moderately (AUC ≈ .60–.78, better at larger windows). The measure
  tracks shape, not level.
- **Dynamics shifts** (ρ 0.3→0.9 at constant variance): detected as
  *decreases* (AUC up to ≈ .93); the one-sided above-threshold rule
  misses them (TPR ≈ .05) — monitoring rules must be two-sided.
- The preprint operating point is liberal (FPR ≈ .21–.37 over 13 post
  days); the compound never beats its components decisively.
- **Item-level network** (4 Likert items, between-item correlation shift
  .2→.8): invisible in single items (AUC ≈ .50, marginals unchanged) but
  detectable in the aggregate scale score (AUC ≈ .79–.89 at w = 7);
  fixed [1,7] vs observed bounds make no difference here.

Reproduction code: `vignette("dyncomp-validity")` (section "Detection
power").

### Known discrepancies and caveats

- Preprint text vs code formulas (see above); the vignette documents this in
  detail.
- The exact values of the preprint's Figure 4 are not reproducible from the
  published supplement (which also contains a sign bug making all values
  negative, center-aligned windows, and a copy-pasted threshold). The
  qualitative claims (spikes near day 48, in days 127–140, around day
  175–182) do replicate.
- Fixed in 0.1.0: windows containing `NA` previously produced garbage values
  (`sort()` dropped NAs via its `na.last = NA` default, so `diff()` vectors of
  mismatched length were recycled); they now return `NA`.
- The one-sided penalty in `d` is **lossless under per-window min/max
  bounds** (d = 1 − ½·mean|dev|/I exactly, because the deviations then sum to
  zero); it is genuinely one-sided (large gaps unpenalized) only under fixed
  bounds wider than the observed range.
- Caveat: censoring negative Lyapunov exponents at 0 inflates all validity
  coefficients (e.g. d ~ λ at w = 100: .932 censored vs .764 uncensored).

## References

Kaiser, T. (2017). dyncomp: an R package for Estimating the Complexity of
Short Time Series. Preprint. https://doi.org/10.31219/osf.io/azc74_v1

## License

MIT (c) Tim Kaiser
