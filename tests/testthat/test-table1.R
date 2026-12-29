# Regression test: reproduction of Table 1 of Kaiser (2017),
# "dyncomp: an R package for Estimating the Complexity of Short Time Series"
# (https://doi.org/10.31219/osf.io/azc74_v1).
#
# The computation mirrors the OSF supplement `reproduce.R` (osf.io/gwtkx)
# exactly: logistic map r = 3.1..4 by 0.001 (901 sequences of 100
# z-transformed points after a burn-in), Lyapunov exponents computed from the
# map equation with negative values censored at 0, permutation entropy via
# statcomp (word length 6), and f/d coefficients per window with the window's
# own min/max as scale bounds. f/d are computed through the public
# `complexity()` API: for a sequence v of length w, the right-aligned window
# ending at position w covers exactly v[1:w].
#
# Skipped on CRAN (runtime ~1-2 min) and when statcomp is unavailable.

test_that("Table 1 of Kaiser (2017) is reproduced", {
  skip_on_cran()
  skip_if_not_installed("statcomp")

  set.seed(987654321)
  logistic.map <- function(r, x, N, M) {
    z <- 1:N
    z[1] <- x
    for (i in c(1:(N - 1))) z[i + 1] <- r * z[i] * (1 - z[i])
    z[c((N - M):N)]
  }
  logistic.map <- compiler::cmpfun(logistic.map)
  my.r <- seq(3.1, 4, by = 0.001)
  orbit.scaled <- sapply(my.r, logistic.map, x = 0.1, N = 2000, M = 99)
  orbit.ztransform <- matrix(nrow = 100, ncol = 901)
  for (i in 1:901) orbit.ztransform[, i] <- scale(orbit.scaled[, i])

  # Lyapunov exponent, as in reproduce.R (divides by 10000, burn-in 300,
  # derivative evaluated at the new point; negative values censored at 0).
  # cmpfun only compiles; it does not change the computed values.
  lyap_one <- function(r, n_iter = 10000, burn = 300) {
    xn1 <- runif(1)
    lyp <- 0
    for (i in seq_len(n_iter)) {
      xn <- xn1
      xn1 <- r * xn * (1 - xn)
      if (i > burn) lyp <- lyp + log(abs(r - 2 * r * xn1))
    }
    lyp / n_iter
  }
  lyap_one <- compiler::cmpfun(lyap_one)
  lyap <- vapply(seq(3.1, 4, 0.001), lyap_one, numeric(1))
  lyapp <- lyap
  lyapp[lyapp < 0] <- 0

  pe_windows <- c(10, 20, 40, 60, 80, 100)
  pent <- sapply(pe_windows, function(w) {
    sapply(1:901, function(i) {
      statcomp::permutation_entropy(
        statcomp::ordinal_pattern_distribution(orbit.ztransform[1:w, i],
                                               ndemb = 6))
    })
  })
  colnames(pent) <- paste0("pe", pe_windows)

  windows <- c(5, 7, 10, 20, 40, 60, 80, 100)
  window_stat <- function(w, measure) {
    sapply(1:901, function(i) {
      v <- orbit.ztransform[1:w, i]
      complexity(v, scaleMin = min(v), scaleMax = max(v), width = w,
                 measure = measure)[w]
    })
  }
  fluct <- sapply(windows, function(w) window_stat(w, "fluctuation"))
  dist  <- sapply(windows, function(w) window_stat(w, "distribution"))

  pe100 <- pent[, "pe100"]
  targets <- data.frame(
    window = windows,
    d_pe  = c(.840, .898, .925, .940, .936, .935, .932, .931),
    f_pe  = c(-.857, -.879, -.910, -.943, -.952, -.954, -.955, -.955),
    d_lam = c(.688, .769, .817, .886, .915, .928, .930, .932),
    f_lam = c(-.748, -.768, -.811, -.853, -.864, -.867, -.868, -.869),
    pe_lam = c(NA, NA, .661, .842, .901, .920, .928, .932)
  )

  for (k in seq_along(windows)) {
    w <- windows[k]
    expect_equal(cor(dist[, k], pe100), targets$d_pe[k], tolerance = 0.005,
                 info = paste("d~PE100, window", w))
    expect_equal(cor(fluct[, k], pe100), targets$f_pe[k], tolerance = 0.005,
                 info = paste("f~PE100, window", w))
    expect_equal(cor(dist[, k], lyapp), targets$d_lam[k], tolerance = 0.005,
                 info = paste("d~lambda, window", w))
    expect_equal(cor(fluct[, k], lyapp), targets$f_lam[k], tolerance = 0.005,
                 info = paste("f~lambda, window", w))
    if (w %in% pe_windows) {
      expect_equal(cor(pent[, paste0("pe", w)], lyapp), targets$pe_lam[k],
                   tolerance = 0.005, info = paste("PE~lambda, window", w))
    }
    # direction claims of the preprint
    expect_gt(cor(dist[, k], lyapp), 0)
    expect_lt(cor(fluct[, k], lyapp), 0)
  }
})
