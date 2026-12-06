function CalibrationFiles = ExportMuscleCalibrationInputs( ...
    Model, Joints, LandmarkData, CoMData, ...
    OrientationResults, OutputFolder)

% Exports the subject-specific body tags and static-pose input used by
% MuboDAP's muscle calibration.

if ~isfolder(OutputFolder)
    error('Movement output folder does not exist: %s', OutputFolder);
end

if Model.NumberOfBodies ~= 14
    error('Muscle calibration requires the 14-body MuboDAP model.');
end

BodyTags = containers.Map( ...
    {'Head', 'Trunk', 'L_UpperArm', 'R_UpperArm', ...
     'L_Forearm', 'R_Forearm', 'L_Thigh', 'R_Thigh', ...
     'L_Leg', 'R_Leg', 'L_Foot', 'R_Foot', 'L_Toes', 'R_Toes'}, ...
    {'Head', 'Torso', 'LArm', 'RArm', ...
     'LFor', 'RFor', 'LThi', 'RThi', ...
     'LLeg', 'RLeg', 'LFoo', 'RFoo', 'LToe', 'RToe'});

BodyTagsFile = fullfile(OutputFolder, 'BodyTags.txt');
fid = fopen(BodyTagsFile, 'w');

if fid == -1
    error('Could not create BodyTags file: %s', BodyTagsFile);
end

for i = 1:Model.NumberOfBodies
    Body = Model.Bodies(i);

    if ~isKey(BodyTags, Body.Name)
        fclose(fid);
        error('No MuboDAP body tag is defined for %s.', Body.Name);
    end

    if ~isfield(Body, 'ID') || ~isfield(Body, 'Length') || ...
            ~isfinite(Body.ID) || ~isfinite(Body.Length) || ...
            Body.Length <= 0
        fclose(fid);
        error('Invalid ID or length for body %s.', Body.Name);
    end

    fprintf(fid, '%s %d %.10g\n', ...
        BodyTags(Body.Name), Body.ID, Body.Length);
end

fclose(fid);

StaticDataFolder = fullfile(OutputFolder, 'StaticData');

if ~isfolder(StaticDataFolder)
    mkdir(StaticDataFolder);
end

StaticInputFile = fullfile( ...
    StaticDataFolder, 'MuboDAP_input_StaticCalibration.txt');

fid = fopen(StaticInputFile, 'w');

if fid == -1
    error('Could not create static calibration input: %s', StaticInputFile);
end

NumberOfDrivers = Model.NumberOfBodies + 2;

% NBody NRev NTrans NRevRev NTransRev NCam NGround NSimple
% NDriver NPoints NForce NSprDamper NVariableForces
fprintf(fid, '%d %d 0 0 0 0 0 0 %d 0 0 0 0\n', ...
    Model.NumberOfBodies, numel(Joints), NumberOfDrivers);

HorizontalAxis = OrientationResults.HorizontalAxis;
VerticalAxis = OrientationResults.VerticalAxis;

for i = 1:Model.NumberOfBodies
    Body = Model.Bodies(i);
    BodyName = Body.Name;

    [CoMX, CoMY] = GetBodyCoM( ...
        Body, CoMData, LandmarkData, ...
        HorizontalAxis, VerticalAxis);

    Theta = OrientationResults.(BodyName).ThetaUnwrapped(1);
    [Mass, Inertia] = GetBodyProperties(Body);

    if any(~isfinite([CoMX, CoMY, Theta]))
        fclose(fid);
        error('Non-finite static pose data for body %s.', BodyName);
    end

    fprintf(fid, '%.10g %.10g %.10g 0 0 0 %.10g %.10g\n', ...
        CoMX, CoMY, Theta, Mass, Inertia);
end

BodyNames = {Model.Bodies.Name};
BodyIDs = containers.Map(BodyNames, ...
    num2cell([Model.Bodies.ID]));

for i = 1:numel(Joints)
    Joint = Joints(i);

    ParentID = BodyIDs(Joint.ParentBody);
    ChildID = BodyIDs(Joint.ChildBody);

    JointX = LandmarkData.Points.(Joint.Landmark).(HorizontalAxis)(1);
    JointY = LandmarkData.Points.(Joint.Landmark).(VerticalAxis)(1);

    [XiParent, EtaParent] = GetLocalCoordinates( ...
        Joint.ParentBody, JointX, JointY, ...
        Model, CoMData, LandmarkData, ...
        OrientationResults, HorizontalAxis, VerticalAxis);

    [XiChild, EtaChild] = GetLocalCoordinates( ...
        Joint.ChildBody, JointX, JointY, ...
        Model, CoMData, LandmarkData, ...
        OrientationResults, HorizontalAxis, VerticalAxis);

    fprintf(fid, '%d %d %.10g %.10g %.10g %.10g\n', ...
        ParentID, ChildID, ...
        XiParent, EtaParent, XiChild, EtaChild);
end

% Lock the trunk's three coordinates and each other body's orientation
% so MuboDAP can solve a consistent static pose for calibration.
TrunkID = BodyIDs('Trunk');
for CoordinateType = 1:3
    if CoordinateType == 1
        CoordinateValue = GetBodyCoM( ...
            Model.Bodies(TrunkID), CoMData, LandmarkData, ...
            HorizontalAxis, VerticalAxis);
        CoordinateValue = CoordinateValue(1);
    elseif CoordinateType == 2
        [~, CoordinateValue] = GetBodyCoM( ...
            Model.Bodies(TrunkID), CoMData, LandmarkData, ...
            HorizontalAxis, VerticalAxis);
    else
        CoordinateValue = ...
            OrientationResults.Trunk.ThetaUnwrapped(1);
    end

    fprintf(fid, '1 %d %d 0 %.10g 0 0\n', ...
        TrunkID, CoordinateType, CoordinateValue);
end

for i = 1:Model.NumberOfBodies
    Body = Model.Bodies(i);

    if Body.ID == TrunkID
        continue;
    end

    Theta = OrientationResults.(Body.Name).ThetaUnwrapped(1);
    ParentID = 0;
    if isKey(BodyIDs, Body.Parent)
        ParentID = BodyIDs(Body.Parent);
    end

    % Type-1 drivers lock body i's coordinate; MuboDAP uses j here only
    % to identify the parent-child drivers associated with muscle action.
    fprintf(fid, '1 %d 3 %d %.10g 0 0\n', ...
        Body.ID, ParentID, Theta);
end

fprintf(fid, '0 -9.81\n');
fprintf(fid, '1 0\n');
fprintf(fid, '0 0.01 0.04\n');

fclose(fid);

CalibrationFiles.BodyTags = BodyTagsFile;
CalibrationFiles.StaticInput = StaticInputFile;

fprintf('\nMUBODAP MUSCLE CALIBRATION INPUTS EXPORTED\n');
fprintf('Body tags: %s\n', BodyTagsFile);
fprintf('Static input: %s\n', StaticInputFile);

end


function [x, y] = GetBodyCoM( ...
    Body, CoMData, LandmarkData, HorizontalAxis, VerticalAxis)

BodyName = Body.Name;

if isfield(CoMData.Points, BodyName)
    x = CoMData.Points.(BodyName).(HorizontalAxis)(1);
    y = CoMData.Points.(BodyName).(VerticalAxis)(1);
else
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
    error('Mass or inertia is missing for body %s.', Body.Name);
end

Mass = Body.Mass;
Inertia = Body.Inertia;

if ~isfinite(Mass) || ~isfinite(Inertia) || Mass < 0 || Inertia < 0
    error('Invalid mass or inertia for body %s.', Body.Name);
end

end


function [Xi, Eta] = GetLocalCoordinates( ...
    BodyName, PointX, PointY, Model, CoMData, ...
    LandmarkData, OrientationResults, ...
    HorizontalAxis, VerticalAxis)

BodyIndex = find(strcmp({Model.Bodies.Name}, BodyName), 1);

if isempty(BodyIndex)
    error('Body %s was not found in the model.', BodyName);
end

Body = Model.Bodies(BodyIndex);

[CoMX, CoMY] = GetBodyCoM( ...
    Body, CoMData, LandmarkData, HorizontalAxis, VerticalAxis);

Theta = OrientationResults.(BodyName).ThetaUnwrapped(1);

DeltaX = PointX - CoMX;
DeltaY = PointY - CoMY;

Xi = cos(Theta)*DeltaX + sin(Theta)*DeltaY;
Eta = -sin(Theta)*DeltaX + cos(Theta)*DeltaY;

end
