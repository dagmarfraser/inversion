function installCheck(version)
%INSTALLCHECK Install the built .mltbx, test the installed copy, uninstall.
%   Refuses to run if the toolbox is already installed.
arguments
    version (1,1) string = "0.3.0"
end
root = fileparts(fileparts(mfilename("fullpath")));
guid = "1bdab62a-3d5a-4798-9fc4-c1b688c05492";
installed = matlab.addons.toolbox.installedToolboxes;
assert(isempty(installed) || ~any(string({installed.Guid}) == guid), "Already installed: not touching it.");

% Take the development copy off the path, so only the installed copy can answer.
pathFolders = strsplit(path, pathsep);
devFolders = pathFolders(startsWith(pathFolders, root));
if ~isempty(devFolders)
    rmpath(devFolders{:});
end
cd(tempdir)
info = matlab.addons.toolbox.installToolbox(fullfile(root, "release", "Inversion Toolbox.mltbx"));
uninstall = onCleanup(@() matlab.addons.toolbox.uninstallToolbox(info));
assert(string(info.Version) == version && string(info.Guid) == guid);
assert(~startsWith(string(which("invertCurve")), root), "development copy on path");
fprintf("installed %s %s, resolves outside the repository\n", info.Name, info.Version);

% Smoke tests on the installed copy, and its worked example.
r = invertCurve(0:10, 2*(0:10), 7, SE=0.1*ones(1, 11), Z=2);
assert(max(abs([r.x r.lo r.hi] - [3.5 3.4 3.6])) < 1e-12 && ~r.rInfo.available);
workedExample = fullfile(fileparts(which("invertCurve")), "examples", "WorkedExample.m"); %#ok<NASGU> used in evalc
evalc("run(workedExample)");

% The tests, copied away from the repository so only the installed toolbox is used.
testFolder = string(tempname);
mkdir(fullfile(testFolder, "tests"));
copyfile(fullfile(root, "tests"), fullfile(testFolder, "tests"));
mkdir(fullfile(testFolder, "validation"));
copyfile(fullfile(root, "validation", "rReference.R"), fullfile(testFolder, "validation"));
delete(fullfile(testFolder, "tests", "testToolboxSelfContained.m"));   % reads toolbox/ beside the tests
results = runtests(fullfile(testFolder, "tests"));
fprintf("INSTALLED TESTS pass %d fail %d incomplete %d of %d\n", sum([results.Passed]), ...
    sum([results.Failed]), sum([results.Incomplete]), numel(results));
assert(~any([results.Failed]));
rmdir(testFolder, "s");

clear uninstall
installed = matlab.addons.toolbox.installedToolboxes;
assert(isempty(installed) || ~any(string({installed.Guid}) == guid));
fprintf("uninstalled; environment as found\n");
end
