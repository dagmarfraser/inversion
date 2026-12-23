%% Getting started with inversion
% A curve with a fold, known from 200 noisy draws at 25 points.
rng(1);
x = linspace(0, 0.75, 25);
[y, se] = curveFromReplicates(0.25 - (x - 0.5).^2 + 0.01*randn(200, 25));

%% One answer, several, or none
% Below the fold there is one x; near it, two; above the curve, none.
r = invertCurve(x, y, [0.10 0.22 0.30], SE=se, MaxWidth=0.06);
disp(table([0.10; 0.22; 0.30], r.x(:), r.lo(:), r.hi(:), r.status(:), ...
    'VariableNames', ["y0" "x" "lo" "hi" "status"]))

%% Several answers: every stretch of x that fits
disp(r.intervals{2})

%% Precision is your decision
% The same value, with a limit on the interval width the answer cannot meet.
q = invertCurve(x, y, 0.10, SE=se, MaxWidth=0.0005);
fprintf('%s (interval %.4f to %.4f)\n', q.status, q.lo, q.hi);
