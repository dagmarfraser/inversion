function toolboxAgainstPrototype(options)
%TOOLBOXAGAINSTPROTOTYPE The frozen limits (z 2.77, width 0.06) with the toolbox, case by case against the prototype.
%   Same data and splits rule as prototype/limitsTest_v002: the half-width also
%   carries the held-out value's error, as hypot(se, so). 23 nodes. Reports
%   how often the toolbox answers and contains the truth, and where the toolbox
%   and the prototype disagree. Simulated maps only. (Formerly limitsOnToolbox_v001.)
%
%   Needs the sweep in the separate PowerLawSimulationPreReg project and the
%   unpublished prototype (prototype/setInversion_v001.m, not in the repository).
%   Prints the summary and saves it, with a manifest, in validation/outputs.
%
%   Seeds (docs/README_SeedPractice_v001.md in the PowerLawSimulationPreReg
%   project): each condition and pipeline is split into two halves of 100 draws
%   three times; a cell is (condition, pipeline, split) and takes its split from
%   its own substream of threefry4x64_20, numbered from its identity (the same
%   substreams as limitsOnToolbox). The summary is printed for every master.
%
%   Options: Masters (default [20261130 1729 271828]), OutName.
arguments
    options.Masters (1,:) double {mustBeInteger, mustBeNonnegative} = [20261130 1729 271828]
    options.OutName (1,1) string = "toolboxAgainstPrototype"
end
here = fileparts(mfilename("fullpath"));
restoreWarnings = quietInvertCurve();
root = fileparts(here);
addpath(fullfile(root, "toolbox"), fullfile(root, "prototype"));
[sweep, keys] = loadSweep(root);

lines = strings(0, 1);
manifests = cell(1, numel(options.Masters));
for iMaster = 1:numel(options.Masters)
    [masterLines, manifests{iMaster}] = runOneMaster(sweep, keys, options.Masters(iMaster));
    lines = [lines; sprintf("master %d", options.Masters(iMaster)); masterLines]; %#ok<AGROW>
end
fprintf("%s\n", lines);
writelines(lines, fullfile(here, "outputs", options.OutName + ".txt"));
writetable(vertcat(manifests{:}), fullfile(here, "outputs", options.OutName + "Manifest.csv"));
end

function [lines, manifest] = runOneMaster(sweep, keys, master)
% Every split of every condition and pipeline, inverted by the toolbox and by the prototype.
manifest = zeros(numel(keys)*6*3, 5);
iCell = 0;
nodes = unique([1:2:46 46]);   % 23 of the 46 generating values
nAnswered = 0;
nTotal = 0;
nContains = 0;
nBigError = 0;
nStatusDiffers = 0;
largestDifference = 0;
nBothOk = 0;
for k = 1:numel(keys)
    c = sortrows(sweep(sweep.key == keys(k), :), 'betaGen');
    betaGen = c.betaGen';
    for p = 1:6
        A = cell2mat(cellfun(@(q) q(:, p), c.betaRec', 'UniformOutput', false));
        for split = 1:3
            stream = RandStream("threefry4x64_20", "Seed", master);
            stream.Substream = (k*10 + p)*10 + split;   % from the cell's identity
            iCell = iCell + 1;
            manifest(iCell, :) = [master k p split stream.Substream];
            r = randperm(stream, 200);
            [y, se] = curveFromReplicates(A(r(1:100), :));
            [observed, observedSE] = curveFromReplicates(A(r(101:200), :));
            for j = 1:46
                s = hypot(se(nodes), observedSE(j));
                q = invertCurve(betaGen(nodes), y(nodes), observed(j), SE=s, Z=2.77, MaxWidth=.06);
                [estimate, ~, ~, prototypeStatus] = setInversion_v001(betaGen(nodes), y(nodes), s, observed(j), ...
                    2.77, .06);
                nTotal = nTotal + 1;
                nStatusDiffers = nStatusDiffers + (q.status ~= prototypeStatus);
                if q.status == "ok" && prototypeStatus == "ok"
                    nBothOk = nBothOk + 1;
                    largestDifference = max(largestDifference, abs(q.x - estimate));
                end
                if q.status == "ok"
                    nAnswered = nAnswered + 1;
                    nContains = nContains + (betaGen(j) >= q.lo - 1e-9 && betaGen(j) <= q.hi + 1e-9);
                    nBigError = nBigError + (abs(q.x - betaGen(j)) > .03);
                end
            end
        end
    end
end
lines = [
    sprintf("all values (unique and ambiguous): answered %.3f, contain %.4f, err>0.03 %.5f (n=%d)", ...
        nAnswered/nTotal, nContains/nAnswered, nBigError/nAnswered, nTotal)
    sprintf("toolbox vs prototype: status differs %d of %d; largest difference in x among both ok %.2g (n=%d)", ...
        nStatusDiffers, nTotal, largestDifference, nBothOk)
    ];
manifest = array2table(manifest, 'VariableNames', ["master" "condition" "pipeline" "split" "substream"]);
end


function [sweep, keys] = loadSweep(root)
% The simulated sweep, without zero-noise and length-excluded rows, keyed by condition.
S = load(fullfile(root, "..", "..", "PowerLawSimulationPreReg", "results", "tempoFoldSweepC_v001.mat"), 'R');
sweep = S.R(S.R.sigma > 0 & ~S.R.lengthExcluded, :);
sweep.key = sweep.block + "|" + sweep.dataset + "|" + string(sweep.alpha) + "|" + string(sweep.sigma) + "|" + ...
    string(sweep.f0);
keys = unique(sweep.key, 'stable');
end
