classdef testAgainstR < matlab.unittest.TestCase
%TESTAGAINSTR Inverse-estimation intervals against R.
% Inversion intervals for a straight line, a quadratic, a Michaelis-Menten fit and a fold: for the mean response
% (SE of the fit) and for one new observation (sqrt(SE^2 + sigma^2)). The expected values come from
% validation/rReference.R: R's own fits and SEs, interval ends by uniroot on the smooth curve. They are stored
% in tests/data, so these tests need no R. The last test runs the R script live and checks that it still gives them.
    properties (Constant)
        File = fullfile(fileparts(mfilename("fullpath")), "data", "rReference.csv")
        % R's cars data set (Ezekiel 1930): speed (mph) and stopping distance (ft).
        Speed = [4 4 7 7 8 9 10 10 10 11 11 12 12 12 12 13 13 13 13 14 14 14 14 15 15 15 16 16 17 17 ...
            17 18 18 18 18 19 19 19 20 20 20 20 20 22 23 24 24 24 24 25]
        Dist = [2 10 4 22 16 10 18 26 34 17 28 14 20 24 28 26 34 34 46 26 36 60 80 20 26 54 32 40 32 40 ...
            50 42 56 76 84 36 46 68 32 48 52 56 64 66 54 70 92 93 120 85]
        % A curve that rises and falls again, so that some values have two crossings.
        XF = [0 4 7 10 12.5 15 18 21 25 30]
        YF = [5 12 17 19.5 20.6 20.1 17.5 12.2 4.5 -7.2]
    end
    properties (TestParameter)
        row = num2cell(1:14)
    end
    methods (TestClassSetup)
        function addToolboxPath(testCase)
            d = fullfile(fileparts(mfilename("fullpath")), "..", "toolbox");
            addpath(d);
            testCase.addTeardown(@() rmpath(d));
        end
    end
    methods (Test)
        function testInterval(testCase, row)
            T = readtable(testCase.File, TextType="string");
            t = T(row, :);
            forNewObservation = lower(string(t.indiv)) == "true";
            switch t.name
                case "cars_linear"
                    x = linspace(-10, 40, 4001);
                    [y, se, s] = testAgainstR.lm(testCase.Speed, testCase.Dist, 1, x);
                case "cars_quadratic"
                    x = linspace(0, 40, 4001);
                    [y, se, s] = testAgainstR.lm(testCase.Speed, testCase.Dist, 2, x);
                case "fold_quadratic"
                    x = linspace(0, 30, 4001);
                    [y, se, s] = testAgainstR.lm(testCase.XF, testCase.YF, 2, x);
                otherwise
                    x = linspace(0.001, 1.1, 40001);
                    [y, se, s] = testAgainstR.mm(x);
            end
            if forNewObservation
                se = hypot(se, s);
            end
            r = invertCurve(x, y, t.y0, SE=se, Z=t.tc);
            testCase.verifyEqual(r.nCrossings, t.ncross);
            if t.nint == 1
                gridStep = x(2) - x(1);
                testCase.verifyEqual(r.status, "ok");
                testCase.verifyEqual([r.x r.lo r.hi], [t.est t.lo t.hi], "AbsTol", 0.01*gridStep);
            else
                testCase.verifyEqual(r.status, "multiple");
            end
        end
        function testStoredValuesStillMatchLiveR(testCase)
            [~, outFolder] = testAgainstR.runReferenceScript(testCase);
            A = readtable(fullfile(outFolder, "reference.csv"), TextType="string");
            B = readtable(testCase.File, TextType="string");
            testCase.verifyEqual(A.name, B.name);
            for v = ["y0" "tc" "nint" "ncross" "est" "lo" "hi"]
                testCase.verifyEqual(A.(v), B.(v), "RelTol", 1e-6);
            end
        end
        function testAgainstInvestrIfInstalled(testCase)
            [status, rscript] = system("which Rscript");
            testCase.assumeEqual(status, 0, "Rscript not found.");
            [status, ~] = system(sprintf('"%s" -e "library(investr)"', strtrim(rscript)));
            testCase.assumeEqual(status, 0, "investr not installed; skipped.");
            [~, outFolder] = testAgainstR.runReferenceScript(testCase);
            I = readtable(fullfile(outFolder, "investr.csv"), TextType="string");
            B = readtable(testCase.File, TextType="string");
            for k = 1:height(I)
                m = B.name == I.name(k) & lower(string(B.indiv)) == lower(string(I.indiv(k))) & B.y0 == I.y0(k);
                testCase.verifyEqual([B.est(m) B.lo(m) B.hi(m)], [I.est(k) I.lo(k) I.hi(k)], "RelTol", 1e-3);
            end
        end
    end
    methods (Static)
        function [rscript, outFolder] = runReferenceScript(testCase)
            % Runs validation/rReference.R into a temporary folder; skips the test if R is missing.
            [status, rscript] = system("which Rscript");
            testCase.assumeEqual(status, 0, "Rscript not found; live check skipped.");
            outFolder = tempname;
            mkdir(outFolder);
            testCase.addTeardown(@() rmdir(outFolder, "s"));
            script = fullfile(fileparts(mfilename("fullpath")), "..", "validation", "rReference.R");
            [status, out] = system(sprintf('"%s" "%s" "%s"', strtrim(rscript), script, outFolder));
            testCase.verifyEqual(status, 0, out);
        end
        function [y, se, s] = lm(xd, yd, deg, x)
            % Least-squares polynomial of degree deg: fitted curve at x, its SE, and the residual SD.
            X = xd(:).^(0:deg);
            yd = yd(:);
            b = X \ yd;
            s = sqrt(sum((yd - X*b).^2) / (numel(yd) - deg - 1));
            X0 = x(:).^(0:deg);
            C = inv(X'*X);
            y = (X0*b).';
            se = s*sqrt(sum((X0*C).*X0, 2)).';
        end
        function [y, se, s] = mm(x)
            % Michaelis-Menten curve from R's nls fit, its SE by the delta method, and the residual SD.
            c = testAgainstR.mmParams;
            V = c(1);
            K = c(2);
            s = c(6);
            G = [x(:)./(K + x(:)), -V*x(:)./(K + x(:)).^2];
            y = V*x./(K + x);
            se = sqrt(sum((G*[c(3) c(4); c(4) c(5)]).*G, 2)).';
        end
        function c = mmParams
            % From R nls: coefficients V, K; covariance VV, VK, KK; residual SD sigma.
            c = [212.683579974954 0.0641210273949488 48.2628411002935 0.0440143153128962 ...
                6.85736761254872e-05 10.9336581917546];
        end
    end
end
