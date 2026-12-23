function restore = quietInvertCurve()
%QUIETINVERTCURVE Switch off invertCurve's warnings about its answers, for a script that calls it in a loop.
%   The warnings are back on when restore is cleared, as at the end of the calling function.
previous = warning;
for name = ["SeveralCrossings" "TouchesEdge" "PointsDropped"]
    warning("off", "invertCurve:" + name);
end
restore = onCleanup(@() warning(previous));
end
