function rInfo = compareR(x, y, se, y0, Z, W, r)
%COMPARER The same inversion in R, for invertCurve's CompareR option.
%   R gets the raw x, y, SE and y0 and applies the rules itself (see
%   rscriptText). Every failure warns and returns available=false, with a
%   distinct identifier: invertCurve:NoR, invertCurve:RFailed. If R answers
%   but disagrees with r, it warns invertCurve:RDisagrees and says where.
sz = size(y0);
inversion.internal.warnIfUntestedPlatform();
exe = inversion.internal.findRscript();
if exe == ""
    rInfo = unavailable(sz, "invertCurve:NoR", "Rscript not found (PATH, standard R locations or " + ...
        "INVERSION_RSCRIPT). Install R from https://www.r-project.org");
    return
end
if isempty(y0)
    rInfo = inversion.internal.emptyRInfo(sz, "No y0 given; nothing to compare.");
    rInfo.available = true;
    rInfo.agree = true;
    return
end
base = string(tempname);
files = base + ["_curve.csv" "_y0.csv" "_result.csv" "_invert.R"];
cleanup = onCleanup(@() deleteIfPresent(files));
try
    writeColumns(files(1), ["x" "y" "se"], [x(:) y(:) se(:)]);
    writeColumns(files(2), "y0", y0(:));
    writelines(inversion.internal.rscriptText(files(1), files(2), files(3), Z, W), files(4));
    [status, output] = system(char(inversion.internal.rscriptCommand(exe, files(4))));
    if status ~= 0
        rInfo = unavailable(sz, "invertCurve:RFailed", ...
            "R execution failed (status " + status + "): " + strtrim(string(output)));
        return
    elseif ~isfile(files(3))
        rInfo = unavailable(sz, "invertCurve:RFailed", "R ran but wrote no result file.");
        return
    end
    t = readtable(files(3), Delimiter=",", TextType="string", TreatAsMissing="NA");
catch err
    rInfo = unavailable(sz, "invertCurve:RFailed", "R call failed: " + string(err.message));
    return
end
if height(t) ~= numel(y0)
    rInfo = unavailable(sz, "invertCurve:RFailed", ...
        "R returned " + height(t) + " rows for " + numel(y0) + " values of y0.");
    return
end
asArray = @(column) reshape(asNumber(column), sz);
q = struct("x", asArray(t.est), "lo", asArray(t.lo), "hi", asArray(t.hi), ...
    "intervals", {reshape(arrayfun(@asIntervals, string(t.intervals), UniformOutput=false), sz)}, ...
    "status", reshape(string(t.status), sz), "nCrossings", asArray(t.ncross), "touchesEdge", asArray(t.touches) == 1);
[agree, maxGap, why] = inversion.internal.compareResults(r, q, 1e-9*(x(end) - x(1)));
rInfo = struct("available", true, "x", q.x, "lo", q.lo, "hi", q.hi, ...
    "intervals", {q.intervals}, "status", q.status, ...
    "nCrossings", q.nCrossings, "touchesEdge", q.touchesEdge, "agree", agree, "maxGap", maxGap, ...
    "message", why);
if ~agree
    warning("invertCurve:RDisagrees", "%s", "CompareR: R and invertCurve disagree. " + why);
end
end

function rInfo = unavailable(sz, id, message)
% Warns with the given identifier and returns an empty rInfo.
warning(id, "%s", "CompareR: " + message + " Returning rInfo.available=false.");
rInfo = inversion.internal.emptyRInfo(sz, message);
end

function writeColumns(file, names, M)
% Writes M as CSV with a header row, at full double precision.
h = fopen(file, "w");
closeFile = onCleanup(@() fclose(h));
fprintf(h, "%s\n", strjoin(names, ","));
fprintf(h, strjoin(repmat("%.17g", 1, numel(names)), ",") + "\n", M.');
end

function x = asNumber(x)
% read.csv output may import as text when a column is all NA.
if ~isnumeric(x)
    x = str2double(string(x));
end
x = double(x);
end

function ends = asIntervals(text)
% "lo;hi;lo;hi" as a two-column matrix, and "none" as 0-by-2.
if text == "none"
    ends = zeros(0, 2);
else
    ends = reshape(str2double(split(text, ";")), 2, []).';
end
end

function deleteIfPresent(files)
for f = files
    if isfile(f)
        delete(f);
    end
end
end
