function limitsOnToolbox(options)
%LIMITSONTOOLBOX The frozen limits (z 2.77, width 0.06) tested with the toolbox itself.
%   Reruns the specification's test AS WRITTEN (map error only) and as
%   corrected (the half-width also carries the held-out value's error, as
%   hypot(se, so)), on 23 and 46 nodes, by block, with invertCurve and with the
%   prototype's 1501-point grid (step 0.0005). Simulated maps only.
%
%   Needs the sweep in the separate PowerLawSimulationPreReg project and the
%   unpublished prototype (prototype/setInversion_v001.m, not in the repository).
%   Prints the summary and saves it, with a manifest, in validation/outputs.
%
%   Seeds (docs/README_SeedPractice_v001.md in the PowerLawSimulationPreReg
%   project): each condition and pipeline is split into two halves of 100 draws
%   three times; a cell is (condition, pipeline, split) and takes its split from
%   its own substream of threefry4x64_20, numbered from its identity. The full
%   summary is for the first master; the others check that the containment
%   shares agree within 2 binomial SEs. The frozen limits are inputs here and do
%   not change; the output cited by the frozen pre-commitment (one stream for
%   the whole run, rng(20261130)) is at tag v0.2.1 as limitsOnToolbox_v002.txt.
%
%   Options: Masters (default [20261130 1729 271828]), OutName.
arguments
    options.Masters (1,:) double {mustBeInteger, mustBeNonnegative} = [20261130 1729 271828]
    options.OutName (1,1) string = "limitsOnToolbox"
end
here = fileparts(mfilename("fullpath"));
restoreWarnings = quietInvertCurve();
root = fileparts(here);
addpath(fullfile(root, "toolbox"), fullfile(root, "prototype"));
[sweep, keys] = loadSweep(root);

lines = strings(0, 1);
manifests = cell(1, numel(options.Masters));
shares = cell(1, numel(options.Masters));
for iMaster = 1:numel(options.Masters)
    [counts, widths, byCell, manifests{iMaster}] = runOneMaster(sweep, keys, options.Masters(iMaster));
    shares{iMaster} = mainShares(counts);
    if iMaster == 1
        lines = [lines; sprintf("master %d", options.Masters(1)); summaryLines(counts, widths, byCell)]; %#ok<AGROW>
    end
end
lines = [lines; agreementAcrossMasters(options.Masters, shares)];
fprintf("%s\n", lines);
writelines(lines, fullfile(here, "outputs", options.OutName + ".txt"));
writetable(vertcat(manifests{:}), fullfile(here, "outputs", options.OutName + "Manifest.csv"));
end

function [counts, widths, byCell, manifest] = runOneMaster(sweep, keys, master)
% Every split of every condition and pipeline, inverted by the toolbox and by the prototype.
manifest = zeros(numel(keys)*6*3, 5);
iCell = 0;
% counts(nodeSet, test, method, [answered contains bigError], block)
counts = zeros(2, 2, 2, 3, 2);
widths = [];
% byCell(condition, pipeline, [answered contains]): toolbox, corrected test, 23 nodes
byCell = zeros(numel(keys), 6, 2);
for k = 1:numel(keys)
    c = sortrows(sweep(sweep.key == keys(k), :), 'betaGen');
    betaGen = c.betaGen';
    block = 1 + startsWith(keys(k), "D");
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
            for nodeSet = 1:2
                if nodeSet == 1
                    nodes = unique([1:2:46 46]);
                else
                    nodes = 1:46;
                end
                for j = 1:46
                    for test = 1:2
                        s = se(nodes);
                        if test == 2
                            s = hypot(s, observedSE(j));
                        end
                        q = invertCurve(betaGen(nodes), y(nodes), observed(j), SE=s, Z=2.77, MaxWidth=.06);
                        [estimate, lo, hi] = setInversion_v001(betaGen(nodes), y(nodes), s, observed(j), 2.77, .06);
                        if q.status == "ok"
                            inside = betaGen(j) >= q.lo - 1e-9 && betaGen(j) <= q.hi + 1e-9;
                            counts(nodeSet, test, 1, :, block) = squeeze(counts(nodeSet, test, 1, :, block)) + ...
                                [1; inside; abs(q.x - betaGen(j)) > .03];
                            if nodeSet == 1 && test == 1
                                widths(end + 1) = q.hi - q.lo; %#ok<AGROW>
                            end
                            if nodeSet == 1 && test == 2
                                byCell(k, p, :) = squeeze(byCell(k, p, :)) + [1; inside];
                            end
                        end
                        if isfinite(estimate)
                            inside = betaGen(j) >= lo - 1e-9 && betaGen(j) <= hi + 1e-9;
                            counts(nodeSet, test, 2, :, block) = squeeze(counts(nodeSet, test, 2, :, block)) + ...
                                [1; inside; abs(estimate - betaGen(j)) > .03];
                        end
                    end
                end
            end
        end
    end
end
manifest = array2table(manifest, 'VariableNames', ["master" "condition" "pipeline" "split" "substream"]);
end

function lines = summaryLines(counts, widths, byCell)
% The summary printed since v0.1.1, for one master.
testNames = ["as written" "corrected"];
methodNames = ["toolbox" "prototype"];
nodeCounts = [23 46];
lines = strings(0, 1);
for nodeSet = 1:2
    for test = 1:2
        for method = 1:2
            x = squeeze(counts(nodeSet, test, method, :, :));   % rows: answered, contains, bigError; columns: block
            total = sum(x, 2);
            lines(end + 1) = sprintf("%d nodes %-10s %-9s contain %.4f (C %.4f D %.4f) err>.03 %.5f n=%d", ...
                nodeCounts(nodeSet), testNames(test), methodNames(method), total(2)/total(1), x(2, 1)/x(1, 1), ...
                x(2, 2)/x(1, 2), total(3)/total(1), total(1)); %#ok<AGROW>
        end
    end
end
lines(end + 1) = sprintf("interval width (as written, 23 nodes): 5%% %.4f median %.4f; prototype grid step %.4f", ...
    prctile(widths, 5), median(widths), .75/1500);
cellContainment = byCell(:, :, 2)./byCell(:, :, 1);
lines(end + 1) = sprintf("lowest condition-pipeline containment, corrected, 23 nodes, toolbox: %.3f", ...
    min(cellContainment(byCell(:, :, 1) >= 30)));
lines = lines(:);
end

function shares = mainShares(counts)
% Containment and large-error shares for each node set, test and method, with the counts they are taken over.
testNames = ["as written" "corrected"];
methodNames = ["toolbox" "prototype"];
nodeCounts = [23 46];
names = strings(0, 1);
[p, n] = deal(zeros(0, 1));
for nodeSet = 1:2
    for test = 1:2
        for method = 1:2
            total = sum(squeeze(counts(nodeSet, test, method, :, :)), 2);
            label = sprintf("%d %s %s", nodeCounts(nodeSet), testNames(test), methodNames(method));
            names = [names; label + " contains"; label + " err>.03"]; %#ok<AGROW>
            p = [p; total(2)/total(1); total(3)/total(1)]; %#ok<AGROW>
            n = [n; total(1); total(1)]; %#ok<AGROW>
        end
    end
end
shares = table(names, p, n);
end

function [sweep, keys] = loadSweep(root)
% The simulated sweep, without zero-noise and length-excluded rows, keyed by condition.
S = load(fullfile(root, "..", "..", "PowerLawSimulationPreReg", "results", "tempoFoldSweepC_v001.mat"), 'R');
sweep = S.R(S.R.sigma > 0 & ~S.R.lengthExcluded, :);
sweep.key = sweep.block + "|" + sweep.dataset + "|" + string(sweep.alpha) + "|" + string(sweep.sigma) + "|" + ...
    string(sweep.f0);
keys = unique(sweep.key, 'stable');
end
