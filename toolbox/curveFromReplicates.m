function [y, se] = curveFromReplicates(reps)
%CURVEFROMREPLICATES Median curve and the standard error of that median.
%   [y, se] = curveFromReplicates(reps) takes an R-by-N matrix (R draws at N
%   points) and returns the column medians and SE = sqrt(pi/2)*SD/sqrt(n), n the
%   number of non-missing draws. This is the large-sample value for normally
%   distributed draws; for other distributions, or few draws, supply your own SE.
%   A column with fewer than two draws gives NaN.
%
%   Reference
%     The asymptotic variance of the sample median, pi*sigma^2/(2n) for
%     normal data: Stuart A, Ord JK (1994). Kendall's Advanced Theory of
%     Statistics, Vol. 1: Distribution Theory, 6th ed. London: Arnold.
%
%   See also invertCurve.
%   Dagmar Scott Fraser, University of Birmingham (2026)
arguments
    reps (:,:) double
end
if size(reps,1) < 2
    error("curveFromReplicates:TooFewReplicates", "At least two rows (draws) are needed.");
end
if ~isreal(reps) || any(isinf(reps(:)))
    error("curveFromReplicates:InvalidReplicates", "Draws must be real; use NaN, not Inf, for missing.");
end
n = sum(~isnan(reps), 1);
y = median(reps, 1, "omitnan");
se = sqrt(pi/2) * std(reps, 0, 1, "omitnan") ./ sqrt(n);
y(n < 2) = NaN; se(n < 2) = NaN;
end
