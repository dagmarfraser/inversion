% Deliberate code changes against the suite. Run from validation/.
M = { 'Z ignored','s = Z*se(ok)','s = 2.77*se(ok)'; 'Z default','options.Z (1,1) double = 2.77','options.Z (1,1) double = 1.96';
 'MaxWidth default','options.MaxWidth (1,1) double = Inf','options.MaxWidth (1,1) double = 0.1';
 'SE unscaled','s = Z*se(ok)','s = se(ok)'; 'NaN y kept','ok = ~isnan(y) & ~isnan(se);','ok = ~isnan(se);'; 'NaN se kept','ok = ~isnan(y) & ~isnan(se);','ok = ~isnan(y);';
 'multiple check off','if numel(lo) > 1, r.status(k) = "multiple"; continue, end','lo = lo(1); hi = hi(1);';
 'width check off','if hi - lo > W*(1 + 1e-9)','if false'; 'half width','if hi - lo > W*(1 + 1e-9)','if (hi - lo)/2 > W';
 'width strict','hi - lo > W*(1 + 1e-9)','hi - lo >= W'; 'outside check off','if isempty(xc), r.status(k) = "outside"; continue, end','';
 'estimate = interval middle','r.x(k) = mean(xc)','r.x(k) = (lo + hi)/2'; 'first crossing only','r.x(k) = mean(xc)','r.x(k) = xc(1)';
 'edge low off','lo <= x(1) || hi >= x(end)','hi >= x(end)'; 'edge high off','lo <= x(1) || hi >= x(end)','lo <= x(1)';
 'crossing sign','x(i) + (x(i+1) - x(i)).*d(i)./(d(i) - d(i+1))','x(i) + (x(i+1) - x(i)).*d(i)./(d(i) + d(i+1))';
 'crossing unfractioned','x(i) + (x(i+1) - x(i)).*d(i)./(d(i) - d(i+1))','x(i)';
 'exact zeros ignored','xc = sort([xc, (x(a) + x(b))/2]);',''; 'join off','if a == 0 && ~isempty(hi) && hi(end) == x(i)','if false';
 'exact join off','if b == 1, q = x(i+1); end','';
 'upper band off','[u1, u2] = below_local(-d(i) - s(i), -d(i+1) - s(i+1));','u1 = 0; u2 = 1;';
 'lower band off','[t1, t2] = below_local(d(i) - s(i), d(i+1) - s(i+1));','t1 = 0; t2 = 1;';
 'se constant in segment','d(i+1) - s(i+1));','d(i+1) - s(i));'; 'root frac','t1 = 0; t2 = v0/(v0 - v1);','t1 = 0; t2 = v1/(v1 - v0);';
 'imprecise loses interval','r.lo(k) = lo; r.hi(k) = hi;','';
 'order check','if any(diff(x) <= 0)','if any(diff(x) < 0)'; 'x check','if ~isreal(x) || ~all(isfinite(x))','if false'; 'y check','if ~isreal(y) || any(isinf(y))','if false';
 'se check','if ~isreal(se) || any(isinf(se) | se < 0)','if false'; 'y0 check','if ~isreal(y0) || any(isinf(y0(:)))','if false'; 'z check','if ~isreal(Z) || ~isfinite(Z) || Z < 0','if false';
 'w check','if ~isreal(W) || isnan(W) || W < 0','if false'; 'few points','if numel(x) < 2, error','if false, error'; 'size check','if numel(y) ~= numel(x) || numel(se) ~= numel(x)','if false'; 'noSE','if isempty(se), error','if false, error';
 'R:mean not median','median(reps, 1, "omitnan")','mean(reps, 1, "omitnan")'; 'R:no pi/2','sqrt(pi/2) * std','std'; 'R:no sqrt n','./ sqrt(n)','./ 1';
 'R:SD by N','std(reps, 0, 1','std(reps, 1, 1'; 'R:n counts NaN','n = sum(~isnan(reps), 1);','n = size(reps,1)*ones(1,size(reps,2));'; 'R:one-draw column kept','y(n < 2) = NaN; se(n < 2) = NaN;','';
 'R:rows check','if size(reps,1) < 2','if false'; 'R:inf check','if ~isreal(reps) || any(isinf(reps(:)))','if false' };
W0 = tempname; mkdir(W0); copyfile('../toolbox', fullfile(W0,'toolbox')); mkdir(fullfile(W0,'tests')); copyfile('../tests/testInvertCurve.m', fullfile(W0,'tests'));
surv = 0;
for k = 1:size(M,1)
 f = 'invertCurve.m'; if startsWith(M{k,1},'R:'), f = 'curveFromReplicates.m'; end
 t = fullfile(W0,'toolbox',f); src = fileread(fullfile('..','toolbox',f)); assert(contains(src,M{k,2}),'pattern missing: %s',M{k,1});
 h = fopen(t,'w'); fwrite(h,strrep(src,M{k,2},M{k,3})); fclose(h); clear invertCurve curveFromReplicates; rehash
 evalc('r = runtests(fullfile(W0,''tests''));'); n = sum([r.Failed]); surv = surv + (n==0);
 fprintf('%-26s failed=%d %s\n',M{k,1},n,string(repmat('SURVIVED',1,n==0)));
 copyfile(fullfile('..','toolbox',f),t);
end
fprintf('%d of %d mutants survive\n',surv,size(M,1));
