%% AccelerationsVisualTest.m
% Compares marker accelerations for Gait and SLS on a shared elapsed-time
% and acceleration scale, using the same trimmed frames as MuboDAP.

clear; clc; close all;

ProjectFolder = fileparts(mfilename('fullpath'));
addpath(genpath(fullfile(ProjectFolder, 'Functions')));
dataFolder    = fullfile(fileparts(ProjectFolder), 'Raw_Data');
ResultsFolder = fullfile(ProjectFolder, 'Pre_Processing', 'Results');

%% 1. Carregar Dados Experimentais (Raw e Filtrados)
ExperimentalData = ImportExperimentalData(dataFolder);
GaitRaw = ProjectToSagittal(ProcessMarkerData(ExperimentalData.Gait.Markers), 'Gait');
SLSRaw  = ProjectToSagittal(ProcessMarkerData(ExperimentalData.SLS.Markers),  'SLS');

load(fullfile(ResultsFolder, 'FilteredMarkerData.mat'), ...
    'GaitMarkersFiltered', 'SLSMarkersFiltered');

%% 2. Compare marker accelerations on common axes
MarkersToCheck = {'R_Hip', 'R_Knee', 'R_Ankle', 'R_Heel'};
NTrim = 10;

GaitAccelerationData = PrepareMarkerAccelerations( ...
    GaitRaw, GaitMarkersFiltered, MarkersToCheck, 'Gait', NTrim);
SLSAccelerationData = PrepareMarkerAccelerations( ...
    SLSRaw, SLSMarkersFiltered, MarkersToCheck, 'SLS', NTrim);

GaitDuration = GaitAccelerationData.(MarkersToCheck{1}).Time(end);
SLSDuration = SLSAccelerationData.(MarkersToCheck{1}).Time(end);

fprintf('\nMarker-acceleration comparison time bases:\n');
fprintf('Gait: %d trimmed frames, 0 to %.3f s\n', ...
    numel(GaitAccelerationData.(MarkersToCheck{1}).Time), GaitDuration);
fprintf('SLS:  %d trimmed frames, 0 to %.3f s\n', ...
    numel(SLSAccelerationData.(MarkersToCheck{1}).Time), SLSDuration);

ComparisonFolder = fullfile(ResultsFolder, 'Acceleration_Comparison');
if ~isfolder(ComparisonFolder)
    mkdir(ComparisonFolder);
end

PlotMarkerAccelerationComparison( ...
    GaitAccelerationData, SLSAccelerationData, MarkersToCheck, ...
    [0, max(GaitDuration, SLSDuration)], ...
    'Full analyzed windows - common elapsed-time scale', ...
    fullfile(ComparisonFolder, 'MarkerAccelerations_FullTrial.png'));

PlotMarkerAccelerationComparison( ...
    GaitAccelerationData, SLSAccelerationData, MarkersToCheck, ...
    [0, GaitDuration], ...
    sprintf(['First %.2f s only - Gait full trial, SLS start ' ...
        '(not phase-aligned)'], ...
        GaitDuration), ...
    fullfile(ComparisonFolder, 'MarkerAccelerations_SharedWindow.png'));

ReportFilteredAccelerationPeaks( ...
    GaitAccelerationData, SLSAccelerationData, MarkersToCheck);

%% 3. Carregar Outputs do MuboDAP e Plotar Acelerações dos Corpos Rígidos
% Choose the analysis whose rigid-body accelerations should be inspected.
MuboDAPAnalysisMode = 'MuscleActuation';

GaitOutputFile = fullfile(ResultsFolder, 'MuboDAP_Input', 'Gait', ...
    sprintf('MuboDAP_input_%s.out', MuboDAPAnalysisMode));
SLSOutputFile = fullfile(ResultsFolder, 'MuboDAP_Input', 'SLS', ...
    sprintf('MuboDAP_input_%s.out', MuboDAPAnalysisMode));

% IDs dos corpos segundo DefineBiomechanicalModel.m:
% 2: Trunk | 8: R_Thigh | 10: R_Leg | 12: R_Foot
BodiesToCheck = [2, 8, 10, 12];
BodyNames     = {'Trunk', 'R\_Thigh', 'R\_Leg', 'R\_Foot'};

if isfile(GaitOutputFile) && isfile(SLSOutputFile)
    PlotMuboDAPAccelerations( ...
        GaitOutputFile, BodiesToCheck, BodyNames, ...
        'Gait', max(GaitDuration, SLSDuration));
    PlotMuboDAPAccelerations( ...
        SLSOutputFile, BodiesToCheck, BodyNames, ...
        'SLS', max(GaitDuration, SLSDuration));
else
    warning(['Comparable %s MuboDAP outputs are not available for both ' ...
        'Gait and SLS; skipping the rigid-body comparison.'], ...
        MuboDAPAnalysisMode);
end

%% ==================== FUNÇÕES AUXILIARES ====================

function AccelerationData = PrepareMarkerAccelerations( ...
    RawData, FilteredData, MarkerList, MovementName, NTrim)

RawFrame = RawData.Frame(:);
FilteredFrame = FilteredData.Frame(:);
RawTime = RawData.Time(:);
FilteredTime = FilteredData.Time(:);

if ~isequal(RawFrame, FilteredFrame) || ...
        numel(RawTime) ~= numel(FilteredTime) || ...
        any(abs(RawTime - FilteredTime) > 1e-8)
    error('%s raw and filtered marker frames/times are not aligned.', ...
        MovementName);
end

if any(~isfinite(RawTime)) || any(diff(RawTime) <= 0)
    error('%s marker time must be finite and strictly increasing.', ...
        MovementName);
end

NumberOfFrames = numel(RawTime);
if NumberOfFrames <= 2*NTrim
    error('%s has too few frames to trim %d frames at each end.', ...
        MovementName, NTrim);
end

Indices = (NTrim + 1):(NumberOfFrames - NTrim);
TrimmedTime = RawTime(Indices);
ElapsedTime = TrimmedTime - TrimmedTime(1);
TimeStep = diff(TrimmedTime);

fprintf(['%s sampling: %.2f Hz median, dt range %.6f-%.6f s; ' ...
    'absolute time %.3f-%.3f s\n'], ...
    MovementName, 1/median(TimeStep), min(TimeStep), max(TimeStep), ...
    TrimmedTime(1), TrimmedTime(end));

for i = 1:numel(MarkerList)
    MarkerName = MarkerList{i};
    AxisNames = fieldnames(FilteredData.(MarkerName));
    HorizontalAxes = setdiff(AxisNames, {'Z'}, 'stable');

    if numel(HorizontalAxes) ~= 1 || ...
            ~isfield(RawData.(MarkerName), HorizontalAxes{1}) || ...
            ~isfield(RawData.(MarkerName), 'Z')
        error('Could not identify projected axes for %s in %s.', ...
            MarkerName, MovementName);
    end

    HorizontalAxis = HorizontalAxes{1};
    RawHorizontal = RawData.(MarkerName).(HorizontalAxis)(:);
    FilteredHorizontal = ...
        FilteredData.(MarkerName).(HorizontalAxis)(:);
    RawVertical = RawData.(MarkerName).Z(:);
    FilteredVertical = FilteredData.(MarkerName).Z(:);
    % Retained boundary samples need neighboring frames for differentiation.
    RawHorizontalAcceleration = ...
        DifferentiatePosition(RawHorizontal, RawTime);
    FilteredHorizontalAcceleration = ...
        DifferentiatePosition(FilteredHorizontal, FilteredTime);
    RawVerticalAcceleration = ...
        DifferentiatePosition(RawVertical, RawTime);
    FilteredVerticalAcceleration = ...
        DifferentiatePosition(FilteredVertical, FilteredTime);

    AccelerationData.(MarkerName).Time = ElapsedTime;
    AccelerationData.(MarkerName).HorizontalAxis = HorizontalAxis;
    AccelerationData.(MarkerName).RawHorizontal = ...
        RawHorizontalAcceleration(Indices);
    AccelerationData.(MarkerName).FilteredHorizontal = ...
        FilteredHorizontalAcceleration(Indices);
    AccelerationData.(MarkerName).RawVertical = ...
        RawVerticalAcceleration(Indices);
    AccelerationData.(MarkerName).FilteredVertical = ...
        FilteredVerticalAcceleration(Indices);
end
end

function Acceleration = DifferentiatePosition(Position, Time)
Velocity = gradient(Position(:), Time(:));
Acceleration = gradient(Velocity, Time(:));
end

function ReportFilteredAccelerationPeaks(GaitData, SLSData, MarkerList)
fprintf('\nPeak absolute filtered marker accelerations (diagnostic):\n');
for i = 1:numel(MarkerList)
    MarkerName = MarkerList{i};
    Gait = GaitData.(MarkerName);
    SLS = SLSData.(MarkerName);

    [GaitHorizontalPeak, GaitHorizontalIndex] = ...
        max(abs(Gait.FilteredHorizontal));
    [SLSHorizontalPeak, SLSHorizontalIndex] = ...
        max(abs(SLS.FilteredHorizontal));
    [GaitVerticalPeak, GaitVerticalIndex] = ...
        max(abs(Gait.FilteredVertical));
    [SLSVerticalPeak, SLSVerticalIndex] = ...
        max(abs(SLS.FilteredVertical));

    fprintf(['%-8s H(%s): Gait %.2f at %.2f s; SLS %.2f at %.2f s | ' ...
        'Z: Gait %.2f at %.2f s; SLS %.2f at %.2f s m/s^2\n'], ...
        MarkerName, Gait.HorizontalAxis, ...
        GaitHorizontalPeak, Gait.Time(GaitHorizontalIndex), ...
        SLSHorizontalPeak, SLS.Time(SLSHorizontalIndex), ...
        GaitVerticalPeak, Gait.Time(GaitVerticalIndex), ...
        SLSVerticalPeak, SLS.Time(SLSVerticalIndex));
end
end

function PlotMarkerAccelerationComparison( ...
    GaitData, SLSData, MarkerList, TimeLimits, FigureLabel, OutputFile)

FigureHandle = figure('Name', FigureLabel, 'Color', 'w', ...
    'Position', [80 80 1650 1000]);
Layout = tiledlayout(numel(MarkerList), 4, ...
    'TileSpacing', 'compact', 'Padding', 'compact');

for i = 1:numel(MarkerList)
    MarkerName = MarkerList{i};
    Gait = GaitData.(MarkerName);
    SLS = SLSData.(MarkerName);

    HorizontalLimit = CommonAccelerationLimit( ...
        Gait.RawHorizontal, Gait.FilteredHorizontal, ...
        SLS.RawHorizontal, SLS.FilteredHorizontal);
    VerticalLimit = CommonAccelerationLimit( ...
        Gait.RawVertical, Gait.FilteredVertical, ...
        SLS.RawVertical, SLS.FilteredVertical);

    PlotAccelerationPanel( ...
        Gait.Time, Gait.RawHorizontal, Gait.FilteredHorizontal, ...
        sprintf('%s - Gait horizontal (%s)', ...
            strrep(MarkerName, '_', ' '), Gait.HorizontalAxis), ...
        [0 0.447 0.741], HorizontalLimit, TimeLimits, i == 1);
    PlotAccelerationPanel( ...
        Gait.Time, Gait.RawVertical, Gait.FilteredVertical, ...
        sprintf('%s - Gait vertical (Z)', ...
            strrep(MarkerName, '_', ' ')), ...
        [0.850 0.325 0.098], VerticalLimit, TimeLimits, i == 1);
    PlotAccelerationPanel( ...
        SLS.Time, SLS.RawHorizontal, SLS.FilteredHorizontal, ...
        sprintf('%s - SLS horizontal (%s)', ...
            strrep(MarkerName, '_', ' '), SLS.HorizontalAxis), ...
        [0 0.447 0.741], HorizontalLimit, TimeLimits, i == 1);
    PlotAccelerationPanel( ...
        SLS.Time, SLS.RawVertical, SLS.FilteredVertical, ...
        sprintf('%s - SLS vertical (Z)', ...
            strrep(MarkerName, '_', ' ')), ...
        [0.850 0.325 0.098], VerticalLimit, TimeLimits, i == 1);
end

if TimeLimits(2) <= 2
    TickStep = 0.2;
else
    TickStep = 2;
end
AllAxes = findall(FigureHandle, 'Type', 'axes');
for i = 1:numel(AllAxes)
    AllAxes(i).Toolbar.Visible = 'off';
    xlim(AllAxes(i), TimeLimits);
    xticks(AllAxes(i), 0:TickStep:TimeLimits(2));
end

xlabel(Layout, 'Elapsed time from first analyzed frame (s)');
sgtitle(Layout, sprintf( ...
    ['Marker accelerations - %s\n' ...
    'Common time and acceleration scales; raw vs filtered'], ...
    FigureLabel));
exportgraphics(FigureHandle, OutputFile, 'Resolution', 160);
fprintf('Saved marker acceleration graph: %s\n', OutputFile);
end

function Limit = CommonAccelerationLimit(varargin)
MaxAbs = 0;
for i = 1:nargin
    MaxAbs = max(MaxAbs, max(abs(varargin{i}), [], 'omitnan'));
end
if ~isfinite(MaxAbs) || MaxAbs == 0
    error('Could not determine a finite acceleration-axis range.');
end
Limit = 1.05 * MaxAbs;
end

function PlotAccelerationPanel( ...
    Time, RawAcceleration, FilteredAcceleration, ...
    PanelTitle, FilterColor, YLimit, TimeLimits, ShowLegend)

Axes = nexttile;
plot(Axes, Time, RawAcceleration, ...
    'Color', [0.72 0.72 0.72], 'LineWidth', 0.8);
hold(Axes, 'on');
plot(Axes, Time, FilteredAcceleration, ...
    'Color', FilterColor, 'LineWidth', 1.3);
title(Axes, PanelTitle);
ylabel(Axes, 'Acceleration (m/s^2)');
ylim(Axes, [-YLimit, YLimit]);
xlim(Axes, TimeLimits);
grid(Axes, 'on');
if ShowLegend
    legend(Axes, 'Raw', 'Filtered', 'Location', 'best');
end
end

function PlotMuboDAPAccelerations( ...
    OutputFile, BodyIDs, BodyLabels, MovementName, TimeLimit)
    % Formato padrão de saída do MuboDAP por frame:
    % Coluna 1: Time
    % Para cada corpo i (1..NumBodies), 9 colunas:
    % [x, y, theta, vx, vy, omega, ax, ay, alpha]
    Data = readmatrix(OutputFile);
    Data = Data(~isnan(Data(:,1)), :); % Remover linhas vazias ou cabeçalhos
    Time = Data(:, 1);
    Time = Time - Time(1);
    
    figure('Name', ['MuboDAP Body Accelerations - ' MovementName], 'Color', 'w', 'Position', [150 150 1200 750]);
    tiledlayout(numel(BodyIDs), 3, 'TileSpacing', 'compact', 'Padding', 'compact');
    
    for i = 1:numel(BodyIDs)
        bID = BodyIDs(i);
        baseCol = 1 + (bID - 1) * 9;
        
        ax    = Data(:, baseCol + 7);
        az    = Data(:, baseCol + 8);
        alpha = rad2deg(Data(:, baseCol + 9)); % Converter para deg/s^2 para leitura intuitiva
        
        % Linear X
        nexttile;
        plot(Time, ax, 'k', 'LineWidth', 1.3);
        xlim([0, TimeLimit]);
        title([BodyLabels{i} ' - Linear Acc X']);
        ylabel('m/s^2'); grid on;
        if i == numel(BodyIDs), xlabel('Time (s)'); end
        
        % Linear Z (Crítico para verificar a correção do Trunk Z!)
        nexttile;
        plot(Time, az, 'b', 'LineWidth', 1.3);
        xlim([0, TimeLimit]);
        title([BodyLabels{i} ' - Linear Acc Z']);
        ylabel('m/s^2'); grid on;
        if i == numel(BodyIDs), xlabel('Time (s)'); end
        
        % Angular Alpha
        nexttile;
        plot(Time, alpha, 'm', 'LineWidth', 1.3);
        xlim([0, TimeLimit]);
        title([BodyLabels{i} ' - Angular Acc \alpha']);
        ylabel('deg/s^2'); grid on;
        if i == numel(BodyIDs), xlabel('Time (s)'); end
    end
    sgtitle(['MuboDAP Rigid Body Accelerations - ' MovementName]);
end