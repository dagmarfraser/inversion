# inversion

Given a curve known with error, and an observed value, which x could have produced it?

**Status:** v0.1.0 (2026-11-30), first public version. The interface may change before 1.0.

`invertCurve` finds every x whose curve value is within `Z` standard errors of the observed value. It
answers only if the curve meets the value, the set is one interval, and the interval is no wider than
`MaxWidth`. Otherwise it returns NaN and says why: `outside`, `multiple` or `imprecise`.
`curveFromReplicates` turns repeated draws into a median curve and its standard error.

```matlab
addpath('toolbox')
x = linspace(0, 1, 21);
[y, se] = curveFromReplicates(0.5*x + 0.02*randn(200, 21));
r = invertCurve(x, y, 0.2, SE=se, MaxWidth=0.06)
```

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
  run checks them when Rscript is present. Where the R package `investr` is installed (1.4.2 here) its 8 intervals are
  compared with the reference too.
- Not tested: correlated errors between points, few draws.

Base MATLAB only. Minimum release R2021a (not run on releases other than R2026a). MIT licence.
