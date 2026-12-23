function out = buildToolbox(version)
%BUILDTOOLBOX Package toolbox/ as release/Inversion Toolbox.mltbx (saved build script).
%   The ID is the one File Exchange holds for this toolbox; it refuses any other.
%   Minimum release R2025a (the doc page is plain-text Live Code).
%   The .mltbx is ignored by git; attach it to the GitHub Release.
arguments
    version (1,1) string = "0.3.1"
end
root = fileparts(fileparts(mfilename("fullpath")));
toolboxFolder = fullfile(root, "toolbox");
options = matlab.addons.toolbox.ToolboxOptions(toolboxFolder, "e73d9157-9b2c-46e9-a90f-767008190bf5");
options.ToolboxName    = "Inversion Toolbox";
options.ToolboxVersion = version;
options.Summary        = "Which x could have produced this value? Inverse estimation on a curve known with error.";
options.Description    = "invertCurve finds every x whose curve value is within Z standard errors of an " + ...
    "observed value. It answers only if that set is one interval no wider than MaxWidth; otherwise it " + ...
    "says why (outside, multiple or imprecise) and lists every interval that fits. curveFromReplicates turns repeated draws into a median " + ...
    "curve and its standard error. Intervals are tested against R (and, for two fitted models, the " + ...
    "investr package), with optional live comparison via CompareR=true (untested on Windows). Needs " + ...
    "MATLAB only.";
options.AuthorName    = "Dagmar Scott Fraser";
options.AuthorEmail   = "d.s.fraser@bham.ac.uk";
options.AuthorCompany = "University of Birmingham";
options.MinimumMatlabRelease = "R2025a";
options.ToolboxFiles = options.ToolboxFiles(~endsWith(options.ToolboxFiles, ".DS_Store"));
options.ToolboxMatlabPath = [string(toolboxFolder), fullfile(toolboxFolder, "doc"), ...
    fullfile(toolboxFolder, "examples")];
options.ToolboxGettingStartedGuide = fullfile(toolboxFolder, "doc", "GettingStarted.m");
options.OutputFile = fullfile(root, "release", "Inversion Toolbox.mltbx");
matlab.addons.toolbox.packageToolbox(options);
out = options.OutputFile;
fprintf("Built v%s, min %s, %d files\n", version, options.MinimumMatlabRelease, numel(options.ToolboxFiles));
disp(erase(options.ToolboxFiles(:), root))
end
