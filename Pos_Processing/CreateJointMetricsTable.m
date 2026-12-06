
function MetricsTable = CreateJointMetricsTable(JointMetrics)
% CREATEJOINTMETRICSTABLE
% Creates a summary table with force metrics for all anatomical joints.

    JointNames = fieldnames(JointMetrics.Joints);

    NumberOfJoints = numel(JointNames);

    FxMin = zeros(NumberOfJoints,1);
    FxMax = zeros(NumberOfJoints,1);

    FyMin = zeros(NumberOfJoints,1);
    FyMax = zeros(NumberOfJoints,1);

    FRMax = zeros(NumberOfJoints,1);
    FRMax_BW = zeros(NumberOfJoints,1);

    FRMaxTime = zeros(NumberOfJoints,1);

    for i = 1:NumberOfJoints

        Joint = JointMetrics.Joints.(JointNames{i});

        FxMin(i) = Joint.FxMin;
        FxMax(i) = Joint.FxMax;

        FyMin(i) = Joint.FyMin;
        FyMax(i) = Joint.FyMax;

        FRMax(i) = Joint.FRMax;
        FRMax_BW(i) = Joint.FRMax_BW;

        FRMaxTime(i) = Joint.FRMaxTime;

    end

    MetricsTable = table( ...
        JointNames, ...
        FxMin, FxMax, ...
        FyMin, FyMax, ...
        FRMax, ...
        FRMax_BW, ...
        FRMaxTime, ...
        'VariableNames', { ...
        'Joint', ...
        'FxMin_N','FxMax_N', ...
        'FyMin_N','FyMax_N', ...
        'FRMax_N', ...
        'FRMax_BW', ...
        'FRMaxTime_s'});

end
