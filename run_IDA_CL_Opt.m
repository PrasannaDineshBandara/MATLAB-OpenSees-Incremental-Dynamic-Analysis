
% Developed by Prasanna Dinesh Bandara and Dr Christoforos Dimopoulos.
% Define the OpenSees executable path and TCL script location
openSeesPath = 'C:\Users\Desktop\IDA\OpenSees3.3.0-x64.exe\bin\OpenSees.exe';
tclScriptPath = 'C:\Users\Desktop\IDA\OpenSees3.3.0-x64.exe\bin\SHS-100x100x6.0-IDA.tcl';

% Define scale factors
scaleFactors = [1.0, 0.5];

% Define ground motion filenames and their additional scale factors
gmFilenamesX = {'RSN20_NCALIF.FH_H-FRN044', 'RSN138_TABAS_BOS-L1','RSN811_LOMAP_WAH000'};
gmFilenamesZ = {'RSN20_NCALIF.FH_H-FRN314', 'RSN138_TABAS_BOS-T1','RSN811_LOMAP_WAH090'};
gmScaleFactorsX = [2.3067, 3.5564, 1.9045];
gmScaleFactorsZ = [2.3067, 3.5564, 1.9045];

% Create a text file to store results
resultsFile = 'analysis_results.txt';
fid = fopen(resultsFile, 'w');
fprintf(fid, 'Scale Factor\tGround Motion X\tGround Motion Z\tGM Scale Factor X\tGM Scale Factor Z\tStatus\tMessage\n');
fclose(fid);

% Start the parallel pool
pool = gcp('nocreate');
if isempty(pool)
    pool = parpool(3);
elseif pool.NumWorkers ~= 3
    delete(pool);
    pool = parpool(3);
end

% Create a list of all combinations, keeping X/Z pairs together
combinations = cell(length(scaleFactors) * length(gmFilenamesX), 5);
index = 1;
for i = 1:length(scaleFactors)
    for j = 1:length(gmFilenamesX)
        combinations{index, 1} = scaleFactors(i);
        combinations{index, 2} = gmFilenamesX{j};
        combinations{index, 3} = gmFilenamesZ{j};
        combinations{index, 4} = gmScaleFactorsX(j);
        combinations{index, 5} = gmScaleFactorsZ(j);
        index = index + 1;
    end
end

% Use parfor to parallelise all analyses
parfor k = 1:size(combinations, 1)
    % Get the current parameters
    scaleFactor = combinations{k, 1};
    gmFilenameX = combinations{k, 2};
    gmFilenameZ = combinations{k, 3};
    gmScaleFactorX = combinations{k, 4};
    gmScaleFactorZ = combinations{k, 5};

    % Create a command string to run OpenSees with the current parameters
    command = sprintf('"%s" "%s" %f "%s" "%s" %f %f', openSeesPath, tclScriptPath, scaleFactor, gmFilenameX, gmFilenameZ, gmScaleFactorX, gmScaleFactorZ);

    % Display current parameters
    fprintf('Running analysis for scale factor: %.2f, Ground Motion X: %s, Ground Motion Z: %s, GM Scale Factor X: %.2f, GM Scale Factor Z: %.2f\n', scaleFactor, gmFilenameX, gmFilenameZ, gmScaleFactorX, gmScaleFactorZ);

    % Run the OpenSees command
    [status, result] = system(command);

    % Check if the command was executed successfully
    if status == 0
        statusStr = 'PASS';
        message = 'Analysis completed successfully.';
        fprintf('Analysis completed successfully.\n');
    else
        statusStr = 'FAIL';
        message = sprintf('Error occurred. Error message:\n%s', result);
        fprintf('Error occurred during analysis. Error message:\n%s\n', result);
    end

    % Append result to the text file
    fid = fopen(resultsFile, 'a');
    fprintf(fid, '%.2f\t%s\t%s\t%.2f\t%.2f\t%s\t%s\n', scaleFactor, gmFilenameX, gmFilenameZ, gmScaleFactorX, gmScaleFactorZ, statusStr, message);
    fclose(fid);
end

fprintf('All analyses completed.\n');

% Display contents of the results file
fprintf('\nAnalysis Results:\n');
type(resultsFile);