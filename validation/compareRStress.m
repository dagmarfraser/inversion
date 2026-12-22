function compareRStress(outName)
%COMPARERSTRESS invertCurve against its CompareR (base R: approxfun and uniroot) on 150 random curves.
%   85 values of y0 per curve. Curves include points with SE = 0, a missing
%   point and y0 equal to a curve value. Needs Rscript. Prints the number of
%   disagreements and the statuses, and saves them in validation/outputs.
%
%   Seed: rng(11) once. This is an equivalence check (any disagreement is a
%   defect), so one recorded seed is used.
arguments
    outName (1,1) string = "compareRStress.txt"
end
here = fileparts(mfilename("fullpath"));
addpath(fullfile(here, "..", "toolbox"));
rng(11);
nCurves = 150;
nDisagree = 0;
relativeGap = zeros(1, nCurves);
statuses = strings(0);
warningState = warning('off', 'invertCurve:RDisagrees');
restoreWarning = onCleanup(@() warning(warningState));
lines = strings(0, 1);
for k = 1:nCurves
    n = randi([3 60]);
    x = cumsum(rand(1, n) + 0.01);
    y = cumsum(randn(1, n));
    se = 0.5*rand(1, n).*(rand(1, n) > 0.1);   % about one point in ten has SE = 0
    if rand < 0.2
        y(randi(n)) = NaN;
    end
    y0 = [linspace(min(y) - 1, max(y) + 1, 80) y(randi(n, 1, 5))];
    r = invertCurve(x, y, y0, SE=se, Z=3*rand, MaxWidth=(x(end) - x(1))*rand, CompareR=true);
    assert(r.rInfo.available, "%s", r.rInfo.message);
    nDisagree = nDisagree + ~r.rInfo.agree;
    relativeGap(k) = r.rInfo.maxGap/(x(end) - x(1));
    statuses = [statuses r.status]; %#ok<AGROW>
    if ~r.rInfo.agree
        lines(end + 1) = sprintf("curve %d: %s", k, r.rInfo.message); %#ok<AGROW>
        fprintf("%s\n", lines(end));
    end
end
lines(end + 1) = sprintf("disagreements: %d of %d curves (%d values of y0); largest gap / range of x: %.2g", ...
    nDisagree, nCurves, numel(statuses), max(relativeGap));
statusCounts = categorical(statuses);
for name = categories(statusCounts)'
    lines(end + 1) = sprintf("  %-9s %5d", name{1}, sum(statusCounts == name{1})); %#ok<AGROW>
end
fprintf("%s\n", lines(end - numel(categories(statusCounts)):end));
writelines(lines, fullfile(here, "outputs", outName));
end
