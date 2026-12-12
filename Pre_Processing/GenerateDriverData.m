
function DriverData = GenerateDriverData( ...
    CoMData, OrientationResults, Joints)

% GENERATEDRIVERDATA
% Generates 16 kinematic drivers for one movement:
%   - 3 trunk drivers: X, Z and Theta
%   - 13 joint rotational drivers
%
% Coordinate convention:
%   Gait: X-Z
%   SLS: -Y-Z
%
% For consistency, the horizontal SLS coordinate (-Y)
% is stored as X in the generated driver data.

%% 1. Validate input data

if ~isstruct(CoMData) || ...
        ~isfield(CoMData, 'Time') || ...
        ~isfield(CoMData, 'Points')

    error('CoMData must contain Time and Points.');

end

if ~isstruct(OrientationResults) || isempty(Joints)

    error('Invalid orientation results or joint definitions.');

end

Time = CoMData.Time(:);

NumberOfFrames = numel(Time);

if NumberOfFrames < 2

    error('At least two time samples are required.');

end

if any(diff(Time) <= 0)

    error('Time must be strictly increasing.');

end

%% 2. Initialize driver structure

DriverData = struct();

DriverData.Time = Time;

%% 3. Trunk translational drivers

if ~isfield(CoMData.Points, 'Trunk')

    error('Trunk CoM data is missing.');

end

TrunkPoints = CoMData.Points.Trunk;

% Identify horizontal coordinate
if isfield(TrunkPoints, 'X')

    TrunkHorizontal = TrunkPoints.X(:);

elseif isfield(TrunkPoints, 'Y')

    % SLS: convert horizontal Y coordinate into X
    TrunkHorizontal = TrunkPoints.Y(:);

else

    error('Trunk CoM must contain X or Y coordinates.');

end

% Vertical coordinate
if ~isfield(TrunkPoints, 'Z')

    error('Trunk CoM must contain Z coordinate.');

end

TrunkVertical = TrunkPoints.Z(:);

% Check dimensions
if numel(TrunkHorizontal) ~= NumberOfFrames || ...
   numel(TrunkVertical) ~= NumberOfFrames

    error('Trunk CoM coordinates have incorrect dimensions.');

end

% Store horizontal driver as X
DriverData.Trunk.X.Time = Time;
DriverData.Trunk.X.Values = TrunkHorizontal;
DriverData.Trunk.X.Unit = 'm';

% Store vertical driver as Z
DriverData.Trunk.Z.Time = Time;
DriverData.Trunk.Z.Values = TrunkVertical;
DriverData.Trunk.Z.Unit = 'm';

%% 4. Trunk rotational driver

if ~isfield(OrientationResults, 'Trunk') || ...
   ~isfield(OrientationResults.Trunk, 'ThetaUnwrapped')

    error('Trunk orientation data is missing.');

end

ThetaTrunk = OrientationResults.Trunk.ThetaUnwrapped(:);

if numel(ThetaTrunk) ~= NumberOfFrames

    error('Trunk orientation has incorrect dimensions.');

end

DriverData.Trunk.Theta.Time = Time;
DriverData.Trunk.Theta.Values = ThetaTrunk;
DriverData.Trunk.Theta.Unit = 'rad';

%% 5. Joint rotational drivers

for i = 1:numel(Joints)

    JointName = Joints(i).Name;

    ParentBody = Joints(i).ParentBody;
    ChildBody = Joints(i).ChildBody;

    % Check parent and child orientation data
    if ~isfield(OrientationResults, ParentBody)

        error('Missing orientation data for %s.', ParentBody);

    end

    if ~isfield(OrientationResults, ChildBody)

        error('Missing orientation data for %s.', ChildBody);

    end

    if ~isfield(OrientationResults.(ParentBody), 'ThetaUnwrapped') || ...
       ~isfield(OrientationResults.(ChildBody), 'ThetaUnwrapped')

        error('ThetaUnwrapped missing for joint %s.', JointName);

    end

    ThetaParent = ...
        OrientationResults.(ParentBody).ThetaUnwrapped(:);

    ThetaChild = ...
        OrientationResults.(ChildBody).ThetaUnwrapped(:);

    % Check dimensions
    if numel(ThetaParent) ~= NumberOfFrames || ...
       numel(ThetaChild) ~= NumberOfFrames

        error('Orientation dimensions do not match for %s.', JointName);

    end

    % Relative angular orientation
    RelativeAngle = unwrap(ThetaChild - ThetaParent);

    % Store joint driver
    DriverData.Joints.(JointName).Time = Time;

    DriverData.Joints.(JointName).Values = RelativeAngle;

    DriverData.Joints.(JointName).Unit = 'rad';

    DriverData.Joints.(JointName).ParentBody = ParentBody;

    DriverData.Joints.(JointName).ChildBody = ChildBody;

end

%% 6. Driver information

DriverData.NumberOfTrunkDrivers = 3;

DriverData.NumberOfJointDrivers = numel(Joints);

DriverData.TotalNumberOfDrivers = ...
    DriverData.NumberOfTrunkDrivers + ...
    DriverData.NumberOfJointDrivers;

%% 7. Validation summary

fprintf('\n========== DRIVER DATA GENERATED ==========\n');

fprintf('Number of frames: %d\n', NumberOfFrames);

fprintf('Movement duration: %.3f s\n', ...
    Time(end) - Time(1));

fprintf('Trunk drivers: %d\n', ...
    DriverData.NumberOfTrunkDrivers);

fprintf('Joint drivers: %d\n', ...
    DriverData.NumberOfJointDrivers);

fprintf('Total drivers: %d\n', ...
    DriverData.TotalNumberOfDrivers);

fprintf('\nTrunk drivers:\n');

fprintf('  X (horizontal)\n');
fprintf('  Z (vertical)\n');
fprintf('  Theta (rotation)\n');

fprintf('\nJoint drivers:\n');

for i = 1:numel(Joints)

    fprintf('  %s\n', Joints(i).Name);

end

fprintf('===========================================\n');

end
