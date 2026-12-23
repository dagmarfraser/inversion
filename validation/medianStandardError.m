function medianStandardError(options)
%MEDIANSTANDARDERROR When is sqrt(pi/2)*SD/sqrt(n) the right standard error of a median?
%   medianStandardError() prints two checks of the formula in curveFromReplicates
%   and saves them, with a manifest, in validation/outputs.
%
%   The formula: the asymptotic variance of a median is 1/(4*n*f^2), with f the
%   density of the draws at their median (Huber, 1981, Robust Statistics, Eq.
%   3.15, p. 57, with Eq. 5.5, p. 14). For normal draws that is
%   sqrt(pi/2)*SD/sqrt(n). Other distributions have another factor in place of
%   sqrt(pi/2) = 1.2533.
%
%   Part 1, known distributions: the mean of the reported SE over the actual SD of
%   the median, and how often median +/- 1.96 SE holds the true median.
%   Part 2, the simulated maps in data/simulatedMaps.mat: the reported SE over a
%   bootstrap SE of the same median, for every curve point.
%
%   Seeds (docs/README_SeedPractice_v001.md in the PowerLawSimulationPreReg
%   project): a cell is (distribution, number of draws) or (condition, pipeline,
%   node), with its own substream of threefry4x64_20, numbered from its identity.
%   The full summary is for the first master; the others check it.
%
%   Options: Masters (default [20261130 1729 271828]), NumReplicates (default
%   10000), NumResamples (default 500), OutName.
arguments
    options.Masters (1,:) double {mustBeInteger, mustBeNonnegative} = [20261130 1729 271828]
    options.NumReplicates (1,1) double {mustBeInteger, mustBePositive} = 10000
    options.NumResamples (1,1) double {mustBeInteger, mustBePositive} = 500
    options.OutName (1,1) string = "medianStandardError"
end
here = fileparts(mfilename("fullpath"));
addpath(fullfile(here, "..", "toolbox"));
S = load(fullfile(here, "data", "simulatedMaps.mat"));

lines = strings(0, 1);
shares = cell(1, numel(options.Masters));
manifests = cell(1, numel(options.Masters));
for iMaster = 1:numel(options.Masters)
    master = options.Masters(iMaster);
    [known, manifestKnown] = knownDistributions(master, options.NumReplicates);
    [maps, manifestMaps] = simulatedMapPoints(S, master, options.NumResamples);
    manifests{iMaster} = [manifestKnown; manifestMaps];
    shares{iMaster} = [
        table(known.name + ", n=" + known.n, known.coverage, repmat(options.NumReplicates, height(known), 1), ...
            VariableNames=["names" "p" "n"])
        table("maps: within 20% of the bootstrap", mean(abs(maps.ratio - 1) <= 0.2), height(maps), ...
            VariableNames=["names" "p" "n"])
        ];
    if iMaster == 1
        lines = [lines; sprintf("master %d", master); knownLines(known); mapLines(maps)]; %#ok<AGROW>
    end
end
lines = [lines; agreementAcrossMasters(options.Masters, shares)];
fprintf("%s\n", lines);
writelines(lines, fullfile(here, "outputs", options.OutName + ".txt"));
writetable(vertcat(manifests{:}), fullfile(here, "outputs", options.OutName + "Manifest.csv"));
end

function [results, manifest] = knownDistributions(master, nReplicates)
% Medians of draws from distributions whose median and density there are known.
% Columns: name, sampler(stream, size), true median, exact factor 1/(2*f(median)*SD).
distributions = {
    "normal",               @(s, sz) randn(s, sz),                     0,      sqrt(pi/2)
    "uniform",              @(s, sz) rand(s, sz),                      0.5,    sqrt(3)
    "exponential (skewed)", @(s, sz) -log(rand(s, sz)),                log(2), 1
    "lognormal (skewed)",   @(s, sz) exp(0.5*randn(s, sz)),            1,      0.25*sqrt(2*pi)/sqrt(exp(0.25)*(exp(0.25) - 1))
    "Laplace (heavy tail)", @(s, sz) log(rand(s, sz)./rand(s, sz)),    0,      1/sqrt(2)
    "two peaks",            @(s, sz) randn(s, sz) + 4*(rand(s, sz) < 0.5) - 2, 0, sqrt(2*pi)*exp(2)/2/sqrt(5)
    };
drawCounts = [5 20 50 100 200];
rows = cell(0, 5);
manifest = zeros(0, 5);
for d = 1:size(distributions, 1)
    [name, sampler, trueMedian, exactFactor] = distributions{d, :};
    for iN = 1:numel(drawCounts)
        n = drawCounts(iN);
        stream = RandStream("threefry4x64_20", "Seed", master);
        stream.Substream = d*1000 + iN;
        manifest(end+1, :) = [master 1 d iN stream.Substream]; %#ok<AGROW>
        [medians, se] = curveFromReplicates(sampler(stream, [n nReplicates]));
        coverage = mean(abs(medians - trueMedian) <= 1.96*se);
        rows(end+1, :) = {name, n, exactFactor, mean(se)/std(medians), coverage}; %#ok<AGROW>
    end
end
results = cell2table(rows, VariableNames=["name" "n" "exactFactor" "ratio" "coverage"]);
manifest = array2table(manifest, VariableNames=["master" "part" "group" "item" "substream"]);
end

function [results, manifest] = simulatedMapPoints(S, master, nResamples)
% The reported SE over a bootstrap SE, for every condition, pipeline and node.
[~, nNodes, nPipelines, nConditions] = size(S.draws);
nCells = nNodes*nPipelines*nConditions;
rows = NaN(nCells, 4);
manifest = zeros(nCells, 5);
iCell = 0;
for k = 1:nConditions
    for p = 1:nPipelines
        for j = 1:nNodes
            stream = RandStream("threefry4x64_20", "Seed", master);
            stream.Substream = 100000 + (k*10 + p)*100 + j;
            iCell = iCell + 1;
            manifest(iCell, :) = [master 2 k*10 + p j stream.Substream];
            draws = double(S.draws(:, j, p, k));
            draws = draws(isfinite(draws));
            [~, se] = curveFromReplicates(draws);
            resampled = draws(randi(stream, numel(draws), numel(draws), nResamples));
            rows(iCell, :) = [k p j se/std(median(resampled, 1))];
        end
    end
end
results = array2table(rows, VariableNames=["condition" "pipeline" "node" "ratio"]);
manifest = array2table(manifest, VariableNames=["master" "part" "group" "item" "substream"]);
end

function lines = knownLines(known)
lines = [
    "Part 1. Known distributions"
    "exact factor: what should stand in place of 1.2533 for many draws. SE ratio: mean reported SE / actual SD of the median."
    sprintf("%-22s %5s %13s %9s %16s", "distribution", "n", "exact factor", "SE ratio", "holds the median")
    ];
for i = 1:height(known)
    lines(end+1) = sprintf("%-22s %5d %13.3f %9.3f %16.4f", known.name(i), known.n(i), known.exactFactor(i), ...
        known.ratio(i), known.coverage(i)); %#ok<AGROW>
end
end

function lines = mapLines(maps)
q = quantile(maps.ratio, [0.05 0.25 0.5 0.75 0.95]);
lines = [
    "Part 2. Simulated maps: reported SE / bootstrap SE of the same median"
    sprintf("%d curve points: 5%% %.3f, 25%% %.3f, median %.3f, 75%% %.3f, 95%% %.3f", height(maps), q)
    sprintf("within 20%% of the bootstrap: %.3f; more than 20%% too small: %.3f; more than 20%% too large: %.3f", ...
        mean(abs(maps.ratio - 1) <= 0.2), mean(maps.ratio < 0.8), mean(maps.ratio > 1.2))
    ];
end
