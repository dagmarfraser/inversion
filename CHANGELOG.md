# Changelog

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
