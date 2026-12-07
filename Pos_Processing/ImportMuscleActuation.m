
function MuscleData = ImportMuscleActuation(MSKFile)
% ============================================================
% IMPORT MUBODAP MUSCLE ACTUATION (.msk)
%
% Reads:
%   - Muscle names from header line 1
%   - Muscle variables from header line 2
%   - Numeric data from line 3 onwards
%
% Expected variables per muscle:
%   lM, lMd, FPE, a, FCE, Ft
% ============================================================

%% 1. READ HEADER

fid = fopen(MSKFile, 'r');

if fid == -1
    error('Could not open MSK file: %s', MSKFile);
end

HeaderMuscles = fgetl(fid);
HeaderVariables = fgetl(fid);

fclose(fid);

if ~ischar(HeaderMuscles) || ~ischar(HeaderVariables)
    error('Invalid MSK header.');
end

%% 2. IDENTIFY MUSCLE NAMES

MuscleTokens = regexp(strtrim(HeaderMuscles), '\S+', 'match');

% Remove possible time column label
if ~isempty(MuscleTokens) && ...
        strcmpi(MuscleTokens{1}, 'Time')
    MuscleTokens(1) = [];
end

% Keep unique muscle names in their original order
[UniqueMuscles, ~] = unique(MuscleTokens, 'stable');

if numel(UniqueMuscles) ~= 64
    error(['Expected 64 muscle names in the MSK header, ', ...
        'but found %d. Check the header formatting.'], ...
        numel(UniqueMuscles));
end

%% 3. IDENTIFY VARIABLE NAMES

VariableTokens = regexp(strtrim(HeaderVariables), ...
    '\S+', 'match');

if ~isempty(VariableTokens) && ...
        strcmpi(VariableTokens{1}, 'Time')
    VariableTokens(1) = [];
end

ExpectedVariables = {'lM','lMd','FPE','a','FCE','Ft'};

if numel(VariableTokens) ~= 64*6
    error(['Expected %d muscle-variable labels, but found %d.'], ...
        64*6, numel(VariableTokens));
end

%% 4. IMPORT NUMERIC DATA

NumericData = readmatrix(MSKFile, ...
    'FileType', 'text', ...
    'NumHeaderLines', 2);

if isempty(NumericData)
    error('No numeric data found in MSK file.');
end

if size(NumericData,2) ~= 1 + 64*6
    error(['Unexpected number of columns. Expected 385, ', ...
        'but found %d.'], size(NumericData,2));
end

if any(~isfinite(NumericData(:)))
    error('MSK file contains NaN or Inf values.');
end

%% 5. SEPARATE TIME AND MUSCLE DATA

MuscleData.Time = NumericData(:,1);

MuscleMatrix = NumericData(:,2:end);

MuscleData.MuscleNames = UniqueMuscles;
MuscleData.VariableNames = ExpectedVariables;

MuscleData.NSamples = size(NumericData,1);
MuscleData.NMuscles = numel(UniqueMuscles);

%% 6. ORGANIZE DATA BY MUSCLE

% Matrix structure:
% Rows    = samples
% Columns = 6 variables per muscle
%
% Reshape into:
% Samples x Variables x Muscles

MuscleArray = reshape(MuscleMatrix, ...
    MuscleData.NSamples, 6, MuscleData.NMuscles);

for i = 1:MuscleData.NMuscles

    CurrentMuscle = UniqueMuscles{i};

    for j = 1:numel(ExpectedVariables)

        CurrentVariable = ExpectedVariables{j};

        MuscleData.Muscles.(CurrentMuscle).(CurrentVariable) = ...
            MuscleArray(:,j,i);

    end

end

%% 7. VALIDATION

if any(diff(MuscleData.Time) <= 0)
    error('MSK time vector is not strictly increasing.');
end

fprintf('\nMuboDAP muscle actuation imported successfully.\n');
fprintf('Samples: %d\n', MuscleData.NSamples);
fprintf('Muscles: %d\n', MuscleData.NMuscles);
fprintf('Variables per muscle: %d\n', numel(ExpectedVariables));
fprintf('Time: %.3f - %.3f s\n', ...
    MuscleData.Time(1), MuscleData.Time(end));

end
