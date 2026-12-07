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
    FilterMarkerData(SLSMarkers); %mudei para 4Hz para teste

% Compare Gait and SLS marker cutoff frequencies

PlotCutoffFrequencies(GaitResidualResults, SLSResidualResults);

% SLS: corte comum para marcadores e forças.
% A análise residual por coordenada continua a definir o corte: usa-se o
% menor dos cortes ótimos do SLS, aplicado a todos os marcadores E às GRF.
% Com cortes diferentes (marcadores 6.5-9 Hz, forças ~17 Hz) a GRF tem
% conteúdo (ex.: impacto do calcanhar aos 146.4 s) que a cinemática não
% consegue reproduzir, e a diferença aparece nos drivers do tronco.
% (Bisseling & Hof 2006; Kristianslund et al. 2012)
SLSCutoffList = [];
SLSMarkerNames = fieldnames(SLSResidualResults);
for i = 1:numel(SLSMarkerNames)
    AxisList = fieldnames(SLSResidualResults.(SLSMarkerNames{i}));
    for j = 1:numel(AxisList)
        SLSCutoffList(end+1) = ...
            SLSResidualResults.(SLSMarkerNames{i}).(AxisList{j}).OptimalCutoffFrequency; %#ok<SAGROW>
    end
end
SLSCommonCutoff = min(SLSCutoffList);
fprintf('\nSLS common cutoff (markers + GRF): %.2f Hz\n', SLSCommonCutoff);

SLSMarkersFiltered = FilterMarkerData(SLSMarkers, SLSCommonCutoff);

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

ForcePlateConfiguration.Static.FP2 = 'BothFeet';

ForcePlateConfiguration.Gait.FP1 = 'Left';
ForcePlateConfiguration.Gait.FP2 = 'Right';
ForcePlateConfiguration.Gait.FP3 = 'Left';

ForcePlateConfiguration.SLS.FP2 = 'Right';
ForcePlateConfiguration.SLS.FP3 = 'Left';

ForcePlateCutoffFrequencies.Force = NaN;
ForcePlateCutoffFrequencies.COP = NaN;
% NaN selects automatic, plate-specific residual analysis:
% Force 1-45 Hz (noise 25-40 Hz); CoP 1-20 Hz (noise 10-18 Hz).
% CoP gaps are filled before filtering. Plate-origin moments are not used.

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
    ActivePlateNames.Static, ForcePlateCutoffFrequencies);

FilteredForcePlateData.Gait = FilterForcePlateData( ...
    GaitForceData, 'Gait', ...
    ActivePlateNames.Gait, ForcePlateCutoffFrequencies);

% SLS: forças com o mesmo corte dos marcadores (CoP continua automático)
SLSForcePlateCutoffFrequencies.Force = SLSCommonCutoff;
SLSForcePlateCutoffFrequencies.COP = NaN;

FilteredForcePlateData.SLS = FilterForcePlateData( ...
    SLSForceData, 'SLS', ...
    ActivePlateNames.SLS, SLSForcePlateCutoffFrequencies);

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


%% 9. EXPORT GROUND REACTION FORCES

% MuboDAP's sagittal-plane n is the free moment about the vertical axis.
% The plate-origin moments are already represented by the exported CoP,
% so n is zero to avoid applying the same effect twice.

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


%% 18. VALIDATE DRIVERS

% Drivers are derived from the filtered marker data above. Do not apply
% another filter after the kinematic drivers have been generated.

ValidateDriverData(GaitDriverData, 'Gait');
ValidateDriverData(SLSDriverData, 'SLS');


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