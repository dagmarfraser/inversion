% invertCurve against its CompareR (base R: approxfun + uniroot) on 150 random curves, 85 y0 each.
% Curves include points with SE = 0, a missing point and y0 equal to a curve value. Needs Rscript. Run from validation/.
addpath('../toolbox'); rng(11); bad = 0; g = zeros(1, 150); st = strings(0);
w = warning('off', 'invertCurve:RDisagrees'); c = onCleanup(@() warning(w));
for k = 1:150
  n = randi([3 60]); x = cumsum(rand(1,n) + 0.01); y = cumsum(randn(1,n)); se = 0.5*rand(1,n).*(rand(1,n) > 0.1);
  if rand < 0.2, y(randi(n)) = NaN; end
  y0 = [linspace(min(y) - 1, max(y) + 1, 80) y(randi(n, 1, 5))];
  r = invertCurve(x, y, y0, SE=se, Z=3*rand, MaxWidth=(x(end) - x(1))*rand, CompareR=true);
  assert(r.rInfo.available, r.rInfo.message);
  bad = bad + ~r.rInfo.agree; g(k) = r.rInfo.maxGap/(x(end) - x(1)); st = [st r.status]; %#ok<AGROW>
  if ~r.rInfo.agree, fprintf('curve %d: %s\n', k, r.rInfo.message); end
end
fprintf('disagreements: %d of 150 curves (%d values of y0); largest gap / range of x: %.2g\n', bad, numel(st), max(g));
s = categorical(st); for q = categories(s)', fprintf('  %-9s %5d\n', q{1}, sum(s == q{1})); end
