
function ExportInfo = ExportGroundReactionForces( ...
    FilteredForcePlateData, ~, ...
    ActivePlateNames, ForcePlateConfiguration, ResultsFolder)

%% 1. Configuration

OutputRoot = fullfile(ResultsFolder, 'MuboDAP_Input');

if ~isfolder(OutputRoot)
    mkdir(OutputRoot);
end

Conditions = {'Gait', 'SLS'};

% MuboDAP body IDs
BodyIDs.LeftFoot = 11;
BodyIDs.RightFoot = 12;

ExportInfo = struct();

fprintf('\n============================================\n');
fprintf('GROUND REACTION FORCE EXPORT\n');
fprintf('============================================\n');

%% 2. Process each movement independently

for c = 1:numel(Conditions)

    Condition = Conditions{c};

    fprintf('\n--------------------------------------------\n');
    fprintf('MOVEMENT: %s\n', upper(Condition));
    fprintf('--------------------------------------------\n');

    %% 2.1 Movement-specific folder

    OutputFolder = fullfile(OutputRoot, Condition);

    if ~isfolder(OutputFolder)
        mkdir(OutputFolder);
    end

    %% 2.2 Reset file numbering

    PlateNames = ActivePlateNames.(Condition);

    FileCounter = 0;
    ExportInfo.(Condition) = struct([]);

    %% 3. Process active force plates

    for p = 1:numel(PlateNames)

        Plate = PlateNames{p};

        Data = FilteredForcePlateData.(Condition).(Plate);

        %% 3.1 Determine associated foot

        FootSide = ForcePlateConfiguration.(Condition).(Plate);

        switch lower(FootSide)

            case 'left'
                BodyID = BodyIDs.LeftFoot;

            case 'right'
                BodyID = BodyIDs.RightFoot;

            otherwise
                error('Invalid foot assignment: %s - %s', ...
                    Condition, Plate);

        end

        %% 3.2 Extract filtered data

        Time = Data.Time(:);

        Force = Data.ForceFiltered;
        COP = Data.COPFiltered;

        Contact = logical(Data.Contact(:));

        %% 3.3 Select components according to movement plane

        switch lower(Condition)

            case 'gait'

                % Sagittal plane X-Z

                Fx = Force(:,1);
                Fy = Force(:,3);

                X = COP(:,1);
                Y = COP(:,3);

            case 'sls'

                % Sagittal plane Y-Z

                Fx = Force(:,2);
                Fy = Force(:,3);

                X = COP(:,2);
                Y = COP(:,3);

            otherwise

                error('Unsupported movement: %s', Condition);

        end

        %% 3.4 Convert COP from mm to m

        X = X / 1000;
        Y = Y / 1000;

        %% 3.5 Moment, force and COP outside contact

        % Plate moments are moments about the plate origin.
        % They are not exported as free moments at the COP.

        Moment = zeros(size(Time));

        Fx(~Contact) = 0;
        Fy(~Contact) = 0;
        X(~Contact)  = 0;
        Y(~Contact)  = 0;

        %% 3.6 Absolute time (aligned with kinematic drivers)

        % Keep original Time (e.g., 10.29 s to 11.53 s) so MuboDAP does not extrapolate
        % Time = Time - Time(1);

        %% 3.7 Assemble MuboDAP data

        ExportData = [ ...
            Time, ...
            Fx, ...
            Fy, ...
            Moment, ...
            X, ...
            Y];

        %% 3.8 Validate exported data

        if size(ExportData,2) ~= 6

            error('Incorrect number of columns: %s - %s', ...
                Condition, Plate);

        end

        if any(~isfinite(ExportData), 'all')

            error('NaN or Inf detected: %s - %s', ...
                Condition, Plate);

        end

        if any(diff(Time) <= 0)

            error('Time vector is not strictly increasing: %s - %s', ...
                Condition, Plate);

        end

        %% 3.9 Export file

        FileCounter = FileCounter + 1;

        FileName = sprintf('VarForceAppl_%03d.txt', FileCounter);

        FilePath = fullfile(OutputFolder, FileName);

        writematrix(ExportData, FilePath, ...
            'Delimiter', 'tab');

        %% 3.10 Store metadata

        ExportInfo.(Condition)(FileCounter).Condition = Condition;
        ExportInfo.(Condition)(FileCounter).Plate = Plate;
        ExportInfo.(Condition)(FileCounter).BodyID = BodyID;
        ExportInfo.(Condition)(FileCounter).FileName = FileName;
        ExportInfo.(Condition)(FileCounter).FilePath = FilePath;

        ExportInfo.(Condition)(FileCounter).NumberOfSamples = ...
            size(ExportData,1);

        ExportInfo.(Condition)(FileCounter).Duration = Time(end);

        ExportInfo.(Condition)(FileCounter).ContactSamples = ...
            sum(Contact);

        %% 3.11 Display results

        fprintf('\n%s\n', Plate);
        fprintf('  Body ID: %d\n', BodyID);
        fprintf('  File: %s\n', FileName);
        fprintf('  Samples: %d\n', size(ExportData,1));
        fprintf('  Contact samples: %d\n', sum(Contact));
        fprintf('  Duration: %.3f s\n', Time(end));

    end

    %% 4. Save movement-specific metadata

    save(fullfile(OutputFolder, 'ExportInfo.mat'), ...
        'ExportInfo');

    fprintf('\nMovement %s exported successfully.\n', Condition);
    fprintf('Number of force files: %d\n', FileCounter);
    fprintf('Folder: %s\n', OutputFolder);

end

%% 5. Save global metadata

save(fullfile(OutputRoot, 'ExportInfo_All.mat'), 'ExportInfo');

fprintf('\n============================================\n');
fprintf('GROUND REACTION FORCE EXPORT COMPLETED\n');
fprintf('============================================\n');

fprintf('Gait files: %d\n', numel(ExportInfo.Gait));
fprintf('SLS files: %d\n', numel(ExportInfo.SLS));

fprintf('Output folder:\n%s\n', OutputRoot);

fprintf('============================================\n');

end
