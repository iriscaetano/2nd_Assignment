
clc;
clear;
close all;

%% ========================================================
%  1. PATHS AND CONFIGURATION
% =========================================================

ProjectFolder = ...
    'C:\Users\Maria Asturiano\Desktop\2nd_Assignment\2nd_Assignment';

ResultsFolder = fullfile(ProjectFolder, ...
    'MuboDAP outputs', 'Gait');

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

BodyMass = 66.2;

%% ========================================================
%  2. IMPORT MUBODAP RESULTS
% =========================================================

fprintf('\n====================================\n');
fprintf('IMPORTING MUBODAP RESULTS\n');
fprintf('====================================\n');

Results = ImportMuboDAPResults(JNTFile, OUTFile);

%% ========================================================
%  3. VALIDATE RESULTS
% =========================================================

fprintf('\n====================================\n');
fprintf('VALIDATING RESULTS\n');
fprintf('====================================\n');

Validation = ValidateMuboDAPResults(Results);

%% ========================================================
%  4. CALCULATE JOINT FORCE METRICS
% =========================================================

fprintf('\n====================================\n');
fprintf('CALCULATING JOINT FORCE METRICS\n');
fprintf('====================================\n');

JointMetrics = CalculateJointMetrics(Results, BodyMass);

disp(JointMetrics.Joints.R_Knee);

%% ========================================================
%  5. CREATE ORIGINAL SUMMARY TABLE
% =========================================================

MetricsTable = CreateJointMetricsTable(JointMetrics);

disp(MetricsTable);

writetable(MetricsTable, ...
    fullfile(ResultsFolder, 'JointMetrics_AllFrames.csv'));

%% ========================================================
%  6. SELECT GAIT CYCLE
% =========================================================

fprintf('\n====================================\n');
fprintf('NORMALIZING JOINT METRICS\n');
fprintf('====================================\n');

% Right gait cycle: right-foot contact on FP2 to the next right heel strike.
CycleStart = 10.400;
CycleEnd   = 11.440;
NPoints    = 101;

if Results.JNT.Time(1) > CycleStart || Results.JNT.Time(end) < CycleEnd
    error(['MuboDAP joint results do not cover the complete right gait ' ...
        'cycle (%.3f-%.3f s). Regenerate the preprocessing inputs and ' ...
        'rerun MuboDAP before plotting.'], CycleStart, CycleEnd);
end

[NormalizedJointMetrics, NormalizationInfo] = ...
    NormalizeJointMetrics( ...
        JointMetrics, ...
        CycleStart, ...
        CycleEnd, ...
        NPoints);

save(fullfile(ResultsFolder, ...
    'NormalizedJointMetrics_Gait.mat'), ...
    'NormalizedJointMetrics', ...
    'NormalizationInfo');

%% ========================================================
%  7. CALCULATE NORMALIZED JOINT METRICS
% =========================================================

fprintf('\n====================================\n');
fprintf('NORMALIZED GAIT INTERVAL METRICS\n');
fprintf('====================================\n');

JointNames = {'R_Hip','R_Knee','R_Ankle'};

NormalizedMetrics = CalculateNormalizedJointMetrics( ...
    NormalizedJointMetrics, JointNames);

disp(NormalizedMetrics);

save(fullfile(ResultsFolder, ...
    'NormalizedJointMetrics_Summary.mat'), ...
    'NormalizedMetrics');

%% ========================================================
%  8. CREATE NORMALIZED FORCE PLOTS
% =========================================================

ForceVariables = {'Fx','Fy','FR'};

for v = 1:numel(ForceVariables)

    VariableName = ForceVariables{v};

    Figure = figure('Name', ['Normalized ' VariableName], ...
        'Color', 'w', 'Position', [100 100 1000 620]);

    hold on;

    for j = 1:numel(JointNames)

        JointName = JointNames{j};

        TimePercent = ...
            NormalizedJointMetrics.Joints.(JointName).TimePercent;

        Force = ...
            NormalizedJointMetrics.Joints.(JointName).(VariableName);

        plot(TimePercent, Force, ...
            'LineWidth', 2, ...
            'DisplayName', JointName);

    end

    xlabel('Gait cycle (%)');
    ylabel([VariableName ' (N)']);

    title(['Right lower-limb joint force - ' VariableName]);

    legend('Location', 'best');

    xlim([0 100]);
    xticks(0:10:100);
    set(gca, 'FontName', 'Arial', 'FontSize', 12, ...
        'LineWidth', 1, 'TickDir', 'out');

    grid on;
    box on;

    hold off;

    exportgraphics(Figure, fullfile(FiguresFolder, ...
        ['Normalized_Right_' VariableName '.png']), 'Resolution', 300);
    exportgraphics(Figure, fullfile(FiguresFolder, ...
        ['Normalized_Right_' VariableName '.pdf']), ...
        'ContentType', 'vector');

end

%% ========================================================
%  9. SAVE COMPLETE POST-PROCESSING RESULTS
% =========================================================

save(fullfile(ResultsFolder, ...
    'PostProcessing_Gait_Complete.mat'), ...
    'Results', ...
    'Validation', ...
    'JointMetrics', ...
    'MetricsTable', ...
    'NormalizedJointMetrics', ...
    'NormalizationInfo', ...
    'NormalizedMetrics');

fprintf('\n====================================\n');
fprintf('POST-PROCESSING COMPLETED\n');
fprintf('====================================\n');

fprintf('Original samples: %d\n', numel(Results.JNT.Time));
fprintf('Right gait cycle: %.3f - %.3f s\n', ...
    CycleStart, CycleEnd);
fprintf('Normalized points: %d\n', NPoints);
fprintf('Analyzed joints: %d\n', numel(JointNames));

fprintf('\nResults saved in:\n%s\n', ResultsFolder);
