function installCheck_v001(version)
%INSTALLCHECK_V001 Install the built .mltbx, test the installed copy, uninstall.
%   Refuses to run if the toolbox is already installed.
arguments, version (1,1) string = "0.2.1", end
root = fileparts(fileparts(mfilename('fullpath')));
guid = "1bdab62a-3d5a-4798-9fc4-c1b688c05492";
t = matlab.addons.toolbox.installedToolboxes;
assert(isempty(t) || ~any(string({t.Guid}) == guid), "Already installed: not touching it.");
p = strsplit(path, pathsep); dev = p(startsWith(p, root)); if ~isempty(dev), rmpath(dev{:}); end
cd(tempdir)
info = matlab.addons.toolbox.installToolbox(fullfile(root, 'release', 'Inversion Toolbox.mltbx'));
clean = onCleanup(@() matlab.addons.toolbox.uninstallToolbox(info));
assert(string(info.Version) == version && string(info.Guid) == guid);
assert(~startsWith(string(which("invertCurve")), root), "development copy on path");
fprintf("installed %s %s, resolves outside the repository\n", info.Name, info.Version);
r = invertCurve(0:10, 2*(0:10), 7, SE=0.1*ones(1,11), Z=2);
assert(max(abs([r.x r.lo r.hi] - [3.5 3.4 3.6])) < 1e-12 && ~r.rInfo.available);
w = fullfile(fileparts(which("invertCurve")), "examples", "WorkedExample.m"); evalc("run(w)");
d = string(tempname); mkdir(fullfile(d, "tests")); copyfile(fullfile(root, "tests"), fullfile(d, "tests")); mkdir(fullfile(d, "validation"));
copyfile(fullfile(root, "validation", "rReference_v001.R"), fullfile(d, "validation"));
delete(fullfile(d, "tests", "testToolboxSelfContained.m"));   % reads toolbox/ beside the tests
R = runtests(fullfile(d, "tests"));
fprintf("INSTALLED TESTS pass %d fail %d incomplete %d of %d\n", sum([R.Passed]), sum([R.Failed]), sum([R.Incomplete]), numel(R));
assert(~any([R.Failed])); rmdir(d, "s");
clear clean
t = matlab.addons.toolbox.installedToolboxes;
assert(isempty(t) || ~any(string({t.Guid}) == guid)); fprintf("uninstalled; environment as found\n");
end
