
function ComparisonData = CompareMuscleSignals( ...
    ActivationData, EMGData, MuscleNames, EMGTimeOffset)

% COMPARE MUSCLE SIGNALS
% Aligns experimental EMG RMS with MuboDAP muscle activation.
% No additional filtering or RMS calculation is performed.

%% 1. TIME ALIGNMENT

MuboDAPTime = ActivationData.Time(:);
EMGTimeAligned = EMGData.Time(:) + EMGTimeOffset;

if MuboDAPTime(1) < EMGTimeAligned(1) - 1e-8 || ...
        MuboDAPTime(end) > EMGTimeAligned(end) + 1e-8
    error('The EMG and MuboDAP time intervals do not overlap completely.');
end

ComparisonData.Time = MuboDAPTime;
ComparisonData.TimeNormalized = ...
    (MuboDAPTime - MuboDAPTime(1)) ./ ...
    (MuboDAPTime(end) - MuboDAPTime(1)) * 100;

ComparisonData.EMGTimeAligned = EMGTimeAligned;
ComparisonData.EMGTimeOffset = EMGTimeOffset;
ComparisonData.MuscleNames = MuscleNames;

%% 2. INTERPOLATION AND NORMALIZATION

for i = 1:numel(MuscleNames)

    CurrentMuscle = MuscleNames{i};

    % MuboDAP activation
    ModelSignal = ActivationData.Muscles.(CurrentMuscle).a(:);

    EMGSignal = EMGData.RMS.(CurrentMuscle);
    EMGSignal = EMGSignal(:);

    % Check signal lengths and values
    if numel(ModelSignal) ~= numel(MuboDAPTime)
        error('Invalid MuboDAP signal length for %s.', CurrentMuscle);
    end

    if any(~isfinite(ModelSignal)) || any(~isfinite(EMGSignal))
        error('Non-finite values detected for %s.', CurrentMuscle);
    end

    % Interpolate EMG RMS onto MuboDAP time vector
    EMGInterpolated = interp1( ...
        EMGTimeAligned, EMGSignal, MuboDAPTime, 'linear');

    % Check activation range before normalization
    if any(ModelSignal < 0)
        warning(['MuboDAP activation for %s contains negative values. ' ...
            'Check the meaning and range of variable a.'], CurrentMuscle);
    end

    % Normalize each signal independently to its own maximum
    ModelMaximum = max(ModelSignal);
    EMGMaximum = max(EMGInterpolated);

    if ModelMaximum <= 0 || EMGMaximum <= 0
        error('Cannot normalize %s: maximum signal value is not positive.', ...
            CurrentMuscle);
    end

    ModelNormalized = (ModelSignal ./ ModelMaximum) .* 100;
    EMGNormalized = (EMGInterpolated ./ EMGMaximum) .* 100;

    % Store results
    ComparisonData.Muscles.(CurrentMuscle).ModelRaw = ModelSignal;
    ComparisonData.Muscles.(CurrentMuscle).EMGRaw = EMGInterpolated;

    ComparisonData.Muscles.(CurrentMuscle).ModelNormalized = ...
        ModelNormalized;

    ComparisonData.Muscles.(CurrentMuscle).EMGNormalized = ...
        EMGNormalized;

    ComparisonData.Muscles.(CurrentMuscle).ModelMaximum = ModelMaximum;
    ComparisonData.Muscles.(CurrentMuscle).EMGMaximum = EMGMaximum;

    fprintf('\n%s\n', CurrentMuscle);
    fprintf('  MuboDAP activation: min = %.4f | max = %.4f\n', ...
        min(ModelSignal), ModelMaximum);
    fprintf('  EMG RMS:           min = %.4f | max = %.4f uV\n', ...
        min(EMGInterpolated), EMGMaximum);
end

fprintf('\nMuscle signals aligned and normalized successfully.\n');

end
