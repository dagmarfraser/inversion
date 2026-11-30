% How simulatedMaps_v001.mat was made (kept as a record: the source sweep and simulator are not in this repository).
% Source: results/tempoFoldSweepC_v001.mat, project PowerLawSimulationPreReg, 2026-09-26 (seed 1729).
S = load('../../../../PowerLawSimulationPreReg/results/tempoFoldSweepC_v001.mat','R','LABELS');
Rr = S.R(S.R.sigma > 0 & ~S.R.lengthExcluded,:);
key = Rr.block+"|"+Rr.dataset+"|"+string(Rr.alpha)+"|"+string(Rr.sigma)+"|"+string(Rr.f0); K = unique(key,'stable');
betaGen = unique(Rr.betaGen)'; pipelines = S.LABELS; draws = nan(200, numel(betaGen), 6, numel(K), 'single'); T = table;
for k = 1:numel(K)
    c = sortrows(Rr(key == K(k),:), 'betaGen'); assert(isequal(c.betaGen', betaGen));
    for j = 1:numel(betaGen), draws(:,j,:,k) = single(c.betaRec{j}); end
    T = [T; table(k, c.block(1), c.a(1), c.b(1), c.alpha(1), c.sigma(1), c.FS(1), c.f0(1), 'VariableNames', ["condition" "block" "aMM" "bMM" "noiseAlpha" "noiseSDmm" "FS" "f0"])]; %#ok<AGROW>
end
conditions = T; save('simulatedMaps_v001.mat','draws','betaGen','pipelines','conditions','-v7');
fprintf('%d conditions, %s, %d NaN draws\n', height(T), mat2str(size(draws)), sum(isnan(draws(:))));
