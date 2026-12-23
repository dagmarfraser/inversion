function mutationCheckR(outName)
%MUTATIONCHECKR Break the R side of CompareR on purpose and check that tests/testCompareR.m notices.
%   Each mutant is one text replacement in rscriptText.m, in a temporary copy of
%   the toolbox; the repository is not modified. Needs R. Prints one line per
%   mutant and saves them in validation/outputs.
arguments
    outName (1,1) string = "mutationCheckR.txt"
end
here = fileparts(mfilename("fullpath"));
root = fileparts(here);

% Each row: mutant name, the exact text replaced in the R script, the replacement.
mutants = {
    'estimate first crossing', 'if (nc == 1) xc else (lo + hi) / 2', 'xc[1]'
    'estimate mean of crossings', 'if (nc == 1) xc else (lo + hi) / 2', 'mean(xc)'
    'zero runs ignored', 'for (k in which(z$values))', 'for (k in integer(0))'
    'SE unscaled', 's <- Z * d$se[ok]', 's <- d$se[ok]'
    'NaN y kept', 'ok <- !is.na(d$y) & !is.na(d$se)', 'ok <- !is.na(d$se)'
    'width check off', 'if (hi - lo > W * (1 + 1e-9))', 'if (FALSE)'
    'multiple off', 'if (length(iv$lo) > 1)', 'if (FALSE)'
    'edge flag off', 'lo <= x[1] || hi >= x[n]', 'hi >= x[n]'
    'crossing points not members', 'inPt <- q %in% c(r, xc) | g(q) <= 0', 'inPt <- q %in% r | g(q) < 0'
    'gap test strict', 'g((q[-1] + q[-m]) / 2) <= 0', 'g((q[-1] + q[-m]) / 2) < -1e-3'
    'last interval only', 'rbind(f(iv$lo), f(iv$hi))', 'c(f(tail(iv$lo, 1)), f(tail(iv$hi, 1)))'
    'loose root', 'tol <- 1e-13 * max(1, x[n] - x[1])', 'tol <- 1e-3 * max(1, x[n] - x[1])'
    };

copyFolder = tempname();
copyfile(fullfile(root, "toolbox"), fullfile(copyFolder, "toolbox"));
mkdir(fullfile(copyFolder, "tests"));
copyfile(fullfile(root, "tests", "testCompareR.m"), fullfile(copyFolder, "tests"));
target = fullfile(copyFolder, "toolbox", "+inversion", "+internal", "rscriptText.m");
src = fileread(target);
lines = strings(0, 1);
nSurvived = 0;
for k = 1:size(mutants, 1)
    [name, original, replacement] = mutants{k, :};
    assert(contains(src, original), "pattern missing: %s", name);
    fileId = fopen(target, "w");
    fwrite(fileId, strrep(src, original, replacement));
    fclose(fileId);
    % Clear the cached functions so the tests load the mutant.
    clear functions %#ok<CLFUNC>
    rehash
    evalc("results = runtests(fullfile(copyFolder, ""tests"", ""testCompareR.m""));");
    nFailed = sum([results.Failed]);
    nSurvived = nSurvived + (nFailed == 0);
    lines(end + 1) = sprintf("%-30s failed=%d", name, nFailed); %#ok<AGROW>
    fprintf("%s\n", lines(end));
end
lines(end + 1) = sprintf("%d of %d R-side mutants survive", nSurvived, size(mutants, 1));
fprintf("%s\n", lines(end));
rmdir(copyFolder, "s");
clear functions %#ok<CLFUNC>
rehash
writelines(lines, fullfile(here, "outputs", outName));
end
