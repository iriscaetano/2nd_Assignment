
function JointMetrics = CalculateJointMetrics(Results, BodyMass)
% CALCULATEJOINTMETRICS
% Calculates descriptive force metrics for anatomical joints.
%
% Uses BodyA as a consistent reaction-force convention.
% Does not combine reactions from BodyA and BodyB.
%
% Assumes force units are Newtons for BW normalization.
% This assumption must be confirmed from MuboDAP documentation.

    if nargin < 2
        error('BodyMass must be provided in kg.');
    end

    g = 9.81;
    BodyWeight = BodyMass * g;

    JointNames = fieldnames(Results.JNT.Joints);

    JointMetrics = struct();

    JointMetrics.BodyMass = BodyMass;
    JointMetrics.BodyWeight = BodyWeight;

    for i = 1:numel(JointNames)

        JointName = JointNames{i};

        Joint = Results.JNT.Joints.(JointName);

        % Consistent reaction convention: BodyA
        Fx = Joint.BodyA.fX;
        Fy = Joint.BodyA.fY;

        % Resultant force
        FR = sqrt(Fx.^2 + Fy.^2);

        % Store time series
        JointMetrics.Joints.(JointName).Time = Results.JNT.Time;

        JointMetrics.Joints.(JointName).Fx = Fx;
        JointMetrics.Joints.(JointName).Fy = Fy;
        JointMetrics.Joints.(JointName).FR = FR;

        JointMetrics.Joints.(JointName).FR_BW = ...
            FR / BodyWeight;

        % Descriptive statistics
        JointMetrics.Joints.(JointName).FxMin = min(Fx);
        JointMetrics.Joints.(JointName).FxMax = max(Fx);

        JointMetrics.Joints.(JointName).FyMin = min(Fy);
        JointMetrics.Joints.(JointName).FyMax = max(Fy);

        [MaxFR, MaxIndex] = max(FR);

        JointMetrics.Joints.(JointName).FRMax = MaxFR;

        JointMetrics.Joints.(JointName).FRMax_BW = ...
            MaxFR / BodyWeight;

        JointMetrics.Joints.(JointName).FRMaxTime = ...
            Results.JNT.Time(MaxIndex);

    end

    fprintf('\n====================================\n');
    fprintf('JOINT FORCE METRICS CALCULATED\n');
    fprintf('====================================\n');

    fprintf('Body mass: %.2f kg\n', BodyMass);
    fprintf('Body weight: %.2f N\n', BodyWeight);
    fprintf('Joints analyzed: %d\n', numel(JointNames));

end
