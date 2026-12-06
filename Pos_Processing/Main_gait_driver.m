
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
    'Post_Processing', 'Functions');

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

disp(JointMetrics.Joints.L_Knee);

%% ========================================================
%  5. CREATE ORIGINAL SUMMARY TABLE
% =========================================================

MetricsTable = CreateJointMetricsTable(JointMetrics);

disp(MetricsTable);

writetable(MetricsTable, ...
    fullfile(ResultsFolder, 'JointMetrics_AllFrames.csv'));

%% ========================================================
%  6. PLOT ORIGINAL JOINT FORCES
% =========================================================

PlotJointForces( ...
    JointMetrics, ...
    {'L_Hip','L_Knee','L_Ankle'}, ...
    FiguresFolder);

%% ========================================================
%  7. NORMALIZE JOINT METRICS
% =========================================================

fprintf('\n====================================\n');
fprintf('NORMALIZING JOINT METRICS\n');
fprintf('====================================\n');

% Selected analysis interval
CycleStart = 10.390;
CycleEnd   = 10.900;
NPoints    = 101;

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
%  8. CALCULATE NORMALIZED JOINT METRICS
% =========================================================

fprintf('\n====================================\n');
fprintf('NORMALIZED GAIT INTERVAL METRICS\n');
fprintf('====================================\n');

JointNames = {'L_Hip','L_Knee','L_Ankle'};

NormalizedMetrics = CalculateNormalizedJointMetrics( ...
    NormalizedJointMetrics, JointNames);

disp(NormalizedMetrics);

save(fullfile(ResultsFolder, ...
    'NormalizedJointMetrics_Summary.mat'), ...
    'NormalizedMetrics');

%% ========================================================
%  9. CREATE NORMALIZED FORCE PLOTS
% =========================================================

ForceVariables = {'Fx','Fy','FR'};

for v = 1:numel(ForceVariables)

    VariableName = ForceVariables{v};

    figure('Name', ['Normalized ' VariableName], ...
           'Color', 'w');

    hold on;

    for j = 1:numel(JointNames)

        JointName = JointNames{j};

        TimePercent = ...
            NormalizedJointMetrics.Joints.(JointName).TimePercent;

        Force = ...
            NormalizedJointMetrics.Joints.(JointName).(VariableName);

        plot(TimePercent, Force, ...
            'LineWidth', 1.8, ...
            'DisplayName', JointName);

    end

    xlabel('Normalized Analysis Interval (%)');
    ylabel([VariableName ' (N)']);

    title(['Left Lower Limb - ' VariableName]);

    legend('Location', 'best');

    xlim([0 100]);
    xticks(0:10:100);

    grid on;
    box on;

    hold off;

    exportgraphics(gcf, ...
        fullfile(FiguresFolder, ...
        ['Normalized_Left_' VariableName '.png']), ...
        'Resolution', 300);

end

%% ========================================================
%  10. SAVE COMPLETE POST-PROCESSING RESULTS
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
fprintf('Analysis interval: %.3f - %.3f s\n', ...
    CycleStart, CycleEnd);
fprintf('Normalized points: %d\n', NPoints);
fprintf('Analyzed joints: %d\n', numel(JointNames));

fprintf('\nResults saved in:\n%s\n', ResultsFolder);
