# Invariance and exact-property tests for the dyncomp coefficients.
#
# These tests check mathematical properties of f and d that hold exactly
# (up to floating-point rounding), independent of any validation dataset.
# They complement test-table1.R, which checks convergent validity against
# the Lyapunov exponent; the properties here are structural and admit no
# sampling error:
#
# 1. d depends only on the multiset of window values (shuffle invariance,
#    because d sorts first), while f depends on their order.
# 2. Both coefficients are equivariant under affine rescaling of x together
#    with the scale bounds, and invariant under sign flip.
# 3. f is invariant under time reversal (RMSSD uses squared differences).
# 4. Both coefficients stay within [0, 1] and attain the bounds exactly:
#    f = 1 for alternating extremes, f = 0 for constant windows,
#    d = 1 for a uniform grid, d = 0 for a constant window, d < 1 for any
#    non-uniform window.
# 5. Under per-window min/max bounds, the one-sided penalty in d
#    (pmax(dev, 0)) is exactly equivalent to a symmetric two-sided penalty
#    with factor 1/2, because the sorted window then spans the grid range
#    and the deviations sum to zero (verified in test 5).
#
# Property 5 was derived and verified numerically on 2026-12-29; it means
# the "cutting" of negative deviations loses no information under
# per-window bounds. Under fixed theoretical bounds wider than the observed
# range the balance breaks and d is genuinely one-sided (documented in
# the vignette's known limitations).

# Single-window evaluation: the right-aligned window ending at the last
# position covers exactly v[1:length(v)] (same pattern as test-table1.R).
win <- function(v, measure, scaleMin, scaleMax) {
  complexity(v, scaleMin = scaleMin, scaleMax = scaleMax,
             width = length(v), measure = measure)[length(v)]
}

test_that("d is invariant under shuffling, f is not", {
  set.seed(20261229)
  w <- round(runif(9, 1, 7), 2)
  d_orig <- win(w, "distribution", 1, 7)
  # sort() makes the computation depend only on the multiset of values,
  # so every permutation must give a bitwise identical d.
  for (k in 1:25) {
    expect_identical(win(sample(w), "distribution", 1, 7), d_orig)
  }
  expect_identical(win(rev(w), "distribution", 1, 7), d_orig)

  # f depends on order: a monotone series has minimal RMSSD for its range,
  # an interleaved permutation of the same values has a much larger one.
  mono <- 1:9
  interleaved <- c(1, 9, 2, 8, 3, 7, 4, 6, 5)
  f_mono <- win(mono, "fluctuation", 1, 9)
  f_inter <- win(interleaved, "fluctuation", 1, 9)
  expect_equal(f_mono, 1 / 8, tolerance = 1e-12)  # all diffs are 1, s = 8
  expect_true(f_inter > f_mono)
  expect_false(isTRUE(all.equal(f_mono, f_inter)))
})

test_that("coefficients are equivariant under affine rescaling", {
  set.seed(42)
  x <- runif(11, 2, 8) # stay inside the fixed bounds [1, 9] (no bounds warning)
  a <- 3
  b <- 2.5
  for (measure in c("fluctuation", "distribution", "complexity")) {
    base <- win(x, measure, 1, 9)
    # positive scale factor: bounds transform with x
    expect_equal(win(a + b * x, measure, a + b * 1, a + b * 9),
                 base, tolerance = 1e-12)
    # negative scale factor: min and max swap roles
    expect_equal(win(a - b * x, measure, a - b * 9, a - b * 1),
                 base, tolerance = 1e-12)
    # per-window bounds: shape-only invariance under affine maps
    expect_equal(win(a + b * x, measure, min(a + b * x), max(a + b * x)),
                 win(x, measure, min(x), max(x)), tolerance = 1e-12)
  }
})

test_that("f is invariant under sign flip and time reversal", {
  set.seed(7)
  x <- rnorm(12, 0, 3)
  f_x <- win(x, "fluctuation", -10, 10)
  # diff(-x) = -diff(x) exactly in IEEE arithmetic, squares are identical
  expect_identical(win(-x, "fluctuation", -10, 10), f_x)
  # time reversal negates and reverses the differences; squares are the
  # same multiset, so only floating-point summation order can differ
  expect_equal(win(rev(x), "fluctuation", -10, 10), f_x, tolerance = 1e-12)
})

test_that("coefficients stay within [0, 1] and attain the bounds exactly", {
  set.seed(123)
  f_vals <- replicate(500, win(runif(9, 0, 10), "fluctuation", 0, 10))
  d_vals <- replicate(500, win(runif(9, 0, 10), "distribution", 0, 10))
  expect_true(all(f_vals >= 0 & f_vals <= 1))
  expect_true(all(d_vals >= 0 & d_vals <= 1))

  # f = 1 exactly for a window alternating between the scale bounds
  expect_identical(win(rep(c(0, 10), length.out = 9), "fluctuation", 0, 10), 1)
  # f = 0 exactly for a constant window
  expect_identical(win(rep(3, 9), "fluctuation", 1, 7), 0)
  # d = 1 exactly for a uniform grid spanning the bounds
  expect_identical(win(seq(1, 7, length.out = 9), "distribution", 1, 7), 1)
  # d = 0 exactly for a constant window (all gaps below the uniform grid)
  expect_identical(win(rep(3, 9), "distribution", 1, 7), 0)
  # d < 1 for any non-uniform window: if all gaps were >= I and the span
  # were <= s, all gaps would have to equal I
  nonuniform <- list(
    c(1, 1, 1, 1, 7, 7, 7, 7, 7),
    c(1, 2, 3, 4, 5, 6, 7, 7, 7),
    round(runif(9, 1, 7), 2)
  )
  for (w in nonuniform) {
    expect_true(win(w, "distribution", 1, 7) < 1)
  }
})

test_that("one-sided penalty in d equals a symmetric penalty under per-window bounds", {
  set.seed(99)
  for (k in 1:10) {
    w <- runif(9, 0, 10)
    n <- length(w)
    I <- (max(w) - min(w)) / (n - 1)
    uni <- seq(min(w), max(w), length.out = n)
    dev <- diff(uni) - diff(sort(w))
    # precondition of the equivalence: the sorted window spans the grid
    # range, so positive and negative deviations balance exactly
    expect_equal(sum(dev), 0, tolerance = 1e-12)
    d_one_sided <- win(w, "distribution", min(w), max(w))
    d_symmetric <- 1 - mean(abs(dev)) / I / 2
    expect_equal(d_one_sided, d_symmetric, tolerance = 1e-12)
  }
})
