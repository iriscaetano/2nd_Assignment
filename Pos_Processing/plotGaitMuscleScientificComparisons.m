function Summary = plotGaitMuscleScientificComparisons(Inputs, OutputFolder)
% PLOTGAITMUSCLESCIENTIFICCOMPARISONS
% Creates publication-style EMG and MuboDAP muscle plots for a supplied
% gait-cycle interval. Inputs are supplied independently for each muscle.
% With no input arguments, uses the Gait files and settings in this project.
%
% Required top-level inputs:
%   Inputs.CycleStart_s
%   Inputs.CycleEnd_s
%   Inputs.BodyMass_kg
%   Inputs.MuboDAPForceUnits       'N' (must be confirmed by the caller)
%
% Required fields for each Inputs.Muscles.<MuscleKey>:
%   RawEMGFile, RMSEMGFile, MuboDAPMSKFile
%   EMGTimeOffset_s, MuboDAPTimeOffset_s
%   EMGUnits                       e.g. 'uV'
%
% EMG files are tab-delimited text with one header row. They may contain
% time plus one signal column, or time plus the four channels in the order
% used by ImportEMG. Optional EMGChannelIndex selects one of those channels.
% Time offsets are added to source timestamps to align them to the cycle
% event timestamps. No signals are resampled or extrapolated.
%
% Optional force-reference fields for a muscle:
%   LiteratureForceFile            CSV with GaitCyclePercent,MuscleForce
%   LiteratureTask                 'gait'
%   LiteratureForceDefinition      'total muscle force'
%   LiteratureUnits                'N' or 'BW'
%   LiteratureCompatibilityConfirmed logical true only after source review
%
% Optional literature EMG-profile field:
%   LiteratureEMGProfileFile       WebPlotDigitizer CSV from the literature
%                                  normalized-EMG mean curve. Accepted
%                                  columns: GaitCyclePercent,MeanEMG or X,Y.
% Headerless semicolon-delimited files with decimal commas are also accepted.
% Points are sorted by cycle percentage; out-of-range points are excluded.
% The literature EMG and MuboDAP activation are separately peak-normalized
% for a shape comparison; their absolute amplitudes are not equivalent.
% For no-argument runs, place files named
% Literature_EMG_Profile_<MuscleKey>.csv in Literature_Reference_CSV.
%
% Only references explicitly confirmed as compatible are included in the
% force comparison. Muscle Actuation variable Ft is used as total force.

MuscleKeys = {'R_GastMed', 'R_TibialAnt', 'R_RectFem', 'R_Semitend'};
MuscleLabels = { ...
    'Medial gastrocnemius', ...
    'Tibialis anterior', ...
    'Rectus femoris', ...
    'Semitendinosus'};
ChannelIndices = 1:4;
Gravity_m_per_s2 = 9.81;

if nargin == 0
    [Inputs, OutputFolder] = defaultGaitInputs(MuscleKeys);
elseif nargin ~= 2 || ~isstruct(Inputs)
    error(['Usage: Summary = plotGaitMuscleScientificComparisons(Inputs, ' ...
        'OutputFolder). Call without arguments to use this project''s ' ...
        'default Gait files.']);
end
OutputFolder = normalizePath(OutputFolder, 'OutputFolder');
if ~isfield(Inputs, 'CycleStart_s') || ...
        ~isfield(Inputs, 'CycleEnd_s') || ...
        ~isfield(Inputs, 'BodyMass_kg') || ...
        ~isfield(Inputs, 'MuboDAPForceUnits') || ...
        ~isfield(Inputs, 'Muscles')
    error(['Inputs must define CycleStart_s, CycleEnd_s, BodyMass_kg, ' ...
        'MuboDAPForceUnits, and a Muscles struct.']);
end
CycleStart_s = Inputs.CycleStart_s;
CycleEnd_s = Inputs.CycleEnd_s;
BodyMass_kg = Inputs.BodyMass_kg;
if ~isscalar(CycleStart_s) || ~isfinite(CycleStart_s) || ...
        ~isscalar(CycleEnd_s) || ~isfinite(CycleEnd_s) || ...
        CycleEnd_s <= CycleStart_s
    error('CycleStart_s and CycleEnd_s must define a finite, positive interval.');
end
if ~isscalar(BodyMass_kg) || ~isfinite(BodyMass_kg) || BodyMass_kg <= 0
    error('BodyMass_kg must be a positive finite scalar.');
end
if ~strcmpi(string(Inputs.MuboDAPForceUnits), "N")
    error('MuboDAP force units must be explicitly confirmed as N.');
end
if ~isstruct(Inputs.Muscles)
    error('Inputs.Muscles must be a struct with one entry per muscle.');
end

PdfFolder = fullfile(OutputFolder, 'PDF');
PngFolder = fullfile(OutputFolder, 'PNG');
DataFolder = fullfile(OutputFolder, 'Data_Gait');
Folders = {PdfFolder, PngFolder, DataFolder};
for iFolder = 1:numel(Folders)
    if ~isfolder(Folders{iFolder})
        mkdir(Folders{iFolder});
    end
end

CycleData = struct();
ReferenceData = struct();
Summary = struct();
Summary.GeneratedFigures = {};
Summary.GeneratedData = {};
Summary.SkippedFigures = {};
Summary.SkippedLiteratureComparisons = {};
Summary.SkippedLiteratureEMGComparisons = {};
Summary.CycleStart_s = CycleStart_s;
Summary.CycleEnd_s = CycleEnd_s;
Summary.CycleDuration_s = CycleEnd_s - CycleStart_s;
Summary.TimeOffsets = struct();

for iMuscle = 1:numel(MuscleKeys)
    MuscleKey = MuscleKeys{iMuscle};
    if ~isfield(Inputs.Muscles, MuscleKey)
        error('Inputs.Muscles.%s is required.', MuscleKey);
    end
    MuscleInput = Inputs.Muscles.(MuscleKey);
    RequiredFields = { ...
        'RawEMGFile', 'RMSEMGFile', 'MuboDAPMSKFile', ...
        'EMGTimeOffset_s', 'MuboDAPTimeOffset_s', 'EMGUnits'};
    for iField = 1:numel(RequiredFields)
        if ~isfield(MuscleInput, RequiredFields{iField})
            error('%s is missing required field %s.', ...
                MuscleKey, RequiredFields{iField});
        end
    end
    MuscleInput.RawEMGFile = normalizePath( ...
        MuscleInput.RawEMGFile, [MuscleKey, '.RawEMGFile']);
    MuscleInput.RMSEMGFile = normalizePath( ...
        MuscleInput.RMSEMGFile, [MuscleKey, '.RMSEMGFile']);
    MuscleInput.MuboDAPMSKFile = normalizePath( ...
        MuscleInput.MuboDAPMSKFile, [MuscleKey, '.MuboDAPMSKFile']);
    if isstring(MuscleInput.EMGUnits) && isscalar(MuscleInput.EMGUnits)
        MuscleInput.EMGUnits = char(MuscleInput.EMGUnits);
    end
    if ~ischar(MuscleInput.EMGUnits) || isempty(MuscleInput.EMGUnits)
        error('%s.EMGUnits must be a non-empty unit label.', MuscleKey);
    end
    Inputs.Muscles.(MuscleKey) = MuscleInput;
    ValidateOffset(MuscleInput.EMGTimeOffset_s, ...
        [MuscleKey, '.EMGTimeOffset_s']);
    ValidateOffset(MuscleInput.MuboDAPTimeOffset_s, ...
        [MuscleKey, '.MuboDAPTimeOffset_s']);

    if isfield(MuscleInput, 'EMGChannelIndex')
        EMGChannelIndex = MuscleInput.EMGChannelIndex;
    else
        EMGChannelIndex = ChannelIndices(iMuscle);
    end
    if ~isscalar(EMGChannelIndex) || ~isfinite(EMGChannelIndex) || ...
            EMGChannelIndex ~= fix(EMGChannelIndex) || ...
            EMGChannelIndex < 1 || EMGChannelIndex > 4
        error('%s.EMGChannelIndex must be an integer from 1 to 4.', ...
            MuscleKey);
    end

    [RawTime_s, RawSignal] = readEMGSignal( ...
        MuscleInput.RawEMGFile, EMGChannelIndex);
    [RMSTime_s, RMSSignal] = readEMGSignal( ...
        MuscleInput.RMSEMGFile, EMGChannelIndex);
    if any(RMSSignal < 0)
        error('RMS EMG for %s contains negative values.', MuscleKey);
    end

    MuboDAPData = ImportMuscleActuation(MuscleInput.MuboDAPMSKFile);
    if ~isfield(MuboDAPData.Muscles, MuscleKey)
        error('Muscle %s is missing from %s.', ...
            MuscleKey, MuscleInput.MuboDAPMSKFile);
    end
    if ~isfield(MuboDAPData.Muscles.(MuscleKey), 'a') || ...
            ~isfield(MuboDAPData.Muscles.(MuscleKey), 'Ft')
        error('Muscle %s must have MuboDAP variables a and Ft.', MuscleKey);
    end

    [RawPercent, RawInCycle, RawTimeInCycle] = selectCycleSamples( ...
        RawTime_s, RawSignal, MuscleInput.EMGTimeOffset_s, ...
        CycleStart_s, CycleEnd_s, [MuscleKey, ' raw EMG']);
    [RMSPercent, RMSInCycle, RMSTimeInCycle] = selectCycleSamples( ...
        RMSTime_s, RMSSignal, MuscleInput.EMGTimeOffset_s, ...
        CycleStart_s, CycleEnd_s, [MuscleKey, ' RMS EMG']);
    [MuboPercent, ActivationInCycle, MuboTimeInCycle] = selectCycleSamples( ...
        MuboDAPData.Time, MuboDAPData.Muscles.(MuscleKey).a, ...
        MuscleInput.MuboDAPTimeOffset_s, CycleStart_s, CycleEnd_s, ...
        [MuscleKey, ' MuboDAP activation']);
    [ForcePercent, ForceInCycle, ForceTimeInCycle] = selectCycleSamples( ...
        MuboDAPData.Time, MuboDAPData.Muscles.(MuscleKey).Ft, ...
        MuscleInput.MuboDAPTimeOffset_s, CycleStart_s, CycleEnd_s, ...
        [MuscleKey, ' MuboDAP Ft']);

    if any(ActivationInCycle < 0) || any(ActivationInCycle > 1)
        error('MuboDAP activation a for %s falls outside [0, 1].', MuscleKey);
    end
    EMGMaximum = max(RMSInCycle);
    if ~isfinite(EMGMaximum) || EMGMaximum <= 0
        error('Cannot peak-normalize %s RMS: cycle maximum must be positive.', ...
            MuscleKey);
    end
    RMSNormalized = RMSInCycle ./ EMGMaximum;

    CycleData.(MuscleKey).RawPercent = RawPercent;
    CycleData.(MuscleKey).RawSignal = RawInCycle;
    CycleData.(MuscleKey).RawTime_s = RawTimeInCycle;
    CycleData.(MuscleKey).RMSPercent = RMSPercent;
    CycleData.(MuscleKey).RMSSignal = RMSInCycle;
    CycleData.(MuscleKey).RMSTime_s = RMSTimeInCycle;
    CycleData.(MuscleKey).RMSNormalized = RMSNormalized;
    CycleData.(MuscleKey).ActivationPercent = MuboPercent;
    CycleData.(MuscleKey).Activation = ActivationInCycle;
    CycleData.(MuscleKey).ActivationTime_s = MuboTimeInCycle;
    CycleData.(MuscleKey).ForcePercent = ForcePercent;
    CycleData.(MuscleKey).Force_N = ForceInCycle;
    CycleData.(MuscleKey).ForceTime_s = ForceTimeInCycle;
    CycleData.(MuscleKey).EMGUnits = MuscleInput.EMGUnits;
    CycleData.(MuscleKey).RMSMaximum = EMGMaximum;

    Summary.TimeOffsets.(MuscleKey).EMG_s = MuscleInput.EMGTimeOffset_s;
    Summary.TimeOffsets.(MuscleKey).MuboDAP_s = ...
        MuscleInput.MuboDAPTimeOffset_s;

    Summary.GeneratedData{end+1} = writeCycleSignal( ...
        DataFolder, ['Gait_EMG_Raw_', MuscleKey], ...
        RawTimeInCycle, RawPercent, RawInCycle, 'Amplitude');
    Summary.GeneratedData{end+1} = writeCycleSignal( ...
        DataFolder, ['Gait_EMG_RMS_', MuscleKey], ...
        RMSTimeInCycle, RMSPercent, RMSInCycle, 'RMSAmplitude');
    Summary.GeneratedData{end+1} = writeCycleSignal( ...
        DataFolder, ['Gait_MuboDAP_Activation_', MuscleKey], ...
        MuboTimeInCycle, MuboPercent, ActivationInCycle, 'Activation_a');
    Summary.GeneratedData{end+1} = writeCycleSignal( ...
        DataFolder, ['Gait_MuboDAP_Force_', MuscleKey], ...
        ForceTimeInCycle, ForcePercent, ForceInCycle, 'Ft_N');

    [ReferenceData.(MuscleKey), SkipReason] = readCompatibleReference( ...
        MuscleInput, ForcePercent, ForceTimeInCycle, ForceInCycle, BodyMass_kg, ...
        Gravity_m_per_s2, DataFolder, MuscleKey);
    if ~isempty(SkipReason)
        Summary.SkippedLiteratureComparisons{end+1} = ...
            [MuscleKey, ': ', SkipReason];
    elseif ReferenceData.(MuscleKey).Available
        Summary.GeneratedData = [Summary.GeneratedData, ...
            ReferenceData.(MuscleKey).DataFiles];
    end

    [LiteratureEMGData.(MuscleKey), EMGReferenceSkipReason] = ...
        readLiteratureEMGProfile( ...
            MuscleInput, MuboPercent, MuboTimeInCycle, ActivationInCycle, ...
            DataFolder, MuscleKey);
    if ~isempty(EMGReferenceSkipReason)
        Summary.SkippedLiteratureEMGComparisons{end+1} = ...
            [MuscleKey, ': ', EMGReferenceSkipReason];
    elseif LiteratureEMGData.(MuscleKey).Available
        Summary.GeneratedData = [Summary.GeneratedData, ...
            LiteratureEMGData.(MuscleKey).DataFiles];
    end
end

FigureNames = { ...
    'Gait_Experimental_EMG_Raw_and_RMS', ...
    'Gait_EMG_RMS_vs_MuboDAP_Activation'};
Figure = plotEMGAndRMS(CycleData, MuscleKeys, MuscleLabels, PdfFolder, PngFolder);
Summary.GeneratedFigures{end+1} = FigureNames{1};
close(Figure);
Figure = plotEMGAndActivation( ...
    CycleData, MuscleKeys, MuscleLabels, PdfFolder, PngFolder);
Summary.GeneratedFigures{end+1} = FigureNames{2};
close(Figure);

AvailableReferences = false(1, numel(MuscleKeys));
for iMuscle = 1:numel(MuscleKeys)
    AvailableReferences(iMuscle) = ...
        ReferenceData.(MuscleKeys{iMuscle}).Available;
end
if any(AvailableReferences)
    FigureName = 'Gait_MuboDAP_Muscle_Forces_vs_Literature';
    Figure = plotMuscleForceComparisons( ...
        ReferenceData, MuscleKeys, MuscleLabels, ...
        AvailableReferences, PdfFolder, PngFolder);
    Summary.GeneratedFigures{end+1} = FigureName;
    close(Figure);
else
    Summary.SkippedFigures = { ...
        ['Gait_MuboDAP_Muscle_Forces_vs_Literature: no compatible ' ...
         'quantitative muscle-force reference data were provided']};
end

AvailableLiteratureEMG = false(1, numel(MuscleKeys));
for iMuscle = 1:numel(MuscleKeys)
    AvailableLiteratureEMG(iMuscle) = ...
        LiteratureEMGData.(MuscleKeys{iMuscle}).Available;
end
if any(AvailableLiteratureEMG)
    FigureName = 'Gait_MuboDAP_Activation_vs_Literature_EMG';
    Figure = plotMuboDAPActivationVsLiteratureEMG( ...
        CycleData, LiteratureEMGData, MuscleKeys, MuscleLabels, ...
        AvailableLiteratureEMG, PdfFolder, PngFolder);
    Summary.GeneratedFigures{end+1} = FigureName;
    close(Figure);
else
    Summary.SkippedFigures{end+1} = ...
        ['Gait_MuboDAP_Activation_vs_Literature_EMG: no digitized ' ...
         'literature EMG profiles were supplied'];
end

fprintf('\nGait muscle figures generated in:\n%s\n', OutputFolder);
fprintf('Figures generated: %d\n', numel(Summary.GeneratedFigures));
fprintf('Per-curve CSV files generated: %d\n', numel(Summary.GeneratedData));
if ~isempty(Summary.SkippedLiteratureComparisons)
    fprintf('Muscle-force literature comparisons skipped for %d muscle(s).\n', ...
        numel(Summary.SkippedLiteratureComparisons));
end
end

function [Inputs, OutputFolder] = defaultGaitInputs(MuscleKeys)
FunctionFolder = fileparts(mfilename('fullpath'));
ProjectFolder = fileparts(FunctionFolder);
RawDataFolder = fullfile(ProjectFolder, 'Raw_Data', 'Gait');
MuboDAPFile = fullfile(ProjectFolder, 'MuboDAP outputs', 'Gait', ...
    'MuboDAP_input_MuscleActuation.msk');
RawEMGFile = fullfile(RawDataFolder, 'Trial_2_raw_Gait_2.txt');
RMSEMGFile = fullfile(RawDataFolder, 'Trial_2_Gait_2.txt');

Inputs = struct();
Inputs.CycleStart_s = 10.400;
Inputs.CycleEnd_s = 11.440;
Inputs.BodyMass_kg = 66.2;
Inputs.MuboDAPForceUnits = 'N';
Inputs.Muscles = struct();
for iMuscle = 1:numel(MuscleKeys)
    Muscle = struct();
    Muscle.RawEMGFile = RawEMGFile;
    Muscle.RMSEMGFile = RMSEMGFile;
    Muscle.MuboDAPMSKFile = MuboDAPFile;
    Muscle.EMGTimeOffset_s = 10.4;
    Muscle.MuboDAPTimeOffset_s = 0;
    Muscle.EMGUnits = 'uV';
    Muscle.EMGChannelIndex = iMuscle;
    Inputs.Muscles.(MuscleKeys{iMuscle}) = Muscle;
end

OutputFolder = fullfile(ProjectFolder, 'Post_Processing', 'Results', ...
    'Gait', 'Figures_Gait', 'Muscle_Comparisons');
LiteratureFolder = fullfile(OutputFolder, 'Literature_Reference_CSV');
for iMuscle = 1:numel(MuscleKeys)
    LiteratureFile = fullfile(LiteratureFolder, ...
        ['Literature_EMG_Profile_', MuscleKeys{iMuscle}, '.csv']);
    if isfile(LiteratureFile)
        Inputs.Muscles.(MuscleKeys{iMuscle}).LiteratureEMGProfileFile = ...
            LiteratureFile;
    end
end
warning(['Using this project''s default Gait files and settings. ' ...
    'Verify the 10.400-11.440 s cycle boundaries and Ft units before ' ...
    'scientific interpretation.']);
end

function ValidateOffset(Offset, FieldName)
if ~isscalar(Offset) || ~isfinite(Offset)
    error('%s must be a finite scalar in seconds.', FieldName);
end
end

function FilePath = normalizePath(FilePath, FieldName)
if isstring(FilePath) && isscalar(FilePath)
    FilePath = char(FilePath);
end
if ~ischar(FilePath) || isempty(FilePath)
    error('%s must be a non-empty file path.', FieldName);
end
end

function [Time_s, Signal] = readEMGSignal(FilePath, ChannelIndex)
if ~isfile(FilePath)
    error('EMG input file does not exist: %s', FilePath);
end
Data = readmatrix(FilePath, 'FileType', 'text', ...
    'Delimiter', '\t', 'NumHeaderLines', 1);
Data = Data(:, any(isfinite(Data), 1));
if size(Data, 2) == 2
    SignalColumn = 2;
elseif size(Data, 2) == 5
    SignalColumn = ChannelIndex + 1;
else
    error(['EMG file %s must contain time plus one signal, or time plus ' ...
        'four signals; found %d columns.'], FilePath, size(Data, 2));
end
Time_s = Data(:,1);
Signal = Data(:,SignalColumn);
if numel(Time_s) < 2 || any(~isfinite(Time_s)) || ...
        any(~isfinite(Signal)) || any(diff(Time_s) <= 0)
    error('Invalid time or signal values in EMG file %s.', FilePath);
end
end

function [Percent, Values, TimeInCycle] = selectCycleSamples( ...
        Time, Signal, TimeOffset_s, CycleStart_s, CycleEnd_s, SignalName)
Time = Time(:) + TimeOffset_s;
Signal = Signal(:);
if numel(Time) ~= numel(Signal) || any(~isfinite(Time)) || ...
        any(~isfinite(Signal)) || any(diff(Time) <= 0)
    error('%s has invalid or unsynchronized time-series data.', SignalName);
end
InCycle = Time >= CycleStart_s & Time <= CycleEnd_s;
if nnz(InCycle) < 2
    error('%s has fewer than two samples in the selected gait cycle.', ...
        SignalName);
end
TimeInCycle = Time(InCycle);
Values = Signal(InCycle);
Percent = 100*(TimeInCycle-CycleStart_s)/(CycleEnd_s-CycleStart_s);
end

function FilePath = writeCycleSignal( ...
        DataFolder, BaseName, Time_s, Percent, Values, ValueName)
OutputTable = table(Time_s(:), Percent(:), Values(:), ...
    'VariableNames', {'Time_s', 'GaitCyclePercent', ValueName});
FilePath = fullfile(DataFolder, [BaseName, '.csv']);
writetable(OutputTable, FilePath);
end

function [Reference, SkipReason] = readCompatibleReference( ...
        MuscleInput, ForcePercent, ForceTime_s, Force_N, ...
        BodyMass_kg, Gravity_m_per_s2, DataFolder, MuscleKey)
Reference = struct('Available', false);
SkipReason = '';
if ~isfield(MuscleInput, 'LiteratureForceFile') || ...
        isempty(MuscleInput.LiteratureForceFile) || ...
        (isstring(MuscleInput.LiteratureForceFile) && ...
         isscalar(MuscleInput.LiteratureForceFile) && ...
         strlength(MuscleInput.LiteratureForceFile) == 0)
    SkipReason = 'no literature force CSV supplied';
    return;
end
LiteratureForceFile = normalizePath( ...
    MuscleInput.LiteratureForceFile, [MuscleKey, '.LiteratureForceFile']);
if ~isfile(LiteratureForceFile)
    error('Literature force file does not exist for %s.', MuscleKey);
end

MetadataFields = { ...
    'LiteratureTask', ...
    'LiteratureForceDefinition', ...
    'LiteratureUnits', ...
    'LiteratureCompatibilityConfirmed'};
for iField = 1:numel(MetadataFields)
    if ~isfield(MuscleInput, MetadataFields{iField})
        SkipReason = ['literature metadata missing: ', MetadataFields{iField}];
        return;
    end
end
if ~isequal(MuscleInput.LiteratureCompatibilityConfirmed, true)
    SkipReason = 'compatibility with the task and total-force definition was not confirmed';
    return;
end
if ~strcmpi(string(MuscleInput.LiteratureTask), "gait")
    SkipReason = 'reference movement task is not identified as gait';
    return;
end
if ~strcmpi(string(MuscleInput.LiteratureForceDefinition), ...
        "total muscle force")
    SkipReason = 'reference does not define total muscle force';
    return;
end
LiteratureUnits = upper(string(MuscleInput.LiteratureUnits));
if ~any(LiteratureUnits == ["N", "BW"])
    SkipReason = 'reference force units must be N or BW';
    return;
end

LiteratureTable = readtable(LiteratureForceFile);
RequiredColumns = {'GaitCyclePercent', 'MuscleForce'};
if ~all(ismember(RequiredColumns, LiteratureTable.Properties.VariableNames))
    error(['Literature CSV for %s must have columns ' ...
        'GaitCyclePercent and MuscleForce.'], MuscleKey);
end
LiteraturePercent = LiteratureTable.GaitCyclePercent(:);
LiteratureForce = LiteratureTable.MuscleForce(:);
if numel(LiteraturePercent) < 2 || ...
        any(~isfinite(LiteraturePercent)) || ...
        any(~isfinite(LiteratureForce)) || ...
        any(diff(LiteraturePercent) <= 0) || ...
        LiteraturePercent(1) < 0 || LiteraturePercent(end) > 100
    error('Invalid gait-cycle reference data for %s.', MuscleKey);
end

if LiteratureUnits == "BW"
    MuboDAPForce = Force_N/(BodyMass_kg*Gravity_m_per_s2);
    YLabel = 'Muscle force (BW)';
else
    MuboDAPForce = Force_N;
    YLabel = 'Muscle force (N)';
end
MuboTable = table(ForcePercent(:), ForceTime_s(:), MuboDAPForce(:), ...
    'VariableNames', {'GaitCyclePercent', 'Time_s', 'MuscleForce'});
ReferenceTable = table(LiteraturePercent, LiteratureForce, ...
    'VariableNames', {'GaitCyclePercent', 'MuscleForce'});
DataFile = fullfile(DataFolder, ...
    ['Gait_MuscleForce_Comparison_', MuscleKey, '.csv']);
writetable(MuboTable, DataFile);
ReferenceFile = fullfile(DataFolder, ...
    ['Gait_Literature_MuscleForce_', MuscleKey, '.csv']);
writetable(ReferenceTable, ReferenceFile);

Reference.Available = true;
Reference.Percent = LiteraturePercent;
Reference.Force = LiteratureForce;
Reference.MuboPercent = ForcePercent(:);
Reference.MuboForce = MuboDAPForce(:);
Reference.YLabel = YLabel;
Reference.DataFiles = {DataFile, ReferenceFile};
end

function Figure = plotEMGAndRMS( ...
        CycleData, MuscleKeys, MuscleLabels, PdfFolder, PngFolder)
FigureName = 'Gait_Experimental_EMG_Raw_and_RMS';
Figure = newFigure(FigureName);
Layout = tiledlayout(Figure, 2, 2, ...
    'TileSpacing', 'compact', 'Padding', 'compact');
LegendHandles = gobjects(1, 2);
LegendAxes = gobjects(1);
for iMuscle = 1:numel(MuscleKeys)
    MuscleKey = MuscleKeys{iMuscle};
    Data = CycleData.(MuscleKey);
    Axes = nexttile(Layout);
    RawLine = plot(Axes, Data.RawPercent, Data.RawSignal, 'k-', ...
        'LineWidth', 0.35, 'DisplayName', 'Raw EMG');
    hold(Axes, 'on');
    RMSLine = plot(Axes, Data.RMSPercent, Data.RMSSignal, 'k--', ...
        'LineWidth', 1.25, 'DisplayName', 'RMS envelope');
    hold(Axes, 'off');
    if iMuscle == 1
        LegendHandles = [RawLine, RMSLine];
        LegendAxes = Axes;
    end
    xlim(Axes, [0 100]);
    xticks(Axes, 0:10:100);
    xlabel(Axes, '% gait cycle');
    ylabel(Axes, ['EMG amplitude (', Data.EMGUnits, ')']);
    title(Axes, MuscleLabels{iMuscle});
    formatAxes(Axes);
end
Legend = legend(LegendAxes, LegendHandles, ...
    {'Raw EMG', 'RMS envelope'}, 'Orientation', 'horizontal', 'Box', 'off');
Legend.Layout.Tile = 'north';
set(Legend, 'FontName', 'Times New Roman', 'FontSize', 9);
exportFigure(Figure, FigureName, PdfFolder, PngFolder);
end

function [Reference, SkipReason] = readLiteratureEMGProfile( ...
        MuscleInput, MuboPercent, MuboTime_s, MuboActivation, ...
        DataFolder, MuscleKey)
Reference = struct('Available', false);
SkipReason = '';
if ~isfield(MuscleInput, 'LiteratureEMGProfileFile') || ...
        isempty(MuscleInput.LiteratureEMGProfileFile) || ...
        (isstring(MuscleInput.LiteratureEMGProfileFile) && ...
         isscalar(MuscleInput.LiteratureEMGProfileFile) && ...
         strlength(MuscleInput.LiteratureEMGProfileFile) == 0)
    SkipReason = 'no digitized literature EMG profile CSV supplied';
    return;
end

LiteratureFile = normalizePath( ...
    MuscleInput.LiteratureEMGProfileFile, ...
    [MuscleKey, '.LiteratureEMGProfileFile']);
if ~isfile(LiteratureFile)
    error('Literature EMG profile file does not exist for %s.', MuscleKey);
end
FileText = fileread(LiteratureFile);
Lines = regexp(FileText, '\r\n|\n|\r', 'split');
FirstLine = strtrim(Lines{1});
if contains(FirstLine, ';')
    LiteratureTable = readtable(LiteratureFile, ...
        'Delimiter', ';', 'DecimalSeparator', ',', ...
        'ReadVariableNames', false);
    if width(LiteratureTable) ~= 2
        error('Literature EMG CSV for %s must contain two numeric columns.', ...
            MuscleKey);
    end
    LiteraturePercent = LiteratureTable{:, 1};
    LiteratureEMG = LiteratureTable{:, 2};
else
    LiteratureTable = readtable(LiteratureFile);
    Names = lower(string(LiteratureTable.Properties.VariableNames));
    XColumn = find(Names == "gaitcyclepercent", 1);
    YColumn = find(Names == "meanemg", 1);
    if isempty(XColumn) || isempty(YColumn)
        XColumn = find(Names == "x", 1);
        YColumn = find(Names == "y", 1);
    end
    if isempty(XColumn) || isempty(YColumn)
        error(['Literature EMG CSV for %s must have columns ' ...
            'GaitCyclePercent,MeanEMG or X,Y.'], MuscleKey);
    end
    LiteraturePercent = LiteratureTable{:, XColumn};
    LiteratureEMG = LiteratureTable{:, YColumn};
end
LiteraturePercent = LiteraturePercent(:);
LiteratureEMG = LiteratureEMG(:);
if numel(LiteraturePercent) ~= numel(LiteratureEMG) || ...
        any(~isfinite(LiteraturePercent)) || ...
        any(~isfinite(LiteratureEMG)) || any(LiteratureEMG < 0)
    error('Invalid digitized literature EMG profile for %s.', MuscleKey);
end
InStride = LiteraturePercent >= 0 & LiteraturePercent <= 100;
LiteraturePercent = LiteraturePercent(InStride);
LiteratureEMG = LiteratureEMG(InStride);
[LiteraturePercent, SortIndex] = sort(LiteraturePercent);
LiteratureEMG = LiteratureEMG(SortIndex);
if numel(LiteraturePercent) < 2
    error('Literature EMG profile for %s has fewer than two points in 0-100%%.', ...
        MuscleKey);
end

LiteratureMaximum = max(LiteratureEMG);
MuboMaximum = max(MuboActivation);
if LiteratureMaximum <= 0 || MuboMaximum <= 0
    error('Peak normalization requires positive profiles for %s.', MuscleKey);
end
LiteratureNormalized = LiteratureEMG ./ LiteratureMaximum;
MuboNormalized = MuboActivation(:) ./ MuboMaximum;

LiteratureOutput = table( ...
    LiteraturePercent, LiteratureEMG, LiteratureNormalized, ...
    'VariableNames', ...
    {'GaitCyclePercent', 'MeanEMG_SourceScale', 'PeakNormalizedEMG'});
MuboOutput = table( ...
    MuboPercent(:), MuboTime_s(:), MuboActivation(:), MuboNormalized, ...
    'VariableNames', ...
    {'GaitCyclePercent', 'Time_s', 'Activation_a', ...
     'PeakNormalizedActivation'});
LiteratureOutputFile = fullfile(DataFolder, ...
    ['Gait_Literature_EMG_Profile_', MuscleKey, '.csv']);
MuboOutputFile = fullfile(DataFolder, ...
    ['Gait_MuboDAP_PeakNormalized_Activation_', MuscleKey, '.csv']);
writetable(LiteratureOutput, LiteratureOutputFile);
writetable(MuboOutput, MuboOutputFile);

Reference.Available = true;
Reference.Percent = LiteraturePercent;
Reference.NormalizedEMG = LiteratureNormalized;
Reference.DataFiles = {LiteratureOutputFile, MuboOutputFile};
end

function Figure = plotEMGAndActivation( ...
        CycleData, MuscleKeys, MuscleLabels, PdfFolder, PngFolder)
FigureName = 'Gait_EMG_RMS_vs_MuboDAP_Activation';
Figure = newFigure(FigureName);
Layout = tiledlayout(Figure, 2, 2, ...
    'TileSpacing', 'compact', 'Padding', 'compact');
LegendHandles = gobjects(1, 2);
LegendAxes = gobjects(1);
for iMuscle = 1:numel(MuscleKeys)
    MuscleKey = MuscleKeys{iMuscle};
    Data = CycleData.(MuscleKey);
    Axes = nexttile(Layout);
    EMGLine = plot(Axes, Data.RMSPercent, Data.RMSNormalized, 'k-', ...
        'LineWidth', 1.3, ...
        'DisplayName', 'Experimental EMG RMS (peak-normalized)');
    hold(Axes, 'on');
    ActivationLine = plot(Axes, Data.ActivationPercent, Data.Activation, 'k--', ...
        'LineWidth', 1.3, 'DisplayName', 'MuboDAP activation a');
    hold(Axes, 'off');
    if iMuscle == 1
        LegendHandles = [EMGLine, ActivationLine];
        LegendAxes = Axes;
    end
    xlim(Axes, [0 100]);
    ylim(Axes, [0 1]);
    xticks(Axes, 0:10:100);
    yticks(Axes, 0:0.2:1);
    xlabel(Axes, '% gait cycle');
    ylabel(Axes, 'Normalized activation (0-1)');
    title(Axes, MuscleLabels{iMuscle});
    formatAxes(Axes);
end
Legend = legend(LegendAxes, LegendHandles, ...
    {'Experimental EMG RMS (peak-normalized)', 'MuboDAP activation a'}, ...
    'Orientation', 'horizontal', 'Box', 'off');
Legend.Layout.Tile = 'north';
set(Legend, 'FontName', 'Times New Roman', 'FontSize', 9);
exportFigure(Figure, FigureName, PdfFolder, PngFolder);
end

function Figure = plotMuscleForceComparisons( ...
        ReferenceData, MuscleKeys, MuscleLabels, ...
        AvailableReferences, PdfFolder, PngFolder)
FigureName = 'Gait_MuboDAP_Muscle_Forces_vs_Literature';
Figure = newFigure(FigureName);
Layout = tiledlayout(Figure, 2, 2, ...
    'TileSpacing', 'compact', 'Padding', 'compact');
LegendHandles = gobjects(1, 2);
LegendAxes = gobjects(1);
HasLegendHandles = false;
for iMuscle = 1:numel(MuscleKeys)
    Axes = nexttile(Layout);
    if ~AvailableReferences(iMuscle)
        axis(Axes, 'off');
        continue;
    end
    MuscleKey = MuscleKeys{iMuscle};
    Reference = ReferenceData.(MuscleKey);
    LiteratureLine = plot(Axes, Reference.Percent, Reference.Force, 'k-', ...
        'LineWidth', 1.3, 'DisplayName', 'Literature');
    hold(Axes, 'on');
    MuboLine = plot(Axes, Reference.MuboPercent, Reference.MuboForce, 'k--', ...
        'LineWidth', 1.3, 'DisplayName', 'MuboDAP Ft');
    hold(Axes, 'off');
    if ~HasLegendHandles
        LegendHandles = [LiteratureLine, MuboLine];
        LegendAxes = Axes;
        HasLegendHandles = true;
    end
    xlim(Axes, [0 100]);
    xticks(Axes, 0:10:100);
    xlabel(Axes, '% gait cycle');
    ylabel(Axes, Reference.YLabel);
    title(Axes, MuscleLabels{iMuscle});
    formatAxes(Axes);
end
Legend = legend(LegendAxes, LegendHandles, ...
    {'Literature', 'MuboDAP Ft'}, ...
    'Orientation', 'horizontal', 'Box', 'off');
Legend.Layout.Tile = 'north';
set(Legend, 'FontName', 'Times New Roman', 'FontSize', 9);
exportFigure(Figure, FigureName, PdfFolder, PngFolder);
end

function Figure = plotMuboDAPActivationVsLiteratureEMG( ...
        CycleData, LiteratureEMGData, MuscleKeys, MuscleLabels, ...
        AvailableReferences, PdfFolder, PngFolder)
FigureName = 'Gait_MuboDAP_Activation_vs_Literature_EMG';
Figure = newFigure(FigureName);
Layout = tiledlayout(Figure, 2, 2, ...
    'TileSpacing', 'compact', 'Padding', 'compact');
LegendHandles = gobjects(1, 2);
LegendAxes = gobjects(1);
HasLegendHandles = false;
for iMuscle = 1:numel(MuscleKeys)
    Axes = nexttile(Layout);
    if ~AvailableReferences(iMuscle)
        axis(Axes, 'off');
        continue;
    end
    MuscleKey = MuscleKeys{iMuscle};
    Data = CycleData.(MuscleKey);
    Reference = LiteratureEMGData.(MuscleKey);
    LiteratureLine = plot(Axes, Reference.Percent, ...
        Reference.NormalizedEMG, 'k-', 'LineWidth', 1.3, ...
        'DisplayName', 'Literature normalized EMG profile');
    hold(Axes, 'on');
    MuboLine = plot(Axes, Data.ActivationPercent, ...
        Data.Activation ./ max(Data.Activation), 'k--', ...
        'LineWidth', 1.3, ...
        'DisplayName', 'MuboDAP activation a (peak-normalized)');
    hold(Axes, 'off');
    if ~HasLegendHandles
        LegendHandles = [LiteratureLine, MuboLine];
        LegendAxes = Axes;
        HasLegendHandles = true;
    end
    xlim(Axes, [0 100]);
    ylim(Axes, [0 1]);
    xticks(Axes, 0:10:100);
    yticks(Axes, 0:0.2:1);
    xlabel(Axes, '% gait cycle');
    ylabel(Axes, 'Peak-normalized profile (0-1)');
    title(Axes, MuscleLabels{iMuscle});
    formatAxes(Axes);
end
Legend = legend(LegendAxes, LegendHandles, ...
    {'Literature EMG profile', 'MuboDAP activation a'}, ...
    'Orientation', 'horizontal', 'Box', 'off');
Legend.Layout.Tile = 'north';
set(Legend, 'FontName', 'Times New Roman', 'FontSize', 9);
exportFigure(Figure, FigureName, PdfFolder, PngFolder);
end

function Figure = newFigure(FigureName)
Figure = figure('Name', FigureName, 'Color', 'w', ...
    'Units', 'centimeters', 'Position', [2 2 17.5 12], ...
    'ToolBar', 'none', 'MenuBar', 'none');
end

function formatAxes(Axes)
set(Axes, 'FontName', 'Times New Roman', 'FontSize', 9, ...
    'LineWidth', 0.75, 'TickDir', 'out', 'Box', 'off', ...
    'Color', 'w', 'XColor', 'k', 'YColor', 'k');
set(findall(ancestor(Axes, 'figure'), '-property', 'FontName'), ...
    'FontName', 'Times New Roman');
set(findall(ancestor(Axes, 'figure'), '-property', 'FontSize'), ...
    'FontSize', 9);
end

function exportFigure(Figure, FigureName, PdfFolder, PngFolder)
set(Figure, 'PaperUnits', 'centimeters', 'PaperSize', [17.5 12], ...
    'PaperPosition', [0 0 17.5 12], 'PaperPositionMode', 'manual');
print(Figure, fullfile(PdfFolder, [FigureName, '.pdf']), '-dpdf', '-vector');
print(Figure, fullfile(PngFolder, [FigureName, '.png']), '-dpng', '-r600');
end
