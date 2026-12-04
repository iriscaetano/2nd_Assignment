
function [NormalizedOrientationResults, HorizontalDirection] = ...
    NormalizeSegmentOrientations(OrientationResults, LandmarkData)

% Normalize segment orientations so that:
% Positive horizontal direction = anterior
% Positive vertical direction = superior

NormalizedOrientationResults = OrientationResults;

HorizontalAxis = OrientationResults.HorizontalAxis;

% Determine anterior direction using the feet
LeftDifference = mean( ...
    LandmarkData.Points.L_Toe_II.(HorizontalAxis) - ...
    LandmarkData.Points.L_Heel.(HorizontalAxis), ...
    'omitnan');

RightDifference = mean( ...
    LandmarkData.Points.R_Toe_II.(HorizontalAxis) - ...
    LandmarkData.Points.R_Heel.(HorizontalAxis), ...
    'omitnan');

MeanDifference = mean([LeftDifference, RightDifference], 'omitnan');

if abs(MeanDifference) < 1e-6
    error('Could not determine the anterior direction.');
end

HorizontalDirection = sign(MeanDifference);

% Identify segment names
Fields = fieldnames(OrientationResults);

ExcludedFields = {'HorizontalAxis', 'VerticalAxis'};

SegmentNames = setdiff(Fields, ExcludedFields, 'stable');

% Normalize all segment orientations
for i = 1:numel(SegmentNames)

    SegmentName = SegmentNames{i};

    Theta = OrientationResults.(SegmentName).Theta;

    % Altered so as to not reflect--> it was causing an error in MuboDAP
    ThetaNormalized = Theta;

    % Recalculate continuous orientations
    ThetaUnwrapped = unwrap(ThetaNormalized);

    NormalizedOrientationResults.(SegmentName).Theta = ...
        ThetaNormalized;

    NormalizedOrientationResults.(SegmentName).ThetaUnwrapped = ...
        ThetaUnwrapped;

    NormalizedOrientationResults.(SegmentName).ThetaDegrees = ...
        rad2deg(ThetaNormalized);

    NormalizedOrientationResults.(SegmentName).ThetaUnwrappedDegrees = ...
        rad2deg(ThetaUnwrapped);

end

fprintf('\nORIENTATION NORMALIZATION\n');

if HorizontalDirection > 0
    fprintf('Horizontal direction already anterior-positive.\n');
else
    fprintf('Horizontal direction stayed as it was so as to not interfere with MuboDAP.\n');
end

end
