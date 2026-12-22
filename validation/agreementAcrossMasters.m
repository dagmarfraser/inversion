function lines = agreementAcrossMasters(masters, shares)
%AGREEMENTACROSSMASTERS Do the shares from later master seeds agree with the first?
%   lines = agreementAcrossMasters(masters, shares) lists each share for every
%   master and counts, for each later master, the shares within 2 binomial SEs
%   of the first master's. shares is a cell array, one table per master, with
%   variables names, p (the share) and n (the count it is taken over), rows in
%   the same order. Shares that are NaN for a master (nothing to count) are
%   listed but not tested. The SE treats each count as independent draws, which
%   is only roughly true where draws share a simulated map.
first = shares{1};
header = sprintf("%-40s", "share (n for the first master)") + join(compose("%10d", masters), "");
lines = ["shares by master"; header];
agree = true(height(first), numel(masters) - 1);
tested = true(height(first), 1);
for i = 1:height(first)
    values = cellfun(@(t) t.p(i), shares);
    lines(end + 1) = sprintf("%-40s", first.names(i) + " (" + first.n(i) + ")") + ...
        join(compose("%10.4f", values), ""); %#ok<AGROW>
    tested(i) = all(isfinite(values));
    for iMaster = 2:numel(masters)
        other = shares{iMaster};
        allowed = 2*sqrt(first.p(i)*(1 - first.p(i))/first.n(i) + other.p(i)*(1 - other.p(i))/other.n(i));
        agree(i, iMaster - 1) = abs(other.p(i) - first.p(i)) <= allowed;
    end
end
for iMaster = 2:numel(masters)
    lines(end + 1) = sprintf("master %d against %d: %d of %d shares agree within 2 SE", masters(iMaster), ...
        masters(1), sum(agree(tested, iMaster - 1)), sum(tested)); %#ok<AGROW>
end
end
