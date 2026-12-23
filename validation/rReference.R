# Reference for invertCurve. Base R: each interval end is a root of the smooth fitted curve and its SE (predict),
# found with uniroot, not on a grid. If investr is installed its own intervals are printed too.
# Usage: Rscript rReference.R <outdir>
out <- commandArgs(TRUE)[1]; N <- 4001
roots <- function(f, a, b, n = 2000) { g <- seq(a, b, length.out = n); v <- sapply(g, f); i <- which(v[-1] * v[-n] < 0)
  sapply(i, function(k) uniroot(f, c(g[k], g[k + 1]), tol = 1e-12)$root) }
cases <- list()
add <- function(name, rng, fit, se, sigma, tc, y0, indiv, est) cases[[length(cases) + 1]] <<- list(name=name, rng=rng, fit=fit, se=se, sigma=sigma, tc=tc, y0=y0, indiv=indiv, est=est)
m1 <- lm(dist ~ speed, cars); s1 <- summary(m1)$sigma; t1 <- qt(.975, m1$df.residual)
m2 <- lm(dist ~ speed + I(speed^2), cars); s2 <- summary(m2)$sigma; t2 <- qt(.975, m2$df.residual)
pur <- subset(Puromycin, state == "treated")
m3 <- nls(rate ~ V * conc / (K + conc), pur, start = list(V = 200, K = .05)); s3 <- summary(m3)$sigma; t3 <- qt(.975, df.residual(m3))
V <- vcov(m3); cf <- coef(m3)
f1 <- function(x) as.numeric(predict(m1, data.frame(speed=x))); e1 <- function(x) as.numeric(predict(m1, data.frame(speed=x), se.fit=TRUE)$se.fit)
f2 <- function(x) as.numeric(predict(m2, data.frame(speed=x))); e2 <- function(x) as.numeric(predict(m2, data.frame(speed=x), se.fit=TRUE)$se.fit)
f3 <- function(x) as.numeric(cf["V"] * x / (cf["K"] + x))
e3 <- function(x) { G <- cbind(x / (cf["K"] + x), -cf["V"] * x / (cf["K"] + x)^2); as.numeric(sqrt(pmax(rowSums((G %*% V) * G), 0))) }
xd <- c(0, 4, 7, 10, 12.5, 15, 18, 21, 25, 30); yd <- c(5, 12, 17, 19.5, 20.6, 20.1, 17.5, 12.2, 4.5, -7.2)   # a fold
dd <- data.frame(x = xd, y = yd); m4 <- lm(y ~ x + I(x^2), dd); s4 <- summary(m4)$sigma; t4 <- qt(.975, m4$df.residual)
f4 <- function(x) as.numeric(predict(m4, data.frame(x=x))); e4 <- function(x) as.numeric(predict(m4, data.frame(x=x), se.fit=TRUE)$se.fit)
for (ind in c(FALSE, TRUE)) {
  for (y0 in c(30, 50)) add("cars_linear", c(-10, 40), f1, e1, s1, t1, y0, ind, NA)
  add("cars_quadratic", c(0, 40), f2, e2, s2, t2, 50, ind, NA)
  for (y0 in c(100, 150)) add("puromycin_nls", c(0.001, 1.1), f3, e3, s3, t3, y0, ind, NA)
  for (y0 in c(10, 19)) add("fold_quadratic", c(0, 30), f4, e4, s4, t4, y0, ind, NA)
}
res <- NULL
for (k in seq_along(cases)) { q <- cases[[k]]; x <- seq(q$rng[1], q$rng[2], length.out = N)
  g <- function(x) { s <- q$se(x); if (q$indiv) s <- sqrt(s^2 + q$sigma^2); abs(q$fit(x) - q$y0) - q$tc * s }
  h <- function(x) q$fit(x) - q$y0
  ends <- roots(g, q$rng[1], q$rng[2]); xc <- roots(h, q$rng[1], q$rng[2])
  if (g(q$rng[1]) <= 0) ends <- c(q$rng[1], ends); if (g(q$rng[2]) <= 0) ends <- c(ends, q$rng[2])
  nint <- length(ends) / 2
  # invertCurve's estimate: the crossing, or the middle of the interval when it holds more than one
  est <- if (nint == 1 && length(xc) > 1) mean(ends) else mean(xc)
  res <- rbind(res, data.frame(id=k, name=q$name, indiv=q$indiv, y0=q$y0, tc=q$tc, nint=nint, ncross=length(xc), est=est, lo=if (nint==1) ends[1] else NA, hi=if (nint==1) ends[2] else NA))
  s <- q$se(x); if (q$indiv) s <- sqrt(s^2 + q$sigma^2)
  write.table(format(data.frame(x=x, y=q$fit(x), s=s), digits=17), file.path(out, sprintf("curve_%02d.csv", k)), sep=",", row.names=FALSE, quote=FALSE)
}
write.csv(format(res, digits=12), file.path(out, "reference.csv"), row.names=FALSE, quote=FALSE)
print(res, digits=8); cat(R.version.string, "\n")
if (requireNamespace("investr", quietly=TRUE)) { library(investr); cat("investr", as.character(packageVersion("investr")), "\n"); iv <- NULL
  for (mr in c(TRUE, FALSE)) { for (y0 in c(30, 50)) { a <- calibrate(m1, y0=y0, interval="inversion", mean.response=mr); iv <- rbind(iv, data.frame(name="cars_linear", indiv=!mr, y0=y0, est=a$estimate, lo=a$lower, hi=a$upper)) }
    for (y0 in c(100,150)) { a <- invest(m3, y0=y0, interval="inversion", mean.response=mr, lower=0.001, upper=1.1, data=pur, tol=1e-12); iv <- rbind(iv, data.frame(name="puromycin_nls", indiv=!mr, y0=y0, est=a$estimate, lo=a$lower, hi=a$upper)) } }
  write.csv(format(iv, digits=12), file.path(out, "investr.csv"), row.names=FALSE, quote=FALSE); print(iv, digits=8) } else cat("investr not installed\n")
