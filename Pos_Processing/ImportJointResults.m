
function JointData = ImportJointResults(FilePath)
% IMPORTJOINTRESULTS
% Imports the MuboDAP .jnt output file.
%
% The current file format contains:
%   - 3 header lines
%   - 1 time column
%   - 55 output channels
%   - 3 components per output channel: fX, fY, Mom
%
% IMPORTANT:
% The 55 output channels are preserved separately.
% Their anatomical joint association must be confirmed
% before assigning anatomical names.

%% 1. CHECK FILE

if ~isfile(FilePath)
    error('Joint file not found: %s', FilePath);
end

fid = fopen(FilePath, 'r');

if fid == -1
    error('Could not open joint file.');
end

%% 2. READ HEADER

HeaderLine1 = fgetl(fid);
HeaderLine2 = fgetl(fid);
HeaderLine3 = fgetl(fid);

if any(~ischar([HeaderLine1, HeaderLine2, HeaderLine3]))
    fclose(fid);
    error('Invalid or incomplete .jnt header.');
end

% Extract body identifiers from second header line
BodyTokens = regexp(HeaderLine2, ...
    'Body\s*\((\d+)\)', 'tokens');

BodyIDs = cellfun(@(x) str2double(x{1}), BodyTokens);

%% 3. READ NUMERICAL DATA

NumberOfColumns = 166;

FormatSpec = repmat('%f', 1, NumberOfColumns);

C = textscan(fid, FormatSpec, ...
    'Delimiter', {' ', '\t'}, ...
    'MultipleDelimsAsOne', true, ...
    'CollectOutput', true);

fclose(fid);

if isempty(C) || isempty(C{1})
    error('No numerical data found in the .jnt file.');
end

RawMatrix = C{1};

%% 4. VALIDATE DATA DIMENSIONS

if size(RawMatrix, 2) ~= NumberOfColumns
    error(['Unexpected number of columns. Expected %d, ' ...
           'but found %d.'], ...
           NumberOfColumns, size(RawMatrix, 2));
end

NumberOfChannels = (NumberOfColumns - 1) / 3;

if NumberOfChannels ~= 55
    error('Unexpected number of output channels.');
end

if numel(BodyIDs) ~= NumberOfChannels
    error(['Header contains %d body references, but data ' ...
           'contains %d output channels.'], ...
           numel(BodyIDs), NumberOfChannels);
end

if any(~isfinite(RawMatrix), 'all')
    error('The .jnt file contains NaN or Inf values.');
end

%% 5. EXTRACT TIME

JointData.Time = RawMatrix(:, 1);

if any(diff(JointData.Time) <= 0)
    error('Time vector is not strictly increasing.');
end

JointData.SamplingInterval = median(diff(JointData.Time));
JointData.SamplingFrequency = ...
    1 / JointData.SamplingInterval;

%% 6. EXTRACT OUTPUT CHANNELS

JointData.NumberOfSamples = size(RawMatrix, 1);
JointData.NumberOfChannels = NumberOfChannels;

for k = 1:NumberOfChannels

    FirstColumn = 2 + (k-1)*3;

    JointData.Channel(k).ChannelNumber = k;
    JointData.Channel(k).BodyID = BodyIDs(k);

    JointData.Channel(k).fX = ...
        RawMatrix(:, FirstColumn);

    JointData.Channel(k).fY = ...
        RawMatrix(:, FirstColumn + 1);

    JointData.Channel(k).Mom = ...
        RawMatrix(:, FirstColumn + 2);

end

%% 7. STORE HEADER INFORMATION

JointData.Header.Line1 = HeaderLine1;
JointData.Header.Line2 = HeaderLine2;
JointData.Header.Line3 = HeaderLine3;

JointData.RawMatrix = RawMatrix;

%% 8. DISPLAY IMPORT SUMMARY

fprintf('\n====================================\n');
fprintf('MUBODAP JOINT RESULTS IMPORTED\n');
fprintf('====================================\n');

fprintf('Samples: %d\n', JointData.NumberOfSamples);
fprintf('Output channels: %d\n', JointData.NumberOfChannels);
fprintf('Columns: %d\n', size(RawMatrix, 2));

fprintf('Time: %.4f - %.4f s\n', ...
    JointData.Time(1), JointData.Time(end));

fprintf('Sampling interval: %.4f s\n', ...
    JointData.SamplingInterval);

fprintf('Sampling frequency: %.2f Hz\n', ...
    JointData.SamplingFrequency);

fprintf('NaN/Inf values: none\n');

fprintf('====================================\n\n');

end
