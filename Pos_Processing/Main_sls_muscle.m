
%% ============================================================
%  SLS MUSCLE ACTUATION - POST-PROCESSING
%  MuboDAP vs EMG RMS
% =============================================================

clear;
clc;
close all;

fprintf('\n============================================\n');
fprintf(' SLS MUSCLE ACTUATION - POST-PROCESSING\n');
fprintf('============================================\n');


%% 1. PROJECT PATHS

ProjectFolder = fileparts(fileparts(mfilename('fullpath')));

PostProcessingFolder = fullfile(ProjectFolder, 'Post_Processing');
FunctionsFolder = fileparts(mfilename('fullpath'));

addpath(FunctionsFolder);

RawDataFolder = fullfile(ProjectFolder, 'Raw_Data', 'SLS');

MuboDAPFolder = fullfile(ProjectFolder, ...
    'MuboDAP outputs', 'SLS');

GeneratedInputFolder = fullfile(ProjectFolder, ...
    'Pre_Processing', 'Pre_Processing', 'Results', ...
    'MuboDAP_Input', 'SLS');

ResultsFolder = fullfile(PostProcessingFolder, 'Results', 'SLS');

if ~exist(ResultsFolder, 'dir')
    mkdir(ResultsFolder);
end


%% 2. INPUT FILES

MuboDAPFile = fullfile(MuboDAPFolder, ...
    'MuboDAP_input_MuscleActuation.msk');

EMGFiles = dir(fullfile(RawDataFolder, '*.txt'));

if isempty(EMGFiles)
    error('No EMG TXT files found in the SLS Raw_Data folder.');
end

FileNames = {EMGFiles.name};

RawIndex = contains(lower(FileNames), 'raw');

if nnz(RawIndex) ~= 1 || nnz(~RawIndex) ~= 1
    error('Could not uniquely identify the raw and RMS EMG files.');
end

RawEMGFile = fullfile(RawDataFolder, EMGFiles(RawIndex).name);
RMSEMGFile = fullfile(RawDataFolder, EMGFiles(~RawIndex).name);

fprintf('\nSelected files:\n');
fprintf('MuboDAP: %s\n', MuboDAPFile);
fprintf('EMG RMS: %s\n', RMSEMGFile);
fprintf('EMG raw: %s\n', RawEMGFile);

RequireFreshMuboDAPOutputs(GeneratedInputFolder, MuboDAPFolder, ...
    'MuboDAP_input_MuscleActuation.txt', ...
    {'MuboDAP_input_MuscleActuation.msk'});

%% 3. PARAMETERS

CutoffFrequency = 3; % Hz

MuscleNames = {
    'R_GastMed'
    'R_TibialAnt'
    'R_RectFem'
    'R_Semitend'
};


%% 4. IMPORT MUBODAP MUSCLE ACTUATION

fprintf('\n============================================\n');
fprintf(' IMPORTING MUBODAP DATA\n');
fprintf('============================================\n');

MuscleActuationData = ImportMuscleActuation(MuboDAPFile);


%% 5. IMPORT EMG RMS AND RAW DATA

fprintf('\n============================================\n');
fprintf(' IMPORTING EMG DATA\n');
fprintf('============================================\n');

EMGData = ImportEMG(RMSEMGFile, RawEMGFile);


%% 6. EXTRACT MUBODAP MUSCLE ACTIVATION

fprintf('\n============================================\n');
fprintf(' EXTRACTING MUSCLE ACTIVATION\n');
fprintf('============================================\n');

ActivationData = ExtractMuscleActivation( ...
    MuscleActuationData, MuscleNames);


%% 7. VALIDATE IMPORTED DATA

fprintf('\n============================================\n');
fprintf(' DATA VALIDATION\n');
fprintf('============================================\n');

fprintf('\nMuboDAP samples: %d\n', numel(ActivationData.Time));
fprintf('MuboDAP time: %.3f - %.3f s\n', ...
    ActivationData.Time(1), ActivationData.Time(end));

fprintf('\nEMG samples: %d\n', numel(EMGData.Time));
fprintf('EMG sampling frequency: %.1f Hz\n', ...
    EMGData.SamplingFrequency);

fprintf('EMG time: %.3f - %.3f s\n', ...
    EMGData.Time(1), EMGData.Time(end));


%% 8. ORIGINAL EMG RMS SIGNAL RANGES

fprintf('\n============================================\n');
fprintf(' ORIGINAL EMG RMS RANGES\n');
fprintf('============================================\n');

for m = 1:numel(MuscleNames)

    Muscle = MuscleNames{m};
    Signal = EMGData.RMS.(Muscle);

    fprintf('%s: %.3f - %.3f uV\n', ...
        Muscle, min(Signal), max(Signal));

end


%% 9. FILTER EMG RMS SIGNALS

fprintf('\n============================================\n');
fprintf(' FILTERING EMG RMS SIGNALS\n');
fprintf('============================================\n');

FilteredEMGData = FilterSLS_EMG( ...
    EMGData, CutoffFrequency);

%% 10. FILTERED EMG RMS SIGNAL RANGES

fprintf('\n============================================\n');
fprintf(' FILTERED EMG RMS RANGES\n');
fprintf('============================================\n');

for m = 1:numel(MuscleNames)

    Muscle = MuscleNames{m};
    Signal = FilteredEMGData.RMS.(Muscle);

    fprintf('%s: %.3f - %.3f uV\n', ...
        Muscle, min(Signal), max(Signal));

end


%% 11. TEMPORAL ALIGNMENT

fprintf('\n============================================\n');
fprintf(' TEMPORAL ALIGNMENT\n');
fprintf('============================================\n');

EMGTimeOffset = ActivationData.Time(1) - FilteredEMGData.Time(1);
EMGTimeAligned = FilteredEMGData.Time + EMGTimeOffset;

if EMGTimeAligned(1) > ActivationData.Time(1) + 1e-8 || ...
        EMGTimeAligned(end) < ActivationData.Time(end) - 1e-8
    error(['SLS EMG does not cover the trimmed MuboDAP interval. ' ...
        'Verify the EMG trial start and the 10-frame preprocessing trim.']);
end

fprintf('MuboDAP: %.3f - %.3f s\n', ...
    ActivationData.Time(1), ActivationData.Time(end));

fprintf('EMG aligned: %.3f - %.3f s\n', ...
    EMGTimeAligned(1), EMGTimeAligned(end));


%% 12. SEGMENT SLS REPETITIONS

fprintf('\n============================================\n');
fprintf(' SEGMENTING SLS REPETITIONS\n');
fprintf('============================================\n');

RepetitionData = SegmentSLSRepetitions( ...
    ActivationData, FilteredEMGData, EMGTimeOffset);


%% 13. NORMALIZE MUSCLE SIGNALS

fprintf('\n============================================\n');
fprintf(' NORMALIZING MUSCLE SIGNALS\n');
fprintf('============================================\n');

NormalizedData = NormalizeSLSMuscleSignals( ...
    RepetitionData, MuscleNames);


%% 14. PLOT MUSCLE COMPARISONS

fprintf('\n============================================\n');
fprintf(' GENERATING MUSCLE COMPARISON PLOTS\n');
fprintf('============================================\n');

ComparisonFigureFolder = fullfile( ...
    ResultsFolder, 'Muscle_Comparisons');

if ~exist(ComparisonFigureFolder, 'dir')
    mkdir(ComparisonFigureFolder);
end

PlotSLSMuscleComparison( ...
    NormalizedData, MuscleNames, ComparisonFigureFolder);


%% 15. SAVE IMPORTED AND FILTERED DATA

fprintf('\n============================================\n');
fprintf(' SAVING INTERMEDIATE DATA\n');
fprintf('============================================\n');

save(fullfile(ResultsFolder, ...
    'MuscleActuation_SLS_ImportedData.mat'), ...
    'MuscleActuationData', ...
    'EMGData', ...
    'FilteredEMGData', ...
    'ActivationData', ...
    'RepetitionData', ...
    'NormalizedData', ...
    'EMGTimeOffset', ...
    'CutoffFrequency', ...
    'MuscleNames');


%% 16. FINAL SUMMARY

fprintf('\n============================================\n');
fprintf(' SLS POST-PROCESSING COMPLETED\n');
fprintf('============================================\n');

fprintf('\nNumber of repetitions: %d\n', ...
    RepetitionData.NRepetitions);

fprintf('EMG filter: Butterworth low-pass\n');
fprintf('Filter order: 2\n');
fprintf('Cutoff frequency: %.1f Hz\n', CutoffFrequency);

for r = 1:RepetitionData.NRepetitions

    fprintf('\nRepetition %d:\n', r);

    fprintf('Time: %.3f - %.3f s\n', ...
        RepetitionData.Repetitions(r).Time(1), ...
        RepetitionData.Repetitions(r).Time(end));

    fprintf('Samples: %d\n', ...
        numel(RepetitionData.Repetitions(r).Time));

end

fprintf('\nResults saved in:\n%s\n', ResultsFolder);

fprintf('\n============================================\n');
fprintf(' END OF SLS MUSCLE POST-PROCESSING\n');
fprintf('============================================\n');
