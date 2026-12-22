function results = observationError(outName)
%OBSERVATIONERROR What the interval covers when the observed value is one draw.
%   observationError() prints the summary and saves it in validation/outputs.
%   results = observationError(...) also returns one row per inversion.
%
%   Simulated maps only (data/simulatedMaps.mat). The observed value is ONE
%   held-out draw, as a real trial is; the map is the median of the other 199.
%   The interval comes from (a) the map's SE only, or (b) the SE and the SD of
%   one draw together (classical calibration, or test inversion). z 1.96 and
%   2.77, 23 nodes. Reports containment, width, and the share narrower than 0.06.
%
%   Seed: rng(1) once, before the first condition.
arguments
    outName (1,1) string = "observationError.txt"
end
here = fileparts(mfilename("fullpath"));
addpath(fullfile(here, "..", "toolbox"));
S = load(fullfile(here, "data", "simulatedMaps.mat"));
betaGen = S.betaGen;
nConditions = height(S.conditions);

rng(1);
nodes = unique([1:2:46 46]);   % 23 of the 46 generating values
zValues = [1.96 2.77];
heldOutNodes = 4:43;           % away from the ends of the map

nMax = nConditions * 6 * numel(heldOutNodes) * 2 * numel(zValues);
[condition, method, z, width, drawSD] = deal(zeros(nMax, 1));
status = strings(nMax, 1);
containsTruth = false(nMax, 1);
nRows = 0;
for k = 1:nConditions
    for p = 1:6
        A = double(S.draws(:, :, p, k));
        for j = heldOutNodes
            r = randi(200);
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

lines = sprintf("SD of one draw: median %.4f (5-95%% %.4f to %.4f); registered criterion 0.0108", ...
    median(results.drawSD), prctile(results.drawSD, 5), prctile(results.drawSD, 95));
methodNames = ["map error only" "map + one-draw error"];
for m = 1:2
    for zValue = zValues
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
fprintf("%s\n", lines);
writelines(lines, fullfile(here, "outputs", outName));
end
