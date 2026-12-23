function results = observationError(options)
%OBSERVATIONERROR What the interval covers when the observed value is one draw.
%   observationError() prints the summary and saves it, with a manifest, in
%   validation/outputs. results = observationError(...) also returns one row per
%   inversion for the first master.
%
%   Simulated maps only (data/simulatedMaps.mat). The observed value is ONE
%   held-out draw, as a real trial is; the map is the median of the other 199.
%   The interval comes from (a) the map's SE only, or (b) the SE and the SD of
%   one draw together (classical calibration, or test inversion). z 1.96 and
%   2.77, 23 nodes. Reports containment, width, and the share narrower than 0.06.
%
%   Seeds (docs/README_SeedPractice_v001.md in the PowerLawSimulationPreReg
%   project): a cell is (condition, pipeline, held-out node); it draws from its
%   own substream of threefry4x64_20, numbered from its identity, so its draw
%   does not depend on which other cells run. The full summary is for the first
%   master; the others check that the main shares agree within 2 binomial SEs.
%
%   Options: Masters (default [20261130 1729 271828]), OutName.
arguments
    options.Masters (1,:) double {mustBeInteger, mustBeNonnegative} = [20261130 1729 271828]
    options.OutName (1,1) string = "observationError"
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
        lines = [lines; sprintf("master %d", options.Masters(1)); summaryLines(results)]; %#ok<AGROW>
    end
end
lines = [lines; agreementAcrossMasters(options.Masters, shares)];
fprintf("%s\n", lines);
writelines(lines, fullfile(here, "outputs", options.OutName + ".txt"));
writetable(vertcat(manifests{:}), fullfile(here, "outputs", options.OutName + "Manifest.csv"));
end

function [results, manifest] = runOneMaster(S, master)
% One held-out draw per cell; for each, four intervals (two error models, two z).
betaGen = S.betaGen;
nConditions = height(S.conditions);
nodes = unique([1:2:46 46]);   % 23 of the 46 generating values
zValues = [1.96 2.77];
heldOutNodes = 4:43;           % away from the ends of the map

nCells = nConditions * 6 * numel(heldOutNodes);
nMax = nCells * 2 * numel(zValues);
[condition, method, z, width, drawSD] = deal(zeros(nMax, 1));
status = strings(nMax, 1);
containsTruth = false(nMax, 1);
manifest = zeros(nCells, 6);
nRows = 0;
iCell = 0;
for k = 1:nConditions
    for p = 1:6
        A = double(S.draws(:, :, p, k));
        for j = heldOutNodes
            stream = cellStream(master, k, p, j);
            iCell = iCell + 1;
            r = randi(stream, 200);
            manifest(iCell, :) = [master k p j stream.Substream r];
            observed = A(r, j);
            if ~isfinite(observed)
                continue
            end
            others = A;
            others(r, :) = [];
            [y, se] = curveFromReplicates(others);
            sd = std(others, 0, 1, 'omitnan');
            for m = 1:2
                s = se;
                if m == 2
                    s = hypot(se, sd);
                end
                for iz = 1:2
                    q = invertCurve(betaGen(nodes), y(nodes), observed, SE=s(nodes), Z=zValues(iz));
                    nRows = nRows + 1;
                    condition(nRows) = k;
                    method(nRows) = m;
                    z(nRows) = zValues(iz);
                    status(nRows) = q.status;
                    containsTruth(nRows) = betaGen(j) >= q.lo - 1e-9 && betaGen(j) <= q.hi + 1e-9;
                    width(nRows) = q.hi - q.lo;
                    drawSD(nRows) = sd(j);
                end
            end
        end
    end
end
keep = 1:nRows;
block = S.conditions.block(condition(keep));
f0 = S.conditions.f0(condition(keep));
results = table(block, f0, method(keep), z(keep), status(keep), containsTruth(keep), width(keep), drawSD(keep), ...
    'VariableNames', ["block" "f0" "method" "z" "status" "contains" "width" "drawSD"]);
manifest = array2table(manifest, 'VariableNames', ["master" "condition" "pipeline" "node" "substream" "heldOutDraw"]);
end

function stream = cellStream(master, condition, pipeline, node)
% The cell's own substream, numbered from its identity (condition up to 99, pipeline 1 to 6, node 1 to 46).
stream = RandStream("threefry4x64_20", "Seed", master);
stream.Substream = (condition*10 + pipeline)*100 + node;
end

function lines = summaryLines(results)
% The summary printed since v0.1.1, for one master.
lines = sprintf("SD of one draw: median %.4f (5-95%% %.4f to %.4f); registered criterion 0.0108", ...
    median(results.drawSD), prctile(results.drawSD, 5), prctile(results.drawSD, 95));
methodNames = ["map error only" "map + one-draw error"];
for m = 1:2
    for zValue = [1.96 2.77]
        q = results(results.method == m & results.z == zValue, :);
        answered = q.status == "ok";
        lines(end + 1) = sprintf("%-21s z %.2f: single interval %.3f, multiple %.3f, outside %.3f | " + ...
            "contains truth %.3f | width median %.4f, 95%% %.4f | width<=0.06: %.3f of single", methodNames(m), ...
            zValue, mean(answered), mean(q.status == "multiple"), mean(q.status == "outside"), ...
            mean(q.contains(answered)), median(q.width(answered)), prctile(q.width(answered), 95), ...
            mean(q.width(answered) <= .06)); %#ok<AGROW>
    end
end
lines(end + 1) = "by tempo (block C), map + one-draw error, z 1.96: share answered with width<=0.06";
for f = unique(results.f0)'
    q = results(results.method == 2 & results.z == 1.96 & results.block == "C" & results.f0 == f, :);
    if height(q)
        lines(end + 1) = sprintf("  f0 %.2f: %.3f (median width %.3f)", f, ...
            mean(q.status == "ok" & q.width <= .06), median(q.width(q.status == "ok"))); %#ok<AGROW>
    end
end
lines = lines(:);
end

function shares = mainShares(results)
% Shares the conclusions rest on, with the counts they are taken over: for each error model and z,
% the share answered, the share of answers containing the truth, and the share of answers no wider than 0.06.
names = strings(0, 1);
[p, n] = deal(zeros(0, 1));
methodNames = ["map only" "map + draw"];
for m = 1:2
    for zValue = [1.96 2.77]
        q = results(results.method == m & results.z == zValue, :);
        answered = q.status == "ok";
        label = sprintf("%s z %.2f", methodNames(m), zValue);
        names = [names; label + " answered"; label + " contains"; label + " width<=0.06"]; %#ok<AGROW>
        p = [p; mean(answered); mean(q.contains(answered)); mean(q.width(answered) <= .06)]; %#ok<AGROW>
        n = [n; height(q); sum(answered); sum(answered)]; %#ok<AGROW>
    end
end
shares = table(names, p, n);
end
