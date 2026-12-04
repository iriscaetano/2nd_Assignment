
function [Model, OrientationResults] = CalculateSegmentOrientations(LandmarkData, Model)
    %% 1. Initialize

    NumberOfBodies = Model.NumberOfBodies;

    OrientationResults = struct();

    %% 2. Identify coordinate axes

    FirstPoint = fieldnames(LandmarkData.Points);
    FirstPoint = FirstPoint{1};

    AxisNames = fieldnames(LandmarkData.Points.(FirstPoint));

    % Identify horizontal and vertical axes

    VerticalAxis = 'Z';

    HorizontalAxes = setdiff(AxisNames, {VerticalAxis}, 'stable');

    if numel(HorizontalAxes) ~= 1 || ...
            ~ismember(VerticalAxis, AxisNames)

        error('Expected one horizontal axis and one vertical axis.');

    end

    HorizontalAxis = HorizontalAxes{1};

    %% 3. Calculate orientation of each body

    for i = 1:NumberOfBodies

        BodyName = Model.Bodies(i).Name;

        ProximalPoint = Model.Bodies(i).ProximalPoint;
        DistalPoint = Model.Bodies(i).DistalPoint;

        % Obtain coordinates

        xProx = LandmarkData.Points.(ProximalPoint).(HorizontalAxis);
        zProx = LandmarkData.Points.(ProximalPoint).(VerticalAxis);

        xDist = LandmarkData.Points.(DistalPoint).(HorizontalAxis);
        zDist = LandmarkData.Points.(DistalPoint).(VerticalAxis);

        % Calculate orientation

        DeltaX = xDist(:) - xProx(:);
        DeltaZ = zDist(:) - zProx(:);

        Theta = atan2(DeltaZ, DeltaX);

        % Unwrap angles to avoid discontinuities at +/- pi

        ThetaUnwrapped = unwrap(Theta);

        % Store results

        OrientationResults.(BodyName).Theta = Theta;

        OrientationResults.(BodyName).ThetaUnwrapped = ...
            ThetaUnwrapped;

        OrientationResults.(BodyName).ThetaDegrees = ...
            rad2deg(Theta);

        OrientationResults.(BodyName).ThetaUnwrappedDegrees = ...
            rad2deg(ThetaUnwrapped);

    end

    %% 4. Store coordinate convention

    OrientationResults.HorizontalAxis = HorizontalAxis;
    OrientationResults.VerticalAxis = VerticalAxis;

    fprintf('\n------------------------------------------\n');
    fprintf('SEGMENT ORIENTATIONS CALCULATED\n');
    fprintf('------------------------------------------\n');

    fprintf('Horizontal axis: %s\n', HorizontalAxis);
    fprintf('Vertical axis: %s\n', VerticalAxis);

    fprintf('Number of bodies: %d\n', NumberOfBodies);

end
