# inversion

**You have a curve. You have a result. Which input could have produced it?**

Suppose you tested a medicine at many doses, measured its effect at each, and drew the curve. The **dose** is what you
set. The **response** is what you measured: a drop in blood pressure, say. Now someone shows you a response. What dose
were they on? Reading the curve backwards sounds easy, until the curve is noisy, or bends, or the
response falls where the curve never goes.

`inversion` reads the curve backwards for you in MATLAB. It gives the answer with an interval, and when the data
cannot give one answer, it says so instead of guessing.

![Four panels of the same curve, which rises, falls and then levels off. Response 2 gives one dose (ok). Response 3.5 fits two separate stretches of dose (multiple). Response 4.5 fits one wide stretch around the peak (imprecise). Response 6 is never reached (outside).](images/readmeStatuses.png)

*Read each panel as a path: start at the response on the left, go across to the curve, then down to the doses that fit
(orange). The curve is made up. In the third panel, answers wider than 0.5 were refused (`MaxWidth=0.5`).*

It is not only for medicines. The same question turns up whenever you calibrate an instrument, read a temperature from
a sensor, or ask which setting of a simulation matches what you measured.

## Install

Download `Inversion.Toolbox.mltbx` and `installRelease.m` from the
[Releases page](https://github.com/dagmarfraser/inversion/releases) into one folder, and run
`installRelease("Inversion.Toolbox.mltbx")` there. It lists the earlier versions it finds and asks before it replaces them.
After a double-click, MATLAB can keep both versions and go on using the old one. Restart MATLAB afterwards.

Or clone this repository and run `addpath('toolbox')`. You need no other toolboxes. The package asks for MATLAB R2025a or later, and has been run on R2025b and R2026a.

## Try it

Copy, paste, run:

```matlab
rng(1)
dose  = linspace(0, 10, 41);
draws = 2.6*(1-exp(-dose)) + 2*exp(-(dose-4).^2/3) + 0.3*randn(50, 41);  % 50 noisy copies: up, down, then level
[y, se] = curveFromReplicates(draws);        % the curve and its standard error
r = invertCurve(dose, y, [2 3.5 6], SE=se);  % which dose gave a response of 2, 3.5 or 6?
table([2; 3.5; 6], r.x(:), r.lo(:), r.hi(:), r.status(:), VariableNames=["response" "dose" "lo" "hi" "status"])
```

| response | dose | lo | hi | status |
|---|---|---|---|---|
| 2 | 1.21 | 1.11 | 1.28 | ok |
| 3.5 | NaN | NaN | NaN | multiple |
| 6 | NaN | NaN | NaN | outside |

A response of 2 has one answer, so you get a dose and an interval. A response of 3.5 happens on the way up and again on
the way down, so you get `multiple`, not a guess. The curve never reaches 6, so you get `outside`. Set `MaxWidth` and
an answer that is too vague is reported as `imprecise`, as at 4.5 in the picture.

To see all the doses that fit a response of 3.5, ask for `r.intervals{2}`:

| lo | hi |
|---|---|
| 2.55 | 2.70 |
| 5.43 | 5.72 |

### What the words mean

The toolbox always answers one question: **which doses fit this response, given how uncertain the curve is?** The
orange in the picture is those doses.

| Status | In plain words | What you can do |
|---|---|---|
| `ok` | Among the doses you tested, those that fit form one stretch, and it is narrow enough. You get an answer and its interval. | Use it, if you know the curve does not come back to this response beyond the doses you tested. |
| `multiple` | Two or more separate stretches fit. Often the curve rises and then falls, so the same response happens twice. It can also happen without a second crossing, when another part of the curve comes close enough to the response to be confused with it. | Look at every stretch in `r.intervals`, and bring in other information, such as which side of the peak you are on. |
| `imprecise` | One stretch fits, but it is wider than `MaxWidth`, the limit you chose. Typical near a peak or on a flat part, where many doses give almost the same response. The interval is still reported. | Measure the curve better, or choose a wider limit before you look. |
| `outside` | The curve never reaches that response. This includes a response just past the end or the peak of the curve, even one within the curve's uncertainty: the toolbox does not guess beyond the curve. | Check the units and the range of doses you tested. |
| `missing` | You asked about a missing value (`NaN`). | |

Other words you will meet:

- **Response (`y0`):** the value you measured and want to trace back. In the example it is the effect of a medicine; in your
  work it might be a voltage, a score or a brightness. Called `y` along the curve.
- **Dose (`x`):** the thing you set or want to find. In your work it might be a temperature, a concentration or a setting.
- **Standard error (SE):** how uncertain the curve is at each dose. The shaded band is the curve plus or minus `Z` of them.
- **`Z`:** how wide the band is. The default, 1.96, gives a 95% interval when `SE` holds all the uncertainty.
- **Interval (`lo` to `hi`):** the stretch of doses that fit. It is not a guarantee: see Limitations.
- **`MaxWidth`:** the widest interval you are willing to call an answer. The default is no limit, so `imprecise` appears only
  once you set it.
- **`nCrossings`:** how many times the curve itself meets the response.
- **`touchesEdge`:** the interval reaches the first or last dose you tested, so it may be cut short there. It stays
  `false` for `multiple`, even when a stretch in `r.intervals` reaches the first or last dose.

`invertCurve` warns, once per call, when an `ok` answer has more than one crossing, when an interval touches the edge, and
when points with missing values were dropped inside the curve. The warnings do not change the answers. In a loop you can
switch one off by its name, for example `warning("off", "invertCurve:TouchesEdge")`.

Is your response a single new measurement? Then add its own spread, with `SE=hypot(se, sigma)`. With the curve's `se`
alone the interval is far too narrow: in our simulation it held the true dose 20% of the time.

## Pairs well with monotonicity

[`monotonicity`](https://github.com/dagmarfraser/monotonicity) looks at the curve's shape: where does it rise, and where
does it fall? `inversion` then reads it backwards. Use the first to see why an answer might be `multiple`, and the
second to get the answer. On the example above, with both toolboxes installed:

```matlab
s = findMonotonicSegments(dose, mean(draws, 1), YReplicates=draws);
fprintf('rises from dose %.2f to %.2f\n', s.rise.x(1), s.rise.x(end));
fprintf('falls from dose %.2f to %.2f\n', s.fall.x(end), s.fall.x(1));
```

```
rises from dose 0.00 to 4.00
falls from dose 4.00 to 7.25
```

That is why a response of 3.5 has two answers. `monotonicity` describes the curve; it does not protect you from an answer that
is too vague, or from a second region that comes close. `inversion` checks for those itself. Neither toolbox needs the other.
A segment is a trend and can contain small reversals, so use `invertCurve`, not the segments, to read a value backwards.

## Help and contributing

Questions, bugs and ideas are welcome. Please [open an issue](https://github.com/dagmarfraser/inversion/issues), with
a short example if you can. Pull requests are welcome too; please add a test. To go further, see
`toolbox/doc/GettingStarted.m` and `toolbox/examples/WorkedExample.m`.

## How it works

**Status:** v0.3.2 (2026-12-23). The interface may change before 1.0.

`invertCurve` finds every x whose curve value is within `Z` standard errors of the observed value. It
answers only if the curve meets the value, the set is one interval, and the interval is no wider than
`MaxWidth`. Otherwise it returns NaN and says why: `outside`, `multiple` or `imprecise`.
`curveFromReplicates` turns repeated draws into a median curve and its standard error.

This is inverse estimation, or calibration (Eisenhart, 1939; Osborne, 1991; Brown, 1993), for a curve given point by
point with its standard error rather than as a fitted model.

`CompareR=true` also runs the same inversion in R (base R only) and puts R's answer in `r.rInfo`. If R is missing or
fails, `invertCurve` warns and sets `r.rInfo.available` to false; if R disagrees, it warns `invertCurve:RDisagrees`.
Rscript is looked for on the PATH and in the standard install folders; set `INVERSION_RSCRIPT` to choose one.
`toolbox/doc/WhyValidatedAgainstR.m` shows both comparisons with R.

`toolbox/examples/WorkedExample.m` runs on one simulated map. The full set of simulated maps behind the validation is
in `validation/data`; it can be reused but not regenerated, because the simulator is not included.

## Limitations

- **Only the x you tested.** `ok` means one answer within your range. If the curve could come back to the same value beyond
  it, the answer might not be unique, and the toolbox cannot know.
- A fold narrower than the spacing of x cannot be seen.
- With `SE` the standard error of the curve, the interval covers error in the curve only. For one new
  observation with SD `sigma`, pass `SE=hypot(se, sigma)`: the classical 95% inverse-estimation interval.
- With few draws the interval is too short: with the SE from `curveFromReplicates` it held the true x in about 85% of cases
  with 3 draws per point, 91% with 5 and 94% with 10 (`validation/coverage.m`, a steep line, true x at a tested point).
- Between tested points the interval is a little too wide, because the SE is read off as a straight line there: with many
  draws it held the true x in 99.4% of cases halfway between two points.
- `Z` is applied point by point, not as a simultaneous band.
- `curveFromReplicates` uses the large-sample standard error of a median for normal draws (Huber, 1981). For other draws it
  can be wrong: too large for skewed or heavy-tailed draws (up to 1.7 times), too small for flat ones (0.7) and for draws with
  two peaks (0.4). See `validation/medianStandardError.m`.
- `MaxWidth` defaults to no limit. What counts as precise enough is yours to decide, before looking at results.
- Points with NaN are dropped and the gap is bridged by a straight line.
- Two solutions either side of a smooth peak can share one interval; x is then the middle of the interval and `nCrossings`
  is 2. This is our own convention: in a test near one peak the middle was a little closer to the truth than the mean of
  the two solutions (`validation/multiplierAndEstimate.m`). Near a peak, rely on `lo` and `hi`.

## What is tested

- Closed forms, invariances, bad input, and an independent dense-grid reference (`tests/`).
- The choice of `Z`, on a simulated straight line with 100 draws per point (`validation/multiplierAndEstimate.m`). The interval
  held the true x in 95.0% of answers for an exact response with `Z=1.96`, 95.3% for a response as uncertain as the curve with
  `Z=2.77` (1.96 × √2; Weir, 2005, Eq. 13), and 95.1% for one new draw with `SE=hypot(se, sigma), Z=1.96`.
- The standard error of the median, on six known distributions and on the simulated maps
  (`validation/medianStandardError.m`). For normal draws ±1.96 SE held the median in 94.7 to 95.4% of cases from 20 draws up,
  and 90.3% with 5. On the maps it was within 20% of a bootstrap standard error at 61% of 6,624 curve points, more than 20% too
  large at 34% and more than 20% too small at 5%.
- How often the 95% interval holds the true x, for 3 to 200 draws per point and three places of the true x, on two
  straight lines (`validation/coverage.m`). On a steep line, at a tested point, it reaches 95% from about 20 draws. On a shallow
  line with few draws most curves give `multiple` instead of an answer (87% with 3 draws, 34% with 10); the answers that are
  given hold the true x in 98 to 99% of cases with up to 20 draws and in about 95% with 100 or more.
- 52 deliberate code changes, all caught (`validation/mutationCheck.m`).
- Intervals against R (`tests/testAgainstR.m`): 14 inverse-estimation cases (line, quadratic, Michaelis-Menten,
  fold), for the mean response and for one new observation. Reference values are stored, so no R is needed; a live
  run checks them when Rscript is present. Where the R package `investr` (Greenwell & Schubert Kabban, 2014) is
  installed (1.4.2 here) its 8 intervals, for the line and the Michaelis-Menten fit only, are compared with the reference too.
- `CompareR` (`tests/testCompareR.m`): live agreement with R on every status, missing points, zero SE, exact zeros
  and column input, and each way R can be missing, fail or disagree. On 150 random curves and 12,750 values of y0 R
  and MATLAB gave the same status and the same number of intervals every time, with x and all interval ends equal to within
  4e-15 of the range of x (`validation/compareRStress.m`). 12 deliberate changes to the R side are all caught
  (`validation/mutationCheckR.m`).
- Not tested: correlated errors between points, and few draws that are not normally distributed.

Base MATLAB only; `CompareR` also needs R. The functions should run from R2022a (`writelines`, for `CompareR`; the rest
from R2021a) and the doc page needs R2025a, the packaged minimum. The test suite has been run on
R2026a and R2025b, both on a Mac. `CompareR` has not been run on Windows. MIT licence.

## Related work

The idea is not new. Reading a value backwards through a curve is calibration, or inverse estimation, and statisticians have
studied it since at least Eisenhart (1939; reviewed by Osborne, 1991). In R, `investr` does it for fitted models (Greenwell &
Schubert Kabban, 2014).

The closest published relative we know of is Witt and Malamud (2013, section 9). They correct a measured quantity by
simulating it across known true values and inverting that relation, with an interval. They take the mean to grow steadily
with the true value, and note a case where it does not. Indirect inference (Gourieroux et al., 1993) also matches a simulated
statistic to an observed one, and needs the relation to be one to one, which a curve that folds breaks. Wieland et al. (2021)
give the vocabulary: whether an answer is unique in principle (structural), or precise enough once the data's own uncertainty
is counted (practical).

What this toolbox adds is small: a MATLAB function for a curve given point by point, which tells you when the answer is not
unique, too vague or out of reach, instead of returning a number anyway.

## How to cite

Fraser DS (2026). inversion: a MATLAB toolbox for inverse estimation on a curve known with error (v0.3.2).
https://github.com/dagmarfraser/inversion (see `CITATION.cff`).

## References

- Brent RP (1973). Algorithms for Minimization without Derivatives. Englewood Cliffs, NJ: Prentice-Hall. (`uniroot`,
  used by the R comparison.)
- Brown PJ (1993). Measurement, Regression, and Calibration. Oxford: Clarendon Press.
- Eisenhart C (1939). The interpretation of certain regression methods and their use in biological and industrial
  research. Annals of Mathematical Statistics 10(2):162-186. doi:10.1214/aoms/1177732214
- Gourieroux C, Monfort A, Renault E (1993). Indirect inference. Journal of Applied Econometrics 8(S1):S85-S118.
  doi:10.1002/jae.3950080507
- Greenwell BM, Schubert Kabban CM (2014). investr: An R package for inverse estimation. The R Journal 6(1):90-100.
  doi:10.32614/RJ-2014-009
- Huber PJ (1981). Robust Statistics. New York: Wiley. (Variance of a median: Eq. 3.15, p. 57, with Eq. 5.5, p. 14.)
- Osborne C (1991). Statistical calibration: a review. International Statistical Review 59(3):309-336.
  doi:10.2307/1403690
- R Core Team (2026). R: A Language and Environment for Statistical Computing. Vienna, Austria: R Foundation for
  Statistical Computing. doi:10.32614/R.manuals
- Weir JP (2005). Quantifying test-retest reliability using the intraclass correlation coefficient and the SEM. Journal of
  Strength and Conditioning Research 19(1):231-240. doi:10.1519/15184.1
- Wieland FG, Hauber AL, Rosenblatt M, Tönsing C, Timmer J (2021). On structural and practical identifiability. Current Opinion
  in Systems Biology 25:60-69. doi:10.1016/j.coisb.2021.03.005
- Witt A, Malamud BD (2013). Quantification of long-range persistence in geophysical time series: conventional and
  benchmark-based improvement techniques. Surveys in Geophysics 34(5):541-651. doi:10.1007/s10712-012-9217-8

Data used in the tests and examples:

- Ezekiel M (1930). Methods of Correlation Analysis. New York: Wiley. (R's `cars` data.)
- Treloar MA (1974). Effects of Puromycin on Galactosyltransferase in Golgi Membranes. MSc thesis, University of
  Toronto; via Bates DM, Watts DG (1988). Nonlinear Regression Analysis and Its Applications, Appendix A1.3. New
  York: Wiley. (R's `Puromycin` data.)
- Cook JL, Fraser DS, Hickman LJ, Brewer R, Huh D (2026). The relationship between speed and curvature differs in
  autistic and non-autistic tracing movements. Scientific Reports 16:9175. doi:10.1038/s41598-026-37067-z
- Hickman LJ, Sowden-Carvalho SL, Fraser DS, Schuster BA, Rybicki AJ, Galea JM, Cook JL (2024). Dopaminergic
  manipulations affect the modulation and meta-modulation of movement speed: Evidence from two pharmacological
  interventions. Behavioural Brain Research 474:115213. doi:10.1016/j.bbr.2024.115213

The last two are sources of dataset-level summaries used to set the simulated conditions (`validation/data/README.md`).
