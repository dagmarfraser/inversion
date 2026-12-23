function [agree, maxGap, why] = compareResults(r, q, tol)
%COMPARERESULTS Do two invertCurve-shaped results agree?
%   Status, crossing count, edge flag and the pattern of NaN must match
%   exactly, and so must the number of intervals; x, lo, hi and the ends of all
%   intervals must match within tol. why lists every difference.
why = strings(1, 0);
for f = ["status" "nCrossings" "touchesEdge"]
    k = find(r.(f) ~= q.(f));
    if ~isempty(k)
        why(end+1) = f + " differs at y0 index " + strjoin(string(k(:).'), ","); %#ok<AGROW>
    end
end
maxGap = 0;
for f = ["x" "lo" "hi"]
    a = r.(f);
    b = q.(f);
    if ~isequal(isnan(a), isnan(b))
        why(end+1) = "NaN pattern of " + f + " differs"; %#ok<AGROW>
    end
    gap = abs(a(:) - b(:));
    maxGap = max([maxGap; gap(~isnan(gap))]);
end
sameCount = cellfun(@height, r.intervals) == cellfun(@height, q.intervals);
if ~all(sameCount, "all")
    why(end+1) = "number of intervals differs at y0 index " + strjoin(string(find(~sameCount(:)).'), ",");
end
for k = find(sameCount(:)).'
    a = r.intervals{k}(:);
    b = q.intervals{k}(:);
    if ~isequal(isnan(a), isnan(b))   % max would skip the NaN
        why(end+1) = "NaN in the intervals of one side only at y0 index " + k; %#ok<AGROW>
    end
    maxGap = max([maxGap; abs(a - b)]);
end
if maxGap > tol
    why(end+1) = sprintf("largest gap in x or an interval end is %.3g, above %.3g", maxGap, tol);
end
agree = isempty(why);
why = strjoin(why, "; ");
end
