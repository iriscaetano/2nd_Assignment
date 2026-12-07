
function ActivationData = ExtractMuscleActivation(MuscleData, MuscleNames)
% ============================================================
% EXTRACT MUBODAP MUSCLE ACTIVATION
% ============================================================

ActivationData.Time = MuscleData.Time;
ActivationData.MuscleNames = MuscleNames;
ActivationData.MuscleNames = MuscleNames;

for i = 1:numel(MuscleNames)

    CurrentMuscle = MuscleNames{i};

    if ~isfield(MuscleData.Muscles, CurrentMuscle)
        error('Muscle %s not found in MSK file.', CurrentMuscle);
    end

    ActivationData.Muscles.(CurrentMuscle).a = ...
        MuscleData.Muscles.(CurrentMuscle).a;

    ActivationData.Muscles.(CurrentMuscle).Ft = ...
        MuscleData.Muscles.(CurrentMuscle).Ft;

end

fprintf('\nMuscle activation extracted:\n');

for i = 1:numel(MuscleNames)
    fprintf(' - %s\n', MuscleNames{i});
end

end
