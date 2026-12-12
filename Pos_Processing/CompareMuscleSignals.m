
function ComparisonData = CompareMuscleSignals( ...
    ActivationData, EMGData, MuscleNames, EMGTimeOffset, ...
    CycleStart, CycleEnd, NPoints)

% COMPARE MUSCLE SIGNALS
% Aligns experimental EMG RMS with MuboDAP muscle activation.
% No additional filtering or RMS calculation is performed.

if nargin < 7 || isempty(NPoints)
    NPoints = 101;
end

if CycleEnd <= CycleStart || NPoints < 2
    error('The gait-cycle interval and number of points are invalid.');
end

%% 1. TIME ALIGNMENT

MuboDAPTime = ActivationData.Time(:);
EMGTimeAligned = EMGData.Time(:) + EMGTimeOffset;

if MuboDAPTime(1) > CycleStart || MuboDAPTime(end) < CycleEnd
    error('MuboDAP data does not fully cover the selected gait cycle.');
end

if EMGTimeAligned(1) > CycleStart || EMGTimeAligned(end) < CycleEnd
    error('EMG data does not fully cover the selected gait cycle.');
end

ComparisonData.Time = linspace(CycleStart, CycleEnd, NPoints)';
ComparisonData.TimeNormalized = linspace(0, 100, NPoints)';
ComparisonData.CycleStart = CycleStart;
ComparisonData.CycleEnd = CycleEnd;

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

    % Interpolate both signals onto the same 0-100% gait-cycle grid.
    EMGInterpolated = interp1( ...
        EMGTimeAligned, EMGSignal, ComparisonData.Time, 'linear');
    ModelInterpolated = interp1( ...
        MuboDAPTime, ModelSignal, ComparisonData.Time, 'pchip');

    % Check activation range before normalization
    if any(ModelSignal < 0)
        warning(['MuboDAP activation for %s contains negative values. ' ...
            'Check the meaning and range of variable a.'], CurrentMuscle);
    end

    % Normalize each signal independently to its own maximum
    ModelMaximum = max(ModelInterpolated);
    EMGMaximum = max(EMGInterpolated);

    if ModelMaximum <= 0 || EMGMaximum <= 0
        error('Cannot normalize %s: maximum signal value is not positive.', ...
            CurrentMuscle);
    end

    ModelNormalized = (ModelInterpolated ./ ModelMaximum) .* 100;
    EMGNormalized = (EMGInterpolated ./ EMGMaximum) .* 100;

    % Store results
    ComparisonData.Muscles.(CurrentMuscle).ModelRaw = ModelInterpolated;
    ComparisonData.Muscles.(CurrentMuscle).EMGRaw = EMGInterpolated;

    ComparisonData.Muscles.(CurrentMuscle).ModelNormalized = ...
        ModelNormalized;

    ComparisonData.Muscles.(CurrentMuscle).EMGNormalized = ...
        EMGNormalized;

    ComparisonData.Muscles.(CurrentMuscle).ModelMaximum = ModelMaximum;
    ComparisonData.Muscles.(CurrentMuscle).EMGMaximum = EMGMaximum;

    fprintf('\n%s\n', CurrentMuscle);
    fprintf('  MuboDAP activation: min = %.4f | max = %.4f\n', ...
        min(ModelInterpolated), ModelMaximum);
    fprintf('  EMG RMS:           min = %.4f | max = %.4f uV\n', ...
        min(EMGInterpolated), EMGMaximum);
end

fprintf('\nMuscle signals aligned and normalized successfully.\n');

end
