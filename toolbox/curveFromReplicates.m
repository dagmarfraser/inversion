function [y, se] = curveFromReplicates(reps)
%CURVEFROMREPLICATES Median curve and the standard error of that median.
%   [y, se] = curveFromReplicates(reps) takes an R-by-N matrix (R draws at N
%   points) and returns the column medians and SE = sqrt(pi/2)*SD/sqrt(n), n the
%   number of non-missing draws. This is the large-sample value for normally
%   distributed draws: the variance of a median tends to 1/(4*n*f^2), f being the
%   density at the median (Huber, 1981, Eq. 3.15 with Eq. 5.5). For other
%   distributions, or few draws, supply your own SE;
%   validation/medianStandardError.m shows how far off this one can be.
%   A column with fewer than two draws gives NaN.
%
%   Reference
%     Huber PJ (1981). Robust Statistics. New York: Wiley. pp. 14 and 57.
%
%   See also invertCurve.
%   Dagmar Scott Fraser, University of Birmingham (2026)
arguments
    reps (:,:) double
end
if size(reps, 1) < 2
    error("curveFromReplicates:TooFewReplicates", "At least two rows (draws) are needed.");
end
if ~isreal(reps) || any(isinf(reps(:)))
    error("curveFromReplicates:InvalidReplicates", "Draws must be real; use NaN, not Inf, for missing.");
end
n = sum(~isnan(reps), 1);
y = median(reps, 1, "omitnan");
se = sqrt(pi/2) * std(reps, 0, 1, "omitnan") ./ sqrt(n);
y(n < 2) = NaN;
se(n < 2) = NaN;
end
