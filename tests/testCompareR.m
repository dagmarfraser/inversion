classdef testCompareR < matlab.unittest.TestCase
%TESTCOMPARER invertCurve's CompareR option: live R agreement and every degraded path.
% Live tests are skipped (not failed) when Rscript cannot be found.
    methods (TestClassSetup)
        function addToolboxPath(testCase)
            d = fullfile(fileparts(mfilename("fullpath")), "..", "toolbox");
            addpath(d);
            testCase.addTeardown(@() rmpath(d));
        end
        function silenceAnswerWarnings(testCase)
            % Tested in testInvertCurve; here only the warnings about R matter.
            testCase.applyFixture(matlab.unittest.fixtures.SuppressedWarningsFixture( ...
                "invertCurve:" + ["SeveralCrossings" "TouchesEdge" "PointsDropped"]));
        end
    end
    methods
        function needR(testCase)
            testCase.assumeNotEqual(inversion.internal.findRscript(), "", "Rscript not found; live CompareR skipped.");
        end
        function r = liveCompare(testCase, x, y, y0, varargin)
            r = testCase.verifyWarningFree(@() invertCurve(x, y, y0, varargin{:}, CompareR=true));
            testCase.verifyTrue(r.rInfo.available, r.rInfo.message);
            testCase.verifyTrue(r.rInfo.agree, r.rInfo.message);
            testCase.verifyEqual(r.rInfo.status, r.status);
        end
        function withOverride(testCase, value)
            old = getenv("INVERSION_RSCRIPT");
            setenv("INVERSION_RSCRIPT", value);
            testCase.addTeardown(@() setenv("INVERSION_RSCRIPT", old));
        end
    end
    methods (Test)
        function testNotRequestedByDefault(testCase)
            r = testCase.verifyWarningFree(@() invertCurve(0:10, 0:10, [3 4], SE=0.1*ones(1,11)));
            testCase.verifyFalse(r.rInfo.available);
            testCase.verifyEqual(r.rInfo.message, "CompareR not requested");
            testCase.verifySize(r.rInfo.x, [1 2]);
        end
        function testEveryStatusOnAFold(testCase)
            testCase.needR();
            rng(1);
            x = linspace(0, 0.75, 25);
            [y, se] = curveFromReplicates(0.25 - (x - 0.5).^2 + 0.01*randn(200, 25));
            r = testCase.liveCompare(x, y, [0.10 0.22 0.30 NaN], SE=se, MaxWidth=0.06);
            testCase.verifyEqual(r.status, ["ok" "multiple" "outside" "missing"]);
            testCase.verifySize(r.rInfo.intervals{2}, [2 2]);
            testCase.verifyEqual(r.rInfo.intervals{2}, r.intervals{2}, "AbsTol", 1e-9);
            testCase.verifySize(r.rInfo.intervals{3}, [0 2]);
            q = testCase.liveCompare(x, y, 0.10, SE=se, MaxWidth=0.0005);
            testCase.verifyEqual(q.status, "imprecise");
        end
        function testRandomCurves(testCase)
            testCase.needR();
            rng(7);
            for k = 1:8
                n = randi([5 40]);
                x = cumsum(rand(1, n) + 0.05);
                y = cumsum(randn(1, n));
                se = 0.3*rand(1, n);
                y0 = linspace(min(y) - 1, max(y) + 1, 60);
                testCase.liveCompare(x, y, y0, SE=se, Z=1 + 2*rand, MaxWidth=(x(end) - x(1))/4);
            end
        end
        function testColumnInputAndShape(testCase)
            testCase.needR();
            r = testCase.liveCompare((0:10)', (0:10)', [3; 4], SE=0.1*ones(11,1));
            testCase.verifySize(r.rInfo.x, [2 1]);
        end
        function testNaNPointsZeroSEAndExactZeros(testCase)
            testCase.needR();
            testCase.liveCompare(0:6, [0 1 NaN 3 4 5 6], [1.5 2.5], SE=[0.1 0.1 0.1 NaN 0.1 0.1 0.1]);
            r = testCase.liveCompare(0:4, [0 1 2 3 4], 2.5, SE=zeros(1,5));
            testCase.verifyEqual([r.rInfo.lo r.rInfo.hi], [2.5 2.5], "AbsTol", 1e-12);
            testCase.liveCompare(0:6, [0 1 2 2 2 1 0], 2, SE=0.05*ones(1,7));   % a run of exact zeros
            testCase.liveCompare(0:6, [0 1 2 3 2 1 0], 2.99, SE=0.01*ones(1,7)); % twins near the peak
        end
        function testEdgeAndScale(testCase)
            testCase.needR();
            r = testCase.liveCompare(1e6 + (0:10), 1e-3*(0:10), [0 5e-3 10e-3], SE=1e-4*ones(1,11));
            testCase.verifyEqual(r.rInfo.touchesEdge, r.touchesEdge);
        end
        function testEmptyY0(testCase)
            testCase.needR();
            r = testCase.verifyWarningFree(@() invertCurve(0:3, 0:3, zeros(1,0), SE=ones(1,4), CompareR=true));
            testCase.verifyTrue(r.rInfo.agree);
        end
        function testNoRWarnsAndKeepsResult(testCase)
            testCase.withOverride(string(tempname) + "_noSuchRscript");
            a = {0:10, 0:10, 3, "SE", 0.1*ones(1,11)};
            r = testCase.verifyWarning(@() invertCurve(a{:}, CompareR=true), "invertCurve:NoR");
            testCase.verifyFalse(r.rInfo.available);
            testCase.verifyNotEmpty(r.rInfo.message);
            q = invertCurve(a{:});
            testCase.verifyEqual(rmfield(r, "rInfo"), rmfield(q, "rInfo"));
        end
        function testRFailureWarns(testCase)
            testCase.assumeFalse(ispc, "Uses a POSIX shell script as a stand-in for a failing Rscript.");
            f = string(tempname) + "_fakeRscript";
            writelines(["#!/bin/sh" "echo broken >&2" "exit 1"], f);
            system("chmod +x '" + f + "'");
            testCase.addTeardown(@() delete(f));
            testCase.withOverride(f);
            r = testCase.verifyWarning(@() invertCurve(0:10, 0:10, 3, SE=0.1*ones(1,11), CompareR=true), ...
                "invertCurve:RFailed");
            testCase.verifyFalse(r.rInfo.available);
            testCase.verifySubstring(r.rInfo.message, "broken");
        end
        function testCompareResultsCatchesEachDifference(testCase)
            r = struct("x", [1 NaN], "lo", [0.5 NaN], "hi", [1.5 NaN], ...
                "intervals", {{[0.5 1.5], zeros(0, 2)}}, "status", ["ok" "outside"], ...
                "nCrossings", [1 0], "touchesEdge", [false false]);
            [a, g] = inversion.internal.compareResults(r, r, 1e-9);
            testCase.verifyTrue(a);
            testCase.verifyEqual(g, 0);
            bad = {
                "status", ["ok" "multiple"]
                "nCrossings", [2 0]
                "touchesEdge", [true false]
                "x", [1 0]
                "hi", [1.6 NaN]
                "intervals", {[0.5 1.5], [2 3]}
                "intervals", {[0.5 1.6], zeros(0, 2)}
                "intervals", {[NaN 1.5], zeros(0, 2)}
                };
            for k = 1:height(bad)
                q = r;
                q.(bad{k,1}) = bad{k,2};
                [a, ~, why] = inversion.internal.compareResults(r, q, 1e-9);
                testCase.verifyFalse(a, bad{k,1});
                testCase.verifyNotEmpty(char(why));
            end
        end
        function testDisagreementWarns(testCase)
            % The R stand-in answers every y0 with "outside", which MATLAB contradicts.
            testCase.assumeFalse(ispc, "Uses a POSIX shell script as a stand-in for Rscript.");
            f = string(tempname) + "_fakeRscript";
            writelines(["#!/bin/sh" "out=$(sed -n 's/^write.csv(out, ""\(.*\)"", row.names.*/\1/p' ""$1"")" ...
                "printf 'est,lo,hi,intervals,status,ncross,touches\nNA,NA,NA,none,outside,0,0\n' > ""$out"""], f);
            system("chmod +x '" + f + "'");
            testCase.addTeardown(@() delete(f));
            testCase.withOverride(f);
            r = testCase.verifyWarning(@() invertCurve(0:10, 0:10, 3, SE=0.1*ones(1,11), CompareR=true), ...
                "invertCurve:RDisagrees");
            testCase.verifyTrue(r.rInfo.available);
            testCase.verifyFalse(r.rInfo.agree);
            testCase.verifySubstring(r.rInfo.message, "status differs");
        end
        function testFindRscript(testCase)
            d = string(tempname);
            mkdir(d);
            testCase.addTeardown(@() rmdir(d, "s"));
            f = fullfile(d, "Rscript");
            writelines("", f);
            testCase.verifyEqual(inversion.internal.findRscript(false, "/nonexistent:" + d, "", strings(1,0)), f);
            testCase.verifyEqual(inversion.internal.findRscript(false, "/nonexistent", "", strings(1,0)), "");
            testCase.verifyEqual(inversion.internal.findRscript(false, "", "", d), f);   % standard folders after PATH
            % An override that does not exist never falls back to PATH.
            testCase.verifyEqual(inversion.internal.findRscript(false, d, f + "x", strings(1,0)), "");
            testCase.verifyEqual(inversion.internal.findRscript(false, "", f, strings(1,0)), f);
            w = fullfile(d, "Rscript.exe");
            writelines("", w);
            testCase.verifyEqual(inversion.internal.findRscript(true, """" + d + """;", "", "/usr/bin"), w);
        end
        function testRscriptCommandQuoting(testCase)
            c = inversion.internal.rscriptCommand("/a b/Rscript", "/t/it's.R", false);
            testCase.verifyEqual(c, "'/a b/Rscript' '/t/it'\''s.R' 2>&1");
            c = inversion.internal.rscriptCommand("C:\R\Rscript.exe", "C:\t\s.R", true);
            testCase.verifyEqual(c, "call ""C:\R\Rscript.exe"" ""C:\t\s.R"" 2>&1");
        end
        function testWindowsWarning(testCase)
            testCase.verifyWarning(@() inversion.internal.warnIfUntestedPlatform(true), ...
                "invertCurve:CompareRUntestedWindows");
            testCase.verifyWarningFree(@() inversion.internal.warnIfUntestedPlatform(false));
        end
    end
end
