function lines = rscriptText(dataFile, y0File, resultFile, Z, W)
%RSCRIPTTEXT R source for invertCurve's CompareR option. Base R only.
%   The same set, {x : |y(x) - y0| <= Z*SE(x)} with y and SE linear between
%   points, found a different way: approxfun for the curve, uniroot (Brent,
%   1973) for each crossing and each interval end, and membership decided by
%   evaluating the set's condition between those points. invertCurve instead
%   solves each segment in closed form.
arguments
    dataFile (1,1) string
    y0File (1,1) string
    resultFile (1,1) string
    Z (1,1) double
    W (1,1) double
end
q = @(p) """" + replace(replace(p, "\", "\\"), """", "\""") + """";
lines = [
    "d <- read.csv(" + q(dataFile) + "); y0s <- read.csv(" + q(y0File) + ")$y0"
    "Z <- " + sprintf("%.17g", Z) + "; W <- " + sprintf("%.17g", W)
    "ok <- !is.na(d$y) & !is.na(d$se); x <- d$x[ok]; y <- d$y[ok]; s <- Z * d$se[ok]; n <- length(x)"
    "fy <- approxfun(x, y); fs <- approxfun(x, s); tol <- 1e-13 * max(1, x[n] - x[1])"
    "root <- function(f, a, b) uniroot(f, c(a, b), tol = tol, maxiter = 10000)$root"
    "crossings <- function(y0) {"
    "  v <- y - y0; xc <- numeric(0)"
    "  for (i in seq_len(n - 1)) if (v[i] * v[i + 1] < 0) xc <- c(xc, root(function(t) fy(t) - y0, x[i], x[i + 1]))"
    "  # a run of exact zeros counts once, at its middle"
    "  z <- rle(v == 0); e <- cumsum(z$lengths); b <- e - z$lengths + 1"
    "  for (k in which(z$values)) xc <- c(xc, (x[b[k]] + x[e[k]]) / 2)"
    "  sort(xc)"
    "}"
    "intervals <- function(y0, xc) {"
    "  g <- function(t) abs(fy(t) - y0) - fs(t)          # inside where g <= 0"
    "  p <- sort(unique(c(x, xc))); gp <- g(p); r <- numeric(0)   # g is linear between consecutive p"
    "  for (j in seq_len(length(p) - 1)) if (gp[j] * gp[j + 1] < 0) r <- c(r, root(g, p[j], p[j + 1]))"
    "  q <- sort(unique(c(p, r))); m <- length(q)"
    "  inPt <- q %in% c(r, xc) | g(q) <= 0"
    "  inGap <- if (m > 1) g((q[-1] + q[-m]) / 2) <= 0 else logical(0)"
    "  member <- as.vector(rbind(inPt, c(inGap, NA)))[seq_len(2 * m - 1)]   # point, gap, point, ..."
    "  from <- as.vector(rbind(q, q))[seq_len(2 * m - 1)]"
    "  to <- as.vector(rbind(q, c(q[-1], NA)))[seq_len(2 * m - 1)]"
    "  u <- rle(member); e <- cumsum(u$lengths); b <- e - u$lengths + 1; k <- which(u$values)"
    "  list(lo = from[b[k]], hi = to[e[k]])"
    "}"
    "out <- NULL"
    "for (y0 in y0s) {"
    "  est <- NA; lo <- NA; hi <- NA; nc <- 0; touch <- 0; st <- ""missing""; all <- ""none"""
    "  f <- function(v) sprintf(""%.17g"", v)"
    "  if (!is.na(y0)) {"
    "    xc <- crossings(y0); nc <- length(xc); st <- ""outside"""
    "    if (nc > 0) {"
    "      iv <- intervals(y0, xc); all <- paste(rbind(f(iv$lo), f(iv$hi)), collapse = "";"")"
    "      if (length(iv$lo) > 1) st <- ""multiple"" else {"
    "        lo <- iv$lo; hi <- iv$hi; touch <- as.integer(lo <= x[1] || hi >= x[n])"
    "        if (hi - lo > W * (1 + 1e-9)) st <- ""imprecise"" else { st <- ""ok""; est <- if (nc == 1) xc else (lo + hi) / 2 }"
    "      }"
    "    }"
    "  }"
    "  out <- rbind(out, data.frame(est = f(est), lo = f(lo), hi = f(hi), intervals = all, status = st,"
    "                               ncross = nc, touches = touch))"
    "}"
    "write.csv(out, " + q(resultFile) + ", row.names = FALSE, quote = FALSE)"
    ];
end
