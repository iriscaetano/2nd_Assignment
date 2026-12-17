function Summary = PostProcessGaitScientific(UseExistingDriverOutputs)
% Scientific post-processing and export for the Gait trial.

if nargin < 1 || isempty(UseExistingDriverOutputs)
    UseExistingDriverOutputs = false;
end
if ~islogical(UseExistingDriverOutputs) || ...
        ~isscalar(UseExistingDriverOutputs)
    error('UseExistingDriverOutputs must be a scalar logical value.');
end

ProjectFolder = fileparts(fileparts(mfilename('fullpath')));
FunctionFolder = fileparts(mfilename('fullpath'));
addpath(genpath(FunctionFolder));

PreProcessingResults = fullfile( ...
    ProjectFolder, 'Pre_Processing', 'Pre_Processing', 'Results');
GeneratedInputFolder = fullfile( ...
    PreProcessingResults, 'MuboDAP_Input', 'Gait');
MuboDAPOutputFolder = fullfile( ...
    ProjectFolder, 'MuboDAP outputs', 'Gait');
RawGaitFolder = fullfile(ProjectFolder, 'Raw_Data', 'Gait');

FigureRoot = fullfile( ...
    ProjectFolder, 'Post_Processing', 'Results', 'Gait', 'Figures_Gait');
DataFolder = fullfile(FigureRoot, 'Data_Gait');
PdfFolder = fullfile(FigureRoot, 'PDF');
PngFolder = fullfile(FigureRoot, 'PNG');

OutputFolders = {FigureRoot, DataFolder, PdfFolder, PngFolder};
for i = 1:numel(OutputFolders)
    if ~isfolder(OutputFolders{i})
        mkdir(OutputFolders{i});
    end
end

MarkerMatFile = fullfile(PreProcessingResults, 'FilteredMarkerData.mat');
ForceMatFile = fullfile(PreProcessingResults, 'FilteredForcePlateData.mat');
if ~isfile(MarkerMatFile) || ~isfile(ForceMatFile)
    error('Filtered Gait marker and force-plate MAT files are required.');
end

MarkerSource = load(MarkerMatFile, ...
    'GaitResidualResults', 'GaitMarkersFiltered');
ForceSource = load(ForceMatFile, 'FilteredForcePlateData');
if ~isfield(MarkerSource, 'GaitResidualResults') || ...
        ~isfield(ForceSource, 'FilteredForcePlateData') || ...
        ~isfield(ForceSource.FilteredForcePlateData, 'Gait')
    error('The saved preprocessing MAT files do not contain Gait results.');
end

Summary = struct();
Summary.FigureRoot = FigureRoot;
Summary.DataFolder = DataFolder;
Summary.GeneratedFigures = {};
Summary.SkippedFigures = {};
Summary.UsedExistingDriverOutputs = false;

%% Marker coordinate cutoff frequencies

[MarkerCutoffTable, MarkerNames] = ...
    BuildMarkerCutoffTable(MarkerSource.GaitResidualResults);
writetable(MarkerCutoffTable, ...
    fullfile(DataFolder, 'Gait_Marker_Cutoff_Frequencies.csv'));
Figure = PlotMarkerCutoffs(MarkerCutoffTable, MarkerNames);
ExportFigure(Figure, 'Gait_Marker_Cutoff_Frequencies', PdfFolder, PngFolder);
Summary.GeneratedFigures{end+1} = 'Gait_Marker_Cutoff_Frequencies';

%% Force-plate residual-selected and applied cutoff frequencies

ForcePlateData = ForceSource.FilteredForcePlateData.Gait;
PlateNames = {'FP1', 'FP2', 'FP3'};
PlateSides = {'Left', 'Right', 'Left'};
[ForceCutoffTable, ForceCutoffsAreComponentWise] = ...
    BuildForceCutoffTable(ForcePlateData, PlateNames);
writetable(ForceCutoffTable, ...
    fullfile(DataFolder, 'Gait_Force_Cutoff_Frequencies.csv'));
Figure = PlotForceCutoffs(ForceCutoffTable);
ExportFigure(Figure, 'Gait_Force_Cutoff_Frequencies', ...
    PdfFolder, PngFolder, true);
Summary.GeneratedFigures{end+1} = 'Gait_Force_Cutoff_Frequencies';

%% Ground reaction forces used as current MuboDAP inputs

GRF = LoadAndValidateGRFInputs( ...
    GeneratedInputFolder, ForcePlateData, PlateNames, PlateSides);
[GRFTable, GRFBWTable, ContactTable] = ...
    BuildGRFTables(GRF, ForcePlateData, PlateNames, PlateSides);
writetable(GRFTable, ...
    fullfile(DataFolder, 'Gait_GRF_AllPlatforms_Time.csv'));
writetable(GRFBWTable, ...
    fullfile(DataFolder, 'Gait_GRF_AllPlatforms_BW_Time.csv'));
writetable(ContactTable, ...
    fullfile(DataFolder, 'Gait_Contact_Intervals.csv'));

[StanceGRFTable, StanceGRFBWTable, StanceGRFNTable] = ...
    BuildRightStanceTables(GRF, ContactTable);
writetable(StanceGRFTable, fullfile(DataFolder, 'Gait_GRF.csv'));
writetable(StanceGRFBWTable, fullfile(DataFolder, 'Gait_GRF_BW.csv'));
writetable(StanceGRFNTable, ...
    fullfile(DataFolder, 'Gait_GRF_RightStance_N.csv'));

Figure = PlotStanceGRF(StanceGRFTable, false);
ExportFigure(Figure, 'Gait_GRF', PdfFolder, PngFolder);
Summary.GeneratedFigures{end+1} = 'Gait_GRF';

Figure = PlotStanceGRF(StanceGRFBWTable, true);
ExportFigure(Figure, 'Gait_GRF_BW', PdfFolder, PngFolder);
Summary.GeneratedFigures{end+1} = 'Gait_GRF_BW';
Summary.StanceContact = 'FP2 right foot, 10.400-10.990 s';

%% Experimental RMS EMG (kept separate from model activation)

EMGFile = fullfile(RawGaitFolder, 'Trial_2_Gait_2.txt');
if isfile(EMGFile)
    [EMGTime, EMGSignals, EMGNames] = ReadRMSGaitEMG(EMGFile);
    EMGTable = table(EMGTime, 'VariableNames', {'TimeFromFileStart_s'});
    for i = 1:numel(EMGNames)
        EMGTable.([EMGNames{i}, '_RMS_uV']) = EMGSignals(:,i);
    end
    writetable(EMGTable, fullfile(DataFolder, 'Gait_EMG_RMS.csv'));
    Figure = PlotEMGRMS(EMGTime, EMGSignals, EMGNames);
    ExportFigure(Figure, 'Gait_EMG_RMS', PdfFolder, PngFolder);
    Summary.GeneratedFigures{end+1} = 'Gait_EMG_RMS';
else
    Summary.SkippedFigures{end+1} = ...
        'Gait_EMG_RMS: processed RMS EMG file not found';
end

%% MuboDAP output-dependent figures

DriverOutputNames = { ...
    'MuboDAP_input_DriverActuation.out', ...
    'MuboDAP_input_DriverActuation.jnt'};
MuscleOutputNames = { ...
    'MuboDAP_input_MuscleActuation.out', ...
    'MuboDAP_input_MuscleActuation.jnt', ...
    'MuboDAP_input_MuscleActuation.msk'};

DriverFresh = MuboDAPOutputsAreCurrent( ...
    GeneratedInputFolder, MuboDAPOutputFolder, ...
    'MuboDAP_input_DriverActuation.txt', DriverOutputNames);
MuscleFresh = MuboDAPOutputsAreCurrent( ...
    GeneratedInputFolder, MuboDAPOutputFolder, ...
    'MuboDAP_input_MuscleActuation.txt', MuscleOutputNames);

Summary.DriverOutputsCurrent = DriverFresh;
Summary.MuscleOutputsCurrent = MuscleFresh;

if DriverFresh
    DriverResults = ImportMuboDAPResults( ...
        fullfile(MuboDAPOutputFolder, DriverOutputNames{2}), ...
        fullfile(MuboDAPOutputFolder, DriverOutputNames{1}));
    ValidateFreshResultTime( ...
        DriverResults.JNT.Time, GeneratedInputFolder, 'Driver_001.txt');
    Validation = ValidateMuboDAPResults(DriverResults);
    if ~Validation.StructuralChecksPassed
        error('Driver Actuation JNT/OUT validation failed.');
    end

    MomentTable = BuildJointMomentTable(DriverResults);
    writetable(MomentTable, ...
        fullfile(DataFolder, 'Gait_Joint_Moments.csv'));
    Figure = PlotJointMoments(DriverResults);
    ExportFigure(Figure, 'Gait_Joint_Moments', PdfFolder, PngFolder);
    Summary.GeneratedFigures{end+1} = 'Gait_Joint_Moments';

    [StanceMomentTables, StanceMomentNames] = ...
        BuildRightStanceJointMomentTables( ...
            DriverResults, GRF, ContactTable);
    for i = 1:numel(StanceMomentNames)
        MomentName = StanceMomentNames{i};
        writetable(StanceMomentTables{i}, ...
            fullfile(DataFolder, [MomentName, '.csv']));
        Figure = PlotRightStanceJointMoment( ...
            StanceMomentTables{i}, MomentName, i);
        ExportFigure(Figure, MomentName, PdfFolder, PngFolder);
        Summary.GeneratedFigures{end+1} = MomentName;
    end

    JointForceTable = BuildJointReactionForceTable(DriverResults);
    writetable(JointForceTable, ...
        fullfile(DataFolder, 'Gait_Joint_Reaction_Forces.csv'));
    Figure = PlotJointReactionForces(DriverResults);
    ExportFigure(Figure, 'Gait_Joint_Reaction_Forces', PdfFolder, PngFolder);
    Summary.GeneratedFigures{end+1} = 'Gait_Joint_Reaction_Forces';
else
    if UseExistingDriverOutputs
        DriverResults = ImportMuboDAPResults( ...
            fullfile(MuboDAPOutputFolder, DriverOutputNames{2}), ...
            fullfile(MuboDAPOutputFolder, DriverOutputNames{1}));
        Validation = ValidateMuboDAPResults(DriverResults);
        if ~Validation.StructuralChecksPassed
            error('Saved Driver Actuation JNT/OUT validation failed.');
        end

        [StanceMomentTables, StanceMomentNames] = ...
            BuildRightStanceJointMomentTables( ...
                DriverResults, GRF, ContactTable);
        for i = 1:numel(StanceMomentNames)
            MomentName = StanceMomentNames{i};
            writetable(StanceMomentTables{i}, ...
                fullfile(DataFolder, [MomentName, '.csv']));
            Figure = PlotRightStanceJointMoment( ...
                StanceMomentTables{i}, MomentName, i);
            ExportFigure(Figure, MomentName, PdfFolder, PngFolder);
            Summary.GeneratedFigures{end+1} = MomentName;
        end
        Summary.UsedExistingDriverOutputs = true;
        Summary.SkippedFigures{end+1} = ...
            'Full-record bilateral joint moment and joint reaction force figures: saved outputs do not match current inputs';
        warning('GaitPostProcessing:UsingSavedDriverOutput', ...
            ['Using saved Driver Actuation outputs by explicit request. ' ...
             'Only right-stance moments with matching event timestamps ' ...
             'were exported; these outputs do not match current inputs.']);
    else
        Summary.SkippedFigures{end+1} = ...
            'Gait_Joint_Moments: Driver Actuation outputs do not match current inputs';
        Summary.SkippedFigures{end+1} = ...
            'Gait_Joint_Reaction_Forces: Driver Actuation outputs do not match current inputs';
        Summary.SkippedFigures{end+1} = ...
            'Right-stance joint moment digitizer figures: Driver Actuation outputs do not match current inputs';
        warning('GaitPostProcessing:StaleDriverOutput', ...
            ['Driver Actuation outputs are stale or do not match the current ' ...
             'generated MuboDAP input. Joint figures were not created.']);
    end
end

if MuscleFresh
    MuscleOutputFile = fullfile( ...
        MuboDAPOutputFolder, 'MuboDAP_input_MuscleActuation.msk');
    MuscleData = ImportMuscleActuation(MuscleOutputFile);
    ValidateFreshResultTime( ...
        MuscleData.Time, GeneratedInputFolder, 'Driver_001.txt');

    MuscleNames = { ...
        'R_RectFem', 'R_Semitend', 'R_GastMed', 'R_TibialAnt'};
    MuscleTable = BuildMuscleTable(MuscleData, MuscleNames, 'Ft');
    writetable(MuscleTable, ...
        fullfile(DataFolder, 'Gait_Muscle_Forces.csv'));
    Figure = PlotMuscleVariable( ...
        MuscleData, MuscleNames, 'Ft', ...
        'Total muscle force (N)', [0 0 0]);
    ExportFigure(Figure, 'Gait_Muscle_Forces', PdfFolder, PngFolder);
    Summary.GeneratedFigures{end+1} = 'Gait_Muscle_Forces';

    ActivationTable = BuildMuscleTable(MuscleData, MuscleNames, 'a');
    writetable(ActivationTable, ...
        fullfile(DataFolder, 'Gait_Muscle_Activation.csv'));
    Figure = PlotMuscleVariable( ...
        MuscleData, MuscleNames, 'a', ...
        'Muscle activation (dimensionless)', [0 1]);
    ExportFigure(Figure, 'Gait_Muscle_Activation', PdfFolder, PngFolder);
    Summary.GeneratedFigures{end+1} = 'Gait_Muscle_Activation';
else
    Summary.SkippedFigures{end+1} = ...
        'Gait_Muscle_Forces: Muscle Actuation outputs do not match current inputs';
    Summary.SkippedFigures{end+1} = ...
        'Gait_Muscle_Activation: Muscle Actuation outputs do not match current inputs';
    warning('GaitPostProcessing:StaleMuscleOutput', ...
        ['Muscle Actuation outputs are stale or do not match the current ' ...
         'generated MuboDAP input. Muscle figures were not created.']);
end

Summary.ContactTable = ContactTable;
Summary.MarkerCutoffCount = height(MarkerCutoffTable);
Summary.ForceCutoffCount = height(ForceCutoffTable);
Summary.ForceCutoffsAreComponentWise = ForceCutoffsAreComponentWise;
Summary.HasCompleteCycleForNormalization = false;
Summary.CycleLimitation = [ ...
    'Only the uncensored FP2 right-foot contact is normalized from its first ' ...
    'to last detected contact sample as 0-100% stance; this is not a full ' ...
    'gait cycle. FP1 left contact is censored at the trimmed start and FP3 ' ...
    'left contact is censored at the trimmed end. Platform contacts are not ' ...
    'merged into a cycle.'];
Summary.StanceNormalizationDescription = [ ...
    'GRF is mapped linearly to 0-100% of the detected FP2 right stance. ' ...
    'Force samples are not resampled. Gait_GRF.csv is in N/kg with the ' ...
    'reference axes Fx=-2..2 and Fz=0..12 N/kg; Gait_GRF_BW.csv uses ' ...
    'dimensionless BW axes (Fx=-0.2..0.2, Fz=0..1.25) and includes a ' ...
    'body-weight reference line. Actual ' ...
    'Time_s is retained in both files; raw N values are in ' ...
    'Gait_GRF_RightStance_N.csv. The x-axis is stance, not full stride.'];
Summary.EMGAlignmentLimitation = [ ...
    'RMS EMG is available in microvolts, but no acquisition synchronization ' ...
    'event is documented; it is plotted on its file-relative time axis and ' ...
    'is not overlaid with MuboDAP activation.'];

WriteGaitReport(Summary, ForceCutoffTable, ContactTable, ...
    MarkerCutoffTable, fullfile(FigureRoot, 'Gait_PostProcessing_Report.txt'));

fprintf('\nGait post-processing complete.\n');
fprintf('Generated figures: %d\n', numel(Summary.GeneratedFigures));
fprintf('Skipped MuboDAP figures: %d\n', numel(Summary.SkippedFigures));
fprintf('Output: %s\n', FigureRoot);
end

function [CutoffTable, MarkerNames] = BuildMarkerCutoffTable(Results)
MarkerNames = fieldnames(Results);
MarkerNames = setdiff(MarkerNames, {'Frame', 'Time'}, 'stable');
MarkerColumn = cell(0,1);
AxisColumn = cell(0,1);
Selected = zeros(0,1);
Applied = zeros(0,1);

for i = 1:numel(MarkerNames)
    Marker = MarkerNames{i};
    Axes = fieldnames(Results.(Marker));
    for j = 1:numel(Axes)
        Axis = Axes{j};
        Analysis = Results.(Marker).(Axis);
        if ~isfield(Analysis, 'CutoffUsed') || ...
                ~isfield(Analysis, 'OptimalCutoffFrequency')
            error('Missing cutoff metadata for %s - %s.', Marker, Axis);
        end
        MarkerColumn{end+1,1} = Marker; %#ok<AGROW>
        AxisColumn{end+1,1} = Axis; %#ok<AGROW>
        Selected(end+1,1) = Analysis.OptimalCutoffFrequency; %#ok<AGROW>
        Applied(end+1,1) = Analysis.CutoffUsed; %#ok<AGROW>
    end
end

if isempty(Selected) || any(~isfinite(Selected)) || ...
        any(abs(Selected-Applied) > 1e-10)
    error('Marker cutoff values are missing or differ from applied values.');
end
CutoffTable = table(MarkerColumn, AxisColumn, Selected, Applied, ...
    'VariableNames', {'Marker', 'Coordinate', ...
    'ResidualSelected_Hz', 'Applied_Hz'});
end

function Figure = PlotMarkerCutoffs(CutoffTable, MarkerNames)
Figure = NewFigure('Marker cutoffs');
Ax = axes(Figure);
Values = zeros(numel(MarkerNames),2);
Coordinates = {'X', 'Z'};
for i = 1:numel(Coordinates)
    for j = 1:numel(MarkerNames)
        Row = strcmp(CutoffTable.Marker, MarkerNames{j}) & ...
            strcmp(CutoffTable.Coordinate, Coordinates{i});
        if nnz(Row) ~= 1
            error('Expected one %s cutoff for marker %s.', ...
                Coordinates{i}, MarkerNames{j});
        end
        Values(j,i) = CutoffTable.Applied_Hz(Row);
    end
end
Bars = bar(Ax, Values, 'grouped');
Bars(1).FaceColor = 'k';
Bars(1).EdgeColor = 'k';
Bars(2).FaceColor = 'w';
Bars(2).EdgeColor = 'k';
xticks(Ax, 1:numel(MarkerNames));
xticklabels(Ax, strrep(MarkerNames, '_', ' '));
xtickangle(Ax, 45);
UpperLimit = ceil(max(Values(:))+2);
ylim(Ax, [0 UpperLimit]);
yticks(Ax, 0:2:UpperLimit);
xlabel(Ax, 'Marker');
ylabel(Ax, 'Cut-off frequency (Hz)');
legend(Ax, Bars, Coordinates, 'Location', 'northoutside', ...
    'Orientation', 'horizontal');
StyleAxes(Ax);
Ax.XGrid = 'off';
Ax.YGrid = 'on';
end

function [CutoffTable, ComponentWise] = ...
        BuildForceCutoffTable(ForcePlateData, PlateNames)
Components = {'Fx', 'Fy', 'Fz'};
PlateColumn = cell(0,1);
ComponentColumn = cell(0,1);
Selected = zeros(0,1);
Applied = zeros(0,1);

for i = 1:numel(PlateNames)
    Plate = PlateNames{i};
    if ~isfield(ForcePlateData, Plate)
        error('Missing Gait force-plate data for %s.', Plate);
    end
    Info = ForcePlateData.(Plate).FilteringInfo;
    if ~isfield(Info, 'ForceCutoff') || ...
            ~isfield(Info, 'ForceCutoffAnalysis')
        error('Missing force cutoff metadata for %s.', Plate);
    end
    for j = 1:numel(Components)
        Component = Components{j};
        Analysis = Info.ForceCutoffAnalysis.(Component);
        PlateColumn{end+1,1} = Plate; %#ok<AGROW>
        ComponentColumn{end+1,1} = Component; %#ok<AGROW>
        Selected(end+1,1) = Analysis.Cutoff; %#ok<AGROW>
        Applied(end+1,1) = Info.ForceCutoff(j); %#ok<AGROW>
    end
end

if any(~isfinite(Selected)) || any(~isfinite(Applied)) || ...
        any(abs(Selected-Applied) > 1e-10)
    error('Selected and applied force cutoff frequencies do not agree.');
end
CutoffTable = table(PlateColumn, ComponentColumn, Selected, Applied, ...
    'VariableNames', {'Platform', 'Component', ...
    'ResidualSelected_Hz', 'Applied_Hz'});
ComponentWise = true;
for i = 1:numel(PlateNames)
    Rows = strcmp(CutoffTable.Platform, PlateNames{i});
    ComponentWise = ComponentWise && ...
        numel(unique(CutoffTable.Applied_Hz(Rows))) > 1;
end
end

function Figure = PlotForceCutoffs(CutoffTable)
Figure = NewFigure('Force cutoff frequencies');
Platforms = unique(CutoffTable.Platform, 'stable');
Components = {'Fx', 'Fy', 'Fz'};
Ax = axes(Figure);
Values = zeros(numel(Platforms), numel(Components));
for i = 1:numel(Platforms)
    for j = 1:numel(Components)
        Row = strcmp(CutoffTable.Platform, Platforms{i}) & ...
            strcmp(CutoffTable.Component, Components{j});
        if nnz(Row) ~= 1
            error('Expected one %s cutoff for platform %s.', ...
                Components{j}, Platforms{i});
        end
        Values(i,j) = CutoffTable.Applied_Hz(Row);
    end
end

Positions = 1:numel(Platforms);
BarWidth = 0.25;
Offsets = [-BarWidth, 0, BarWidth];
Hatches = {'diagonal', 'cross', 'dots'};
hold(Ax, 'on');
for j = 1:numel(Components)
    BarPositions = Positions + Offsets(j);
    bar(Ax, BarPositions, Values(:,j), BarWidth, ...
        'FaceColor', 'w', 'EdgeColor', 'k', 'LineWidth', 1.2, ...
        'DisplayName', Components{j});
    DrawCutoffBarHatch(Ax, BarPositions, Values(:,j), ...
        BarWidth, Hatches{j});
    for i = 1:numel(Platforms)
        text(Ax, BarPositions(i), Values(i,j), ...
            sprintf('%.1f', Values(i,j)), ...
            'Color', 'k', 'FontSize', 9, ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
            'Units', 'data', 'Clipping', 'off');
    end
end
hold(Ax, 'off');

MaxValue = max(Values(:));
UpperLimit = max(27, ceil(MaxValue + 3));
xlim(Ax, [0.5, numel(Platforms)+0.5]);
ylim(Ax, [0, UpperLimit]);
xticks(Ax, Positions);
xticklabels(Ax, Platforms);
set(Ax, 'FontSize', 11, 'LineWidth', 1.1, ...
    'TickDir', 'out', 'Box', 'off', 'Color', 'w', ...
    'XColor', 'k', 'YColor', 'k');
ylabel(Ax, 'Cut-off frequency (Hz)', 'FontSize', 11);
xlabel(Ax, 'Force Plate', 'FontSize', 11);
title(Ax, 'GRF cut-off frequencies', ...
    'FontSize', 13, 'FontWeight', 'bold');
grid(Ax, 'on');
Ax.YGrid = 'on';
Ax.XGrid = 'off';
Ax.GridLineStyle = '--';
Ax.GridAlpha = 0.5;
Ax.Layer = 'bottom';
Ax.YAxis.TickLabelFormat = '%.0f';
legend(Ax, 'Location', 'northeast', 'EdgeColor', 'k', ...
    'Color', 'w', 'Box', 'on');
end

function DrawCutoffBarHatch(Ax, Centers, Heights, BarWidth, Pattern)
Spacing = 1.5;
for i = 1:numel(Centers)
    Left = Centers(i) - BarWidth/2;
    Height = Heights(i);
    switch Pattern
        case 'dots'
            DotX = Left + BarWidth/4:BarWidth/2:Left + 3*BarWidth/4;
            DotY = Spacing/2:Spacing:Height;
            [GridX, GridY] = meshgrid(DotX, DotY);
            scatter(Ax, GridX(:), GridY(:), 9, 'k', 'filled', ...
                'HandleVisibility', 'off');
        otherwise
            Slopes = 1;
            if strcmp(Pattern, 'cross')
                Slopes = [1, -1];
            end
            for Slope = Slopes
                Intercepts = [0, Height, -Slope*BarWidth, ...
                    Height-Slope*BarWidth];
                for Intercept = min(Intercepts):Spacing:max(Intercepts)
                    U = [0, BarWidth, -Intercept/Slope, ...
                        (Height-Intercept)/Slope];
                    V = Slope*U + Intercept;
                    Inside = U >= 0 & U <= BarWidth & V >= 0 & V <= Height;
                    Points = unique([U(Inside)', V(Inside)'], 'rows', 'stable');
                    if size(Points,1) >= 2
                        line(Ax, Left + Points(1:2,1), Points(1:2,2), ...
                            'Color', 'k', 'LineWidth', 0.55, ...
                            'HandleVisibility', 'off');
                    end
                end
            end
    end
end
end

function GRF = LoadAndValidateGRFInputs( ...
        InputFolder, ForcePlateData, PlateNames, PlateSides)
if ~isfolder(InputFolder)
    error('Current generated MuboDAP input folder not found: %s', InputFolder);
end
GRF = struct();
for i = 1:numel(PlateNames)
    Plate = PlateNames{i};
    InputFile = fullfile(InputFolder, sprintf('VarForceAppl_%03d.txt', i));
    if ~isfile(InputFile)
        error('Current MuboDAP force input file not found: %s', InputFile);
    end
    Values = readmatrix(InputFile, 'FileType', 'text', 'Delimiter', '\t');
    if size(Values,2) ~= 6 || size(Values,1) < 2 || ...
            any(~isfinite(Values(:))) || any(diff(Values(:,1)) <= 0)
        error('Invalid MuboDAP force input file: %s', InputFile);
    end

    Source = ForcePlateData.(Plate);
    FullTime = Source.Time(:);
    Step = median(diff(FullTime));
    Index = round((Values(:,1)-FullTime(1))/Step) + 1;
    if any(Index < 1) || any(Index > numel(FullTime)) || ...
            any(abs(FullTime(Index)-Values(:,1)) > 1e-7)
        error('Force input times do not map to the saved filter data for %s.', Plate);
    end
    ExpectedFx = Source.ForceFiltered(Index,1);
    ExpectedFz = Source.ForceFiltered(Index,3);
    if max(abs(ExpectedFx-Values(:,2))) > 1e-6 || ...
            max(abs(ExpectedFz-Values(:,3))) > 1e-6
        error(['MuboDAP force inputs differ from the filtered source data ' ...
            'for %s. No force plot was generated.'], Plate);
    end

    GRF.(Plate).Time = Values(:,1);
    GRF.(Plate).Fx = Values(:,2);
    GRF.(Plate).Fz = Values(:,3);
    GRF.(Plate).Contact = logical(Source.Contact(Index));
    GRF.(Plate).Side = PlateSides{i};
    GRF.(Plate).SourceFile = InputFile;
end

ReferenceTime = GRF.(PlateNames{1}).Time;
for i = 2:numel(PlateNames)
    if numel(GRF.(PlateNames{i}).Time) ~= numel(ReferenceTime) || ...
            any(abs(GRF.(PlateNames{i}).Time-ReferenceTime) > 1e-8)
        error('The three Gait force-plate inputs are not time synchronized.');
    end
end
end

function [GRFTable, BWTable, ContactTable] = ...
        BuildGRFTables(GRF, ForcePlateData, PlateNames, PlateSides)
Time = GRF.(PlateNames{1}).Time;
GRFTable = table(Time, 'VariableNames', {'Time_s'});
BWTable = table(Time, 'VariableNames', {'Time_s'});
for i = 1:numel(PlateNames)
    Plate = PlateNames{i};
    Prefix = [Plate, '_', PlateSides{i}];
    GRFTable.([Prefix '_Fx_N']) = GRF.(Plate).Fx;
    GRFTable.([Prefix '_Fz_N']) = GRF.(Plate).Fz;
    GRFTable.([Prefix '_Contact']) = GRF.(Plate).Contact;
    BWTable.([Prefix '_Fx_BW']) = GRF.(Plate).Fx/(66.2*9.81);
    BWTable.([Prefix '_Fz_BW']) = GRF.(Plate).Fz/(66.2*9.81);
    BWTable.([Prefix '_Contact']) = GRF.(Plate).Contact;
end

Platform = cell(0,1);
Side = cell(0,1);
StartTime = zeros(0,1);
EndTime = zeros(0,1);
Samples = zeros(0,1);
CensoredStart = false(0,1);
CensoredEnd = false(0,1);
for i = 1:numel(PlateNames)
    Plate = PlateNames{i};
    Contact = GRF.(Plate).Contact(:);
    T = GRF.(Plate).Time(:);
    Edges = diff([false; Contact; false]);
    Starts = find(Edges == 1);
    Ends = find(Edges == -1)-1;
    Source = ForcePlateData.(Plate);
    FullTime = Source.Time(:);
    Step = median(diff(FullTime));
    SourceIndex = round((T-FullTime(1))/Step)+1;
    for j = 1:numel(Starts)
        Platform{end+1,1} = Plate; %#ok<AGROW>
        Side{end+1,1} = PlateSides{i}; %#ok<AGROW>
        StartTime(end+1,1) = T(Starts(j)); %#ok<AGROW>
        EndTime(end+1,1) = T(Ends(j)); %#ok<AGROW>
        Samples(end+1,1) = Ends(j)-Starts(j)+1; %#ok<AGROW>
        CensoredStart(end+1,1) = ...
            Starts(j) == 1 && SourceIndex(1) > 1 && ...
            Source.Contact(SourceIndex(1)-1); %#ok<AGROW>
        CensoredEnd(end+1,1) = ...
            Ends(j) == numel(T) && SourceIndex(end) < numel(FullTime) && ...
            Source.Contact(SourceIndex(end)+1); %#ok<AGROW>
    end
end
ContactTable = table(Platform, Side, StartTime, EndTime, Samples, ...
    CensoredStart, CensoredEnd, 'VariableNames', ...
    {'Platform', 'Side', 'StartTime_s', 'EndTime_s', ...
    'ContactSamples', 'CensoredAtTrimStart', 'CensoredAtTrimEnd'});
end

function [StanceTable, StanceBWTable, StanceNTable] = ...
        BuildRightStanceTables(GRF, ContactTable)
Rows = strcmp(ContactTable.Platform, 'FP2') & ...
    strcmp(ContactTable.Side, 'Right');
if nnz(Rows) ~= 1 || ContactTable.CensoredAtTrimStart(Rows) || ...
        ContactTable.CensoredAtTrimEnd(Rows)
    error('Expected one uncensored right-foot contact on FP2.');
end

Time = GRF.FP2.Time(:);
Contact = GRF.FP2.Contact(:);
ContactIndices = find(Contact);
if numel(ContactIndices) ~= ContactTable.ContactSamples(Rows) || ...
        numel(ContactIndices) < 2
    error('FP2 contact samples do not match the recorded contact interval.');
end
if abs(Time(ContactIndices(1))-ContactTable.StartTime_s(Rows)) > 1e-10 || ...
        abs(Time(ContactIndices(end))-ContactTable.EndTime_s(Rows)) > 1e-10
    error('FP2 contact times do not match the recorded contact interval.');
end
if any(diff(ContactIndices) ~= 1)
    error('Expected a single continuous right-foot stance interval on FP2.');
end

StanceTime = Time(ContactIndices);
StancePercent = 100*(StanceTime-StanceTime(1)) / ...
    (StanceTime(end)-StanceTime(1));
Fx = GRF.FP2.Fx(ContactIndices);
Fz = GRF.FP2.Fz(ContactIndices);
BodyWeight = 66.2*9.81;
StanceTable = table(StanceTime, StancePercent, Fx/66.2, Fz/66.2, ...
    'VariableNames', {'Time_s', 'StancePercent', ...
    'FP2_Right_Fx_N_per_kg', 'FP2_Right_Fz_N_per_kg'});
StanceBWTable = table(StanceTime, StancePercent, Fx/BodyWeight, ...
    Fz/BodyWeight, 'VariableNames', {'Time_s', 'StancePercent', ...
    'FP2_Right_Fx_BW', 'FP2_Right_Fz_BW'});
StanceNTable = table(StanceTime, StancePercent, Fx, Fz, ...
    'VariableNames', {'Time_s', 'StancePercent', ...
    'FP2_Right_Fx_N', 'FP2_Right_Fz_N'});
end

function Figure = PlotStanceGRF(Data, InBW)
Figure = NewFigure('Right-foot stance ground reaction forces');
Layout = tiledlayout(Figure, 2, 1, ...
    'TileSpacing', 'loose', 'Padding', 'compact');
if InBW
    Fx = Data.FP2_Right_Fx_BW;
    Fz = Data.FP2_Right_Fz_BW;
    FxLabel = 'F_x / BW (-)';
    FzLabel = 'F_z / BW (-)';
    FxLimits = [-0.2 0.2];
    FzLimits = [0 1.25];
    FxTicks = -0.2:0.1:0.2;
    FzTicks = 0:0.2:1.2;
    BodyWeightLevel = 1;
else
    Fx = Data.FP2_Right_Fx_N_per_kg;
    Fz = Data.FP2_Right_Fz_N_per_kg;
    FxLabel = 'F_x (N/kg)';
    FzLabel = 'F_z (N/kg)';
    FxLimits = [-2 2];
    FzLimits = [0 12];
    FxTicks = -2:1:2;
    FzTicks = 0:2:12;
    BodyWeightLevel = 9.81;
end
if max(abs(Fx)) > FxLimits(2) || min(Fz) < FzLimits(1) || ...
        max(Fz) > FzLimits(2)
    error('The stance GRF exceeds the fixed reference-comparison axis limits.');
end

Axes = [nexttile(Layout), nexttile(Layout)];
plot(Axes(1), Data.StancePercent, Fx, ...
    'Color', 'k', 'LineWidth', 1.1);
ylim(Axes(1), FxLimits);
yticks(Axes(1), FxTicks);
ylabel(Axes(1), FxLabel);
title(Axes(1), 'Horizontal GRF - right foot (FP2)');
plot(Axes(2), Data.StancePercent, Fz, ...
    'Color', 'k', 'LineWidth', 1.1);
ylim(Axes(2), FzLimits);
yticks(Axes(2), FzTicks);
yline(Axes(2), BodyWeightLevel, '--', 'B.W.', ...
    'Color', 'k', 'LineWidth', 0.8, ...
    'LabelHorizontalAlignment', 'left');
ylabel(Axes(2), FzLabel);
title(Axes(2), 'Vertical GRF - right foot (FP2)');
for i = 1:numel(Axes)
    xlim(Axes(i), [0 100]);
    StyleAxes(Axes(i));
end
xlabel(Layout, 'Stance phase (%)');
end

function [Time, Signals, Names] = ReadRMSGaitEMG(File)
Values = readmatrix(File, 'FileType', 'text', ...
    'Delimiter', '\t', 'NumHeaderLines', 1);
Values = Values(:, any(isfinite(Values),1));
if size(Values,2) ~= 5 || any(~isfinite(Values(:))) || ...
        any(diff(Values(:,1)) <= 0)
    error('Processed Gait EMG must contain time and four finite RMS channels.');
end
Time = Values(:,1);
Signals = Values(:,2:5);
Names = {'R_GastMed', 'R_TibialAnt', 'R_RectFem', 'R_Semitend'};
end

function Figure = PlotEMGRMS(Time, Signals, Names)
Figure = NewFigure('Experimental RMS EMG');
Layout = tiledlayout(Figure, 2, 2, ...
    'TileSpacing', 'compact', 'Padding', 'compact');
for i = 1:numel(Names)
    Ax = nexttile(Layout);
    plot(Ax, Time, Signals(:,i), ...
        'Color', 'k', 'LineWidth', 1.1);
    xlabel(Ax, 'Time from EMG file start (s)');
    ylabel(Ax, 'RMS EMG (\muV)');
    title(Ax, strrep(Names{i}, '_', ' '));
    StyleAxes(Ax);
end
end

function Current = MuboDAPOutputsAreCurrent( ...
        GeneratedFolder, OutputFolder, MainInputName, OutputNames)
Current = false;
GeneratedMain = fullfile(GeneratedFolder, MainInputName);
ExecutedMain = fullfile(OutputFolder, MainInputName);
if ~isfile(GeneratedMain) || ~isfile(ExecutedMain)
    return;
end
if ~strcmp(fileread(GeneratedMain), fileread(ExecutedMain))
    return;
end

GeneratedFiles = dir(fullfile(GeneratedFolder, '**', '*.txt'));
GeneratedFiles = GeneratedFiles(~[GeneratedFiles.isdir]);
if isempty(GeneratedFiles)
    return;
end
LatestInput = max([GeneratedFiles.datenum]);
for i = 1:numel(OutputNames)
    OutputFile = fullfile(OutputFolder, OutputNames{i});
    if ~isfile(OutputFile)
        return;
    end
    OutputInfo = dir(OutputFile);
    if OutputInfo.datenum < LatestInput
        return;
    end
end
Current = true;
end

function ValidateFreshResultTime(ResultTime, InputFolder, DriverFileName)
DriverFile = fullfile(InputFolder, DriverFileName);
DriverData = readmatrix(DriverFile, ...
    'FileType', 'text', 'Delimiter', '\t');
ExpectedTime = DriverData(:,1);
if numel(ResultTime) ~= numel(ExpectedTime) || ...
        max(abs(ResultTime(:)-ExpectedTime(:))) > 5.1e-5
    error(['MuboDAP result timestamps do not match the current Gait ' ...
        'driver input timestamps.']);
end
end

function Table = BuildJointMomentTable(Results)
Time = Results.JNT.Time;
Table = table(Time, 'VariableNames', {'Time_s'});
Pairs = {'L_Hip','R_Hip'; 'L_Knee','R_Knee'; 'L_Ankle','R_Ankle'};
for i = 1:size(Pairs,1)
    for s = 1:2
        Name = Pairs{i,s};
        Table.([Name '_BodyA_Moment_MuboDAPOutput']) = ...
            Results.JNT.Joints.(Name).BodyA.Mom;
    end
end
end

function Figure = PlotJointMoments(Results)
Figure = NewFigure('Joint constraint moments');
Layout = tiledlayout(Figure, 3, 1, ...
    'TileSpacing', 'compact', 'Padding', 'compact');
Pairs = {'Hip','L_Hip','R_Hip'; ...
    'Knee','L_Knee','R_Knee'; 'Ankle','L_Ankle','R_Ankle'};
Styles = {'-', '--'};
for i = 1:size(Pairs,1)
    Ax = nexttile(Layout);
    for s = 1:2
        Name = Pairs{i,s+1};
        plot(Ax, Results.JNT.Time, ...
            Results.JNT.Joints.(Name).BodyA.Mom, ...
            'Color', 'k', 'LineStyle', Styles{s}, ...
            'LineWidth', 1.1, 'DisplayName', [Name(1), ' leg']);
        hold(Ax, 'on');
    end
    hold(Ax, 'off');
    title(Ax, [Pairs{i,1}, ' joint']);
    xlabel(Ax, 'Time (s)');
    ylabel(Ax, 'Moment on Body A (MuboDAP output units)');
    if i == 1
        legend(Ax, 'Location', 'best');
    end
    StyleAxes(Ax);
end
end

function [Tables, FigureNames] = BuildRightStanceJointMomentTables( ...
        Results, GRF, ContactTable)
ContactRow = strcmp(ContactTable.Platform, 'FP2') & ...
    strcmp(ContactTable.Side, 'Right');
if nnz(ContactRow) ~= 1 || ...
        ContactTable.CensoredAtTrimStart(ContactRow) || ...
        ContactTable.CensoredAtTrimEnd(ContactRow)
    error('Expected one uncensored right-foot contact on FP2.');
end

ForceTime = GRF.FP2.Time(:);
ContactIndices = find(GRF.FP2.Contact(:));
if numel(ContactIndices) ~= ContactTable.ContactSamples(ContactRow) || ...
        numel(ContactIndices) < 2 || any(diff(ContactIndices) ~= 1)
    error('Expected one continuous, uncensored right-foot stance on FP2.');
end
if abs(ForceTime(ContactIndices(1))-ContactTable.StartTime_s(ContactRow)) > 1e-10 || ...
        abs(ForceTime(ContactIndices(end))-ContactTable.EndTime_s(ContactRow)) > 1e-10
    error('FP2 contact times do not match the recorded contact interval.');
end
StanceTime = ForceTime(ContactIndices);
StancePercent = 100*(StanceTime-StanceTime(1)) / ...
    (StanceTime(end)-StanceTime(1));
[TimeDifference, MomentIndices] = min( ...
    abs(Results.JNT.Time(:)-StanceTime(:)'), [], 1);
if any(TimeDifference > 5.1e-5) || ...
        numel(unique(MomentIndices)) ~= numel(MomentIndices)
    error(['Saved joint moments do not contain a unique sample aligned ' ...
        'to every right-foot stance event.']);
end
JointNames = {'R_Hip', 'R_Knee', 'R_Ankle'};
MomentBodies = {'BodyA', 'BodyB', 'BodyA'};
FigureNames = { ...
    'Gait_Hip_Moment_Right_Stance', ...
    'Gait_Knee_Moment_Right_Stance', ...
    'Gait_Ankle_Moment_Right_Stance'};
Tables = cell(size(JointNames));
for i = 1:numel(JointNames)
    JointName = JointNames{i};
    MomentBody = MomentBodies{i};
    if ~isfield(Results.JNT.Drivers, JointName) || ...
            ~isfield(Results.JNT.Drivers.(JointName), MomentBody) || ...
            ~isfield(Results.JNT.Drivers.(JointName).(MomentBody), 'Mom')
        error('MuboDAP driver moment is missing for %s.', JointName);
    end
    Moment = Results.JNT.Drivers.(JointName).(MomentBody).Mom(:);
    if numel(Moment) ~= numel(Results.JNT.Time) || ...
            any(~isfinite(Moment(MomentIndices)))
        error('Invalid or incomplete driver moment data for %s.', JointName);
    end
    Tables{i} = table(StanceTime, StancePercent, ...
        Moment(MomentIndices), ...
        'VariableNames', {'Time_s', 'StancePercent', ...
        [JointName, '_NetJointMoment_MuboDAPOutput']});
end
end

function Figure = PlotRightStanceJointMoment(Data, FigureName, JointIndex)
Figure = NewFigure(FigureName);
Ax = axes(Figure);
JointLabels = {'Hip', 'Knee', 'Ankle'};
ValueName = Data.Properties.VariableNames{3};
Moment = Data.(ValueName);
plot(Ax, Data.StancePercent, Moment, ...
    'Color', 'k', 'LineWidth', 1.6);
xlim(Ax, [0 100]);
xticks(Ax, 0:10:100);
MomentMin = min([Moment; 0]);
MomentMax = max([Moment; 0]);
MomentRange = MomentMax-MomentMin;
if MomentRange == 0
    MomentRange = max(abs(MomentMin), 1);
end
ylim(Ax, [MomentMin-0.08*MomentRange, MomentMax+0.08*MomentRange]);
title(Ax, ['Right ', JointLabels{JointIndex}, ' joint moment']);
xlabel(Ax, 'Right-foot stance phase (%)');
ylabel(Ax, 'Net joint driver moment (MuboDAP units)');
StyleAxes(Ax);
set(Ax, 'Box', 'off');
end

function Table = BuildJointReactionForceTable(Results)
Time = Results.JNT.Time;
Table = table(Time, 'VariableNames', {'Time_s'});
Names = {'L_Hip','R_Hip','L_Knee','R_Knee','L_Ankle','R_Ankle'};
for i = 1:numel(Names)
    Name = Names{i};
    BodyA = Results.JNT.Joints.(Name).BodyA;
    Table.([Name '_BodyA_Fx_N']) = BodyA.fX;
    Table.([Name '_BodyA_Fz_N']) = BodyA.fY;
end
end

function Figure = PlotJointReactionForces(Results)
Figure = NewFigure('Joint reaction forces');
Layout = tiledlayout(Figure, 3, 1, ...
    'TileSpacing', 'compact', 'Padding', 'compact');
Pairs = {'Hip','L_Hip','R_Hip'; ...
    'Knee','L_Knee','R_Knee'; 'Ankle','L_Ankle','R_Ankle'};
Styles = {'-', '--', ':', '-.'};
for i = 1:size(Pairs,1)
    Ax = nexttile(Layout);
    for s = 1:2
        Name = Pairs{i,s+1};
        BodyA = Results.JNT.Joints.(Name).BodyA;
        plot(Ax, Results.JNT.Time, BodyA.fX, ...
            'Color', 'k', 'LineStyle', Styles{2*s-1}, ...
            'LineWidth', 1.1, 'DisplayName', [Name(1), ' leg F_x']);
        hold(Ax, 'on');
        plot(Ax, Results.JNT.Time, BodyA.fY, ...
            'Color', 'k', 'LineStyle', Styles{2*s}, ...
            'LineWidth', 1.1, 'DisplayName', [Name(1), ' leg F_z']);
    end
    hold(Ax, 'off');
    title(Ax, [Pairs{i,1}, ' joint']);
    xlabel(Ax, 'Time (s)');
    ylabel(Ax, 'Reaction force on Body A (N)');
    if i == 1
        legend(Ax, 'Location', 'best');
    end
    StyleAxes(Ax);
end
end

function Table = BuildMuscleTable(MuscleData, MuscleNames, Variable)
Time = MuscleData.Time;
Table = table(Time, 'VariableNames', {'Time_s'});
for i = 1:numel(MuscleNames)
    Name = MuscleNames{i};
    if ~isfield(MuscleData.Muscles, Name) || ...
            ~isfield(MuscleData.Muscles.(Name), Variable)
        error('Muscle output %s is missing variable %s.', Name, Variable);
    end
    Table.([Name '_' Variable]) = ...
        MuscleData.Muscles.(Name).(Variable);
end
end

function Figure = PlotMuscleVariable( ...
        MuscleData, MuscleNames, Variable, YLabel, YLimits)
Figure = NewFigure(['Muscle ', Variable]);
Layout = tiledlayout(Figure, 2, 2, ...
    'TileSpacing', 'compact', 'Padding', 'compact');
for i = 1:numel(MuscleNames)
    Name = MuscleNames{i};
    Ax = nexttile(Layout);
    Values = MuscleData.Muscles.(Name).(Variable);
    plot(Ax, MuscleData.Time, Values, ...
        'Color', 'k', 'LineWidth', 1.1);
    if ~isempty(YLimits)
        ylim(Ax, YLimits);
    end
    xlabel(Ax, 'Time (s)');
    ylabel(Ax, YLabel);
    title(Ax, strrep(Name, '_', ' '));
    StyleAxes(Ax);
end
end

function Figure = NewFigure(Name)
Figure = figure('Name', Name, 'Color', 'w', ...
    'Units', 'centimeters', 'Position', [2 2 17.5 12], ...
    'PaperPositionMode', 'auto', 'ToolBar', 'none', 'MenuBar', 'none');
end

function StyleAxes(Ax)
Ax.Toolbar.Visible = 'off';
set(Ax, 'FontName', 'Times New Roman', 'FontSize', 9, ...
    'LineWidth', 0.75, 'TickDir', 'out', 'Box', 'on', ...
    'Color', 'w', 'XColor', [0 0 0], 'YColor', [0 0 0]);
grid(Ax, 'on');
Ax.GridAlpha = 0.15;
end

function ExportFigure(Figure, Name, PdfFolder, PngFolder, PreserveFontSizes)
if nargin < 5
    PreserveFontSizes = false;
end
TextObjects = findall(Figure, '-property', 'FontName');
set(TextObjects, 'FontName', 'Times New Roman');
if ~PreserveFontSizes
    FontObjects = findall(Figure, '-property', 'FontSize');
    set(FontObjects, 'FontSize', 9);
end
set(Figure, 'PaperUnits', 'centimeters', 'PaperSize', [17.5 12], ...
    'PaperPosition', [0 0 17.5 12], 'PaperPositionMode', 'manual');
print(Figure, fullfile(PdfFolder, [Name, '.pdf']), '-dpdf', '-vector');
print(Figure, fullfile(PngFolder, [Name, '.png']), '-dpng', '-r600');
end

function WriteGaitReport( ...
        Summary, ForceCutoffs, Contacts, MarkerCutoffs, ReportFile)
fid = fopen(ReportFile, 'w');
if fid == -1
    error('Could not write Gait post-processing report: %s', ReportFile);
end
Cleanup = onCleanup(@() fclose(fid));
fprintf(fid, 'GAIT SCIENTIFIC POST-PROCESSING\n\n');
fprintf(fid, 'Marker cutoff rows: %d (individual X and Z coordinates).\n', ...
    height(MarkerCutoffs));
fprintf(fid, ['Force cutoff rule: selected residual cutoffs are applied ' ...
    'per platform and per component. No shared maximum is applied.\n']);
fprintf(fid, 'Force cutoff rows: %d (Fx, Fy, Fz for each platform).\n\n', ...
    height(ForceCutoffs));
fprintf(fid, ['GRF mapping: exported horizontal force is global Fx; ' ...
    'exported vertical force is global Fz, mapped to MuboDAP in-plane Fy. ' ...
    'Signs are retained from the existing global transformation.\n\n']);
fprintf(fid, 'Force component cutoff frequencies (Hz):\n');
for i = 1:height(ForceCutoffs)
    fprintf(fid, '%s %s: %.6f\n', ...
        ForceCutoffs.Platform{i}, ForceCutoffs.Component{i}, ...
        ForceCutoffs.Applied_Hz(i));
end
fprintf(fid, '\nRecorded force-plate contact intervals:\n');
for i = 1:height(Contacts)
    fprintf(fid, '%s (%s): %.3f-%.3f s; %d samples; censored start=%d, end=%d\n', ...
        Contacts.Platform{i}, Contacts.Side{i}, ...
        Contacts.StartTime_s(i), Contacts.EndTime_s(i), ...
        Contacts.ContactSamples(i), Contacts.CensoredAtTrimStart(i), ...
        Contacts.CensoredAtTrimEnd(i));
end
fprintf(fid, '\n%s\n', Summary.CycleLimitation);
fprintf(fid, '%s\n', Summary.StanceNormalizationDescription);
fprintf(fid, '%s\n', Summary.EMGAlignmentLimitation);
fprintf(fid, '\nDriver Actuation outputs match current input: %d\n', ...
    Summary.DriverOutputsCurrent);
fprintf(fid, 'Muscle Actuation outputs match current input: %d\n', ...
    Summary.MuscleOutputsCurrent);
fprintf(fid, 'Saved Driver outputs explicitly used for stance moments: %d\n', ...
    Summary.UsedExistingDriverOutputs);
fprintf(fid, '\nGenerated figures:\n');
for i = 1:numel(Summary.GeneratedFigures)
    fprintf(fid, '- %s\n', Summary.GeneratedFigures{i});
end
fprintf(fid, '\nSkipped figures:\n');
for i = 1:numel(Summary.SkippedFigures)
    fprintf(fid, '- %s\n', Summary.SkippedFigures{i});
end
fprintf(fid, '\nLimitations:\n');
fprintf(fid, ['- MuboDAP .jnt/.msk outputs are used only when their input ' ...
    'files and timestamps match current generated inputs by default. ' ...
    'Explicit UseExistingDriverOutputs=true permits only the stance-moment ' ...
    'plots after structural and event-time validation.\n']);
fprintf(fid, ['- Right-stance comparison CSVs use angular Driver reaction ' ...
    'moments, not revolute-joint constraint Mom values. Their signs follow ' ...
    'the documented joint-angle conventions: hip/knee extension positive ' ...
    'and ankle plantarflexion positive. The .jnt header does not state units; ' ...
    'N m is inferred from SI model inputs.\n']);
fprintf(fid, ['- Right stance is mapped to 0-60%% stride to match the literature ' ...
    'toe-off axis; no experimental swing or full gait cycle is inferred. ' ...
    'The full-record Gait_Joint_Moments output remains a constraint reaction ' ...
    'on Body A and is not the net joint moment used for comparison.\n']);
fprintf(fid, ['- Joint reaction forces are constraint reactions on Body A, ' ...
    'not muscle forces or ground contact forces.\n']);
fprintf(fid, ['- EMG is not overlaid with MuboDAP because temporal ' ...
    'synchronization is not documented.\n']);
clear Cleanup;
end
