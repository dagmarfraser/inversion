%% Worked example: one simulated forward map
% 200 simulated draws at 46 values of a generating exponent (see validation/data/README.md).
% Simulated data only; the simulator is not part of this toolbox.
S = load(fullfile(fileparts(which('invertCurve')), 'examples', 'exampleMap.mat'));
[y, se] = curveFromReplicates(double(S.draws));
sd = std(double(S.draws), 0, 1, 'omitnan');

%% A single observation is one draw, so include its own error
obs = double(S.draws(1, 20));
r = invertCurve(S.betaGen, y, obs, SE=hypot(se, sd), Z=1.96, MaxWidth=0.06);
fprintf('observed %.4f: x = %.4f, interval [%.4f, %.4f], %s (true value %.4f)\n', ...
    obs, r.x, r.lo, r.hi, r.status, S.betaGen(20));

%% The map's own error alone is much narrower
q = invertCurve(S.betaGen, y, obs, SE=se, Z=1.96);
fprintf('map error only: interval [%.4f, %.4f], contains the truth: %d\n', q.lo, q.hi, ...
    S.betaGen(20) >= q.lo && S.betaGen(20) <= q.hi);

%% A value the curve never reaches
disp(invertCurve(S.betaGen, y, max(y) + 1, SE=hypot(se, sd)).status)
