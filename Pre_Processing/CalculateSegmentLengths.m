
function [Model, LengthResults] = CalculateSegmentLengths( ...
    LandmarkData, Model)

%% 1. Initialize results

NumberOfBodies = Model.NumberOfBodies;

LengthResults = struct();

if NumberOfBodies ~= 14

    error('Expected 14 rigid bodies, but received %d.', ...
        NumberOfBodies);

end

if ~isfield(LandmarkData, 'Points') || ...
   ~isfield(LandmarkData, 'Time')

    error('LandmarkData must contain Points and Time.');

end

NumberOfFrames = numel(LandmarkData.Time);

%% 2. Identify coordinate axes

PointNames = fieldnames(LandmarkData.Points);

if isempty(PointNames)

    error('No anatomical landmarks available.');

end

FirstPoint = PointNames{1};

AxisNames = fieldnames(LandmarkData.Points.(FirstPoint));

% Use only spatial coordinates
AxisNames = intersect(AxisNames, {'X','Y','Z'}, 'stable');

if numel(AxisNames) ~= 2

    error('Expected exactly two spatial coordinate axes.');

end

%% 3. Calculate segment lengths

for i = 1:NumberOfBodies

    BodyName = Model.Bodies(i).Name;

    ProximalPoint = Model.Bodies(i).ProximalPoint;

    DistalPoint = Model.Bodies(i).DistalPoint;

    %% Check anatomical landmarks exist

    if ~isfield(LandmarkData.Points, ProximalPoint)

        error('Proximal landmark %s missing for %s.', ...
            ProximalPoint, BodyName);

    end

    if ~isfield(LandmarkData.Points, DistalPoint)

        error('Distal landmark %s missing for %s.', ...
            DistalPoint, BodyName);

    end

    %% Obtain coordinates

    ProximalCoordinates = zeros(NumberOfFrames, 2);

    DistalCoordinates = zeros(NumberOfFrames, 2);

    for j = 1:numel(AxisNames)

        AxisName = AxisNames{j};

        if ~isfield(LandmarkData.Points.(ProximalPoint), AxisName) || ...
           ~isfield(LandmarkData.Points.(DistalPoint), AxisName)

            error('Missing %s coordinate for body %s.', ...
                AxisName, BodyName);

        end

        ProximalCoordinates(:,j) = ...
            LandmarkData.Points.(ProximalPoint).(AxisName)(:);

        DistalCoordinates(:,j) = ...
            LandmarkData.Points.(DistalPoint).(AxisName)(:);

    end

    %% Verify dimensions

    if size(ProximalCoordinates,1) ~= NumberOfFrames || ...
       size(DistalCoordinates,1) ~= NumberOfFrames

        error('Inconsistent number of frames for %s.', BodyName);

    end

    %% Calculate length at every frame

    Differences = DistalCoordinates - ProximalCoordinates;

    LengthPerFrame = sqrt(sum(Differences.^2, 2));

    %% Select valid measurements

    ValidLengths = LengthPerFrame( ...
        isfinite(LengthPerFrame) & LengthPerFrame > 0);

    if isempty(ValidLengths)

        error('No valid segment length measurements for %s.', ...
            BodyName);

    end

    %% Calculate mean length

    MeanLength = mean(ValidLengths);

    StandardDeviation = std(ValidLengths);

    %% Store results in model

    Model.Bodies(i).Length = MeanLength;

    LengthResults.(BodyName).ProximalPoint = ProximalPoint;

    LengthResults.(BodyName).DistalPoint = DistalPoint;

    LengthResults.(BodyName).LengthPerFrame = LengthPerFrame;

    LengthResults.(BodyName).MeanLength = MeanLength;

    LengthResults.(BodyName).StandardDeviation = ...
        StandardDeviation;

    LengthResults.(BodyName).NumberOfValidFrames = ...
        numel(ValidLengths);

end

%% 4. Display results

fprintf('\n==========================================\n');
fprintf('AVERAGE SEGMENT LENGTHS\n');
fprintf('==========================================\n');

for i = 1:NumberOfBodies

    BodyName = Model.Bodies(i).Name;

    fprintf('%-12s : %.4f m\n', ...
        BodyName, Model.Bodies(i).Length);

end

fprintf('==========================================\n');

%% 5. Validate ankle connections

fprintf('\nANKLE CONNECTION VALIDATION\n');

for Side = {'L','R'}

    LegName = [Side{1} '_Leg'];

    FootName = [Side{1} '_Foot'];

    LegDistal = Model.Bodies( ...
        strcmp({Model.Bodies.Name}, LegName)).DistalPoint;

    FootProximal = Model.Bodies( ...
        strcmp({Model.Bodies.Name}, FootName)).ProximalPoint;

    if ~strcmp(LegDistal, FootProximal)

        error('%s Leg and Foot do not share the same joint point.', ...
            Side{1});

    end

    fprintf('%s: Leg and Foot connected at %s.\n', ...
        Side{1}, LegDistal);

end

fprintf('\nSegment lengths calculated successfully.\n');

end
