
clc;
clear;
close all;

%% ========================================================
%  1. PATHS AND CONFIGURATION
% =========================================================

ProjectFolder = ...
    'C:\Users\Maria Asturiano\Desktop\2nd_Assignment\2nd_Assignment';

ResultsFolder = fullfile(ProjectFolder, ...
    'MuboDAP outputs', 'SLS');

FunctionsFolder = fullfile(ProjectFolder, ...
    'Pos_Processing');

FiguresFolder = fullfile(ResultsFolder, 'Figures');

if ~isfolder(FiguresFolder)
    mkdir(FiguresFolder);
end

addpath(genpath(FunctionsFolder));

JNTFile = fullfile(ResultsFolder, ...
    'MuboDAP_input_DriverActuation.jnt');

OUTFile = fullfile(ResultsFolder, ...
    'MuboDAP_input_DriverActuation.out');

ForceFile = fullfile(ProjectFolder, ...
    'Pre_Processing', 'Pre_Processing', ...
    'Results', 'FilteredForcePlateData.mat');

GeneratedInputFolder = fullfile(ProjectFolder, ...
    'Pre_Processing', 'Pre_Processing', 'Results', ...
    'MuboDAP_Input', 'SLS');

BodyMass = 66.2;

% Analysis configuration
NPoints = 101;

JointNames = { ...
    'R_Hip', ...
    'R_Knee', ...
    'R_Ankle'};

ForceVariables = {'Fx','Fy','FR'};

% Post-processing filter configuration
FilterOrder = 4;
CutoffFrequency = 6.5; % Preserve observed SLS balance content up to 6 Hz.

%% ========================================================
%  2. IMPORT MUBODAP RESULTS
% =========================================================

fprintf('\n====================================\n');
fprintf('IMPORTING SLS MUBODAP RESULTS\n');
fprintf('====================================\n');

if ~isfile(JNTFile) || ~isfile(OUTFile)
    error('MuboDAP input files were not found in %s.', ...
        ResultsFolder);
end

RequireFreshMuboDAPOutputs(GeneratedInputFolder, ResultsFolder, ...
    'MuboDAP_input_DriverActuation.txt', ...
    {'MuboDAP_input_DriverActuation.jnt', ...
     'MuboDAP_input_DriverActuation.out'});

Results = ImportMuboDAPResults(JNTFile, OUTFile);

%% ========================================================
%  3. VALIDATE RESULTS
% =========================================================

fprintf('\n====================================\n');
fprintf('VALIDATING SLS RESULTS\n');
fprintf('====================================\n');

Validation = ValidateMuboDAPResults(Results);

%% ========================================================
%  4. CALCULATE JOINT FORCE METRICS
% =========================================================

fprintf('\n====================================\n');
fprintf('CALCULATING JOINT FORCE METRICS\n');
fprintf('====================================\n');

JointMetrics = CalculateJointMetrics(Results, BodyMass);

MetricsTable = CreateJointMetricsTable(JointMetrics);

disp(MetricsTable);

PlotJointForces(JointMetrics, JointNames, FiguresFolder, 'SLS');

writetable(MetricsTable, ...
    fullfile(ResultsFolder, 'JointMetrics_AllFrames.csv'));

%% ========================================================
%  6. LOAD FP3 CONTACT DATA
% =========================================================

fprintf('\n====================================\n');
fprintf('LOADING FP3 CONTACT DATA\n');
fprintf('====================================\n');

if ~isfile(ForceFile)
    error('Filtered force plate data file not found.');
end

ForceData = load(ForceFile, ...
    'FilteredForcePlateData');

FP3 = ForceData.FilteredForcePlateData.SLS.FP3;

ForceTime = FP3.Time(:);
Contact = logical(FP3.Contact(:));

if numel(ForceTime) ~= numel(Contact)
    error('FP3 Time and Contact vectors have different lengths.');
end

%% ========================================================
%  7. DETECT FOUR SLS REPETITIONS
% =========================================================

fprintf('\n====================================\n');
fprintf('DETECTING SLS REPETITIONS\n');
fprintf('====================================\n');

% Each repetition starts when FP3 contact is lost
% and ends when FP3 contact is regained.

NoContact = ~Contact;

Transitions = diff([false; NoContact; false]);

NoContactStart = find(Transitions == 1);
NoContactEnd = find(Transitions == -1) - 1;

Repetitions = [];

for i = 1:numel(NoContactStart)

    StartFrame = NoContactStart(i);
    EndFrame = NoContactEnd(i);

    % Keep only intervals bounded by contact
    if StartFrame > 1 && EndFrame < numel(Contact)

        if Contact(StartFrame-1) && Contact(EndFrame+1)

            Repetitions = [Repetitions; ...
                StartFrame, EndFrame];

        end

    end

end

NumberOfRepetitions = size(Repetitions,1);

if NumberOfRepetitions ~= 4
    error('Expected 4 repetitions, detected %d.', ...
        NumberOfRepetitions);
end

%% ========================================================
%  8. REPETITION INFORMATION
% =========================================================

fprintf('\n====================================\n');
fprintf('SLS REPETITIONS\n');
fprintf('====================================\n');

RepetitionInfo = table( ...
    (1:NumberOfRepetitions)', ...
    zeros(NumberOfRepetitions,1), ...
    zeros(NumberOfRepetitions,1), ...
    zeros(NumberOfRepetitions,1), ...
    'VariableNames', ...
    {'Repetition','StartTime_s','EndTime_s','Duration_s'});

for i = 1:NumberOfRepetitions

    StartFrame = Repetitions(i,1);
    EndFrame = Repetitions(i,2);

    RepetitionInfo.StartTime_s(i) = ForceTime(StartFrame);
    RepetitionInfo.EndTime_s(i) = ForceTime(EndFrame);

    RepetitionInfo.Duration_s(i) = ...
        ForceTime(EndFrame) - ForceTime(StartFrame);

end

disp(RepetitionInfo);

writetable(RepetitionInfo, ...
    fullfile(ResultsFolder, 'SLS_RepetitionInfo.csv'));

%% ========================================================
%  9. FILTER AND NORMALIZE FOUR REPETITIONS
% =========================================================

fprintf('\n====================================\n');
fprintf('NORMALIZING AND FILTERING SLS REPETITIONS\n');
fprintf('====================================\n');

% MuboDAP time vector
MuboDAPTime = Results.JNT.Time(:);

if numel(MuboDAPTime) ~= size(Results.JNT.Raw,1)
    error('MuboDAP time vector does not match JNT data.');
end

% Sampling frequency
Fs = 1 / median(diff(MuboDAPTime));

if CutoffFrequency >= Fs/2
    error('Filter cutoff frequency must be below Nyquist frequency.');
end

[b,a] = butter(FilterOrder, ...
    CutoffFrequency/(Fs/2), 'low');

fprintf('Sampling frequency: %.2f Hz\n', Fs);
fprintf('Filter order: %d\n', FilterOrder);
fprintf('Cutoff frequency: %.2f Hz\n', CutoffFrequency);

TimePercent = linspace(0,100,NPoints);

NormalizedSLS = struct();

NormalizedSLS.TimePercent = TimePercent;
NormalizedSLS.RepetitionInfo = RepetitionInfo;

NormalizedSLS.FilterInfo.Order = FilterOrder;
NormalizedSLS.FilterInfo.CutoffFrequency = CutoffFrequency;
NormalizedSLS.FilterInfo.SamplingFrequency = Fs;
NormalizedSLS.FilterInfo.Method = ...
    'Butterworth low-pass, zero-phase filtfilt';

for i = 1:NumberOfRepetitions

    StartTime = RepetitionInfo.StartTime_s(i);
    EndTime = RepetitionInfo.EndTime_s(i);

    % Select MuboDAP samples within repetition
    TimeMask = MuboDAPTime >= StartTime & ...
               MuboDAPTime <= EndTime;

    CurrentTime = MuboDAPTime(TimeMask);

    if numel(CurrentTime) < 2
        error('Not enough MuboDAP samples in repetition %d.', i);
    end

    % Check temporal coverage
    if CurrentTime(1) > StartTime + 0.011 || ...
       CurrentTime(end) < EndTime - 0.011

        error(['MuboDAP data does not fully cover repetition %d. ' ...
               'Check time synchronization.'], i);

    end

    % Target time for normalization
    TargetTime = linspace( ...
        CurrentTime(1), CurrentTime(end), NPoints);

    NormalizedSLS.Repetition(i).TimePercent = TimePercent;
    NormalizedSLS.Repetition(i).StartTime = StartTime;
    NormalizedSLS.Repetition(i).EndTime = EndTime;
    NormalizedSLS.Repetition(i).Duration = EndTime - StartTime;

    for j = 1:numel(JointNames)

        JointName = JointNames{j};

        for v = 1:numel(ForceVariables)

            VariableName = ForceVariables{v};

            % Original joint force signal
            OriginalSignal = ...
                JointMetrics.Joints.(JointName).(VariableName);

            OriginalSignal = OriginalSignal(:);
            OriginalSignal = OriginalSignal(TimeMask);

            if numel(OriginalSignal) ~= numel(CurrentTime)
                error('Signal length mismatch: %s - %s.', ...
                    JointName, VariableName);
            end

            % Apply zero-phase Butterworth filter
            FilteredSignal = filtfilt(b,a,OriginalSignal);

            % Normalize original signal
            NormalizedRaw = interp1( ...
                CurrentTime, OriginalSignal, ...
                TargetTime, 'pchip');

            % Normalize filtered signal
            NormalizedFiltered = interp1( ...
                CurrentTime, FilteredSignal, ...
                TargetTime, 'pchip');

            % Store both versions
            NormalizedSLS.Repetition(i). ...
                Joints.(JointName).(VariableName).Raw = ...
                NormalizedRaw;

            NormalizedSLS.Repetition(i). ...
                Joints.(JointName).(VariableName).Filtered = ...
                NormalizedFiltered;

        end

    end

    fprintf('Repetition %d normalized: %.2f - %.2f s\n', ...
        i, StartTime, EndTime);

end

%% MEAN CURVE ACROSS THE FOUR REPETITIONS

for j = 1:numel(JointNames)

    JointName = JointNames{j};

    for v = 1:numel(ForceVariables)

        VariableName = ForceVariables{v};
        RepetitionCurves = zeros(NumberOfRepetitions, NPoints);

        for i = 1:NumberOfRepetitions
            RepetitionCurves(i,:) = NormalizedSLS.Repetition(i). ...
                Joints.(JointName).(VariableName).Filtered;
        end

        NormalizedSLS.Mean.Joints.(JointName).(VariableName) = ...
            mean(RepetitionCurves, 1);
        NormalizedSLS.StandardDeviation.Joints.(JointName). ...
            (VariableName) = std(RepetitionCurves, 0, 1);
    end
end


%% ========================================================
%  10. PLOT FILTERED NORMALIZED SIGNALS
% =========================================================

fprintf('\n====================================\n');
fprintf('GENERATING FILTERED SLS PLOTS\n');
fprintf('====================================\n');

RepetitionColors = [ ...
    0.55 0.68 0.79
    0.78 0.63 0.49
    0.60 0.72 0.58
    0.69 0.62 0.75];

for j = 1:numel(JointNames)

    JointName = JointNames{j};

    for v = 1:numel(ForceVariables)

        VariableName = ForceVariables{v};

        Figure = figure('Name', ...
            ['SLS ' JointName ' ' VariableName], ...
            'Color','w', 'Position', [100 100 1000 620]);

        hold on;

        for i = 1:NumberOfRepetitions

            FilteredSignal = NormalizedSLS.Repetition(i). ...
                Joints.(JointName).(VariableName).Filtered;

            plot(TimePercent, FilteredSignal, ...
                'Color', RepetitionColors(i,:), ...
                'LineWidth',1.4, ...
                'DisplayName',sprintf('Repetition %d',i));

        end

        plot(TimePercent, NormalizedSLS.Mean.Joints.(JointName). ...
            (VariableName), 'Color', [0.08 0.20 0.35], ...
            'LineWidth', 3, 'DisplayName', 'Mean of 4 repetitions');

        xlabel('Single-leg squat cycle (%)');
        ylabel([VariableName ' force (N)']);

        title(['SLS - ' strrep(JointName, '_', ' ') ' - ' VariableName]);

        legend('Location','best');

        xlim([0 100]);
        xticks(0:10:100);
        set(gca, 'FontName', 'Arial', 'FontSize', 12, ...
            'LineWidth', 1, 'TickDir', 'out');
        CurrentAxes = gca;
        CurrentAxes.Toolbar.Visible = 'off';

        grid on;
        box on;

        hold off;

        exportgraphics(Figure, fullfile(FiguresFolder, ...
            ['SLS_' JointName '_' VariableName '_Filtered.png']), ...
            'Resolution', 300);
        exportgraphics(Figure, fullfile(FiguresFolder, ...
            ['SLS_' JointName '_' VariableName '_Filtered.pdf']), ...
            'ContentType', 'vector');

    end

end


%% ========================================================
%  11. FILTERED REPETITION SUMMARY
% =========================================================

fprintf('\n====================================\n');
fprintf('CALCULATING FILTERED REPETITION SUMMARY\n');
fprintf('====================================\n');

SummaryRows = {};

for i = 1:NumberOfRepetitions

    for j = 1:numel(JointNames)

        JointName = JointNames{j};

        for v = 1:numel(ForceVariables)

            VariableName = ForceVariables{v};

            % Retrieve filtered signal
            Signal = NormalizedSLS.Repetition(i). ...
                Joints.(JointName).(VariableName).Filtered;

            Signal = Signal(:);

            [MaxValue, MaxIndex] = max(Signal);
            [MinValue, MinIndex] = min(Signal);

            MeanValue = mean(Signal);

            SummaryRows(end+1,:) = { ...
                i, ...
                JointName, ...
                VariableName, ...
                MinValue, ...
                MaxValue, ...
                MeanValue, ...
                TimePercent(MaxIndex), ...
                TimePercent(MinIndex)};

        end

    end

end

NormalizedSummary = cell2table(SummaryRows, ...
    'VariableNames', { ...
    'Repetition', ...
    'Joint', ...
    'Variable', ...
    'Min_N', ...
    'Max_N', ...
    'Mean_N', ...
    'MaxAtPercent', ...
    'MinAtPercent'});

disp(NormalizedSummary);

writetable(NormalizedSummary, ...
    fullfile(ResultsFolder, ...
    'SLS_NormalizedRepetitionSummary_Filtered.csv'));

MeanSummaryRows = cell(numel(JointNames) * numel(ForceVariables), 7);
MeanSummaryIndex = 0;

for j = 1:numel(JointNames)

    JointName = JointNames{j};

    for v = 1:numel(ForceVariables)

        VariableName = ForceVariables{v};
        Signal = NormalizedSLS.Mean.Joints.(JointName).(VariableName);

        [MaxValue, MaxIndex] = max(Signal);
        [MinValue, MinIndex] = min(Signal);

        MeanSummaryIndex = MeanSummaryIndex + 1;
        MeanSummaryRows(MeanSummaryIndex,:) = { ...
            JointName, VariableName, MinValue, MaxValue, mean(Signal), ...
            TimePercent(MaxIndex), TimePercent(MinIndex)};
    end
end

NormalizedMeanSummary = cell2table(MeanSummaryRows, ...
    'VariableNames', {'Joint','Variable','Min_N','Max_N','Mean_N', ...
    'MaxAtPercent','MinAtPercent'});

writetable(NormalizedMeanSummary, fullfile(ResultsFolder, ...
    'SLS_NormalizedMeanSummary_Filtered.csv'));

%% ========================================================
%  12. SAVE COMPLETE RESULTS
% =========================================================

fprintf('\n====================================\n');
fprintf('SAVING SLS POST-PROCESSING RESULTS\n');
fprintf('====================================\n');

save(fullfile(ResultsFolder, ...
    'PostProcessing_SLS_Complete.mat'), ...
    'Results', ...
    'Validation', ...
    'JointMetrics', ...
    'MetricsTable', ...
    'Repetitions', ...
    'RepetitionInfo', ...
    'NormalizedSLS', ...
    'NormalizedSummary', ...
    'NormalizedMeanSummary');

fprintf('\n====================================\n');
fprintf('SLS POST-PROCESSING COMPLETED\n');
fprintf('====================================\n');
