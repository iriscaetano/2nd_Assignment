
function Results = ImportMuboDAPResults(JNTFile, OUTFile)
% IMPORTMUBODAPRESULTS
% Imports MuboDAP JNT and OUT output files.
%
% JNT:
%   Time + joint reactions + driver reactions
%
% OUT:
%   Time + position, velocity and acceleration of 14 bodies

    %% INITIALIZATION

    ColumnMap = GetMuboDAPColumnMap();

    ExpectedJNTColumns = ColumnMap.ExpectedJNTColumns;
    ExpectedOUTColumns = 127;

    %% IMPORT JNT FILE

    fprintf('\n====================================\n');
    fprintf('IMPORTING JNT FILE\n');
    fprintf('====================================\n');

    [JNT, JNTLineNumbers] = ...
        ReadMuboDAPNumericFile(JNTFile, ExpectedJNTColumns);

    Results.JNT.Raw = JNT;

    Results.JNT.Time = JNT(:,1);

    Results.JNT.SourceLines = JNTLineNumbers;

    %% EXTRACT ANATOMICAL JOINT REACTIONS

    fprintf('\nExtracting anatomical joint reactions...\n');

    for i = 1:numel(ColumnMap.Joints)

        Joint = ColumnMap.Joints(i);

        JointField = Joint.Name;

        ColumnsA = Joint.BodyAColumns;
        ColumnsB = Joint.BodyBColumns;

        BodyAField = sprintf('Body%03d', Joint.BodyA);
        BodyBField = sprintf('Body%03d', Joint.BodyB);

        % First body
        Results.JNT.Joints.(JointField).BodyA.Name = BodyAField;

        Results.JNT.Joints.(JointField).BodyA.fX = ...
            JNT(:,ColumnsA(1));

        Results.JNT.Joints.(JointField).BodyA.fY = ...
            JNT(:,ColumnsA(2));

        Results.JNT.Joints.(JointField).BodyA.Mom = ...
            JNT(:,ColumnsA(3));

        % Second body
        Results.JNT.Joints.(JointField).BodyB.Name = BodyBField;

        Results.JNT.Joints.(JointField).BodyB.fX = ...
            JNT(:,ColumnsB(1));

        Results.JNT.Joints.(JointField).BodyB.fY = ...
            JNT(:,ColumnsB(2));

        Results.JNT.Joints.(JointField).BodyB.Mom = ...
            JNT(:,ColumnsB(3));

    end

    %% EXTRACT DRIVER REACTIONS

    fprintf('Extracting driver reactions...\n');

    for i = 1:numel(ColumnMap.Drivers)

        Driver = ColumnMap.Drivers(i);

        DriverField = Driver.Name;

        ColumnsA = Driver.BodyAColumns;

        BodyAField = sprintf('Body%03d', Driver.BodyA);

        % First body
        Results.JNT.Drivers.(DriverField).BodyA.Name = BodyAField;

        Results.JNT.Drivers.(DriverField).BodyA.fX = ...
            JNT(:,ColumnsA(1));

        Results.JNT.Drivers.(DriverField).BodyA.fY = ...
            JNT(:,ColumnsA(2));

        Results.JNT.Drivers.(DriverField).BodyA.Mom = ...
            JNT(:,ColumnsA(3));

        % Second body, if present
        if ~isempty(Driver.BodyBColumns)

            ColumnsB = Driver.BodyBColumns;

            BodyBField = sprintf('Body%03d', Driver.BodyB);

            Results.JNT.Drivers.(DriverField).BodyB.Name = BodyBField;

            Results.JNT.Drivers.(DriverField).BodyB.fX = ...
                JNT(:,ColumnsB(1));

            Results.JNT.Drivers.(DriverField).BodyB.fY = ...
                JNT(:,ColumnsB(2));

            Results.JNT.Drivers.(DriverField).BodyB.Mom = ...
                JNT(:,ColumnsB(3));

        end
    end

    %% IMPORT OUT FILE

    fprintf('\n====================================\n');
    fprintf('IMPORTING OUT FILE\n');
    fprintf('====================================\n');

    [OUT, OUTLineNumbers] = ...
        ReadMuboDAPNumericFile(OUTFile, ExpectedOUTColumns);

    Results.OUT.Raw = OUT;

    Results.OUT.Time = OUT(:,1);

    Results.OUT.SourceLines = OUTLineNumbers;

    %% EXTRACT BODY DATA

    BodyNames = {
        'Head'
        'Trunk'
        'L_UpperArm'
        'R_UpperArm'
        'L_Forearm'
        'R_Forearm'
        'L_Thigh'
        'R_Thigh'
        'L_Leg'
        'R_Leg'
        'L_Foot'
        'R_Foot'
        'L_Toes'
        'R_Toes'
    };

    VariableNames = {
        'X'
        'Y'
        'Theta'
        'Xd'
        'Yd'
        'Thetad'
        'Xdd'
        'Ydd'
        'Thetadd'
    };

    fprintf('\nExtracting body kinematics...\n');

    for i = 1:numel(BodyNames)

        BodyField = BodyNames{i};

        FirstColumn = 2 + (i-1)*9;

        Columns = FirstColumn:(FirstColumn+8);

        for j = 1:numel(VariableNames)

            VariableField = VariableNames{j};

            Results.OUT.Bodies.(BodyField).(VariableField) = ...
                OUT(:,Columns(j));

        end
    end

    %% METADATA

    Results.Metadata.JNTFile = JNTFile;
    Results.Metadata.OUTFile = OUTFile;

    Results.Metadata.NumberOfSamples = size(JNT,1);

    Results.Metadata.NumberOfJoints = ...
        ColumnMap.NumberOfAnatomicalJoints;

    Results.Metadata.NumberOfDrivers = ...
        ColumnMap.NumberOfDrivers;

    Results.Metadata.NumberOfBodies = numel(BodyNames);

    %% TIME VALIDATION

    if size(JNT,1) ~= size(OUT,1)

        warning(['JNT and OUT files have different numbers of ' ...
                 'samples: JNT = %d, OUT = %d.'], ...
                 size(JNT,1), size(OUT,1));

    elseif any(abs(Results.JNT.Time - Results.OUT.Time) > 1e-8)

        warning('JNT and OUT time vectors do not match.');

    else

        fprintf('\nJNT and OUT time vectors match.\n');

    end

    %% SUMMARY

    fprintf('\n====================================\n');
    fprintf('IMPORT COMPLETED\n');
    fprintf('====================================\n');

    fprintf('JNT samples: %d\n', size(JNT,1));
    fprintf('OUT samples: %d\n', size(OUT,1));

    fprintf('Anatomical joints: %d\n', ...
        ColumnMap.NumberOfAnatomicalJoints);

    fprintf('Drivers: %d\n', ...
        ColumnMap.NumberOfDrivers);

    fprintf('Bodies: %d\n', numel(BodyNames));

end
