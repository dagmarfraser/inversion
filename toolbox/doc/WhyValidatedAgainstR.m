%[text] # Why `invertCurve` Is Validated Against R
%[text] Reading x off a curve for an observed y is inverse estimation, or calibration (Eisenhart, 1939; Osborne, 1991; Brown, 1993). The idea is old. The details are where implementations differ: whether the interval covers error in the curve only or in a new observation as well, what happens when the curve folds back, and whether the ends are found exactly or on a grid. So `invertCurve` is compared with R in two ways.
%[text] - **Fitted models, against R (and investr for two of them).** For a straight line, a quadratic, a Michaelis-Menten fit and a fold, the curve and its SE come from R's own fits (`lm`, `nls`, `predict`). The interval ends come from `uniroot` on the smooth curve. For the straight line and the Michaelis-Menten fit only, they are also compared with the investr package (Greenwell & Schubert Kabban, 2014), which is written for this problem; the quadratic and the fold are checked against base R only. investr is compared with the same stored R values that `invertCurve` is compared with.
%[text] - **Any curve, live, with `CompareR=true`.** investr needs a fitted model, but `invertCurve` takes any curve given point by point. So `CompareR` hands the same points to R, which applies the same rules a different way (`approxfun` and `uniroot`, Brent, 1973) and returns its own answer for every y0.
%[text] ## 1. Fitted models: the cars data
%[text] The `cars` data (Ezekiel, 1930), stopping distance against speed, with a straight line fitted by least squares. Which speed gives a distance of 30 or 50 ft? The R values below are from `validation/rReference_v001.R`, and they agree with investr 1.4.2 (`calibrate(..., interval = "inversion")`) to all 9 digits printed.
speed = [4 4 7 7 8 9 10 10 10 11 11 12 12 12 12 13 13 13 13 14 14 14 14 15 15 15 16 16 17 17 17 18 18 18 18 19 19 19 20 20 20 20 20 22 23 24 24 24 24 25];
dist = [2 10 4 22 16 10 18 26 34 17 28 14 20 24 28 26 34 34 46 26 36 60 80 20 26 54 32 40 32 40 50 42 56 76 84 36 46 68 32 48 52 56 64 66 54 70 92 93 120 85];
X = speed(:).^(0:1); b = X \ dist(:); s = sqrt(sum((dist(:) - X*b).^2)/48);
x = linspace(-10, 40, 4001); X0 = x(:).^(0:1);
y = (X0*b).'; se = s*sqrt(sum((X0/(X'*X)).*X0, 2)).';
tc = 2.0106348;   % qt(0.975, 48)
rMean = invertCurve(x, y, [30 50], SE=se, Z=tc);              % error in the line only
rNew = invertCurve(x, y, [30 50], SE=hypot(se, s), Z=tc);     % one new observation
R = [10.588757481 13.297642255; 16.064173887 18.474922712; 3.782746988 20.103652748; 9.132509249 25.406587350];
M = [rMean.lo(:) rMean.hi(:); rNew.lo(:) rNew.hi(:)];
disp(table(["mean, 30"; "mean, 50"; "new obs, 30"; "new obs, 50"], M(:,1), R(:,1), M(:,2), R(:,2), ...
    VariableNames=["interval, y0" "MATLAB lo" "R lo" "MATLAB hi" "R hi"]))
fprintf("Largest difference: %.2g (grid step %.3g)\n", max(abs(M(:) - R(:))), x(2) - x(1));
%[text] The curve is given on a grid, and `invertCurve` treats it as straight between points, so it agrees with R to well within one grid step. `tests/testAgainstR.m` checks all 14 cases (line, quadratic, Michaelis-Menten on the Puromycin data, and a fold, which must come back as `multiple` below its peak). The R values are stored, so those tests need no R. When R is present the tests also rerun the R script, and, if investr is installed, check its intervals for the line and the Michaelis-Menten fit (8 intervals) against the stored values.
%%
%[text] ## 2. Any curve: `CompareR=true`
%[text] A curve with a fold, from 200 noisy draws at 25 points, and three observed values chosen to give one interval, two, and none.
rng(1);
x = linspace(0, 0.75, 25);
[y, se] = curveFromReplicates(0.25 - (x - 0.5).^2 + 0.01*randn(200, 25));
r = invertCurve(x, y, [0.10 0.22 0.30], SE=se, MaxWidth=0.06, CompareR=true);
if r.rInfo.available
    disp(table(r.status(:), r.rInfo.status(:), r.x(:), r.rInfo.x(:), r.lo(:), r.rInfo.lo(:), ...
        VariableNames=["MATLAB status" "R status" "MATLAB x" "R x" "MATLAB lo" "R lo"]))
    fprintf("Agree: %d. Largest gap in x, lo, hi: %.2g\n", r.rInfo.agree, r.rInfo.maxGap);
else
    fprintf("R not available: %s\n", r.rInfo.message);
end
%[text] If R is installed, the table above was computed live, here, by `invertCurve`'s own `CompareR` option. Only base R is needed, no packages. If R is missing or the call fails, `CompareR` warns (`invertCurve:NoR`, `invertCurve:RFailed`) and says so above. If R answers differently, it warns `invertCurve:RDisagrees` and `r.rInfo.message` says which values differ. The MATLAB result is the same either way.
%[text] `validation/compareRStress_v001.m` runs the comparison on 150 random curves and 12,750 values of y0, including points with SE = 0, missing points and y0 equal to a curve value. R and MATLAB gave the same status for every y0, and x, lo and hi agreed to within 1e-15 of the range of x.
%%
%[text] ## What this does and does not show
%[text] - Agreement with R shows that the rules are implemented as stated. It does not show that the rules give intervals that cover the truth. That is checked separately, by simulation (`tests/testInvertCurve.m`, `validation/`).
%[text] - `CompareR` checks the inversion only. The curve and its SE are yours: R is given the same points and does not refit anything.
%[text] - `CompareR` has not been run on Windows. It warns there and still tries.
%[text] - You don't need `CompareR=true` every time. The stored references in the tests cover the method. It is a second opinion for a curve you are worried about, at the cost of an R call.
%[text] ## References
%[text] - Brent RP (1973). Algorithms for Minimization without Derivatives. Englewood Cliffs, NJ: Prentice-Hall.
%[text] - Brown PJ (1993). Measurement, Regression, and Calibration. Oxford: Clarendon Press.
%[text] - Eisenhart C (1939). The interpretation of certain regression methods and their use in biological and industrial research. Annals of Mathematical Statistics 10(2):162-186. doi:10.1214/aoms/1177732214
%[text] - Ezekiel M (1930). Methods of Correlation Analysis. New York: Wiley. (The `cars` data.)
%[text] - Greenwell BM, Schubert Kabban CM (2014). investr: An R package for inverse estimation. The R Journal 6(1):90-100. doi:10.32614/RJ-2014-009
%[text] - Osborne C (1991). Statistical calibration: a review. International Statistical Review 59(3):309-336. doi:10.2307/1403690
%[text] - R Core Team (2026). R: A Language and Environment for Statistical Computing. Vienna, Austria: R Foundation for Statistical Computing. doi:10.32614/R.manuals

%[appendix]{"version":"1.0"}
%---
%[metadata:view]
%   data: {"layout":"onright"}
%---
