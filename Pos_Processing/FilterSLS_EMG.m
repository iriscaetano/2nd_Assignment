
function FilteredEMG = FilterSLS_EMG(EMGData, CutoffFrequency)

% FILTER SLS EMG RMS SIGNALS
% Low-pass Butterworth filter applied to the RMS signals.
% Original EMG data remains unchanged.

Fs = EMGData.SamplingFrequency;
FilterOrder = 2;

% Design Butterworth low-pass filter
Wn = CutoffFrequency / (Fs/2);

[b,a] = butter(FilterOrder, Wn, 'low');

% Preserve original structure
FilteredEMG = EMGData;

MuscleNames = fieldnames(EMGData.RMS);

fprintf('\nFiltering SLS EMG RMS signals...\n');
fprintf('Sampling frequency: %.1f Hz\n', Fs);
fprintf('Cutoff frequency: %.1f Hz\n', CutoffFrequency);

for m = 1:numel(MuscleNames)

    Muscle = MuscleNames{m};

    OriginalSignal = EMGData.RMS.(Muscle)(:);

    % Zero-phase filtering
    FilteredSignal = filtfilt(b, a, OriginalSignal);

    FilteredEMG.RMS.(Muscle) = FilteredSignal;

    fprintf('%s: filtering completed\n', Muscle);

end

FilteredEMG.Filtering.CutoffFrequency = CutoffFrequency;
FilteredEMG.Filtering.FilterOrder = FilterOrder;
FilteredEMG.Filtering.Type = 'Butterworth low-pass';
FilteredEMG.Filtering.Method = 'filtfilt';

fprintf('\nEMG filtering completed successfully.\n');

end
