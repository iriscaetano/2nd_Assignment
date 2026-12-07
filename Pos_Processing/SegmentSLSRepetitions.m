
function RepetitionData = SegmentSLSRepetitions( ...
    ActivationData, EMGData, EMGTimeOffset)

% SEGMENT SLS INTO FOUR REPETITIONS
% Uses previously established temporal boundaries.

%% 1. REPETITION BOUNDARIES

RepetitionLimits = [
    135.040 139.380
    142.220 145.160
    146.960 149.640
    150.800 153.710
];

NRepetitions = size(RepetitionLimits,1);

%% 2. TIME VECTORS

ModelTime = ActivationData.Time(:);
EMGTimeAligned = EMGData.Time(:) + EMGTimeOffset;

RepetitionData.Limits = RepetitionLimits;
RepetitionData.NRepetitions = NRepetitions;

%% 3. SEGMENT EACH REPETITION

for r = 1:NRepetitions

    StartTime = RepetitionLimits(r,1);
    EndTime = RepetitionLimits(r,2);

    % Select MuboDAP samples within repetition
    ModelIndices = ModelTime >= StartTime & ...
                   ModelTime <= EndTime;

    if nnz(ModelIndices) < 2
        error('Insufficient MuboDAP samples in repetition %d.', r);
    end

    CurrentTime = ModelTime(ModelIndices);

    RepetitionData.Repetitions(r).Time = CurrentTime;
    RepetitionData.Repetitions(r).TimeNormalized = ...
        (CurrentTime - CurrentTime(1)) ./ ...
        (CurrentTime(end) - CurrentTime(1)) * 100;

    RepetitionData.Repetitions(r).EMGTime = ...
        EMGTimeAligned;

    for m = 1:numel(ActivationData.MuscleNames)

        Muscle = ActivationData.MuscleNames{m};

        % MuboDAP activation
        ModelSignal = ActivationData.Muscles.(Muscle).a(:);

        RepetitionData.Repetitions(r).Muscles.(Muscle).Model = ...
            ModelSignal(ModelIndices);

        % Experimental EMG RMS
        EMGSignal = EMGData.RMS.(Muscle);
        EMGSignal = EMGSignal(:);

        % Interpolate EMG onto MuboDAP time points
        EMGInterpolated = interp1( ...
            EMGTimeAligned, EMGSignal, CurrentTime, 'linear');

        RepetitionData.Repetitions(r).Muscles.(Muscle).EMG = ...
            EMGInterpolated;

    end

    fprintf('\nRepetition %d:\n', r);
    fprintf('  Time: %.3f - %.3f s\n', ...
        CurrentTime(1), CurrentTime(end));
    fprintf('  MuboDAP samples: %d\n', numel(CurrentTime));

end

fprintf('\nFour SLS repetitions segmented successfully.\n');

end
