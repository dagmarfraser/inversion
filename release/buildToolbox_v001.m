function out = buildToolbox_v001(version)
%BUILDTOOLBOX_V001 Package toolbox/ as release/Inversion Toolbox.mltbx (saved build script).
%   Keep this GUID for later versions. Minimum release R2025a (the doc page is plain-text Live Code).
%   The .mltbx is ignored by git; attach it to the GitHub Release.
arguments
    version (1,1) string = "0.2.1"
end
root = fileparts(fileparts(mfilename('fullpath')));
tb = fullfile(root, 'toolbox');
o = matlab.addons.toolbox.ToolboxOptions(tb, "1bdab62a-3d5a-4798-9fc4-c1b688c05492");
o.ToolboxName    = "Inversion Toolbox";
o.ToolboxVersion = version;
o.Summary        = "Which x could have produced this value? Inverse estimation on a curve known with error.";
o.Description    = "invertCurve finds every x whose curve value is within Z standard errors of an observed value. It answers " + ...
    "only if that set is one interval no wider than MaxWidth; otherwise it says why (outside, multiple or imprecise). " + ...
    "curveFromReplicates turns repeated draws into a median curve and its standard error. Intervals are tested against " + ...
    "R (and, for two fitted models, the investr package), with optional live comparison via CompareR=true (untested on Windows). Needs MATLAB only.";
o.AuthorName    = "Dagmar Scott Fraser";
o.AuthorEmail   = "d.s.fraser@bham.ac.uk";
o.AuthorCompany = "University of Birmingham";
o.MinimumMatlabRelease = "R2025a";
o.ToolboxFiles = o.ToolboxFiles(~endsWith(o.ToolboxFiles, ".DS_Store"));
o.ToolboxMatlabPath = [string(tb), fullfile(tb, "doc"), fullfile(tb, "examples")];
o.ToolboxGettingStartedGuide = fullfile(tb, "doc", "GettingStarted.m");
o.OutputFile = fullfile(root, 'release', 'Inversion Toolbox.mltbx');
matlab.addons.toolbox.packageToolbox(o);
out = o.OutputFile;
fprintf('Built v%s, min %s, %d files\n', version, o.MinimumMatlabRelease, numel(o.ToolboxFiles));
disp(erase(o.ToolboxFiles(:), root))
end
