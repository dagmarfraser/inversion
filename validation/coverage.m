function coverage(options)
%COVERAGE How often the interval holds the true x, by number of draws and by where the true x lies.
%   coverage() reads a straight line backwards at an exact y0 and saves the result, with a
%   manifest, in validation/outputs. The curve is the median of 3 to 200 normal draws (SD 0.03)
%   at 25 points from 0 to 0.75, with the SE from curveFromReplicates and the default Z, 1.96.
%   The true x is at a point, a quarter of the way to the next one, or halfway.
%
%   Two lines: a steep one (y = 4x), whose interval is narrower than the spacing of the points,
%   and a shallow one (y = 0.4x), whose interval can span several points. On the shallow one a few
%   noisy points can also fit y0, so that the answer is "multiple"; only "ok" answers are counted.
%
%   Expected between points on the steep line, with many draws: at a fraction t of the way, the
%   curve is a mean of two independent medians, and its SE is smaller than the SE read off
%   between them by sqrt((1-t)^2 + t^2). The interval is then too wide by the same factor, and
%   holds the true x in 98.7% (t = 1/4) and 99.4% (t = 1/2) of cases. The table shows these.
%
%   Seeds (docs/README_SeedPractice_v001.md in the PowerLawSimulationPreReg project): a cell is
%   (line, position, number of draws), with its own substream of threefry4x64_20, numbered from
%   its identity. The full table is for the first master; the others check it.
%
%   Options: Masters (default [20261130 1729 271828]), NumReplicates (default 4000), OutName.
arguments
    options.Masters (1,:) double {mustBeInteger, mustBeNonnegative} = [20261130 1729 271828]
    options.NumReplicates (1,1) double {mustBeInteger, mustBePositive} = 4000
    options.OutName (1,1) string = "coverage"
end
here = fileparts(mfilename("fullpath"));
restoreWarnings = quietInvertCurve();
addpath(fullfile(here, "..", "toolbox"));

slopes = [4 0.4];
slopeNames = ["steep" "shallow"];
fractions = [0 0.25 0.5];
numDraws = [3 5 10 20 50 100 200];
expected = erf(1.96./sqrt((1 - fractions).^2 + fractions.^2)/sqrt(2));

nMasters = numel(options.Masters);
shares = cell(1, nMasters);
manifests = cell(1, nMasters);
for iMaster = 1:nMasters
    master = options.Masters(iMaster);
    [names, holds, answered] = deal(strings(0, 1), zeros(0, 1), zeros(0, 1));
    manifest = zeros(0, 5);
    for iSlope = 1:numel(slopes)
        for iFraction = 1:numel(fractions)
            for n = numDraws
                stream = RandStream("threefry4x64_20", "Seed", master);
                stream.Substream = iSlope*10000 + iFraction*1000 + n;
                [holds(end+1, 1), answered(end+1, 1)] = oneCell(stream, slopes(iSlope), ...
                    fractions(iFraction), n, options.NumReplicates); %#ok<AGROW>
                names(end+1, 1) = compose("%s, %.2f, %d draws", slopeNames(iSlope), fractions(iFraction), n); %#ok<AGROW>
                manifest(end+1, :) = [master slopes(iSlope) fractions(iFraction) n stream.Substream]; %#ok<AGROW>
            end
        end
    end
    shares{iMaster} = table(names, holds./answered, answered, VariableNames=["names" "p" "n"]);
    manifests{iMaster} = array2table(manifest, VariableNames=["master" "slope" "fraction" "draws" "substream"]);
end

lines = [
    sprintf("master %d, %d curves per cell, Z 1.96", options.Masters(1), options.NumReplicates)
    "holds x: share of ""ok"" answers whose interval holds the true x. ok: share of curves with that answer."
    "way: how far the true x lies from one point to the next. expected: steep line, many draws."
    sprintf("%-8s %5s %6s %8s %7s %9s", "line", "way", "draws", "holds x", "ok", "expected")
    ];
first = [manifests{1} shares{1}];
for i = 1:height(first)
    lines(end+1) = sprintf("%-8s %5.2f %6d %8.4f %7.3f %9.4f", slopeNames(slopes == first.slope(i)), ...
        first.fraction(i), first.draws(i), first.p(i), first.n(i)/options.NumReplicates, ...
        expected(fractions == first.fraction(i))); %#ok<AGROW>
end
lines = [lines; agreementAcrossMasters(options.Masters, shares)];
fprintf("%s\n", lines);
writelines(lines, fullfile(here, "outputs", options.OutName + ".txt"));
writetable(vertcat(manifests{:}), fullfile(here, "outputs", options.OutName + "Manifest.csv"));
end

function [holds, answered] = oneCell(stream, slope, fraction, nDraws, nReplicates)
% Number of "ok" answers, and how many of their intervals hold the true x.
x = linspace(0, 0.75, 25);
trueX = x(13) + fraction*(x(14) - x(13));
holds = 0;
answered = 0;
for i = 1:nReplicates
    [y, se] = curveFromReplicates(slope*x + 0.03*randn(stream, nDraws, numel(x)));
    r = invertCurve(x, y, slope*trueX, SE=se);
    if r.status == "ok"
        answered = answered + 1;
        holds = holds + (trueX >= r.lo && trueX <= r.hi);
    end
end
end
