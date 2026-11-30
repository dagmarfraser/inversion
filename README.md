# inversion

Given a curve known with error, and an observed value, which x could have produced it?

**Status:** v0.2.0 (2026-12-01). The interface may change before 1.0.

`invertCurve` finds every x whose curve value is within `Z` standard errors of the observed value. It
answers only if the curve meets the value, the set is one interval, and the interval is no wider than
`MaxWidth`. Otherwise it returns NaN and says why: `outside`, `multiple` or `imprecise`.
`curveFromReplicates` turns repeated draws into a median curve and its standard error.

This is inverse estimation, or calibration (Eisenhart, 1939; Osborne, 1991; Brown, 1993), for a curve given point by
point with its standard error rather than as a fitted model.

```matlab
addpath('toolbox')
x = linspace(0, 1, 21);
[y, se] = curveFromReplicates(0.5*x + 0.02*randn(200, 21));
r = invertCurve(x, y, 0.2, SE=se, MaxWidth=0.06)
```

`CompareR=true` also runs the same inversion in R (base R only) and puts R's answer in `r.rInfo`. If R is missing or
fails, `invertCurve` warns and sets `r.rInfo.available` to false; if R disagrees, it warns `invertCurve:RDisagrees`.
Rscript is looked for on the PATH and in the standard install folders; set `INVERSION_RSCRIPT` to choose one.
`toolbox/doc/WhyValidatedAgainstR.m` shows both comparisons with R.

`toolbox/examples/WorkedExample.m` runs on one simulated map. The full set of simulated maps behind the validation is
in `validation/data`; it can be reused but not regenerated, because the simulator is not included.

## Limitations

- A fold narrower than the spacing of x cannot be seen.
- With `SE` the standard error of the curve, the interval covers error in the curve only. For one new
  observation with SD `sigma`, pass `SE=hypot(se, sigma)`: the classical inverse-estimation interval.
- `Z` is applied point by point, not as a simultaneous band.
- `curveFromReplicates` uses the large-sample, normal-draws standard error of a median.
- `MaxWidth` defaults to no limit. What counts as precise enough is yours to decide, before looking at results.
- Points with NaN are dropped and the gap is bridged by a straight line.
- Two solutions either side of a smooth peak can share one interval; x is then their mean and `nCrossings` is 2.

## What is tested

- Closed forms, invariances, bad input, and an independent dense-grid reference (`tests/`).
- Coverage on one simulated straight line; 43 deliberate code changes (`validation/mutationCheck_v001.m`).
- Intervals against R (`tests/testAgainstR.m`): 14 inverse-estimation cases (line, quadratic, Michaelis-Menten,
  fold), for the mean response and for one new observation. Reference values are stored, so no R is needed; a live
  run checks them when Rscript is present. Where the R package `investr` (Greenwell & Schubert Kabban, 2014) is
  installed (1.4.2 here) its 8 intervals are compared with the reference too.
- `CompareR` (`tests/testCompareR.m`): live agreement with R on every status, missing points, zero SE, exact zeros
  and column input, and each way R can be missing, fail or disagree. On 150 random curves and 12,750 values of y0 R
  and MATLAB gave the same status every time, with x and the interval ends equal to within 1e-15 of the range of x
  (`validation/compareRStress_v001.m`). 10 deliberate changes to the R side are all caught
  (`validation/mutationCheckR_v001.m`).
- Not tested: correlated errors between points, few draws.

Base MATLAB only; `CompareR` also needs R. Minimum release R2021a (not run on releases other than R2026a). `CompareR`
has not been run on Windows. MIT licence.

## References

- Brent RP (1973). Algorithms for Minimization without Derivatives. Englewood Cliffs, NJ: Prentice-Hall. (`uniroot`,
  used by the R comparison.)
- Brown PJ (1993). Measurement, Regression, and Calibration. Oxford: Clarendon Press.
- Eisenhart C (1939). The interpretation of certain regression methods and their use in biological and industrial
  research. Annals of Mathematical Statistics 10(2):162-186. doi:10.1214/aoms/1177732214
- Greenwell BM, Schubert Kabban CM (2014). investr: An R package for inverse estimation. The R Journal 6(1):90-100.
  doi:10.32614/RJ-2014-009
- Osborne C (1991). Statistical calibration: a review. International Statistical Review 59(3):309-336.
  doi:10.2307/1403690
- Stuart A, Ord JK (1994). Kendall's Advanced Theory of Statistics, Vol. 1: Distribution Theory, 6th ed. London:
  Arnold. (Standard error of the median, used by `curveFromReplicates`.)
- R Core Team (2026). R: A Language and Environment for Statistical Computing. Vienna: R Foundation for Statistical
  Computing. https://www.R-project.org

Data used in the tests and examples:

- Ezekiel M (1930). Methods of Correlation Analysis. New York: Wiley. (R's `cars` data.)
- Treloar MA (1974). Effects of Puromycin on Galactosyltransferase in Golgi Membranes. MSc thesis, University of
  Toronto; via Bates DM, Watts DG (1988). Nonlinear Regression Analysis and Its Applications. New York: Wiley. (R's
  `Puromycin` data.)
- Cook JL, Fraser DS, Hickman LJ, Brewer R, Huh D (2026). The relationship between speed and curvature differs in
  autistic and non-autistic tracing movements. Scientific Reports 16:9175. doi:10.1038/s41598-026-37067-z
- Hickman LJ, Sowden-Carvalho SL, Fraser DS, Schuster BA, Rybicki AJ, Galea JM, Cook JL (2024). Dopaminergic
  manipulations affect the modulation and meta-modulation of movement speed: Evidence from two pharmacological
  interventions. Behavioural Brain Research 474:115213. doi:10.1016/j.bbr.2024.115213

The last two are sources of dataset-level summaries used to set the simulated conditions (`validation/data/README.md`).
