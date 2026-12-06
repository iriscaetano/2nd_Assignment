
function [Data, ValidLineNumbers] = ReadMuboDAPNumericFile(FilePath, ExpectedColumns)
% READMUBODAPNUMERICFILE
% Reads numerical data from MuboDAP output files.
% Automatically ignores headers and non-numeric lines.
%
% Inputs:
%   FilePath        - Full path to the file
%   ExpectedColumns - Expected number of numerical columns
%
% Outputs:
%   Data            - Numerical matrix
%   ValidLineNumbers - Original line numbers of imported samples

    %% Check file

    if ~isfile(FilePath)
        error('File not found: %s', FilePath);
    end

    Lines = readlines(FilePath);

    NumberPattern = ...
        '[-+]?(?:\d+\.?\d*|\.\d+)(?:[eEdD][-+]?\d+)?';

    Data = [];
    ValidLineNumbers = [];

    %% Read numerical rows

    for i = 1:numel(Lines)

        CurrentLine = strtrim(Lines(i));

        if strlength(CurrentLine) == 0
            continue
        end

        Tokens = regexp(char(CurrentLine), ...
            NumberPattern, 'match');

        if numel(Tokens) ~= ExpectedColumns
            continue
        end

        % Convert Fortran scientific notation to MATLAB notation
        Tokens = regexprep(Tokens, '[dD]', 'E');

        Values = str2double(Tokens);

        if all(isfinite(Values))

            Data(end+1,:) = Values; %#ok<AGROW>

            ValidLineNumbers(end+1,1) = i; %#ok<AGROW>

        end
    end

    %% Validate imported data

    if isempty(Data)

        error(['No valid numerical rows found in %s. ' ...
               'Expected %d columns per row.'], ...
               FilePath, ExpectedColumns);

    end

    if size(Data,2) ~= ExpectedColumns

        error('Unexpected number of columns in %s.', FilePath);

    end

    %% Display information

    fprintf('\n------------------------------------\n');
    fprintf('FILE IMPORTED: %s\n', FilePath);
    fprintf('------------------------------------\n');

    fprintf('Numerical samples: %d\n', size(Data,1));
    fprintf('Number of columns: %d\n', size(Data,2));

    fprintf('First numerical line: %d\n', ValidLineNumbers(1));
    fprintf('Last numerical line: %d\n', ValidLineNumbers(end));

end
