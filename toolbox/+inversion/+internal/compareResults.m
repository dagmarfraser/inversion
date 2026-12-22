function [agree, maxGap, why] = compareResults(r, q, tol)
%COMPARERESULTS Do two invertCurve-shaped results agree?
%   Status, crossing count, edge flag and the pattern of NaN must match
%   exactly; x, lo and hi must match within tol. why lists every difference.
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
if maxGap > tol
    why(end+1) = sprintf("largest gap in x, lo or hi is %.3g, above %.3g", maxGap, tol);
end
agree = isempty(why);
why = strjoin(why, "; ");
end
