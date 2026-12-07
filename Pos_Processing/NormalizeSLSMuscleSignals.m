
function NormalizedData = NormalizeSLSMuscleSignals(RepetitionData, MuscleNames)

% NORMALIZE SLS MUSCLE SIGNALS
% Normalizes EMG RMS and MuboDAP activation independently
% within each repetition, using each signal's own maximum.

NormalizedData = RepetitionData;
NormalizedData.MuscleNames = MuscleNames;

for r = 1:RepetitionData.NRepetitions

    fprintf('\nRepetition %d:\n', r);

    for m = 1:numel(MuscleNames)

        Muscle = MuscleNames{m};

        ModelSignal = RepetitionData.Repetitions(r).Muscles.(Muscle).Model;
        EMGSignal = RepetitionData.Repetitions(r).Muscles.(Muscle).EMG;

        ModelSignal = ModelSignal(:);
        EMGSignal = EMGSignal(:);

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

fprintf('\nSLS muscle signals normalized successfully.\n');

end
