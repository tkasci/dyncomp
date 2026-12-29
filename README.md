# dyncomp

Dynamic complexity of short and coarse-grained time series: a moving-window
measure combining fluctuation (RMSSD, standardized by the scale range) and
distribution (deviation of sorted window values from a uniform grid), after
Kaiser (2017).

## Installation

```r
devtools::install_github("tkaiser86/dyncomp")
library(dyncomp)
```

(Version 0.0.2-1 was on CRAN 2018-2024; it was archived because the
maintainer email bounced, not because of check failures.)

## Usage

```r
x <- c(3, 3, 5, 10, 6, 1, 4, 3, 2, 7)
complexity(x, scaleMin = 1, scaleMax = 10, width = 10)
# fluctuation / distribution components separately:
complexity(x, scaleMin = 1, scaleMax = 10, width = 10, measure = "fluctuation")
complexity(x, scaleMin = 1, scaleMax = 10, width = 10, measure = "distribution")
```

Windows are right-aligned (the value at position `i` uses `x[(i-width+1):i]`),
so no future data enters any window. Windows containing `NA` yield `NA`.

## Validity

`vignette("dyncomp-validity", package = "dyncomp")` reproduces Table 1 of the
preprint (logistic-map validation against the Lyapunov exponent and
permutation entropy) exactly, and documents known discrepancies between the
preprint text, the released code, and the published figures.

## References

Kaiser, T. (2017). dyncomp: an R package for Estimating the Complexity of
Short Time Series. Preprint. https://doi.org/10.31219/osf.io/azc74_v1

## License

MIT (c) Tim Kaiser
