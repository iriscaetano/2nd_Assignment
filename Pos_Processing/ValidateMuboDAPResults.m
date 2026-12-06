
function Validation = ValidateMuboDAPResults(Results)
% VALIDATEMUBODAPRESULTS
% Checks the structural and numerical consistency of MuboDAP results.
%
% Checks:
%   1. JNT and OUT sample counts
%   2. JNT and OUT time synchronization
%   3. Finite values in imported data
%   4. Action-reaction consistency for anatomical joint forces
%
% Note:
%   This function does not validate physical units, reference frames
%   or the interpretation of exported moments.

    fprintf('\n====================================\n');
    fprintf('VALIDATING MUBODAP RESULTS\n');
    fprintf('====================================\n');

    %% 1. SAMPLE COUNT

    Validation.SampleCountMatch = ...
        size(Results.JNT.Raw,1) == size(Results.OUT.Raw,1);

    fprintf('\nSample count match: %s\n', ...
        string(Validation.SampleCountMatch));

    %% 2. TIME SYNCHRONIZATION

    if Validation.SampleCountMatch

        TimeDifference = ...
            abs(Results.JNT.Time - Results.OUT.Time);

        Validation.MaximumTimeDifference = max(TimeDifference);

        Validation.TimeMatch = ...
            Validation.MaximumTimeDifference <= 1e-8;

    else

        Validation.MaximumTimeDifference = NaN;
        Validation.TimeMatch = false;

    end

    fprintf('Time synchronization: %s\n', ...
        string(Validation.TimeMatch));

    fprintf('Maximum time difference: %.12f s\n', ...
        Validation.MaximumTimeDifference);

    %% 3. FINITE VALUES

    Validation.JNTFinite = all(isfinite(Results.JNT.Raw(:)));
    Validation.OUTFinite = all(isfinite(Results.OUT.Raw(:)));

    fprintf('\nJNT finite values: %s\n', ...
        string(Validation.JNTFinite));

    fprintf('OUT finite values: %s\n', ...
        string(Validation.OUTFinite));

    %% 4. ACTION-REACTION CHECK

    JointNames = fieldnames(Results.JNT.Joints);

    Tolerance = 1e-8;

    Validation.ActionReaction = struct([]);

    fprintf('\nACTION-REACTION CHECK\n');

    for i = 1:numel(JointNames)

        JointName = JointNames{i};

        BodyA = Results.JNT.Joints.(JointName).BodyA;
        BodyB = Results.JNT.Joints.(JointName).BodyB;

        DifferenceX = BodyA.fX + BodyB.fX;
        DifferenceY = BodyA.fY + BodyB.fY;

        ErrorX = max(abs(DifferenceX));
        ErrorY = max(abs(DifferenceY));

        Validation.ActionReaction(i).Joint = JointName;

        Validation.ActionReaction(i).MaximumErrorX = ErrorX;
        Validation.ActionReaction(i).MaximumErrorY = ErrorY;

        Validation.ActionReaction(i).Passed = ...
            ErrorX <= Tolerance && ErrorY <= Tolerance;

        fprintf('%-15s | Fx: %.3e | Fy: %.3e | %s\n', ...
            JointName, ErrorX, ErrorY, ...
            string(Validation.ActionReaction(i).Passed));

    end

    Validation.AllActionReactionPassed = ...
        all([Validation.ActionReaction.Passed]);

    %% 5. OVERALL STRUCTURAL VALIDATION

    Validation.StructuralChecksPassed = ...
        Validation.SampleCountMatch && ...
        Validation.TimeMatch && ...
        Validation.JNTFinite && ...
        Validation.OUTFinite && ...
        Validation.AllActionReactionPassed;

    fprintf('\n====================================\n');

    if Validation.StructuralChecksPassed
        fprintf('STRUCTURAL VALIDATION PASSED\n');
    else
        fprintf('STRUCTURAL VALIDATION FAILED\n');
    end

    fprintf('====================================\n');

end
