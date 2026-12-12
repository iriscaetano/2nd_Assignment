
%% ============================================================
%  MUBODAP - MUSCLE ACTUATION POST-PROCESSING
%  GAIT
% =============================================================

clear;
clc;
close all;

fprintf('\n============================================\n');
fprintf(' MUSCLE ACTUATION - GAIT POST-PROCESSING\n');
fprintf('============================================\n\n');

%% 1. PATHS

ProjectFolder = fileparts(fileparts(mfilename('fullpath')));

PostProcessingFolder = fullfile(ProjectFolder, 'Post_Processing');
FunctionsFolder = fileparts(mfilename('fullpath'));

MuboDAPFolder = fullfile(ProjectFolder, ...
    'MuboDAP outputs', 'Gait');

RawDataFolder = fullfile(ProjectFolder, 'Raw_Data', 'Gait');

ResultsFolder = fullfile(PostProcessingFolder, ...
    'Results', 'Gait');

FiguresFolder = fullfile(ResultsFolder, 'Figures');
TablesFolder = fullfile(ResultsFolder, 'Tables');

if ~exist(ResultsFolder, 'dir')
    mkdir(ResultsFolder);
end

if ~exist(FiguresFolder, 'dir')
    mkdir(FiguresFolder);
end

if ~exist(TablesFolder, 'dir')
    mkdir(TablesFolder);
end

addpath(genpath(FunctionsFolder));

%% 2. INPUT FILES

MSKFile = fullfile(MuboDAPFolder, ...
    'MuboDAP_input_MuscleActuation.msk');

EMGFile = fullfile(RawDataFolder, ...
    'Trial_2_Gait_2.txt');

RawEMGFile = fullfile(RawDataFolder, ...
    'Trial_2_raw_Gait_2.txt');

if ~isfile(MSKFile)
    error('MuboDAP .msk file not found: %s', MSKFile);
end

if ~isfile(EMGFile)
    error('Processed EMG file not found: %s', EMGFile);
end

if ~isfile(RawEMGFile)
    error('Raw EMG file not found: %s', RawEMGFile);
end

%% 3. GENERAL PARAMETERS

BodyMass = 66.2; 

SamplingFrequency_MuboDAP = 100;
SamplingFrequency_EMG = 2000;

NPoints = 101;
% Right gait cycle: FP2 initial contact to the next right heel strike.
CycleStart = 10.400;
CycleEnd = 11.440;

MuscleNames = { ...
    'R_GastMed', ...
    'R_TibialAnt', ...
    'R_RectFem', ...
    'R_Semitend'};

EMGNames = { ...
    'R Medial Gastrocnemius', ...
    'R Tibialis Anterior', ...
    'R Rectus Femoris', ...
    'R Semitendinosus'};

%% 4. IMPORT MUBODAP MUSCLE ACTUATION

fprintf('Importing MuboDAP muscle actuation data...\n');

MuscleData = ImportMuscleActuation(MSKFile);

%% 5. IMPORT EXPERIMENTAL EMG

fprintf('Importing experimental EMG data...\n');

EMGData = ImportEMG(EMGFile, RawEMGFile);

%% 6. EXTRACT MUSCLE ACTIVATION

fprintf('Extracting muscle activation signals...\n');

ActivationData = ExtractMuscleActivation( ...
    MuscleData, MuscleNames);


%% 7. TEMPORAL ALIGNMENT

% The model includes a pre-contact sample at 10.390 s; align the zero-based
% EMG segment to initial contact, not to that preceding model sample.
EMGTimeOffset = CycleStart - EMGData.Time(1);

EMGData.TimeAligned = EMGData.Time + EMGTimeOffset;

fprintf('\nTemporal alignment:\n');
fprintf('MuboDAP: %.4f - %.4f s\n', ...
    MuscleData.Time(1), MuscleData.Time(end));
fprintf('EMG:     %.4f - %.4f s\n', ...
    EMGData.TimeAligned(1), EMGData.TimeAligned(end));

%% 8. INTERPOLATION AND NORMALIZATION

fprintf('\nAligning and normalizing muscle signals...\n');

ComparisonData = CompareMuscleSignals( ...
    ActivationData, EMGData, MuscleNames, EMGTimeOffset, ...
    CycleStart, CycleEnd, NPoints);

%% 9. PLOT COMPARISONS

fprintf('\nGenerating muscle comparison plots...\n');

PlotMuscleEMGComparison( ...
    ComparisonData, MuscleNames, FiguresFolder);

%% 10. EXPORT COMPARISON TABLE

ComparisonTable = table( ...
    ComparisonData.Time, ...
    ComparisonData.TimeNormalized, ...
    'VariableNames', {'Time_s', 'NormalizedTime_percent'});

for i = 1:numel(MuscleNames)

    CurrentMuscle = MuscleNames{i};
    MuscleResult = ComparisonData.Muscles.(CurrentMuscle);

    ComparisonTable.([CurrentMuscle '_EMG_pct']) = ...
        MuscleResult.EMGNormalized;

    ComparisonTable.([CurrentMuscle '_Model_pct']) = ...
        MuscleResult.ModelNormalized;

    ComparisonTable.([CurrentMuscle '_EMG_raw_uV']) = ...
        MuscleResult.EMGRaw;

    ComparisonTable.([CurrentMuscle '_Model_raw']) = ...
        MuscleResult.ModelRaw;
end

CSVFile = fullfile(TablesFolder, ...
    'Gait_MuscleActuation_EMG_Comparison.csv');

writetable(ComparisonTable, CSVFile);

%% 11. SAVE MATLAB RESULTS

MATFile = fullfile(ResultsFolder, ...
    'MuscleActuation_Gait_Results.mat');

save(MATFile, ...
    'MuscleData', ...
    'EMGData', ...
    'ActivationData', ...
    'ComparisonData', ...
    'ComparisonTable', ...
    '-v7.3');

%% 12. SUMMARY

fprintf('\n============================================\n');
fprintf(' MUSCLE ACTUATION POST-PROCESSING COMPLETED\n');
fprintf('============================================\n');

fprintf('Muscles compared: %d\n', numel(MuscleNames));
fprintf('Comparison samples: %d\n', numel(ComparisonData.Time));
fprintf('Normalized interval: 0 - 100 %%\n');

fprintf('\nResults saved in:\n%s\n', ResultsFolder);
