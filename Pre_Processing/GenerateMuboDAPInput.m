
function GenerateMuboDAPInput( ...
    Model, Joints, LandmarkData, CoMData, ...
    OrientationResults, DriverData, Movement, ...
    OutputFolder, AnalysisMode)

% GENERATEMUBODAPINPUT
% Generates the main MuboDAP input file for Gait or SLS.
%
% Body row:
% x y theta vx vy omega mass inertia
%
% Revolute joint row:
% i j xi_i eta_i xi_j eta_j
%
% Driver declarations:
% Type 3: body coordinate driver
% Type 4: relative angular driver
%
% Ground reaction forces:
% bodyID splineOrder fileNumber

%% 1. Configuration

NumberOfBodies = Model.NumberOfBodies;
NumberOfJoints = numel(Joints);

DriverOrder = 4;  % Cubic spline interpolation
ForceOrder = 4;

GravityX = 0;
GravityY = -9.81;

% Simulation configuration

if ~ismember(AnalysisMode, [1 2])
    error('AnalysisMode must be 1 or 2.');
end

HillModel = double(AnalysisMode == 2);

if ~isfolder(OutputFolder)
    error('Movement output folder does not exist.');
end

Time = DriverData.Time(:);

t0 = Time(1);
dt = median(diff(Time));
tend = Time(end);

%% 2. Force plate configuration

switch lower(Movement)

    case 'gait'
        ForceBodyIDs = [11 12 11];

    case 'sls'
        ForceBodyIDs = [12 11];

    otherwise
        error('Movement must be Gait or SLS.');

end

NumberOfVariableForces = numel(ForceBodyIDs);

%% 3. Body IDs

BodyNames = {Model.Bodies.Name};

BodyIDs = containers.Map( ...
    BodyNames, num2cell(1:NumberOfBodies));

TrunkID = BodyIDs('Trunk');

%% 4. Identify movement plane

PointNames = fieldnames(LandmarkData.Points);
AxisNames = fieldnames(LandmarkData.Points.(PointNames{1}));

HorizontalAxes = setdiff(AxisNames, {'Z'}, 'stable');

if numel(HorizontalAxes) ~= 1
    error('Could not identify the horizontal movement axis.');
end

HorizontalAxis = HorizontalAxes{1};
VerticalAxis = 'Z';

%% 5. Validate driver and force files

for i = 1:16

    DriverFile = fullfile(OutputFolder, ...
        sprintf('Driver_%03d.txt', i));

    if ~isfile(DriverFile)
        error('Missing driver file: %s', DriverFile);
    end

end

for i = 1:NumberOfVariableForces

    ForceFile = fullfile(OutputFolder, ...
        sprintf('VarForceAppl_%03d.txt', i));

    if ~isfile(ForceFile)
        error('Missing force file: %s', ForceFile);
    end

end

%% 6. Open input file

switch AnalysisMode

    case 1
        InputFileName = 'MuboDAP_input_DriverActuation.txt';

    case 2
        InputFileName = 'MuboDAP_input_MuscleActuation.txt';

end

InputFile = fullfile(OutputFolder, InputFileName);
fid = fopen(InputFile, 'w');

if fid == -1
    error('Could not create MuboDAP input file.');
end

%% 7. Header

% NBody NRev NTrans NRevRev NTransRev NCam NGrd NSimp
% NDriv NPts NFAppl NSprDamp NVFAppl

fprintf(fid, '%d %d 0 0 0 0 0 0 %d 0 0 0 %d\n', ...
    NumberOfBodies, NumberOfJoints, 16, ...
    NumberOfVariableForces);

%% 8. Rigid bodies

fprintf('\nExporting rigid bodies...\n');

for i = 1:NumberOfBodies

    Body = Model.Bodies(i);
    BodyName = Body.Name;

    % Initial orientation
    Theta = OrientationResults.(BodyName).ThetaUnwrapped(1);

    % Initial centre of mass
    [CoMX, CoMY] = GetBodyCoM( ...
        Body, CoMData, LandmarkData, ...
        HorizontalAxis, VerticalAxis);

    % Body mass and inertia
    [Mass, Inertia] = GetBodyProperties(Body);

    if Mass == 0
        warning('%s has zero mass.', BodyName);
    end

    if Inertia == 0
        warning('%s has zero inertia.', BodyName);
    end

    % Initial velocities are zero
    fprintf(fid, ...
        '%.10g %.10g %.10g 0 0 0 %.10g %.10g\n', ...
        CoMX, CoMY, Theta, Mass, Inertia);

    fprintf('Body %2d: %-12s\n', i, BodyName);

end

%% 9. Revolute joints

fprintf('\nExporting revolute joints...\n');

for i = 1:NumberOfJoints

    Joint = Joints(i);

    ParentID = BodyIDs(Joint.ParentBody);
    ChildID = BodyIDs(Joint.ChildBody);

    % Global joint centre
    JointX = LandmarkData.Points.(Joint.Landmark).(HorizontalAxis)(1);
    JointY = LandmarkData.Points.(Joint.Landmark).(VerticalAxis)(1);

    % Local coordinates in parent body
    [XiParent, EtaParent] = GetLocalCoordinates( ...
        Joint.ParentBody, JointX, JointY, ...
        Model, CoMData, LandmarkData, ...
        OrientationResults, HorizontalAxis, VerticalAxis);

    % Local coordinates in child body
    [XiChild, EtaChild] = GetLocalCoordinates( ...
        Joint.ChildBody, JointX, JointY, ...
        Model, CoMData, LandmarkData, ...
        OrientationResults, HorizontalAxis, VerticalAxis);

    fprintf(fid, '%d %d %.10g %.10g %.10g %.10g\n', ...
        ParentID, ChildID, ...
        XiParent, EtaParent, XiChild, EtaChild);

    fprintf('%-16s: Body %d - Body %d\n', ...
        Joint.Name, ParentID, ChildID);

end

%% 10. Driver declarations

fprintf('\nExporting driver declarations...\n');

% Trunk drivers: Type 3
% Coordinate type 1 = x
% Coordinate type 2 = y
% Coordinate type 3 = theta

TrunkCoordinateTypes = [1 2 3];

for i = 1:3

    fprintf(fid, ...
        '3 %d %d 0 0 0 0 0 %d %d\n', ...
        TrunkID, TrunkCoordinateTypes(i), ...
        DriverOrder, i);

end

% Joint drivers: Type 4
% Relative angle = theta_child - theta_parent

for i = 1:NumberOfJoints

    ParentID = BodyIDs(Joints(i).ParentBody);
    ChildID = BodyIDs(Joints(i).ChildBody);

    DriverNumber = i + 3;

    fprintf(fid, ...
        '4 %d 0 %d 0 0 0 0 %d %d\n', ...
        ParentID, ChildID, ...
        DriverOrder, DriverNumber);

end

%% 11. Variable force declarations

fprintf('\nExporting variable force declarations...\n');

for i = 1:NumberOfVariableForces

    fprintf(fid, '%d %d %d\n', ...
        ForceBodyIDs(i), ForceOrder, i);

    fprintf('Force file %03d -> Body %d\n', ...
        i, ForceBodyIDs(i));

end

%% 12. Simulation parameters

fprintf(fid, '\n%.10g %.10g\n', GravityX, GravityY);

fprintf(fid, '%d %d\n', AnalysisMode, HillModel);

fprintf(fid, '%.10g %.10g %.10g\n', t0, dt, tend);

%% 13. Close file

fclose(fid);

fprintf('\n========================================\n');
fprintf('MUBODAP INPUT GENERATED\n');
fprintf('========================================\n');
fprintf('Movement: %s\n', Movement);
fprintf('Bodies: %d\n', NumberOfBodies);
fprintf('Joints: %d\n', NumberOfJoints);
fprintf('Drivers: 16\n');
fprintf('Variable forces: %d\n', NumberOfVariableForces);
fprintf('Time step: %.5f s\n', dt);
fprintf('Duration: %.3f s\n', tend-t0);
fprintf('File: %s\n', InputFile);
fprintf('========================================\n');

end


%% LOCAL FUNCTIONS

function [x, y] = GetBodyCoM( ...
    Body, CoMData, LandmarkData, HorizontalAxis, VerticalAxis)

BodyName = Body.Name;

if isfield(CoMData.Points, BodyName)

    x = CoMData.Points.(BodyName).(HorizontalAxis)(1);
    y = CoMData.Points.(BodyName).(VerticalAxis)(1);

else

    % Geometric midpoint fallback for bodies without a defined CoM
    Proximal = Body.ProximalPoint;
    Distal = Body.DistalPoint;

    x = mean([ ...
        LandmarkData.Points.(Proximal).(HorizontalAxis)(1), ...
        LandmarkData.Points.(Distal).(HorizontalAxis)(1)]);

    y = mean([ ...
        LandmarkData.Points.(Proximal).(VerticalAxis)(1), ...
        LandmarkData.Points.(Distal).(VerticalAxis)(1)]);

end

end


function [Mass, Inertia] = GetBodyProperties(Body)

if ~isfield(Body, 'Mass') || ~isfield(Body, 'Inertia')

    error(['Body properties Mass and Inertia were not found. ' ...
        'Check CalculateSegmentInertias.m and Model.Bodies.']);

end

Mass = Body.Mass;
Inertia = Body.Inertia;

if ~isfinite(Mass) || ~isfinite(Inertia) || ...
        Mass < 0 || Inertia < 0

    error('Invalid mass or inertia for body %s.', Body.Name);

end

end


function [Xi, Eta] = GetLocalCoordinates( ...
    BodyName, PointX, PointY, Model, CoMData, ...
    LandmarkData, OrientationResults, ...
    HorizontalAxis, VerticalAxis)

BodyIndex = find(strcmp( ...
    {Model.Bodies.Name}, BodyName), 1);

Body = Model.Bodies(BodyIndex);

[CoMX, CoMY] = GetBodyCoM( ...
    Body, CoMData, LandmarkData, ...
    HorizontalAxis, VerticalAxis);

Theta = OrientationResults.(BodyName).ThetaUnwrapped(1);

% Global displacement from body CoM to joint centre
DeltaX = PointX - CoMX;
DeltaY = PointY - CoMY;

% Transform global coordinates into body-local coordinates
Xi = cos(Theta)*DeltaX + sin(Theta)*DeltaY;
Eta = -sin(Theta)*DeltaX + cos(Theta)*DeltaY;

end
