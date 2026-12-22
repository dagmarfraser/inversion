function toolboxAgainstPrototype(outName)
%TOOLBOXAGAINSTPROTOTYPE The frozen limits (z 2.77, width 0.06) with the toolbox, case by case against the prototype.
%   Same data and splits rule as prototype/limitsTest_v002: the half-width also
%   carries the held-out value's error, as hypot(se, so). 23 nodes. Reports
%   how often the toolbox answers and contains the truth, and where the toolbox
%   and the prototype disagree. Simulated maps only. (Formerly limitsOnToolbox_v001.)
%
%   Needs the sweep in the separate PowerLawSimulationPreReg project and the
%   unpublished prototype (prototype/setInversion_v001.m, not in the repository).
%   Prints the summary and saves it in validation/outputs.
%
%   Seed: rng(20261130) once, before the first condition; each condition and
%   pipeline is split into two halves of 100 draws three times.
arguments
    outName (1,1) string = "toolboxAgainstPrototype.txt"
end
here = fileparts(mfilename("fullpath"));
root = fileparts(here);
addpath(fullfile(root, "toolbox"), fullfile(root, "prototype"));
[sweep, keys] = loadSweep(root);

rng(20261130);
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
            r = randperm(200);
            [y, se] = curveFromReplicates(A(r(1:100), :));
            [observed, observedSE] = curveFromReplicates(A(r(101:200), :));
            for j = 1:46
                s = hypot(se(nodes), observedSE(j));
                q = invertCurve(betaGen(nodes), y(nodes), observed(j), SE=s, MaxWidth=.06);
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
fprintf("%s\n", lines);
writelines(lines, fullfile(here, "outputs", outName));
end

function [sweep, keys] = loadSweep(root)
% The simulated sweep, without zero-noise and length-excluded rows, keyed by condition.
S = load(fullfile(root, "..", "..", "PowerLawSimulationPreReg", "results", "tempoFoldSweepC_v001.mat"), 'R');
sweep = S.R(S.R.sigma > 0 & ~S.R.lengthExcluded, :);
sweep.key = sweep.block + "|" + sweep.dataset + "|" + string(sweep.alpha) + "|" + string(sweep.sigma) + "|" + ...
    string(sweep.f0);
keys = unique(sweep.key, 'stable');
end
