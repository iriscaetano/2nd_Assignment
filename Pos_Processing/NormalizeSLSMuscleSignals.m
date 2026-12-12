
function NormalizedData = NormalizeSLSMuscleSignals(RepetitionData, MuscleNames)

% NORMALIZE SLS MUSCLE SIGNALS
% Normalizes EMG RMS and MuboDAP activation independently
% within each repetition, using each signal's own maximum.

NormalizedData = RepetitionData;
NormalizedData.MuscleNames = MuscleNames;
NPoints = 101;
NormalizedData.TimeNormalized = linspace(0, 100, NPoints);

for r = 1:RepetitionData.NRepetitions

    fprintf('\nRepetition %d:\n', r);
    SourceTime = RepetitionData.Repetitions(r).TimeNormalized(:);
    TargetTime = NormalizedData.TimeNormalized(:);

    if numel(SourceTime) < 2 || any(diff(SourceTime) <= 0)
        error('Repetition %d has an invalid normalized time vector.', r);
    end

    NormalizedData.Repetitions(r).TimeNormalized = TargetTime';

    for m = 1:numel(MuscleNames)

        Muscle = MuscleNames{m};

        ModelSignal = RepetitionData.Repetitions(r).Muscles.(Muscle).Model;
        EMGSignal = RepetitionData.Repetitions(r).Muscles.(Muscle).EMG;

        ModelSignal = ModelSignal(:);
        EMGSignal = EMGSignal(:);

        if numel(ModelSignal) ~= numel(SourceTime) || ...
                numel(EMGSignal) ~= numel(SourceTime)
            error('Muscle signal lengths do not match repetition %d.', r);
        end

        ModelSignal = interp1(SourceTime, ModelSignal, TargetTime, 'pchip');
        EMGSignal = interp1(SourceTime, EMGSignal, TargetTime, 'pchip');

        %% EMG NORMALIZATION

        EMGMaximum = max(EMGSignal);

        if EMGMaximum > 0
            EMGNormalized = (EMGSignal ./ EMGMaximum) .* 100;
        else
            EMGNormalized = zeros(size(EMGSignal));
            warning('EMG signal for %s, repetition %d has zero maximum.', ...
                Muscle, r);
        end

        %% MUBODAP NORMALIZATION

        ModelMaximum = max(ModelSignal);

        if ModelMaximum > 0
            ModelNormalized = (ModelSignal ./ ModelMaximum) .* 100;
        else
            % Preserve zero activation; do not artificially normalize it.
            ModelNormalized = zeros(size(ModelSignal));

            warning(['MuboDAP activation for %s, repetition %d ' ...
                'is zero throughout the repetition.'], Muscle, r);
        end

        %% STORE RESULTS

        NormalizedData.Repetitions(r).Muscles.(Muscle).EMGNormalized = ...
            EMGNormalized;

        NormalizedData.Repetitions(r).Muscles.(Muscle).ModelNormalized = ...
            ModelNormalized;

        NormalizedData.Repetitions(r).Muscles.(Muscle).EMGMaximum = ...
            EMGMaximum;

        NormalizedData.Repetitions(r).Muscles.(Muscle).ModelMaximum = ...
            ModelMaximum;

        fprintf('  %s | EMG max: %.4f | Model max: %.4f\n', ...
            Muscle, EMGMaximum, ModelMaximum);

    end
end

for m = 1:numel(MuscleNames)

    Muscle = MuscleNames{m};
    EMGCurves = zeros(RepetitionData.NRepetitions, NPoints);
    ModelCurves = zeros(RepetitionData.NRepetitions, NPoints);

    for r = 1:RepetitionData.NRepetitions
        EMGCurves(r,:) = NormalizedData.Repetitions(r). ...
            Muscles.(Muscle).EMGNormalized(:)';
        ModelCurves(r,:) = NormalizedData.Repetitions(r). ...
            Muscles.(Muscle).ModelNormalized(:)';
    end

    NormalizedData.Mean.Muscles.(Muscle).EMGNormalized = ...
        mean(EMGCurves, 1);
    NormalizedData.Mean.Muscles.(Muscle).ModelNormalized = ...
        mean(ModelCurves, 1);
end

fprintf('\nSLS muscle signals normalized successfully.\n');

end
