## inversion v0.2.0

Which x could have produced this value? Inverse estimation on a curve known with error.

- **`invertCurve(..., CompareR=true)`** runs the same inversion in R and returns R's answer in `r.rInfo`, with `agree`, `maxGap` and `message`. It uses base R only (`approxfun`, `uniroot`). If R is missing, fails or disagrees, it warns (`invertCurve:NoR`, `RFailed`, `RDisagrees`); the MATLAB result never changes. `INVERSION_RSCRIPT` chooses the Rscript to use.
- **Interface change:** `r` now always has an `rInfo` field. Without `CompareR` it holds `available=false` and the message "CompareR not requested". Code that compares whole result structs will see the extra field.
- **`toolbox/doc/WhyValidatedAgainstR.m`:** the comparisons with R and with the R package `investr`.
- References in the help text, README and doc page.

**Tested** on MATLAB R2026a, R 4.6.0 and investr 1.4.2, macOS: 68 of 68 tests pass. The saved validation runs found 0 of 53 deliberate code changes undetected, and R and MATLAB gave the same status on 150 random curves (12,750 values), with x and interval ends equal to within 1e-15 of the range of x.

**Not tested:** `CompareR` on Windows, and MATLAB releases other than R2026a. Packaged minimum release: R2025a.

The package `Inversion Toolbox.mltbx` is attached. `invertCurve` and `curveFromReplicates` give the same answers as v0.1.1.
