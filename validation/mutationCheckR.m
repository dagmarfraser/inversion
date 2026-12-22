% Deliberate changes to the R side of CompareR (rscriptText) against tests/testCompareR.m. Needs R. Run from validation/.
M = {'estimate first crossing','est <- mean(xc)','est <- xc[1]'; 'zero runs ignored','for (k in which(z$values))','for (k in integer(0))';
 'SE unscaled','s <- Z * d$se[ok]','s <- d$se[ok]'; 'NaN y kept','ok <- !is.na(d$y) & !is.na(d$se)','ok <- !is.na(d$se)';
 'width check off','if (hi - lo > W * (1 + 1e-9))','if (FALSE)'; 'multiple off','if (length(iv$lo) > 1)','if (FALSE)';
 'edge flag off','lo <= x[1] || hi >= x[n]','hi >= x[n]'; 'crossing points not members','inPt <- q %in% c(r, xc) | g(q) <= 0','inPt <- q %in% r | g(q) < 0';
 'gap test strict','g((q[-1] + q[-m]) / 2) <= 0','g((q[-1] + q[-m]) / 2) < -1e-3'; 'loose root','tol <- 1e-13 * max(1, x[n] - x[1])','tol <- 1e-3 * max(1, x[n] - x[1])'};
W0 = tempname; copyfile('../toolbox', fullfile(W0,'toolbox')); mkdir(fullfile(W0,'tests')); copyfile('../tests/testCompareR.m', fullfile(W0,'tests'));
t = fullfile(W0,'toolbox','+inversion','+internal','rscriptText.m'); src = fileread(t); surv = 0;
for k = 1:size(M,1)
  assert(contains(src, M{k,2}), 'pattern missing: %s', M{k,1});
  h = fopen(t,'w'); fwrite(h, strrep(src, M{k,2}, M{k,3})); fclose(h); clear functions; rehash %#ok<CLFUNC>
  evalc('r = runtests(fullfile(W0,''tests'',''testCompareR.m''));'); n = sum([r.Failed]); surv = surv + (n==0);
  fprintf('%-30s failed=%d\n', M{k,1}, n);
end
fprintf('%d of %d R-side mutants survive\n', surv, size(M,1)); rmdir(W0,'s'); clear functions; rehash %#ok<CLFUNC>
