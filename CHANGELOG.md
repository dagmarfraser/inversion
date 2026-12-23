# Changelog

## Unreleased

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
  written, 23 nodes): 96.6% to 96.7%. The functions and the frozen limits are unchanged.
- Sources for the numbers in the code, no change to any computed value. The default `Z` of 2.77 is Weir's (2005) 1.96 × √2; the
  standard error of a median is from Huber (1981); the mean of the crossings is labelled as our own convention. New scripts
  `validation/multiplierAndEstimate.m` and `validation/medianStandardError.m` test all three.
- **Corrected advice:** for one new observation the help and README said `SE=hypot(se, sigma)` and left `Z` at 2.77, which gives
  an interval of about 99.4%. They now say `Z=1.96`, which gives 95%.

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
