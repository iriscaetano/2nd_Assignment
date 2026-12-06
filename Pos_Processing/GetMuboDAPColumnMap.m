
function ColumnMap = GetMuboDAPColumnMap()
% GETMUBODAPCOLUMNMAP
% Defines the correspondence between MuboDAP output columns,
% anatomical joints, drivers and bodies.
%
% JNT file structure:
%   Column 1: Time
%   Columns 2-79: 13 anatomical joints, 2 bodies each
%   Columns 80-88: 3 trunk drivers, 1 body each
%   Columns 89-166: 13 anatomical drivers, 2 bodies each
%
% Each block contains:
%   fX, fY, Mom

    %% ANATOMICAL JOINTS

    JointNames = {
        'Cervical'
        'L_Shoulder'
        'R_Shoulder'
        'L_Elbow'
        'R_Elbow'
        'L_Hip'
        'R_Hip'
        'L_Knee'
        'R_Knee'
        'L_Ankle'
        'R_Ankle'
        'L_Metatarsal'
        'R_Metatarsal'
    };

    % Body order obtained from the JNT file header
    BodyA = [2 2 2 3 4 2 2 7 8 9 10 11 12];
    BodyB = [1 3 4 5 6 7 8 9 10 11 12 13 14];

    ColumnMap.Joints = struct([]);

    for i = 1:numel(JointNames)

        BlockA = 2*(i-1) + 1;
        BlockB = BlockA + 1;

        ColumnA = 2 + (BlockA-1)*3;
        ColumnB = 2 + (BlockB-1)*3;

        ColumnMap.Joints(i).Name = JointNames{i};

        ColumnMap.Joints(i).BodyA = BodyA(i);
        ColumnMap.Joints(i).BodyB = BodyB(i);

        ColumnMap.Joints(i).BodyAColumns = ...
            ColumnA:(ColumnA+2);

        ColumnMap.Joints(i).BodyBColumns = ...
            ColumnB:(ColumnB+2);
    end

    %% DRIVERS

    DriverNames = {
        'Trunk_X'
        'Trunk_Z'
        'Trunk_Theta'
        'Cervical'
        'L_Shoulder'
        'R_Shoulder'
        'L_Elbow'
        'R_Elbow'
        'L_Hip'
        'R_Hip'
        'L_Knee'
        'R_Knee'
        'L_Ankle'
        'R_Ankle'
        'L_Metatarsal'
        'R_Metatarsal'
    };

    % Body order obtained from the JNT file header
    DriverBodyA = [2 2 2 1 3 4 5 6 7 8 9 10 11 12 13 14];

    DriverBodyB = [NaN NaN NaN 2 2 2 3 4 2 2 7 8 9 10 11 12];

    ColumnMap.Drivers = struct([]);

    for i = 1:numel(DriverNames)

        ColumnMap.Drivers(i).Name = DriverNames{i};

        ColumnMap.Drivers(i).BodyA = DriverBodyA(i);
        ColumnMap.Drivers(i).BodyB = DriverBodyB(i);

        if i <= 3

            % Trunk drivers: one body per driver
            Block = 26 + i;

            Column = 2 + (Block-1)*3;

            ColumnMap.Drivers(i).BodyAColumns = ...
                Column:(Column+2);

            ColumnMap.Drivers(i).BodyBColumns = [];

        else

            % Anatomical drivers: two bodies per driver
            BlockA = 29 + 2*(i-4);
            BlockB = BlockA + 1;

            ColumnA = 2 + (BlockA-1)*3;
            ColumnB = 2 + (BlockB-1)*3;

            ColumnMap.Drivers(i).BodyAColumns = ...
                ColumnA:(ColumnA+2);

            ColumnMap.Drivers(i).BodyBColumns = ...
                ColumnB:(ColumnB+2);
        end
    end

    %% METADATA

    ColumnMap.ExpectedJNTColumns = 166;

    ColumnMap.NumberOfAnatomicalJoints = 13;
    ColumnMap.NumberOfDrivers = 16;

    ColumnMap.Variables = {'fX','fY','Mom'};

end
