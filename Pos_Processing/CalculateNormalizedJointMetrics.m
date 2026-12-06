
function NormalizedMetrics = CalculateNormalizedJointMetrics( ...
    NormalizedJointMetrics, JointNames)

% =========================================================
% CALCULATE NORMALIZED JOINT METRICS
%
% Calculates descriptive force metrics over the normalized
% gait-cycle interval.
% =========================================================

    if nargin < 2 || isempty(JointNames)
        JointNames = {'L_Hip','L_Knee','L_Ankle'};
    end

    NormalizedMetrics = struct();

    for i = 1:numel(JointNames)

        JointName = JointNames{i};

        TimePercent = ...
            NormalizedJointMetrics.Joints.(JointName).TimePercent;

        FR = ...
            NormalizedJointMetrics.Joints.(JointName).FR;

        FR_BW = ...
            NormalizedJointMetrics.Joints.(JointName).FR_BW;

        Valid = isfinite(FR) & isfinite(FR_BW);

        if ~any(Valid)
            warning('No valid data for %s.', JointName);
            continue;
        end

        ValidFR = FR(Valid);
        ValidBW = FR_BW(Valid);
        ValidTime = TimePercent(Valid);

        [MaxForce, MaxIndex] = max(ValidFR);
        [MinForce, MinIndex] = min(ValidFR);

        NormalizedMetrics.(JointName).MaxForce_N = MaxForce;
        NormalizedMetrics.(JointName).MinForce_N = MinForce;

        NormalizedMetrics.(JointName).MaxForce_BW = ...
            max(ValidBW);

        NormalizedMetrics.(JointName).MaxForceTimePercent = ...
            ValidTime(MaxIndex);

        NormalizedMetrics.(JointName).MinForceTimePercent = ...
            ValidTime(MinIndex);

        NormalizedMetrics.(JointName).MeanForce_N = ...
            mean(ValidFR);

        NormalizedMetrics.(JointName).MeanForce_BW = ...
            mean(ValidBW);

    end

end
