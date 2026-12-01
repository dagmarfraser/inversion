function rInfo = emptyRInfo(sz, message)
%EMPTYRINFO rInfo when R gave no result: available=false, NaN values.
rInfo = struct("available", false, "x", nan(sz), "lo", nan(sz), "hi", nan(sz), "status", strings(sz), ...
    "nCrossings", nan(sz), "touchesEdge", false(sz), "agree", false, "maxGap", NaN, "message", string(message));
end
