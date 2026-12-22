function packData(outFile)
%PACKDATA How simulatedMaps.mat was made (kept as a record).
%   The source sweep and the simulator are not in this repository. Source:
%   results/tempoFoldSweepC_v001.mat in the PowerLawSimulationPreReg project,
%   2026-09-26 (seed 1729). The file was first saved as simulatedMaps_v001.mat.
arguments
    outFile (1,1) string = fullfile(fileparts(mfilename("fullpath")), "simulatedMaps.mat")
end
here = fileparts(mfilename("fullpath"));
S = load(fullfile(here, "..", "..", "..", "..", "PowerLawSimulationPreReg", "results", "tempoFoldSweepC_v001.mat"), ...
    'R', 'LABELS');
sweep = S.R(S.R.sigma > 0 & ~S.R.lengthExcluded, :);
key = sweep.block + "|" + sweep.dataset + "|" + string(sweep.alpha) + "|" + string(sweep.sigma) + "|" + ...
    string(sweep.f0);
keys = unique(key, 'stable');
betaGen = unique(sweep.betaGen)';
pipelines = S.LABELS;
draws = nan(200, numel(betaGen), 6, numel(keys), 'single');
conditions = table;
for k = 1:numel(keys)
    c = sortrows(sweep(key == keys(k), :), 'betaGen');
    assert(isequal(c.betaGen', betaGen));
    for j = 1:numel(betaGen)
        draws(:, j, :, k) = single(c.betaRec{j});
    end
    conditions = [conditions; table(k, c.block(1), c.a(1), c.b(1), c.alpha(1), c.sigma(1), c.FS(1), c.f0(1), ...
        'VariableNames', ["condition" "block" "aMM" "bMM" "noiseAlpha" "noiseSDmm" "FS" "f0"])]; %#ok<AGROW>
end
save(outFile, 'draws', 'betaGen', 'pipelines', 'conditions', '-v7');
fprintf('%d conditions, %s, %d NaN draws\n', height(conditions), mat2str(size(draws)), sum(isnan(draws(:))));
end
