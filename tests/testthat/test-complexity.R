# Tests for complexity().
#
# Backward-compatibility reference values in `ref-cran-0.0.2-1.R` (a dput'ed
# list, loaded with dget()) were generated with the released CRAN version
# 0.0.2-1 (git commit 8365622, R/complexity.R as packaged 2018-08-16) via:
#
#   set.seed(20261229)
#   x1 <- round(runif(50, 1, 7), 1)
#   x2 <- round(rnorm(40, 5, 2), 2)
#   ... calls listed in test_that "backward compatibility" ...
#
# The reworked implementation must reproduce them exactly for complete data.
# Behavior intentionally changed for inputs with NA / invalid arguments
# (see tests below).

test_that("worked example matches the validated code semantics", {
  x <- c(3, 3, 5, 10, 6, 1, 4, 3, 2, 7)
  f <- complexity(x, scaleMin = 1, scaleMax = 10, width = 10,
                  measure = "fluctuation")
  d <- complexity(x, scaleMin = 1, scaleMax = 10, width = 10,
                  measure = "distribution")
  c <- complexity(x, scaleMin = 1, scaleMax = 10, width = 10,
                  measure = "complexity")
  expect_length(f, 10)
  expect_true(all(is.na(f[1:9])))
  # Values produced by every released code version (CRAN 0.0.2-1,
  # reproduce.R standalone functions, 2025 refactor) for this vector.
  # The preprint TEXT formulas give f = 0.1454047, d = 0.2222222 instead
  # (MSSD-based f, d = mean instead of 1 - mean); see package vignette.
  expect_equal(f[10], 0.381319634851370, tolerance = 1e-12)
  expect_equal(d[10], 0.777777777777778, tolerance = 1e-12)
  expect_equal(c[10], 0.296581938217733, tolerance = 1e-12)
  expect_equal(c[10], f[10] * d[10], tolerance = 1e-12)
})

test_that("backward compatibility with CRAN 0.0.2-1 on complete data", {
  ref <- dget(test_path("ref-cran-0.0.2-1.R"))
  x1 <- ref$x1
  x2 <- ref$x2

  expect_equal(complexity(x1, width = 7), ref$x1_w7_default,
               tolerance = 1e-12)
  expect_equal(complexity(x1, scaleMin = 0, scaleMax = 10, width = 5,
                          measure = "fluctuation"), ref$x1_w5_fluc_0_10,
               tolerance = 1e-12)
  expect_equal(complexity(x1, scaleMin = 1, scaleMax = 7, width = 10,
                          measure = "distribution"), ref$x1_w10_dist_1_7,
               tolerance = 1e-12)
  expect_equal(complexity(x1, scaleMin = 0, scaleMax = 10, width = 7,
                          rescale = TRUE), ref$x1_w7_rescale,
               tolerance = 1e-12)
  expect_equal(complexity(x2, width = 7), ref$x2_w7_default,
               tolerance = 1e-12)
  expect_equal(complexity(x2, width = 3, measure = "complexity"),
               ref$x2_w3_cplx, tolerance = 1e-12)
})

test_that("windows containing NA yield NA, without warnings or recycling", {
  x <- c(1:10, NA, 12:20)
  expect_no_warning(cx <- complexity(x, width = 7))
  # padding (align = "right") plus every window covering position 11
  expect_true(all(is.na(cx[c(1:6, 11:17)])))
  expect_false(any(is.na(cx[18:20])))
  # fluctuation and distribution behave identically
  expect_true(all(is.na(complexity(x, width = 7,
                                   measure = "fluctuation")[11:17])))
  expect_true(all(is.na(complexity(x, width = 7,
                                   measure = "distribution")[11:17])))
  # regression test for the pre-0.1.0 bug: sort() dropped NAs
  # (na.last = NA default), so diff() vectors had mismatched lengths and
  # R recycled them silently, producing garbage values instead of NA.
  expect_no_warning(complexity(c(1, 2, NA, 4, 5, 6, 7), width = 3,
                               scaleMin = 0, scaleMax = 10))
})

test_that("input validation errors are informative", {
  expect_error(complexity(letters[1:10]), "numeric vector")
  expect_error(complexity(matrix(1:12, nrow = 3)), "numeric vector")
  expect_error(complexity(numeric(0)), "at least one")
  expect_error(complexity(c(1, Inf, 3)), "finite")
  expect_error(complexity(1:10, width = 1), "integer >= 2")
  expect_error(complexity(1:10, width = 2.5), "integer >= 2")
  expect_error(complexity(1:10, width = 11), "exceeds")
  expect_error(complexity(1:10, scaleMin = 5, scaleMax = 5), "smaller")
  expect_error(complexity(1:10, scaleMin = 7, scaleMax = 5), "smaller")
  expect_error(complexity(rep(5, 10)), "smaller") # constant x, default bounds
  expect_error(complexity(rep(NA_real_, 5), width = 3), "only missing values")
  expect_error(complexity(1:10, rescale = NA), "TRUE or FALSE")
  expect_error(complexity(1:10, measure = "bogus"))
})

test_that("edge cases behave sensibly", {
  # width = 2 works
  cx <- complexity(1:10, scaleMin = 1, scaleMax = 10, width = 2)
  expect_length(cx, 10)
  expect_true(is.na(cx[1]))
  # width = length(x): a single window at the last position
  cx <- complexity(1:5, scaleMin = 1, scaleMax = 5, width = 5)
  expect_true(all(is.na(cx[1:4])))
  expect_false(is.na(cx[5]))
  # constant window with explicit bounds: f = 0, d = 0, compound = 0
  cx <- complexity(rep(5, 10), scaleMin = 1, scaleMax = 7, width = 7)
  expect_equal(cx[7:10], rep(0, 4))
  # rescale maps the observed range onto [scaleMin, scaleMax]
  set.seed(42)
  x <- round(runif(50, 1, 7), 1)
  cx <- complexity(x, scaleMin = 0, scaleMax = 10, width = 7, rescale = TRUE)
  expect_equal(range(cx, na.rm = TRUE), c(0, 10))
  # rescale of an all-NA / constant result errors informatively
  expect_error(complexity(rep(5, 10), scaleMin = 1, scaleMax = 7, width = 7,
                          rescale = TRUE), "cannot rescale")
})

test_that("windows are right-aligned: no future data enters any window", {
  set.seed(7)
  x <- round(runif(30, 1, 7), 1)
  x_changed_future <- x
  x_changed_future[25] <- 99 # outside the fixed bounds [1, 7]: warns by design
  # with FIXED scale bounds, past values are unaffected by future data
  expect_equal(complexity(x, scaleMin = 1, scaleMax = 7, width = 7)[1:20],
               suppressWarnings(complexity(x_changed_future, scaleMin = 1,
                                           scaleMax = 7, width = 7)[1:20]))
  # value at position i equals the value computed from the truncated series
  expect_equal(complexity(x, scaleMin = 1, scaleMax = 7, width = 7)[15],
               complexity(x[1:15], scaleMin = 1, scaleMax = 7, width = 7)[15])
})

test_that("default scale bounds depend on the whole series (documented)", {
  set.seed(7)
  x <- round(runif(30, 1, 7), 1)
  x_changed_future <- x
  x_changed_future[25] <- 99 # changes the default scaleMax
  # with default bounds, future data enters past values via the scale
  # bounds; this is the backward-compatible CRAN behavior, documented in
  # ?complexity ("pass fixed theoretical bounds for real-time use").
  expect_false(isTRUE(all.equal(complexity(x, width = 7)[1:20],
                                complexity(x_changed_future, width = 7)[1:20])))
})

test_that("values outside supplied scale bounds warn (f can exceed 1)", {
  x <- c(1, 2, 3, 4, 5)
  expect_warning(complexity(x, scaleMin = 2, scaleMax = 4, width = 3),
                 "outside")
  expect_no_warning(complexity(x, scaleMin = 1, scaleMax = 5, width = 3))
  expect_no_warning(complexity(x, width = 3)) # default bounds = observed range
  # NA values are ignored by the bounds check
  expect_no_warning(complexity(c(1, NA, 3), scaleMin = 1, scaleMax = 3,
                               width = 2))
  # f actually exceeds 1 when data lie outside the bounds ...
  f <- suppressWarnings(complexity(c(0, 10, 0, 10), scaleMin = 2, scaleMax = 8,
                                   width = 4, measure = "fluctuation"))
  expect_gt(f[4], 1)
  # ... while d stays in [0, 1] by construction
  d <- suppressWarnings(complexity(c(0, 10, 0, 10), scaleMin = 2, scaleMax = 8,
                                   width = 4, measure = "distribution"))
  expect_gte(d[4], 0)
  expect_lte(d[4], 1)
})
