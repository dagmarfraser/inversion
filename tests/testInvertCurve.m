classdef testInvertCurve < matlab.unittest.TestCase
%TESTINVERTCURVE Exact, closed-form and independent-reference tests.
    methods (TestClassSetup)
        function addToolboxPath(testCase)
            d = fullfile(fileparts(mfilename("fullpath")), "..", "toolbox");
            addpath(d);
            testCase.addTeardown(@() rmpath(d));
        end
    end
    properties (TestParameter)
        bad = struct( ...
            "unsortedX",  {{[1 3 2], 1:3, 2, {"SE", ones(1,3)}, "XNotStrictlyIncreasing"}}, ...
            "repeatedX",  {{[1 2 2], 1:3, 2, {"SE", ones(1,3)}, "XNotStrictlyIncreasing"}}, ...
            "nanX",       {{[1 NaN 3], 1:3, 2, {"SE", ones(1,3)}, "NonFiniteX"}}, ...
            "infY",       {{1:3, [1 Inf 3], 2, {"SE", ones(1,3)}, "InvalidY"}}, ...
            "complexY",   {{1:3, (1:3)+1i, 2, {"SE", ones(1,3)}, "InvalidY"}}, ...
            "sizeY",      {{1:3, 1:4, 2, {"SE", ones(1,3)}, "SizeMismatch"}}, ...
            "sizeSE",     {{1:3, 1:3, 2, {"SE", ones(1,4)}, "SizeMismatch"}}, ...
            "negSE",      {{1:3, 1:3, 2, {"SE", [1 -1 1]}, "InvalidSE"}}, ...
            "infSE",      {{1:3, 1:3, 2, {"SE", [1 Inf 1]}, "InvalidSE"}}, ...
            "infY0",      {{1:3, 1:3, Inf, {"SE", ones(1,3)}, "InvalidY0"}}, ...
            "complexY0",  {{1:3, 1:3, 1i, {"SE", ones(1,3)}, "InvalidY0"}}, ...
            "fewPoints",  {{1:3, [1 NaN NaN], 2, {"SE", ones(1,3)}, "TooFewPoints"}}, ...
            "noSE",       {{1:3, 1:3, 2, {}, "NoSE"}}, ...
            "negZ",       {{1:3, 1:3, 2, {"SE", ones(1,3), "Z", -1}, "InvalidZ"}}, ...
            "nanZ",       {{1:3, 1:3, 2, {"SE", ones(1,3), "Z", NaN}, "InvalidZ"}}, ...
            "infZ",       {{1:3, 1:3, 2, {"SE", ones(1,3), "Z", Inf}, "InvalidZ"}}, ...
            "negWidth",   {{1:3, 1:3, 2, {"SE", ones(1,3), "MaxWidth", -1}, "InvalidMaxWidth"}}, ...
            "nanWidth",   {{1:3, 1:3, 2, {"SE", ones(1,3), "MaxWidth", NaN}, "InvalidMaxWidth"}})
    end
    methods (Test)
        function testBadInput(testCase, bad)
            testCase.verifyError(@() invertCurve(bad{1}, bad{2}, bad{3}, bad{4}{:}), "invertCurve:" + bad{5});
        end
        function testClosedFormLine(testCase)
            % y = 2x, SE 0.1, z 2: half-width in x is 2*0.1/2 = 0.1
            r = invertCurve(0:10, 2*(0:10), 7, "SE", 0.1*ones(1,11), "Z", 2);
            testCase.verifyEqual([r.x r.lo r.hi], [3.5 3.4 3.6], "AbsTol", 1e-12);
            testCase.verifyEqual(r.status, "ok");
        end
        function testClosedFormVaryingSE(testCase)
            % y = x on [0 10], SE = 0.1x, z = 1: |x - 5| <= 0.1x -> [5/1.1, 5/0.9]
            r = invertCurve([0 10], [0 10], 5, "SE", [0 1], "Z", 1);
            testCase.verifyEqual([r.x r.lo r.hi], [5 5/1.1 5/0.9], "AbsTol", 1e-12);
        end
        function testDescending(testCase)
            r = invertCurve(0:10, -2*(0:10), -7, "SE", 0.1*ones(1,11), "Z", 2);
            testCase.verifyEqual([r.x r.lo r.hi], [3.5 3.4 3.6], "AbsTol", 1e-12);
        end
        function testFoldIsMultiple(testCase)
            r = invertCurve(0:10, 5 - abs((0:10) - 5), 2, "SE", 0.01*ones(1,11));
            testCase.verifyEqual(r.status, "multiple");
            testCase.verifyTrue(isnan(r.x));
        end
        function testNearPeakTwinsShareOneInterval(testCase)
            r = invertCurve(0:10, 5 - abs((0:10) - 5), 4.9, "SE", 0.1*ones(1,11), "Z", 2);
            testCase.verifyEqual(r.status, "ok");
            testCase.verifyEqual(r.nCrossings, 2);
            testCase.verifyEqual([r.x r.lo r.hi], [5 4.7 5.3], "AbsTol", 1e-12);
        end
        function testNearAnUnevenPeakTheEstimateIsTheMiddle(testCase)
            % Rises by 1 and falls by 0.5 per unit of x. 4.9 is met at 4.9 and 5.2 (mean 5.05); the curve
            % is within 0.2 of it from 4.7 to 5.6 (middle 5.15).
            x = 0:10;
            y = min(x, 7.5 - 0.5*x);
            r = invertCurve(x, y, 4.9, "SE", 0.1*ones(1,11), "Z", 2);
            testCase.verifyEqual(r.nCrossings, 2);
            testCase.verifyEqual([r.x r.lo r.hi], [5.15 4.7 5.6], "AbsTol", 1e-12);
        end
        function testOutsideAndNearMiss(testCase)
            r = invertCurve(0:10, 0:10, [11 10.05 -1], "SE", 0.1*ones(1,11), "Z", 2);
            testCase.verifyEqual(r.status, ["outside" "outside" "outside"]);
        end
        function testNearMissElsewhereMakesMultiple(testCase)
            % crosses 3 once, but a second peak comes within z*SE of it
            y = [0 5 5 5 3.05 5 5];
            r = invertCurve(0:6, y, 3, "SE", 0.1*ones(1,7), "Z", 2);
            testCase.verifyEqual(r.status, "multiple");
        end
        function testWidthLimitIsInclusiveAndUsesTotalWidth(testCase)
            a = {0:10, 2*(0:10), 7, "SE", 0.125*ones(1,11), "Z", 2};  % total width 0.25 exactly
            testCase.verifyEqual(invertCurve(a{:}, "MaxWidth", 0.25).status, "ok");
            q = invertCurve(a{:}, "MaxWidth", 0.2499);
            testCase.verifyEqual(q.status, "imprecise");
            testCase.verifyTrue(isnan(q.x));
            testCase.verifyEqual([q.lo q.hi], [3.375 3.625], "AbsTol", 1e-12);
        end
        function testFlatCurveIsNotPrecise(testCase)
            r = invertCurve(0:10, 1 + 1e-3*(0:10), 1.005, "SE", 0.1*ones(1,11), "MaxWidth", 1);
            testCase.verifyEqual(r.status, "imprecise");
        end
        function testEdgeFlag(testCase)
            r = invertCurve(0:10, 0:10, [0.05 5 9.95], "SE", 0.1*ones(1,11), "Z", 2);
            testCase.verifyEqual(r.touchesEdge, [true false true]);
            testCase.verifyEqual([r.lo(1) r.hi(3)], [0 10]);
        end
        function testDefaultsAreStated(testCase)
            a = {0:10, 0:10, 5, "SE", 0.1*ones(1,11)};
            r = invertCurve(a{:});
            q = invertCurve(a{:}, "Z", 1.96, "MaxWidth", Inf);
            testCase.verifyEqual(r, q);
        end
        function testIntervalSpanningManyPointsIsOneInterval(testCase)
            % x(i) + (x(i+1) - x(i)) need not equal x(i+1) in floating point
            rng(5);
            for k = 1:200
                x = sort(randn(1,30).*10.^randi([-3 3],1,30));
                r = invertCurve(x, 1e-6*x, 1e-6*x(15), "SE", 0.05*ones(1,30), "Z", 1);
                testCase.assertEqual(r.status, "ok");
                testCase.assertEqual([r.lo r.hi], [x(1) x(end)]);
            end
        end
        function testZeroSEGivesExactCrossing(testCase)
            r = invertCurve(0:10, 2*(0:10), [7 4], "SE", zeros(1,11));
            testCase.verifyEqual(r.x, [3.5 2]);
            testCase.verifyEqual(r.lo, r.hi);
            testCase.verifyEqual(r.nCrossings, [1 1]);
        end
        function testNaNHandling(testCase)
            y = 2*(0:10);
            y(3) = NaN;
            r = invertCurve(0:10, y, [7 NaN], "SE", 0.1*ones(1,11), "Z", 2);
            testCase.verifyEqual(r.status, ["ok" "missing"]);
            testCase.verifyEqual(r.x(1), 3.5, "AbsTol", 1e-12);
            se = 0.1*ones(1,11);
            se(5) = NaN;
            r = invertCurve(0:10, 2*(0:10), 7, "SE", se, "Z", 2);
            testCase.verifyEqual([r.x r.lo r.hi], [3.5 3.4 3.6], "AbsTol", 1e-12);
        end
        function testShapeAndColumnInput(testCase)
            r = invertCurve((0:10)', (0:10)', [3; 4], "SE", 0.1*ones(11,1));
            testCase.verifySize(r.x, [2 1]);
            testCase.verifySize(r.status, [2 1]);
        end
        function testInvariances(testCase)
            rng(3);
            x = linspace(0,1,20);
            y = cumsum(randn(1,20));
            se = 0.2*rand(1,20)+0.05;
            y0 = linspace(min(y),max(y),40);
            r = invertCurve(x, y, y0, "SE", se, "MaxWidth", 0.3);
            q = invertCurve(x, 3*y + 2, 3*y0 + 2, "SE", 3*se, "MaxWidth", 0.3);
            testCase.verifyEqual(q.status, r.status);
            testCase.verifyEqual(q.x, r.x, "AbsTol", 1e-9);
            q = invertCurve(-fliplr(x), fliplr(y), y0, "SE", fliplr(se), "MaxWidth", 0.3);
            testCase.verifyEqual(q.status, r.status);
            testCase.verifyEqual(q.x, -r.x, "AbsTol", 1e-9);
            testCase.verifyEqual(q.lo, -r.hi, "AbsTol", 1e-9);
        end
        function testMatchesDenseGridReference(testCase)
            rng(20261130);
            seen = strings(0);
            for k = 1:400
                n = randi([2 30]);
                x = cumsum(0.05 + rand(1,n));
                y = cumsum(randn(1,n));
                se = 0.3*rand(1,n) + 0.02;
                y0 = min(y) + (max(y)-min(y))*(1.2*rand - 0.1);
                w = (x(end)-x(1))*(0.1 + rand);
                z = 1 + 2*rand;
                r = invertCurve(x, y, y0, "SE", se, "Z", z, "MaxWidth", w);
                xf = linspace(x(1), x(end), 400001);
                h = xf(2)-xf(1);
                d = interp1(x,y,xf) - y0;
                in = abs(d) <= z*interp1(x,se,xf);
                e = diff([false in false]);
                a = find(e==1);
                b = find(e==-1)-1;
                gaps = xf(a(2:end)) - xf(b(1:end-1));
                if any(gaps < 5*h)
                    continue   % the grid cannot decide
                end
                wd = NaN;
                if isscalar(a)
                    wd = xf(b)-xf(a);
                end
                if ~any(d(1:end-1).*d(2:end) <= 0)
                    want = "outside";
                elseif numel(a) > 1
                    want = "multiple";
                elseif wd > w
                    want = "imprecise";
                else
                    want = "ok";
                end
                if abs(wd - w) < 5*h
                    continue   % too close to the width limit for the grid to decide
                end
                testCase.assertEqual(r.status, want, "case " + k);
                seen(end+1) = want; %#ok<AGROW>
                if want == "ok"
                    testCase.assertEqual([r.lo r.hi], [xf(a) xf(b)], "AbsTol", 3*h);
                    i = find(d(1:end-1).*d(2:end) < 0);
                    wantX = xf(i) + h*d(i)./(d(i)-d(i+1));
                    if numel(i) > 1
                        wantX = (xf(a) + xf(b))/2;
                    end
                    testCase.assertEqual(r.x, wantX, "AbsTol", 3*h);
                    testCase.assertEqual(r.nCrossings, numel(i));
                end
            end
            for s = ["ok" "multiple" "imprecise" "outside"]
                testCase.verifyGreaterThan(sum(seen == s), 10, s);
            end
        end
        function testCoverage(testCase)
            % Known line, map = median of 200 draws: interval holds the truth at about
            % 2*normcdf(z)-1 = 0.95 for z = 1.96 (median SE, normal draws).
            rng(1);
            x = linspace(0,0.75,25);
            NS = 4000;
            c = 0;
            n = 0;
            for i = 1:NS
                [y, se] = curveFromReplicates(0.4*x + 0.03*randn(200,25));
                b = x(13);
                r = invertCurve(x, y, 0.4*b, "SE", se, "Z", 1.96);
                if r.status == "ok"
                    n = n + 1;
                    c = c + (b >= r.lo && b <= r.hi);
                end
            end
            testCase.verifyGreaterThan(n, 0.97*NS);
            testCase.verifyEqual(c/n, 0.95, "AbsTol", 0.02);
        end
        function testCurveFromReplicates(testCase)
            Y = [1 2; 3 2; 8 NaN; 4 6];
            [y, se] = curveFromReplicates(Y);
            testCase.verifyEqual(y, [3.5 2]);
            testCase.verifyEqual(se, sqrt(pi/2)*[std([1 3 8 4])/2, std([2 2 6])/sqrt(3)], "AbsTol", 1e-12);
            testCase.verifyError(@() curveFromReplicates([1 2 3]), "curveFromReplicates:TooFewReplicates");
            testCase.verifyError(@() curveFromReplicates([1 Inf; 1 2]), "curveFromReplicates:InvalidReplicates");
            [y, se] = curveFromReplicates([1 5; 2 NaN]);
            testCase.verifyTrue(isnan(y(2)) && isnan(se(2)));
        end
    end
end
