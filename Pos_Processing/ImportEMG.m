
function EMGData = ImportEMG(EMGFile, RawEMGFile)
% ============================================================
% IMPORT EXPERIMENTAL EMG DATA
%
% EMGFile    = processed RMS EMG
% RawEMGFile = raw EMG
%
% Sampling frequency: 2000 Hz
% ============================================================

%% 1. IMPORT PROCESSED RMS EMG

RMSMatrix = readmatrix(EMGFile, ...
    'FileType', 'text', ...
    'Delimiter', '\t', ...
    'NumHeaderLines', 1);

%% 2. IMPORT RAW EMG

RawMatrix = readmatrix(RawEMGFile, ...
    'FileType', 'text', ...
    'Delimiter', '\t', ...
    'NumHeaderLines', 1);

%% 3. REMOVE EMPTY COLUMNS

RMSMatrix = RMSMatrix(:, any(isfinite(RMSMatrix),1));
RawMatrix = RawMatrix(:, any(isfinite(RawMatrix),1));

%% 4. VALIDATE COLUMN STRUCTURE

if size(RMSMatrix,2) ~= 5
    error('Expected 5 columns in RMS EMG file, found %d.', ...
        size(RMSMatrix,2));
end

if size(RawMatrix,2) ~= 5
    error('Expected 5 columns in raw EMG file, found %d.', ...
        size(RawMatrix,2));
end

%% 5. EXTRACT TIME

EMGData.Time = RMSMatrix(:,1);
EMGData.RawTime = RawMatrix(:,1);

%% 6. EXTRACT EMG SIGNALS

EMGData.Names = { ...
    'R_GastMed', ...
    'R_TibialAnt', ...
    'R_RectFem', ...
    'R_Semitend'};

for i = 1:4

    EMGData.RMS.(EMGData.Names{i}) = RMSMatrix(:,i+1);

    EMGData.Raw.(EMGData.Names{i}) = RawMatrix(:,i+1);

end

%% 7. VALIDATION

if size(RMSMatrix,1) ~= size(RawMatrix,1)
    error('Raw and RMS EMG files have different sample counts.');
end

if any(diff(EMGData.Time) <= 0)
    error('EMG time vector is not strictly increasing.');
end

if any(diff(EMGData.RawTime) <= 0)
    error('Raw EMG time vector is not strictly increasing.');
end

if any(~isfinite(RMSMatrix(:))) || any(~isfinite(RawMatrix(:)))
    error('EMG files contain NaN or Inf values.');
end

if any(RMSMatrix(:,2:end) < 0, 'all')
    error('Processed RMS EMG contains negative values.');
end

%% 8. SAMPLING INFORMATION

EMGData.SamplingFrequency = ...
    1 / mean(diff(EMGData.Time));

EMGData.NSamples = numel(EMGData.Time);

fprintf('\nExperimental EMG imported successfully.\n');
fprintf('Samples: %d\n', EMGData.NSamples);
fprintf('Sampling frequency: %.1f Hz\n', ...
    EMGData.SamplingFrequency);

fprintf('Time: %.4f - %.4f s\n', ...
    EMGData.Time(1), EMGData.Time(end));

end
