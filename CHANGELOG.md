# Changelog

## v0.3.2 -- 2026-12-23

- New `installRelease.m`, attached to the release beside the toolbox file. It lists the earlier versions it finds,
  asks before it replaces them, installs the new one and checks which copy MATLAB calls. Its tests are `release/testInstallRelease.m`; they need a separate MATLAB
  setup, described there, so `runtests("tests")` does not include them.
- Corrected: v0.3.1 said that with two versions installed MATLAB goes on using the old one. It may use either.
- Nothing in `toolbox/` has changed.

## v0.3.1 -- 2026-12-23

- The package now has the ID under which MATLAB File Exchange knows this toolbox. File Exchange refused v0.3.0 because the
  ID was a different one. Nothing in `toolbox/` has changed.
- **If you installed an earlier version from GitHub, uninstall it first** (Add-On Manager). MATLAB sees the new ID as
  another toolbox: it can keep both and go on using the old one.

## v0.3.0 -- 2026-12-23

- **New output `intervals`:** a cell array with every interval that fits each y0. Until now `multiple` said that there was
  more than one, but not where. `lo` and `hi` are still NaN for `multiple`. `CompareR` checks these intervals too,
  and a missing end on one side only counts as a disagreement.
- **New warnings,** each at most once per call: `invertCurve:SeveralCrossings` for an `ok` answer where the curve meets y0
  more than once, `invertCurve:TouchesEdge` for an interval that reaches an end of x, and `invertCurve:PointsDropped` for
  points with NaN between usable ones. `x`, `lo`, `hi` and `status` do not change. In a loop, switch them off by name.
- Help and README say that `outside` includes a y0 just past an end or a peak of the curve, even within `Z*SE` of it. This
  is how it always worked.
- New script `validation/coverage.m`: how often the interval holds the true x, by number of draws and by where the true x
  lies. The README said that few draws were not tested.
- `validation/compareRStress.m` rerun: its output was older than the rule for the estimate near a peak. Still no
  disagreements. The README said 10 deliberate changes to the R side; there were 11, and are now 12.
- The README's example with `monotonicity` uses its new field name `fall`, and gives it the mean curve, which it requires.
- `tests/testAgainstR.m` finds R in the same way as `CompareR`, also when MATLAB was opened from the macOS Dock.
- **Changed default:** `Z` is 1.96 (was 2.77). With an `SE` that holds all the uncertainty this gives a 95% interval, as in
  other inverse-estimation tools; 2.77 (1.96 × √2; Weir, 2005, Eq. 13) is right only when y0 is as uncertain as the curve
  and only the curve's `SE` is given. Intervals from the default are narrower, so some answers change status. Pass `Z=2.77`
  for the old behaviour.
- **Changed estimate near a peak or dip:** when the curve meets y0 more than once inside the interval, `x` is the middle of
  the interval (was the mean of the crossings). In `validation/multiplierAndEstimate.m` the middle was closer to the truth at
  every distance from the peak (RMS error 0.009 against 0.021 at the peak itself). With one crossing `x` is unchanged.
  `CompareR` follows the same rule in R. `lo`, `hi` and `status` do not depend on this choice. In `limitsOnToolbox` errors above 0.03 become slightly rarer
  (0.032% to 0.026% of answers, frozen limits v001, first seed), and in `toolboxAgainstPrototype` x now differs from the
  prototype by up to 0.013 near a peak, because the prototype keeps the mean.
- Files outside `toolbox/` have plain names, edited in place; git keeps earlier versions (tag `v0.2.1` holds the old
  ones). `images/makeReadmeFigure_v004.m`, `release/buildToolbox_v001.m`, `release/installCheck_v001.m`,
  `tests/data/rReference_v001.csv`, `validation/rReference_v001.R`, `compareRStress_v001.m`, `mutationCheck_v001.m`,
  `mutationCheckR_v001.m`, `data/packData_v001.m` and `data/simulatedMaps_v001.mat` lose their suffix, and so do their
  outputs. `observationError_v002.m`, `ruleSingleDraw_v002.m` and `limitsOnToolbox_v002.m` take the plain names; the
  first two reproduce their `_v001` originals exactly, which are removed. `limitsOnToolbox_v001.m`, a different check,
  becomes `toolboxAgainstPrototype.m`. `outputs/suite_v020.txt` becomes `suite.txt`; `suite_v010.txt` is removed, and
  `testsBeforeCode_v001.txt` becomes `testsBeforeCode.txt`.
- `observationError`, `ruleSingleDraw`, `limitsOnToolbox` and `toolboxAgainstPrototype` follow the seed practice: one
  substream per cell from its identity, three master seeds (20261130, 1729, 271828), a manifest per script, and a check
  that the masters agree within two binomial SEs (all shares agree). Their numbers move within Monte Carlo error. Under
  limits v002 (`ruleSingleDraw`), unique values: answered 77.6% to 77.7%, containment 94.4% to 94.5% (the three masters:
  94.5%, 94.6%, 94.5%), still short of 95%; wrong by more than 0.03: 0.25% to 0.20%. `limitsOnToolbox` (limits v001, as
  written, 23 nodes): 96.6% to 96.7%. Neither the frozen limits nor these four scripts depend on the new defaults: they pass `Z` themselves.
- Sources for the numbers in the code: the standard error of a median is from Huber (1981). New scripts
  `validation/multiplierAndEstimate.m` and `validation/medianStandardError.m` test it, the choice of `Z` and the estimate near
  a peak.
- **Corrected advice:** for one new observation the help and README said `SE=hypot(se, sigma)` and left `Z` at 2.77, which gives
  an interval of about 99.4%. With the new default, `SE=hypot(se, sigma)` gives 95%.

## v0.2.1 -- 2026-12-01

Documentation only. The doc page `WhyValidatedAgainstR.m` said all four fitted models were compared with investr; only the
straight line and the Michaelis-Menten fit are. The quadratic and the fold are checked against base R. The code that runs is
unchanged.

## v0.2.0 -- 2026-12-01

- `invertCurve(..., CompareR=true)` runs the same inversion in R (base R: `approxfun` and `uniroot`) and returns R's
  answer in `r.rInfo`, with `agree`, `maxGap` and `message`. Warns `invertCurve:NoR`, `invertCurve:RFailed` or
  `invertCurve:RDisagrees`; the MATLAB result is unchanged. `r` now always has an `rInfo` field. Helpers are in
  `toolbox/+inversion/+internal`.
- `toolbox/doc/WhyValidatedAgainstR.m`, `tests/testCompareR.m`, `validation/compareRStress_v001.m` and
  `validation/mutationCheckR_v001.m`. Suite: 68 of 68 pass (`validation/outputs/suite_v020.txt`); 0 of 43 and 0 of 10
  mutants survive.
- References in the help text, README and doc page.
- `validation/outputs/rReference_v001.txt` rerun with investr 1.4.2 installed (the earlier run lacked it); values
  unchanged.

## v0.1.1 -- 2026-11-30

Simulated example data and a worked example (`toolbox/examples`), the simulated maps behind the validation
(`validation/data`, with sources credited), and validation scripts that run from them. The functions are unchanged.

## v0.1.0 -- 2026-11-30

First version: `invertCurve`, `curveFromReplicates`, tests and validation scripts.
