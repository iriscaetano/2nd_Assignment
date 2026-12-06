
function [NormalizedJointMetrics, NormalizationInfo] = ...
    NormalizeJointMetrics(JointMetrics, CycleStart, CycleEnd, NPoints)
% =========================================================
% NORMALIZEJOINTMETRICS
%
% Normalizes all joint time-series metrics to a selected
% gait cycle.
%
% Expected structure:
%   JointMetrics.BodyMass
%   JointMetrics.BodyWeight
%   JointMetrics.Joints.(JointName).Time
%   JointMetrics.Joints.(JointName).Fx
%   JointMetrics.Joints.(JointName).Fy
%   JointMetrics.Joints.(JointName).FR
%   JointMetrics.Joints.(JointName).FR_BW
%
% OUTPUT:
%   NormalizedJointMetrics
%   NormalizationInfo
% =========================================================

    %% Default number of points

    if nargin < 4 || isempty(NPoints)
        NPoints = 101;
    end

    %% Identify joint structure

    if isfield(JointMetrics,'Joints')

        JointData = JointMetrics.Joints;

    else

        error(['JointMetrics does not contain a Joints field. ' ...
               'Check the structure returned by CalculateJointMetrics.']);

    end

    %% Initialize outputs

    NormalizedJointMetrics = struct();

    NormalizationInfo = struct();

    % Preserve body information
    if isfield(JointMetrics,'BodyMass')
        NormalizedJointMetrics.BodyMass = JointMetrics.BodyMass;
    end

    if isfield(JointMetrics,'BodyWeight')
        NormalizedJointMetrics.BodyWeight = JointMetrics.BodyWeight;
    end

    NormalizedJointMetrics.CycleStart = CycleStart;
    NormalizedJointMetrics.CycleEnd = CycleEnd;

    %% Get joint names

    JointNames = fieldnames(JointData);

    fprintf('\nNumber of joints detected: %d\n', ...
        numel(JointNames));

    %% Normalize each joint

    for i = 1:numel(JointNames)

        JointName = JointNames{i};

        CurrentJoint = JointData.(JointName);

        fprintf('Normalizing: %s\n',JointName);

        if ~isfield(CurrentJoint,'Time')

            warning('Joint %s has no Time field. Skipping.', ...
                JointName);

            continue;

        end

        Time = CurrentJoint.Time(:);

        NormalizedJointMetrics.Joints.(JointName) = struct();

        %% Normalize all numerical time-series variables

        VariableNames = fieldnames(CurrentJoint);

        for j = 1:numel(VariableNames)

            VariableName = VariableNames{j};

            CurrentVariable = CurrentJoint.(VariableName);

            % Preserve original time separately
            if strcmp(VariableName,'Time')
                NormalizedJointMetrics.Joints.(JointName).OriginalTime = ...
                    CurrentVariable;
                continue;
            end

            % Normalize numeric vectors with one sample per time point
            if isnumeric(CurrentVariable) && ...
                    isvector(CurrentVariable) && ...
                    numel(CurrentVariable) == numel(Time)

                [NormalizedTime, NormalizedVariable, Info] = ...
                    NormalizeGaitCycle( ...
                        Time, ...
                        CurrentVariable(:), ...
                        CycleStart, ...
                        CycleEnd, ...
                        NPoints);

                NormalizedJointMetrics.Joints.(JointName).TimePercent = ...
                    NormalizedTime;

                NormalizedJointMetrics.Joints.(JointName). ...
                    (VariableName) = NormalizedVariable;

                NormalizationInfo.(JointName) = Info;

            else

                % Preserve scalar metrics and metadata
                NormalizedJointMetrics.Joints.(JointName). ...
                    (VariableName) = CurrentVariable;

            end

        end

    end

end
