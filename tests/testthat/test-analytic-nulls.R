# Analytic ground-truth tests: f and d against known model behavior,
# no Lyapunov exponent or validation dataset needed.
#
# Verified numerically on 2026-12-29 (see .dyncomp-audit/verify_analytic.R):
#   - AR(1) with innovation SD sigma_e: RMSSD -> sigma * sqrt(2(1 - rho)),
#     sigma = sigma_e / sqrt(1 - rho^2)  =>  f -> sqrt(2(1-rho)) * sigma / s
#   - random walk: RMSSD -> increment SD
#   - logistic map r = 4 (arcsine invariant density): E[(x' - x)^2] = 1/4
#     exactly, so f -> 0.5 with bounds [0, 1]
#   - d nulls at window 100, per-window bounds: iid uniform 0.633 +/- 0.025,
#     arcsine 0.578 +/- 0.030 (500 replicates each); uniform > arcsine
#
# All seeds fixed, so the tests are deterministic.

win <- function(v, measure, scaleMin, scaleMax) {
  complexity(v, scaleMin = scaleMin, scaleMax = scaleMax,
             width = length(v), measure = measure)[length(v)]
}

ar1 <- function(rho, n = 20000, sigma_e = 1) {
  e <- rnorm(n, 0, sigma_e)
  x <- numeric(n)
  x[1] <- e[1] / sqrt(1 - rho^2)
  for (i in 2:n) x[i] <- rho * x[i - 1] + e[i]
  x
}

test_that("f matches the AR(1) analytic formula", {
  s <- 10  # fixed scale range
  for (rho in c(0, 0.3, 0.5, 0.8, 0.95)) {
    set.seed(1)
    x <- ar1(rho)
    sigma <- 1 / sqrt(1 - rho^2)  # stationary SD, sigma_e = 1
    # AR(1) draws can exceed the arbitrary [-5, 5] scale; f = RMSSD / s holds
    # regardless of the bounds, so the bounds warning is muted here.
    f_obs <- suppressWarnings(win(x, "fluctuation", -s / 2, s / 2))
    f_theory <- sqrt(2 * (1 - rho)) * sigma / s
    # observed deviations at this seed are <= 0.0012; threshold gives 4x margin
    expect_true(abs(f_obs - f_theory) < 0.005,
                info = paste("rho =", rho))
  }
  # iid special case: f -> sqrt(2) * sigma / s
  set.seed(1)
  x <- ar1(0)
  expect_true(abs(win(x, "fluctuation", -5, 5) - sqrt(2) / 10) < 0.005)
})

test_that("random walk: RMSSD equals the increment SD", {
  set.seed(2)
  x <- cumsum(rnorm(20000, 0, 1))
  s <- max(x) - min(x)
  rmssd_obs <- win(x, "fluctuation", min(x), max(x)) * s
  expect_true(abs(rmssd_obs - sd(diff(x))) < 0.01)
})

test_that("logistic map r = 4: f -> 0.5 (arcsine invariant density)", {
  set.seed(1)
  n <- 100000
  x <- numeric(n)
  x[1] <- runif(1)
  for (i in 2:n) x[i] <- 4 * x[i - 1] * (1 - x[i - 1])
  x <- x[1001:n]  # burn-in
  f_obs <- win(x, "fluctuation", 0, 1)
  # across seeds 1-5 f lies in [0.4993, 0.5005]; threshold gives wide margin
  expect_true(abs(f_obs - 0.5) < 0.01)
})

test_that("d nulls at window 100 under per-window bounds", {
  d_win <- function(v) win(v, "distribution", min(v), max(v))
  set.seed(3)
  d_unif <- replicate(500, d_win(runif(100)))
  set.seed(4)
  d_arc <- replicate(500, d_win(sin(pi * runif(100) / 2)^2))
  # verified: uniform 0.6331 +/- 0.0252, arcsine 0.5782 +/- 0.0298
  expect_true(abs(mean(d_unif) - 0.633) < 0.01)
  expect_true(abs(mean(d_arc) - 0.578) < 0.01)
  expect_true(sd(d_unif) > 0.015 && sd(d_unif) < 0.035)
  expect_true(sd(d_arc) > 0.02 && sd(d_arc) < 0.04)
  # discriminant: the uniform null scores higher on d than the U-shaped
  # arcsine null (mass concentrated at the extremes reads as clustering)
  expect_true(mean(d_unif) > mean(d_arc))
})
