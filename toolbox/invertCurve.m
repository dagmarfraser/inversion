function r = invertCurve(x, y, y0, options)
%INVERTCURVE Which x give the value y0, on a curve known with error?
%   r = invertCurve(x, y, y0, SE=se) takes a curve y at points x, the standard
%   error of y at each point, and one or more values y0. For each y0 it finds
%   the set of x whose curve value is within Z standard errors of y0,
%       { x : |y(x) - y0| <= Z*SE(x) },
%   with y and SE linear between points (solved exactly, not on a grid). It
%   answers only if the curve meets y0, the set is a single interval, and that
%   interval is no wider than MaxWidth. Otherwise it returns NaN and says why.
%
%   Name-value arguments
%     SE        standard error of y, one per point (required). See
%               curveFromReplicates.
%     Z         multiplier, default 1.96: a 95% interval when SE holds all the
%               uncertainty, that is, when y0 is exact or its own error is
%               included, SE=hypot(se, sigma), as under Limitations.
%     MaxWidth  largest total interval width, in units of x. Default Inf: no
%               limit. Choose it for your problem; it decides what "precise
%               enough" means.
%     CompareR  also run the same inversion in R and report it in r.rInfo.
%               Default false; true needs R (base R only, no packages).
%
%   Output: struct r, fields the size of y0
%     x            estimate, or NaN: where the curve meets y0. If it does so more
%                  than once inside the interval, the middle of the interval (our
%                  own convention; tested in validation/multiplierAndEstimate.m)
%     lo, hi       ends of the interval (also given when "imprecise")
%     intervals    cell array: every interval that fits y0, one per row, lo and hi
%                  in its two columns. This is where to look when the status is
%                  "multiple", for which lo and hi are NaN. 0-by-2 for "outside"
%                  and "missing"
%     status       "ok", "outside" (the curve never meets y0), "multiple" (more
%                  than one interval), "imprecise" (wider than MaxWidth), or
%                  "missing" (y0 is NaN). "outside" includes a y0 just past an end
%                  or a peak of the curve, even within Z*SE of it
%     nCrossings   times the curve meets y0
%     touchesEdge  the interval reaches an end of x and may be cut short there.
%                  Always false for "multiple", even when a stretch in intervals
%                  reaches an end of x
%     rInfo        scalar struct: R's answer when CompareR is true. Fields
%                  available, x, lo, hi, intervals, status, nCrossings,
%                  touchesEdge, agree (R and MATLAB match: same statuses, x and
%                  all interval ends within 1e-9 of the range of x), maxGap and
%                  message.
%                  If R is missing or fails, invertCurve warns
%                  (invertCurve:NoR, invertCurve:RFailed) and returns
%                  available=false; if R disagrees it warns
%                  invertCurve:RDisagrees. The MATLAB result is unaffected.
%
%   Warnings, each at most once per call. The answers are the same with or
%   without them; in a loop, switch one off with warning("off", identifier).
%     invertCurve:SeveralCrossings  an "ok" answer where the curve meets y0 more
%                  than once: near a peak, or where the curve wobbles
%     invertCurve:TouchesEdge       an interval that reaches an end of x
%     invertCurve:PointsDropped     points with NaN between usable ones
%
%   Limitations
%     - A fold or dip narrower than the spacing of x cannot be seen.
%     - With SE the standard error of the curve, the interval covers error in
%       the curve only. For one new observation y0 with SD sigma, pass
%       SE=hypot(se, sigma).
%     - With few draws per point the SE is itself uncertain and the interval too
%       short; between points it is a little too wide. validation/coverage.m
%       shows how much.
%     - Z is applied point by point; the interval is not a simultaneous band.
%     - Points with NaN in y or SE are dropped and the gap is bridged by a line.
%     - Two solutions either side of a smooth peak can share one interval; then
%       x is the middle of the interval and nCrossings is 2.
%
%   Example
%     x = linspace(0, 1, 21);
%     [y, se] = curveFromReplicates(0.5*x + 0.02*randn(200, 21));
%     r = invertCurve(x, y, 0.2, SE=se, MaxWidth=0.06)
%
%   Background
%     This is inverse estimation (calibration): reading x off a curve for an
%     observed y, with the interval formed by inverting a test (Eisenhart,
%     1939; Brown, 1993; Osborne, 1991). invertCurve works on any curve given
%     point by point with its SE, rather than on a fitted model. For fitted
%     models, its intervals match R (lm, nls, predict); for a straight line
%     and a Michaelis-Menten fit R's values also match the investr package
%     (Greenwell & Schubert Kabban, 2014). See tests/testAgainstR.m and
%     doc/WhyValidatedAgainstR.m.
%
%   References
%     Brown PJ (1993). Measurement, Regression, and Calibration. Oxford:
%       Clarendon Press.
%     Eisenhart C (1939). The interpretation of certain regression methods
%       and their use in biological and industrial research. Ann Math Stat
%       10(2):162-186. doi:10.1214/aoms/1177732214
%     Greenwell BM, Schubert Kabban CM (2014). investr: An R package for
%       inverse estimation. R Journal 6(1):90-100. doi:10.32614/RJ-2014-009
%     Osborne C (1991). Statistical calibration: a review. Int Stat Rev
%       59(3):309-336. doi:10.2307/1403690
%
%   See also curveFromReplicates.
%   Dagmar Scott Fraser, University of Birmingham (2026)
arguments
    x (1,:) double
    y (1,:) double
    y0 double
    options.SE (1,:) double = []
    options.Z (1,1) double = 1.96
    options.MaxWidth (1,1) double = Inf
    options.CompareR (1,1) logical = false
end
se = options.SE;
Z = options.Z;
maxWidth = options.MaxWidth;
validateInputs(x, y, se, y0, Z, maxWidth);
raw = {x, y, se};   % for CompareR: R applies the rules to the raw input itself
ok = ~isnan(y) & ~isnan(se);
nDropped = nnz(~ok(find(ok, 1):find(ok, 1, "last")));   % only those between usable points
x = x(ok);
y = y(ok);
halfWidth = Z*se(ok);
if numel(x) < 2
    error("invertCurve:TooFewPoints", "Fewer than two usable points.");
end

sz = size(y0);
nanArray = nan(sz);
r = struct("x", nanArray, "lo", nanArray, "hi", nanArray, "intervals", {repmat({zeros(0, 2)}, sz)}, ...
    "status", repmat("missing", sz), "nCrossings", zeros(sz), "touchesEdge", false(sz));
for k = 1:numel(y0)
    if isnan(y0(k))
        continue
    end
    difference = y - y0(k);
    crossings = findCrossings(x, difference);
    r.nCrossings(k) = numel(crossings);
    if isempty(crossings)
        r.status(k) = "outside";
        continue
    end
    [lo, hi] = intervalsWithin(x, difference, halfWidth);
    r.intervals{k} = [lo(:) hi(:)];
    if numel(lo) > 1
        r.status(k) = "multiple";
        continue
    end
    r.lo(k) = lo;
    r.hi(k) = hi;
    r.touchesEdge(k) = lo <= x(1) || hi >= x(end);
    % The relative tolerance keeps an interval exactly MaxWidth wide (up to rounding) as precise enough.
    if hi - lo > maxWidth*(1 + 1e-9)
        r.status(k) = "imprecise";
        continue
    end
    r.status(k) = "ok";
    if isscalar(crossings)
        r.x(k) = crossings;
    else
        r.x(k) = (lo + hi)/2;   % both sides of a peak or dip fit, so take the middle
    end
end
warnAboutAnswers(r, nDropped);
if options.CompareR
    r.rInfo = inversion.internal.compareR(raw{:}, y0, Z, maxWidth, r);
else
    r.rInfo = inversion.internal.emptyRInfo(sz, "CompareR not requested");
end
end

function validateInputs(x, y, se, y0, Z, maxWidth)
% Errors, in this order, for the first input that cannot be used.
if isempty(se)
    error("invertCurve:NoSE", "SE is required: the standard error of y at each x.");
end
if numel(y) ~= numel(x) || numel(se) ~= numel(x)
    error("invertCurve:SizeMismatch", "x, y and SE must have the same number of elements.");
end
if ~isreal(x) || ~all(isfinite(x))
    error("invertCurve:NonFiniteX", "x must be real and finite.");
end
if any(diff(x) <= 0)
    error("invertCurve:XNotStrictlyIncreasing", "x must be strictly increasing.");
end
if ~isreal(y) || any(isinf(y))
    error("invertCurve:InvalidY", "y must be real; NaN marks a missing value.");
end
if ~isreal(se) || any(isinf(se) | se < 0)
    error("invertCurve:InvalidSE", "SE must be real, finite and non-negative.");
end
if ~isreal(y0) || any(isinf(y0(:)))
    error("invertCurve:InvalidY0", "y0 must be real and not Inf.");
end
if ~isreal(Z) || ~isfinite(Z) || Z < 0
    error("invertCurve:InvalidZ", "Z must be finite and non-negative.");
end
if ~isreal(maxWidth) || isnan(maxWidth) || maxWidth < 0
    error("invertCurve:InvalidMaxWidth", "MaxWidth must be non-negative.");
end
end

function warnAboutAnswers(r, nDropped)
% What a user could miss in the answers. Each has its own identifier, so that it can be switched off.
nSeveral = nnz(r.status == "ok" & r.nCrossings > 1);
if nSeveral > 0
    warning("invertCurve:SeveralCrossings", "%s", nSeveral + " of " + numel(r.x) + " answers are ""ok"" but the " + ...
        "curve meets y0 more than once inside the interval (see nCrossings). x is the middle; rely on lo and hi.");
end
nEdge = nnz(r.touchesEdge);
if nEdge > 0
    warning("invertCurve:TouchesEdge", "%s", nEdge + " of " + numel(r.x) + " intervals reach the first or last x " + ...
        "(see touchesEdge) and may be cut short there.");
end
if nDropped > 0
    dropped = " points with NaN in y or SE were dropped";
    if nDropped == 1
        dropped = " point with NaN in y or SE was dropped";
    end
    warning("invertCurve:PointsDropped", "%s", nDropped + dropped + ...
        ", and the curve is taken as straight across the gap.");
end
end

function crossings = findCrossings(x, d)
% Places where the line through the points meets zero: between points, and at
% points that are exactly zero (a run of zero points counts once, at its middle).
i = find(d(1:end-1).*d(2:end) < 0);
crossings = x(i) + (x(i+1) - x(i)).*d(i)./(d(i) - d(i+1));
% Exact zeros are meant: a point lying on y0 is a crossing.
edges = diff([false, d == 0, false]);
runStarts = find(edges == 1);
runEnds = find(edges == -1) - 1;
crossings = sort([crossings, (x(runStarts) + x(runEnds))/2]);
end

function [lo, hi] = intervalsWithin(x, d, halfWidth)
% Maximal intervals on which |d| <= halfWidth, both piecewise linear.
lo = [];
hi = [];
for i = 1:numel(x)-1
    % Fractions t of the way from x(i) to x(i+1) where d - halfWidth <= 0, and where -d - halfWidth <= 0.
    [t1, t2] = belowZero(d(i) - halfWidth(i), d(i+1) - halfWidth(i+1));
    [u1, u2] = belowZero(-d(i) - halfWidth(i), -d(i+1) - halfWidth(i+1));
    a = max(t1, u1);
    b = min(t2, u2);
    if ~(a <= b)
        continue
    end
    p = x(i) + a*(x(i+1) - x(i));
    q = x(i) + b*(x(i+1) - x(i));
    if b == 1
        q = x(i+1);   % exact, so that neighbouring pieces join
    end
    % An exact match: the piece starts where the previous one ended, so the two are one interval.
    if a == 0 && ~isempty(hi) && hi(end) == x(i)
        hi(end) = q;
    else
        lo(end+1) = p; %#ok<AGROW>
        hi(end+1) = q; %#ok<AGROW>
    end
end
end

function [t1, t2] = belowZero(v0, v1)
% Part of 0 <= t <= 1 where the line from v0 to v1 is <= 0 (empty: t1 > t2).
if v0 <= 0 && v1 <= 0
    t1 = 0;
    t2 = 1;
elseif v0 <= 0
    t1 = 0;
    t2 = v0/(v0 - v1);
elseif v1 <= 0
    t1 = v0/(v0 - v1);
    t2 = 1;
else
    t1 = 1;
    t2 = 0;
end
end
