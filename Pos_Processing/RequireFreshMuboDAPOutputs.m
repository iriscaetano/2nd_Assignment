function RequireFreshMuboDAPOutputs( ...
    GeneratedInputFolder, OutputFolder, InputFileName, OutputNames)
% Stops post-processing when MuboDAP outputs predate the latest inputs.

GeneratedInputs = dir(fullfile(GeneratedInputFolder, '**', '*.txt'));
GeneratedInputs = GeneratedInputs(~[GeneratedInputs.isdir]);

if isempty(GeneratedInputs)
    error('No generated MuboDAP input files found in %s.', ...
        GeneratedInputFolder);
end

LatestInputTime = max([GeneratedInputs.datenum]);

GeneratedMainInput = fullfile(GeneratedInputFolder, InputFileName);
OutputMainInput = fullfile(OutputFolder, InputFileName);

if ~isfile(GeneratedMainInput) || ~isfile(OutputMainInput)
    error('Generated and executed MuboDAP input files must both exist.');
end

if ~strcmp(fileread(GeneratedMainInput), fileread(OutputMainInput))
    error(['MuboDAP input %s differs from the latest generated input. ' ...
        'Copy the regenerated inputs and rerun MuboDAP.'], InputFileName);
end

for i = 1:numel(OutputNames)
    OutputFile = fullfile(OutputFolder, OutputNames{i});

    if ~isfile(OutputFile)
        error('MuboDAP output file not found: %s.', OutputFile);
    end

    OutputInfo = dir(OutputFile);
    if OutputInfo.datenum < LatestInputTime
        error(['MuboDAP output %s predates the latest generated inputs. ' ...
            'Rerun the SLS MuboDAP analysis before post-processing.'], ...
            OutputNames{i});
    end
end
end
