classdef testToolboxSelfContained < matlab.unittest.TestCase
%TESTTOOLBOXSELFCONTAINED Nothing outside toolbox/ and base MATLAB is needed.
    methods (Test)
        function testRequiredFilesAndProducts(testCase)
            d = fullfile(fileparts(mfilename("fullpath")), "..", "toolbox");
            for f = ["invertCurve.m" "curveFromReplicates.m"]
                [files, prod] = matlab.codetools.requiredFilesAndProducts(char(fullfile(d, f)));
                testCase.verifyEqual(numel(files), 1); testCase.verifyEqual(string({prod.Name}), "MATLAB");
            end
        end
    end
end
