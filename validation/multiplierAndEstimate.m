function multiplierAndEstimate(options)
%MULTIPLIERANDESTIMATE Which Z gives a 95% interval, and which estimate is best near a peak?
%   multiplierAndEstimate() prints two checks of invertCurve and saves them, with
%   a manifest, in validation/outputs.
%
%   Part 1, Z. A straight line known from 100 draws per point (SD 0.03) is read
%   backwards for three kinds of observed value: exact, as uncertain as the curve
%   (the median of 100 other draws), and one new draw. Z is 1.96 or 2.77.
%   Expected: 1.96, the default, is the 95% value when SE holds all the uncertainty. 2.77 is
%   1.96*sqrt(2), the 95% value for the difference of two equally uncertain
%   values (Weir, 2005, J Strength Cond Res 19(1):231-240, Eq. 13, p. 238).
%
%   Part 2, the estimate. Near a peak the curve can meet the value on both sides
%   within one interval; x is then the middle of the interval, our own convention.
%   A curve with one peak is inverted at values whose true x lies at set distances
%   below the peak. The middle of the interval is compared with the mean of the
%   crossings, the estimate up to v0.2.1.
%
%   Seeds (docs/README_SeedPractice_v001.md in the PowerLawSimulationPreReg
%   project): a cell is (part, case), with its own substream of threefry4x64_20,
%   numbered from its identity. The full summary is for the first master; the
%   others check it.
%
%   Options: Masters (default [20261130 1729 271828]), NumReplicates (default
%   4000), OutName.
arguments
    options.Masters (1,:) double {mustBeInteger, mustBeNonnegative} = [20261130 1729 271828]
    options.NumReplicates (1,1) double {mustBeInteger, mustBePositive} = 4000
    options.OutName (1,1) string = "multiplierAndEstimate"
end
here = fileparts(mfilename("fullpath"));
restoreWarnings = quietInvertCurve();
addpath(fullfile(here, "..", "toolbox"));

lines = strings(0, 1);
shares = cell(1, numel(options.Masters));
manifests = cell(1, numel(options.Masters));
for iMaster = 1:numel(options.Masters)
    master = options.Masters(iMaster);
    [multiplier, manifestLine] = multiplierOnLine(master, options.NumReplicates);
    [estimate, manifestPeak] = estimateNearPeak(master, options.NumReplicates);
    manifests{iMaster} = [manifestLine; manifestPeak];
    shares{iMaster} = [
        table(multiplier.label, multiplier.contains, multiplier.answered, VariableNames=["names" "p" "n"])
        table("peak, distance " + estimate.distance, estimate.contains, estimate.answered, VariableNames=["names" "p" "n"])
        ];
    if iMaster == 1
        lines = [lines; sprintf("master %d", master); multiplierLines(multiplier); estimateLines(estimate)]; %#ok<AGROW>
    end
end
lines = [lines; agreementAcrossMasters(options.Masters, shares)];
fprintf("%s\n", lines);
writelines(lines, fullfile(here, "outputs", options.OutName + ".txt"));
writetable(vertcat(manifests{:}), fullfile(here, "outputs", options.OutName + "Manifest.csv"));
end

function [results, manifest] = multiplierOnLine(master, nReplicates)
% How often the interval holds the true x, for each kind of observed value, SE and Z.
x = linspace(0, 0.75, 25);
trueX = x(13);
slope = 0.4;
sigma = 0.03;
nDraws = 100;
% Columns: observed value, SE given to invertCurve, function of (se, sd) that makes it.
cases = {
    "exact",                         "curve only",      @(se, sd) se
    "as uncertain as the curve",     "curve only",      @(se, sd) se
    "as uncertain as the curve",     "curve and value", @(se, sd) sqrt(2)*se
    "one new draw",                  "curve only",      @(se, sd) se
    "one new draw",                  "curve and value", @(se, sd) hypot(se, sd)
    };
zValues = [1.96 2.77];
observedKinds = unique(string(cases(:, 1)), "stable");
manifest = zeros(numel(observedKinds), 4);
contains = zeros(size(cases, 1), numel(zValues));
answered = zeros(size(cases, 1), numel(zValues));
for iKind = 1:numel(observedKinds)
    stream = RandStream("threefry4x64_20", "Seed", master);
    stream.Substream = 1000 + iKind;
    manifest(iKind, :) = [master 1 iKind stream.Substream];
    kindCases = find(string(cases(:, 1)) == observedKinds(iKind))';
    for i = 1:nReplicates
        draws = slope*x + sigma*randn(stream, nDraws, numel(x));
        [y, se] = curveFromReplicates(draws);
        sd = std(draws, 0, 1);
        switch observedKinds(iKind)
            case "exact"
                observed = slope*trueX;
            case "as uncertain as the curve"
                observed = median(slope*trueX + sigma*randn(stream, nDraws, 1));
            case "one new draw"
                observed = slope*trueX + sigma*randn(stream);
        end
        for c = kindCases
            for iz = 1:numel(zValues)
                r = invertCurve(x, y, observed, SE=cases{c, 3}(se, sd), Z=zValues(iz));
                if r.status == "ok"
                    answered(c, iz) = answered(c, iz) + 1;
                    contains(c, iz) = contains(c, iz) + (trueX >= r.lo && trueX <= r.hi);
                end
            end
        end
    end
end
[c, iz] = ndgrid(1:size(cases, 1), 1:numel(zValues));
label = string(cases(c(:), 1)) + "; SE " + string(cases(c(:), 2)) + "; Z " + zValues(iz(:))';
results = table(label, contains(:)./answered(:), answered(:), VariableNames=["label" "contains" "answered"]);
results = sortrows(addvars(results, c(:), NewVariableNames="case"), "case");
manifest = array2table(manifest, VariableNames=["master" "part" "case" "substream"]);
end

function [results, manifest] = estimateNearPeak(master, nReplicates)
% Error of the mean of the crossings and of the interval's middle, by distance from the peak.
x = linspace(0, 0.75, 46);
peak = 0.4;
curve = 0.16 - (x - peak).^2;
sigma = 0.03;
nDraws = 100;
distances = [0 0.02 0.04 0.06 0.08 0.10 0.15 0.20];
rows = NaN(numel(distances), 9);
manifest = zeros(numel(distances), 4);
for iDistance = 1:numel(distances)
    stream = RandStream("threefry4x64_20", "Seed", master);
    stream.Substream = 2000 + iDistance;
    manifest(iDistance, :) = [master 2 iDistance stream.Substream];
    trueX = peak - distances(iDistance);
    observed = 0.16 - distances(iDistance)^2;
    [meanError, middleError, width] = deal(NaN(nReplicates, 1));
    [isOk, isMultiple, severalCrossings, contains] = deal(false(nReplicates, 1));
    for i = 1:nReplicates
        [y, se] = curveFromReplicates(curve + sigma*randn(stream, nDraws, numel(x)));
        r = invertCurve(x, y, observed, SE=se, Z=1.96);
        isMultiple(i) = r.status == "multiple";
        isOk(i) = r.status == "ok";
        if isOk(i)
            d = y - observed;
            before = find(d(1:end-1).*d(2:end) < 0);   % the curve meets the value after these points
            crossings = x(before) + (x(before+1) - x(before)).*d(before)./(d(before) - d(before+1));
            meanError(i) = mean(crossings) - trueX;
            middleError(i) = (r.lo + r.hi)/2 - trueX;
            width(i) = r.hi - r.lo;
            severalCrossings(i) = r.nCrossings > 1;
            contains(i) = trueX >= r.lo && trueX <= r.hi;
        end
    end
    rows(iDistance, :) = [distances(iDistance), sum(isOk), mean(isOk), mean(isMultiple), ...
        mean(severalCrossings(isOk)), mean(contains(isOk)), rms(meanError(isOk)), rms(middleError(isOk)), ...
        median(width(isOk))];
end
results = array2table(rows, VariableNames=["distance" "answered" "shareAnswered" "shareMultiple" ...
    "shareSeveral" "contains" "rmsMean" "rmsMiddle" "medianWidth"]);
manifest = array2table(manifest, VariableNames=["master" "part" "case" "substream"]);
end

function lines = multiplierLines(results)
lines = [
    "Part 1. Straight line, 100 draws per point: how often the interval holds the true x"
    sprintf("%-60s %8s %9s", "observed value; SE given; Z", "holds x", "answered")
    ];
for i = 1:height(results)
    lines(end+1) = sprintf("%-60s %8.4f %9d", results.label(i), results.contains(i), results.answered(i)); %#ok<AGROW>
end
end

function lines = estimateLines(results)
lines = [
    "Part 2. One peak, Z 1.96, exact observed value: error of x by the true x's distance from the peak"
    "several: share of answers with more than one crossing. RMS errors and width are for the answers."
    sprintf("%8s %9s %9s %8s %8s %10s %12s %7s", "distance", "answered", "multiple", "several", "holds x", ...
        "RMS mean", "RMS middle", "width")
    ];
for i = 1:height(results)
    lines(end+1) = sprintf("%8.2f %9.3f %9.3f %8.3f %8.3f %10.4f %12.4f %7.3f", results.distance(i), ...
        results.shareAnswered(i), results.shareMultiple(i), results.shareSeveral(i), results.contains(i), ...
        results.rmsMean(i), results.rmsMiddle(i), results.medianWidth(i)); %#ok<AGROW>
end
end
