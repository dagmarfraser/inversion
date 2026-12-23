function results = ruleSingleDraw(options)
%RULESINGLEDRAW The superseding rule on simulated maps, one held-out draw at a time.
%   ruleSingleDraw() prints the summary and saves it, with a manifest, in
%   validation/outputs. results = ruleSingleDraw(...) also returns one row per
%   inversion for the first master.
%
%   The rule: SE = hypot(se, SD of one draw), Z 1.96, MaxWidth 0.06, 23 nodes.
%   The observation is one held-out draw. Reports containment AFTER selecting on
%   width (selection can bias), ambiguous truths (the true median curve revisits
%   the value, beyond 2 SE, more than 0.03 away) and results by tempo.
%   Simulated maps only (data/simulatedMaps.mat).
%
%   Seeds (docs/README_SeedPractice_v001.md in the PowerLawSimulationPreReg
%   project): a cell is (condition, pipeline, node); its 10 held-out draws come
%   from its own substream of threefry4x64_20, numbered from its identity, so
%   they do not depend on which other cells run. The full summary is for the
%   first master; the others check that the main shares agree within 2 binomial
%   SEs.
%
%   Options: Masters (default [20261130 1729 271828]), OutName.
arguments
    options.Masters (1,:) double {mustBeInteger, mustBeNonnegative} = [20261130 1729 271828]
    options.OutName (1,1) string = "ruleSingleDraw"
end
here = fileparts(mfilename("fullpath"));
restoreWarnings = quietInvertCurve();
addpath(fullfile(here, "..", "toolbox"));
S = load(fullfile(here, "data", "simulatedMaps.mat"));

lines = strings(0, 1);
manifests = cell(1, numel(options.Masters));
shares = cell(1, numel(options.Masters));
for iMaster = 1:numel(options.Masters)
    [masterResults, manifests{iMaster}] = runOneMaster(S, options.Masters(iMaster));
    shares{iMaster} = mainShares(masterResults);
    if iMaster == 1
        results = masterResults;
        lines = [lines; sprintf("master %d", options.Masters(1)); summaryLines(results, S)]; %#ok<AGROW>
    end
end
lines = [lines; agreementAcrossMasters(options.Masters, shares)];
fprintf("%s\n", lines);
writelines(lines, fullfile(here, "outputs", options.OutName + ".txt"));
writetable(vertcat(manifests{:}), fullfile(here, "outputs", options.OutName + "Manifest.csv"));
end

function [results, manifest] = runOneMaster(S, master)
% Ten held-out draws per cell, each inverted with the rule.
betaGen = S.betaGen;
nConditions = height(S.conditions);
nodes = unique([1:2:46 46]);   % 23 of the 46 generating values
drawsPerValue = 10;
columns = ["condition" "pipeline" "node" "ambiguous" "ok" "multiple" "imprecise" "outside" "contains" ...
    "absError" "blockC" "f0"];
O = zeros(nConditions * 6 * 46 * drawsPerValue, numel(columns));
manifest = zeros(nConditions * 6 * 46, 5);
nRows = 0;
iCell = 0;
for k = 1:nConditions
    conditionRow = S.conditions(k, :);
    for p = 1:6
        A = double(S.draws(:, :, p, k));
        % The true map from all 200 draws, and its SE (1.2533 is sqrt(pi/2), the SE of a median).
        trueCurve = median(A, 1, 'omitnan');
        trueSE = 1.2533*std(A, 0, 1, 'omitnan')./sqrt(sum(isfinite(A)));
        for j = 1:46
            ambiguous = isAmbiguous(trueCurve, trueSE, betaGen, j);
            stream = RandStream("threefry4x64_20", "Seed", master);
            stream.Substream = (k*10 + p)*100 + j;   % from the cell's identity
            iCell = iCell + 1;
            manifest(iCell, :) = [master k p j stream.Substream];
            for draw = 1:drawsPerValue
                r = randi(stream, 200);
                observed = A(r, j);
                if ~isfinite(observed)
                    continue
                end
                others = A;
                others(r, :) = [];
                [y, se] = curveFromReplicates(others(:, nodes));
                sd = std(others(:, nodes), 0, 1, 'omitnan');
                q = invertCurve(betaGen(nodes), y, observed, SE=hypot(se, sd), Z=1.96, MaxWidth=.06);
                nRows = nRows + 1;
                O(nRows, :) = [k p j ambiguous strcmp(q.status, "ok") strcmp(q.status, "multiple") ...
                    strcmp(q.status, "imprecise") strcmp(q.status, "outside") ...
                    (betaGen(j) >= q.lo - 1e-9 && betaGen(j) <= q.hi + 1e-9) abs(q.x - betaGen(j)) ...
                    conditionRow.block == "C" conditionRow.f0];
            end
        end
    end
end
results = array2table(O(1:nRows, :), 'VariableNames', columns);
manifest = array2table(manifest, 'VariableNames', ["master" "condition" "pipeline" "node" "substream"]);
end

function lines = summaryLines(results, S)
% The summary printed since v0.1.1, for one master.
nConditions = height(S.conditions);
isUnique = results.ambiguous == 0;
lines = [
    summaryLine("unique, all", isUnique, results)
    summaryLine("unique, interior beta", isUnique & results.node > 3 & results.node < 44, results)
    summaryLine("ambiguous", ~isUnique, results)
    summaryLine("block C unique", isUnique & results.blockC == 1, results)
    summaryLine("block D unique", isUnique & results.blockC == 0, results)
    ];
for f = unique(results.f0)'
    lines(end + 1) = summaryLine(sprintf("unique, f0 %.2f (block C)", f), ...
        isUnique & results.blockC == 1 & results.f0 == f, results); %#ok<AGROW>
end
for p = 1:6
    lines(end + 1) = summaryLine("unique, " + S.pipelines(p), isUnique & results.pipeline == p, results); %#ok<AGROW>
end

% Containment in each condition and pipeline with at least 100 answers.
cellContainment = NaN(1, nConditions * 6);
nCells = 0;
for k = 1:nConditions
    for p = 1:6
        m = isUnique & results.condition == k & results.pipeline == p & results.ok == 1;
        if sum(m) >= 100
            nCells = nCells + 1;
            cellContainment(nCells) = mean(results.contains(m));
        end
    end
end
cellContainment = cellContainment(1:nCells);
lines(end + 1) = sprintf("containment by condition and pipeline (>=100 answered): min %.3f, 5%% %.3f, " + ...
    "median %.3f (%d cells)", min(cellContainment), prctile(cellContainment, 5), median(cellContainment), nCells);
end

function shares = mainShares(results)
% Shares the conclusions rest on, with the counts they are taken over: for unique truths (all, interior,
% each block), the share answered, the share of answers containing the truth and the share with error > 0.03.
isUnique = results.ambiguous == 0;
groups = {
    "unique, all", isUnique
    "unique, interior", isUnique & results.node > 3 & results.node < 44
    "block C unique", isUnique & results.blockC == 1
    "block D unique", isUnique & results.blockC == 0
    };
names = strings(0, 1);
[p, n] = deal(zeros(0, 1));
for g = 1:size(groups, 1)
    m = groups{g, 2};
    answered = m & results.ok == 1;
    names = [names; groups{g, 1} + " answered"; groups{g, 1} + " contains"; groups{g, 1} + " error>0.03"]; %#ok<AGROW>
    p = [p; mean(results.ok(m)); mean(results.contains(answered)); mean(results.absError(answered) > .03)]; %#ok<AGROW>
    n = [n; sum(m); sum(answered); sum(answered)]; %#ok<AGROW>
end
shares = table(names, p, n);
end

function ambiguous = isAmbiguous(trueCurve, trueSE, betaGen, j)
% True if the true curve crosses the value at node j again, by more than 2 SE, more than 0.03
% (plus one grid step, 1/60) away from betaGen(j).
d = trueCurve - trueCurve(j);
sides = (d > 2*hypot(trueSE, trueSE(j))) - (d < -2*hypot(trueSE, trueSE(j)));
% Points within 2 SE take the side of the point before them, then of the point after them.
for i = 2:46
    if sides(i) == 0
        sides(i) = sides(i - 1);
    end
end
for i = 45:-1:1
    if sides(i) == 0
        sides(i) = sides(i + 1);
    end
end
crossings = find(sides(1:end-1).*sides(2:end) < 0);
ambiguous = any(abs((betaGen(crossings) + betaGen(crossings + 1))/2 - betaGen(j)) > .03 + 1/60);
end

function line = summaryLine(label, m, results)
% One row of the summary: what share is answered, and how good the answers are.
answered = m & results.ok == 1;
line = sprintf("%-28s n=%6d answered %.3f multiple %.3f imprecise %.3f outside %.3f | of answered: " + ...
    "contains %.4f, error>0.03 %.4f", label, sum(m), mean(results.ok(m)), mean(results.multiple(m)), ...
    mean(results.imprecise(m)), mean(results.outside(m)), mean(results.contains(answered)), ...
    mean(results.absError(answered) > .03));
end
