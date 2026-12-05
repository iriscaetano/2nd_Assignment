
clear;
clc;
close all;

%% 1. PROJECT SETUP

ProjectFolder = fileparts(mfilename('fullpath'));
addpath(ProjectFolder);

dataFolder = fullfile(fileparts(ProjectFolder), 'Raw_Data');

ResultsFolder = fullfile(ProjectFolder, ...
    'Pre_Processing', 'Results');

if ~isfolder(ResultsFolder)
    mkdir(ResultsFolder);
end


%% 2. IMPORT EXPERIMENTAL DATA

ExperimentalData = ImportExperimentalData(dataFolder);


%% 3. MARKER PROCESSING

StaticMarkers = ProcessMarkerData(ExperimentalData.Static.Markers);
GaitMarkers = ProcessMarkerData(ExperimentalData.Gait.Markers);
SLSMarkers = ProcessMarkerData(ExperimentalData.SLS.Markers);

StaticMarkersSLS = ProjectToSagittal(StaticMarkers, 'SLS');
StaticMarkers = ProjectToSagittal(StaticMarkers, 'Static');
GaitMarkers = ProjectToSagittal(GaitMarkers, 'Gait');
SLSMarkers = ProjectToSagittal(SLSMarkers, 'SLS');


%% 4. MARKER FILTERING

% Select cutoffs automatically for each marker coordinate and filter each
% measured marker before calculating the derived model landmarks.

[StaticMarkers, StaticResidualResults] = ...
    FilterMarkerData(StaticMarkers);
[StaticMarkersSLS, StaticSLSResidualResults] = ...
    FilterMarkerData(StaticMarkersSLS);
[GaitMarkersFiltered, GaitResidualResults] = ...
    FilterMarkerData(GaitMarkers);
[SLSMarkersFiltered, SLSResidualResults] = ...
    FilterMarkerData(SLSMarkers);

% Compare Gait and SLS marker cutoff frequencies

PlotCutoffFrequencies(GaitResidualResults, SLSResidualResults);

% Save filtered marker data

save(fullfile(ResultsFolder, 'FilteredMarkerData.mat'), ...
    'StaticMarkers', 'StaticMarkersSLS', ...
    'GaitMarkersFiltered', 'SLSMarkersFiltered', ...
    'StaticResidualResults', 'StaticSLSResidualResults', ...
    'GaitResidualResults', 'SLSResidualResults');


%% 5. FORCE PLATE PROCESSING

ActivePlateNames.Static = {'FP2'};
ActivePlateNames.Gait = {'FP1', 'FP2', 'FP3'};
ActivePlateNames.SLS = {'FP2', 'FP3'};

ForcePlateCutoffFrequencies.Force = NaN;
ForcePlateCutoffFrequencies.Moment = 20;
ForcePlateCutoffFrequencies.COP = 10;
% Dynamic force cutoffs are shared and selected by residual analysis;
% CoP remains fixed at 10 Hz. The static force filter remains fixed.
StaticForcePlateCutoffFrequencies = ForcePlateCutoffFrequencies;
StaticForcePlateCutoffFrequencies.Force = 20;

% Adapt original field names to the names expected by the filter

StaticForceData = struct( ...
    'FP2', ExperimentalData.Static.ForcePlate2);

GaitForceData = struct( ...
    'FP1', ExperimentalData.Gait.ForcePlate1, ...
    'FP2', ExperimentalData.Gait.ForcePlate2, ...
    'FP3', ExperimentalData.Gait.ForcePlate3);

SLSForceData = struct( ...
    'FP2', ExperimentalData.SLS.ForcePlate2, ...
    'FP3', ExperimentalData.SLS.ForcePlate3);

% Filter force plate data

FilteredForcePlateData.Static = FilterForcePlateData( ...
    StaticForceData, 'Static', ...
    ActivePlateNames.Static, StaticForcePlateCutoffFrequencies);

FilteredForcePlateData.Gait = FilterForcePlateData( ...
    GaitForceData, 'Gait', ...
    ActivePlateNames.Gait, ForcePlateCutoffFrequencies);

FilteredForcePlateData.SLS = FilterForcePlateData( ...
    SLSForceData, 'SLS', ...
    ActivePlateNames.SLS, ForcePlateCutoffFrequencies);

save(fullfile(ResultsFolder, 'FilteredForcePlateData.mat'), ...
    'FilteredForcePlateData', 'ActivePlateNames');


%% 6. TRIM DYNAMIC TRIALS

% Remove the first and last 10 frames from Gait and SLS.
% Static data remain unchanged.
%
% The same frame indices are applied to:
% - Processed marker data
% - Filtered marker data
% - Raw force plate data
% - Filtered force plate data
%
% Original imported data in ExperimentalData remain unchanged.

NTrim = 10;

%% 5.1 COMPARE MOMENT CUTOFF CANDIDATES

MomentCutoffCandidates = [20 15 10];
MomentCutoffComparisonFolder = fullfile( ...
    ResultsFolder, 'Moment_Cutoff_Comparison');

CompareMomentCutoffs( ...
    GaitForceData, 'Gait', ActivePlateNames.Gait, ...
    MomentCutoffCandidates, NTrim, MomentCutoffComparisonFolder);

CompareMomentCutoffs( ...
    SLSForceData, 'SLS', ActivePlateNames.SLS, ...
    MomentCutoffCandidates, NTrim, MomentCutoffComparisonFolder);

[GaitMarkers, SLSMarkers, ...
 GaitMarkersFiltered, SLSMarkersFiltered, ...
 GaitForceData, SLSForceData, ...
 FilteredForcePlateData] = ...
    TrimDynamicTrials( ...
        GaitMarkers, SLSMarkers, ...
        GaitMarkersFiltered, SLSMarkersFiltered, ...
        GaitForceData, SLSForceData, ...
        FilteredForcePlateData, NTrim);

%% 6.1 PLOT RAW VS FILTERED FORCE-PLATE SIGNALS

ForcePlateComparisonFolder = fullfile( ...
    ResultsFolder, 'ForcePlate_Comparison');

CompareForcePlateSignals( ...
    GaitForceData, FilteredForcePlateData.Gait, ...
    'Gait', ActivePlateNames.Gait, ForcePlateComparisonFolder);

CompareForcePlateSignals( ...
    SLSForceData, FilteredForcePlateData.SLS, ...
    'SLS', ActivePlateNames.SLS, ForcePlateComparisonFolder);

CompareForcePlateSignals( ...
    StaticForceData, FilteredForcePlateData.Static, ...
    'Static', ActivePlateNames.Static, ForcePlateComparisonFolder);


%% 7. VERIFY TRIMMING

fprintf('\n========== TRIMMING VERIFICATION ==========\n');

fprintf('\nGait:\n');
fprintf('Markers: %d frames\n', ...
    numel(GaitMarkersFiltered.Time));
fprintf('FP1: %d frames\n', ...
    numel(FilteredForcePlateData.Gait.FP1.Time));
fprintf('FP2: %d frames\n', ...
    numel(FilteredForcePlateData.Gait.FP2.Time));
fprintf('FP3: %d frames\n', ...
    numel(FilteredForcePlateData.Gait.FP3.Time));

fprintf('\nSLS:\n');
fprintf('Markers: %d frames\n', ...
    numel(SLSMarkersFiltered.Time));
fprintf('FP2: %d frames\n', ...
    numel(FilteredForcePlateData.SLS.FP2.Time));
fprintf('FP3: %d frames\n', ...
    numel(FilteredForcePlateData.SLS.FP3.Time));

fprintf('\nStatic:\n');
fprintf('Markers: %d frames\n', ...
    numel(StaticMarkers.Time));
fprintf('Force FP2: %d frames\n', ...
    numel(FilteredForcePlateData.Static.FP2.Time));

fprintf('\n===========================================\n');


%% 8. FORCE PLATE CONFIGURATION

ForcePlateConfiguration.Static.FP2 = 'BothFeet';

ForcePlateConfiguration.Gait.FP1 = 'Left';
ForcePlateConfiguration.Gait.FP2 = 'Right';
ForcePlateConfiguration.Gait.FP3 = 'Left';

ForcePlateConfiguration.SLS.FP2 = 'Right';
ForcePlateConfiguration.SLS.FP3 = 'Left';


%% 9. EXPORT GROUND REACTION FORCES

% Moments in the MuboDAP GRF files must be zero because
% the measured plate moments are moments about the plate origin.

ExpectedMarkerTime.Gait = GaitMarkersFiltered.Time;
ExpectedMarkerTime.SLS = SLSMarkersFiltered.Time;

ExportInfo = ExportGroundReactionForces( ...
    FilteredForcePlateData, ExpectedMarkerTime, ...
    ActivePlateNames, ForcePlateConfiguration, ResultsFolder);


%% 10. BIOMECHANICAL MODEL

Model = DefineBiomechanicalModel();
Joints = DefineBiomechanicalJoints();

BodyMass = 66.2;

Anthropometry = DefineAnthropometricParameters( ...
    BodyMass, 'Female');


%% 11. STATIC TRIAL: SEGMENT LENGTHS AND INERTIAS

StaticLandmarkData = CalculateModelLandmarks( ...
    StaticMarkers, Model);

[~, StaticOrientationResults] = CalculateSegmentOrientations( ...
    StaticLandmarkData, Model);

StaticOrientationResults = NormalizeSegmentOrientations( ...
    StaticOrientationResults, StaticLandmarkData);

StaticCoMData = CalculateSegmentCentersOfMass( ...
    StaticLandmarkData, Model, Anthropometry);

StaticLandmarkDataSLS = CalculateModelLandmarks( ...
    StaticMarkersSLS, Model);

[~, StaticSLSOrientationResults] = CalculateSegmentOrientations( ...
    StaticLandmarkDataSLS, Model);

StaticSLSOrientationResults = NormalizeSegmentOrientations( ...
    StaticSLSOrientationResults, StaticLandmarkDataSLS);

StaticSLSCoMData = CalculateSegmentCentersOfMass( ...
    StaticLandmarkDataSLS, Model, Anthropometry);

[Model, SegmentLengthResults] = CalculateSegmentLengths( ...
    StaticLandmarkData, Model);

[Model, InertiaResults] = CalculateSegmentInertias( ...
    Model, Anthropometry);

save(fullfile(ResultsFolder, 'BodyProperties.mat'), ...
    'Model', 'Anthropometry', ...
    'SegmentLengthResults', 'InertiaResults');


%% 12. DYNAMIC TRIALS: GAIT AND SLS

GaitLandmarkData = CalculateModelLandmarks( ...
    GaitMarkersFiltered, Model);

SLSLandmarkData = CalculateModelLandmarks( ...
    SLSMarkersFiltered, Model);


%% 13. SEGMENT ORIENTATIONS

[~, GaitOrientationResults] = CalculateSegmentOrientations( ...
    GaitLandmarkData, Model);

[~, SLSOrientationResults] = CalculateSegmentOrientations( ...
    SLSLandmarkData, Model);

GaitOrientationResults = NormalizeSegmentOrientations( ...
    GaitOrientationResults, GaitLandmarkData);

SLSOrientationResults = NormalizeSegmentOrientations( ...
    SLSOrientationResults, SLSLandmarkData);


%% 14. SEGMENT CENTERS OF MASS

GaitCoMData = CalculateSegmentCentersOfMass( ...
    GaitLandmarkData, Model, Anthropometry);

SLSCoMData = CalculateSegmentCentersOfMass( ...
    SLSLandmarkData, Model, Anthropometry);


%% 15. JOINT ANGLES

GaitJointAngles = CalculateJointAngles( ...
    GaitOrientationResults, Joints);

SLSJointAngles = CalculateJointAngles( ...
    SLSOrientationResults, Joints);


%% 16. DRIVER GENERATION

GaitDriverData = GenerateDriverData( ...
    GaitCoMData, GaitOrientationResults, Joints);

SLSDriverData = GenerateDriverData( ...
    SLSCoMData, SLSOrientationResults, Joints);


%% 17. TRUNK HEIGHT CORRECTION

GaitDriverData = CorrectTrunkHeightForFootContact( ...
    GaitDriverData, Model, StaticLandmarkData, ...
    GaitOrientationResults, 'Gait');

SLSDriverData = CorrectTrunkHeightForFootContact( ...
    SLSDriverData, Model, StaticLandmarkData, ...
    SLSOrientationResults, 'SLS');


%% 18. VALIDATE AND PLOT DRIVERS

% Drivers are derived from the filtered marker data above. Do not apply
% another filter after the kinematic drivers have been generated.

ValidateDriverData(GaitDriverData, 'Gait');
ValidateDriverData(SLSDriverData, 'SLS');

GaitDriverFigure = PlotDriverData(GaitDriverData, 'Gait');
SLSDriverFigure = PlotDriverData(SLSDriverData, 'SLS');

exportgraphics(GaitDriverFigure, ...
    fullfile(ResultsFolder, 'GaitDrivers.png'), 'Resolution', 300);
exportgraphics(SLSDriverFigure, ...
    fullfile(ResultsFolder, 'SLSDrivers.png'), 'Resolution', 300);


%% 19. SAVE DRIVER DATA

save(fullfile(ResultsFolder, 'DriverData.mat'), ...
    'GaitDriverData', ...
    'SLSDriverData', ...
    'GaitJointAngles', 'SLSJointAngles', ...
    'GaitCoMData', 'SLSCoMData', ...
    'GaitOrientationResults', 'SLSOrientationResults');


%% 20. EXPORT DRIVER FILES

MuboDAPInputFolder = fullfile(ResultsFolder, 'MuboDAP_Input');

GaitFolder = fullfile(MuboDAPInputFolder, 'Gait');
SLSFolder = fullfile(MuboDAPInputFolder, 'SLS');

if ~isfolder(GaitFolder)
    mkdir(GaitFolder);
end

if ~isfolder(SLSFolder)
    mkdir(SLSFolder);
end

ExportDriverFiles(GaitDriverData, GaitFolder);
ExportDriverFiles(SLSDriverData, SLSFolder);


%% 21. GENERATE MUBODAP INPUT FILES

DriverActuationMode = 1;
MuscleActuationMode = 2;

% ==========================================
% DRIVER ACTUATION - MODE 1
% ==========================================

GenerateMuboDAPInput( ...
    Model, Joints, ...
    GaitLandmarkData, GaitCoMData, ...
    GaitOrientationResults, GaitDriverData, ...
    'Gait', GaitFolder, DriverActuationMode);

GenerateMuboDAPInput( ...
    Model, Joints, ...
    SLSLandmarkData, SLSCoMData, ...
    SLSOrientationResults, SLSDriverData, ...
    'SLS', SLSFolder, DriverActuationMode);


% ==========================================
% MUSCLE ACTUATION - MODE 2
% ==========================================

GenerateMuboDAPInput( ...
    Model, Joints, ...
    GaitLandmarkData, GaitCoMData, ...
    GaitOrientationResults, GaitDriverData, ...
    'Gait', GaitFolder, MuscleActuationMode);

GenerateMuboDAPInput( ...
    Model, Joints, ...
    SLSLandmarkData, SLSCoMData, ...
    SLSOrientationResults, SLSDriverData, ...
    'SLS', SLSFolder, MuscleActuationMode);

% Muscle calibration requires the subject-specific BodyTags file and
% a static-pose MuboDAP input in each movement's working directory.
ExportMuscleCalibrationInputs( ...
    Model, Joints, StaticLandmarkData, ...
    StaticCoMData, StaticOrientationResults, GaitFolder);

ExportMuscleCalibrationInputs( ...
    Model, Joints, StaticLandmarkDataSLS, ...
    StaticSLSCoMData, StaticSLSOrientationResults, SLSFolder);

%% 22. GROUND REFERENCE

GroundHeight = mean( ...
    StaticLandmarkData.Points.L_Heel.Z, 'omitnan');

save(fullfile(ResultsFolder, 'GroundReference.mat'), ...
    'GroundHeight');


%% 23. COMPLETION

disp(' ');
disp('==========================================');
disp('PRE-PROCESSING COMPLETED');
disp('==========================================');

disp(['Results saved in: ', ResultsFolder]);
disp('Drivers were generated from filtered marker data without driver-level filtering.');

%o
