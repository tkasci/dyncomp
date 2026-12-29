#' Dynamic complexity of a time series in moving windows
#'
#' Computes the dynamic complexity measure of Kaiser (2017) for a numeric time
#' series in moving windows of width `width`. For each window, a fluctuation
#' coefficient `f` and a distribution coefficient `d` are calculated; the
#' compound complexity is their product `f * d`.
#'
#' @param x Numeric vector of observations ordered chronologically (oldest to
#'   newest). Missing values (`NA`) are allowed: any window containing an `NA`
#'   yields `NA` for that window (values are never silently dropped or
#'   recycled).
#' @param scaleMin,scaleMax Theoretical minimum and maximum of the scale `x`
#'   is measured on. Defaults to the observed `min()` / `max()` of `x`
#'   (ignoring `NA`s). Must be single finite numbers with
#'   `scaleMin < scaleMax`. If observed values fall outside supplied
#'   bounds, a warning is issued (see Details).
#' @param width Window width (number of observations per window). Must be a
#'   single integer `>= 2` and `<= length(x)`. Default `7`.
#' @param measure Which value to return: `"complexity"` (default, `f * d`),
#'   `"fluctuation"` (`f`), or `"distribution"` (`d`).
#' @param rescale If `TRUE`, linearly rescale the returned values so that
#'   their observed range maps onto `[scaleMin, scaleMax]`. Default `FALSE`.
#'
#' @return A numeric vector of the same length as `x`. With right-aligned
#'   windows (see Details), the first `width - 1` entries are `NA`.
#'
#' @details
#' For a window `w` of `n = width` values:
#'
#' * **Fluctuation**: `f = RMSSD(w) / (scaleMax - scaleMin)`, where
#'   `RMSSD(w) = sqrt(sum(diff(w)^2) / (n - 1))` is the root mean square of
#'   successive differences (Von Neumann et al., 1941). `f` equals 1 for a
#'   window alternating between `scaleMin` and `scaleMax`. `f` is bounded in
#'   `[0, 1]` only when the data lie within the supplied bounds; values
#'   outside them can push `f` above 1, and a warning is issued in that
#'   case (`d` remains in `[0, 1]` by construction).
#' * **Distribution**: the sorted window values are compared to a uniform grid
#'   `seq(scaleMin, scaleMax, length.out = n)`. With
#'   `dev = diff(uniform) - diff(sort(w))`, only positive deviations
#'   (clustering) are penalized:
#'   `d = 1 - mean(pmax(dev, 0) / diff(uniform))`.
#'   `d = 1` for a perfectly uniform window; lower values indicate clustering.
#'   Note that negative deviations (gaps larger than the uniform grid) are not
#'   penalized.
#' * **Complexity**: `f * d`.
#'
#' Windows are **right-aligned**: the value at position `i` summarizes
#' `x[(i - width + 1):i]`. No future data enters any window, which makes the
#' measure suitable for real-time monitoring. Note that with the *default*
#' `scaleMin`/`scaleMax` (observed min/max of the entire `x`), values at
#' earlier positions still depend on later observations through the scale
#' bounds; pass fixed theoretical bounds for real-time use.
#'
#' @note
#' The preprint text (Kaiser, 2017) describes the fluctuation coefficient in
#' terms of the mean square of successive differences (MSSD) and defines the
#' distribution coefficient as `mean(...)` instead of `1 - mean(...)`. The
#' implemented measure — RMSSD-based fluctuation and `1 - mean(...)` — is the
#' version that was validated in the preprint's Table 1 and released on CRAN
#' (version 0.0.2-1); the text formulas yield different values. See
#' `vignette("dyncomp-validity", package = "dyncomp")` for a reproduction of
#' the validation and a discussion of the discrepancy.
#'
#' @references
#' Kaiser, T. (2017). dyncomp: an R package for Estimating the Complexity of
#' Short Time Series. Preprint. \doi{10.31219/osf.io/azc74_v1}
#'
#' Von Neumann, J., Kent, R. H., Bellinson, H. R., & Hart, B. I. (1941). The
#' mean square successive difference. The Annals of Mathematical Statistics,
#' 12(2), 153-162.
#'
#' Schiepek, G., & Strunk, G. (2010). The identification of critical
#' fluctuations and phase transitions in short-term and coarse-grained time
#' series. Biological Cybernetics, 102(3), 197-207.
#'
#' @examples
#' x <- c(3, 3, 5, 10, 6, 1, 4, 3, 2, 7)
#' complexity(x, scaleMin = 1, scaleMax = 10, width = 10)
#' complexity(x, scaleMin = 1, scaleMax = 10, width = 10, measure = "fluctuation")
#' complexity(x, scaleMin = 1, scaleMax = 10, width = 10, measure = "distribution")
#'
#' set.seed(1)
#' ts <- round(runif(100, 1, 7))
#' plot(ts, type = "l")
#' lines(complexity(ts, scaleMin = 1, scaleMax = 7, width = 7), col = "red")
#'
#' @export
complexity <- function(x, scaleMin = min(x, na.rm = TRUE),
                       scaleMax = max(x, na.rm = TRUE),
                       width = 7,
                       measure = c("complexity", "fluctuation", "distribution"),
                       rescale = FALSE) {
  # --- input validation ---------------------------------------------------
  if (!is.numeric(x) || !is.null(dim(x))) {
    stop("'x' must be a numeric vector.", call. = FALSE)
  }
  if (length(x) == 0) {
    stop("'x' must contain at least one observation.", call. = FALSE)
  }
  if (all(is.na(x)) && (missing(scaleMin) || missing(scaleMax))) {
    stop("'x' contains only missing values; provide 'scaleMin' and",
         " 'scaleMax' explicitly.", call. = FALSE)
  }
  if (any(!is.na(x) & !is.finite(x))) {
    stop("'x' must contain only finite values or NA.", call. = FALSE)
  }
  if (length(width) != 1 || !is.numeric(width) || is.na(width) ||
      width < 2 || width != floor(width)) {
    stop("'width' must be a single integer >= 2.", call. = FALSE)
  }
  width <- as.integer(width)
  if (width > length(x)) {
    stop("'width' (", width, ") exceeds 'length(x)' (", length(x), ").",
         call. = FALSE)
  }
  if (length(scaleMin) != 1 || length(scaleMax) != 1 ||
      !is.numeric(scaleMin) || !is.numeric(scaleMax) ||
      !is.finite(scaleMin) || !is.finite(scaleMax)) {
    stop("'scaleMin' and 'scaleMax' must be single finite numbers.",
         call. = FALSE)
  }
  if (scaleMin >= scaleMax) {
    stop("'scaleMin' must be smaller than 'scaleMax'.", call. = FALSE)
  }
  if (length(rescale) != 1 || !is.logical(rescale) || is.na(rescale)) {
    stop("'rescale' must be TRUE or FALSE.", call. = FALSE)
  }
  measure <- match.arg(measure)

  # --- scale-bounds check --------------------------------------------------
  # Never fires with the default bounds (observed min/max); with supplied
  # bounds it warns when data fall outside, because f is bounded in [0, 1]
  # only within the scale range (d stays in [0, 1] by construction).
  if (any(x < scaleMin | x > scaleMax, na.rm = TRUE)) {
    warning("some values of 'x' lie outside [scaleMin, scaleMax]; ",
            "the fluctuation coefficient f can then exceed 1.",
            call. = FALSE)
  }

  # --- moving windows (right-aligned; base R, no dependencies) -------------
  fluctuation <- .roll_apply(x, width, .fluct_degree,
                             scaleMin = scaleMin, scaleMax = scaleMax)
  distribution <- .roll_apply(x, width, .dist_degree,
                              scaleMin = scaleMin, scaleMax = scaleMax)

  out <- switch(measure,
                complexity = fluctuation * distribution,
                fluctuation = fluctuation,
                distribution = distribution)

  if (rescale) {
    out <- .rescale_to(out, scaleMin, scaleMax)
  }
  out
}

# Right-aligned rolling window application: the value at position i is
# FUN(x[(i - width + 1):i], ...); the first width - 1 positions are NA.
# Produces the same values as zoo::rollapply(..., fill = NA, align = "right")
# for numeric vectors, without the zoo dependency.
.roll_apply <- function(x, width, FUN, ...) {
  n <- length(x)
  out <- rep(NA_real_, n)
  starts <- seq_len(n - width + 1L)
  out[width:n] <- vapply(starts, function(i) {
    FUN(x[i:(i + width - 1L)], ...)
  }, numeric(1))
  names(out) <- names(x)
  out
}

# Root mean square of successive differences (Von Neumann et al., 1941).
.rmssd <- function(w) {
  sqrt(sum(diff(w)^2) / (length(w) - 1))
}

# Fluctuation coefficient of one window; NA if the window contains NA.
.fluct_degree <- function(w, scaleMin, scaleMax) {
  if (anyNA(w)) {
    return(NA_real_)
  }
  .rmssd(w) / (scaleMax - scaleMin)
}

# Distribution coefficient of one window; NA if the window contains NA.
.dist_degree <- function(w, scaleMin, scaleMax) {
  if (anyNA(w)) {
    return(NA_real_)
  }
  n <- length(w)
  uniform <- seq(scaleMin, scaleMax, length.out = n)
  dev <- diff(uniform) - diff(sort(w))
  1 - mean(pmax(dev, 0) / diff(uniform))
}

# Linearly map the observed range of `out` onto [scaleMin, scaleMax].
.rescale_to <- function(out, scaleMin, scaleMax) {
  rng <- range(out, na.rm = TRUE, finite = TRUE)
  if (!is.finite(rng[1]) || !is.finite(rng[2]) || diff(rng) == 0) {
    stop("cannot rescale: returned values are all NA or identical.",
         call. = FALSE)
  }
  (out - rng[1]) / diff(rng) * (scaleMax - scaleMin) + scaleMin
}
