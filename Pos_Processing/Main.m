
%% MAIN POST-PROCESSING
% MuboDAP - Gait - Driver Actuation

clear;
clc;
close all;

%% 1. GENERAL SETTINGS

TrialName = 'Gait';
AnalysisMode = 'DriverActuation';

BodyMass = 66.2;       % kg
Gravity = 9.81;        % m/s^2
BodyWeight = BodyMass * Gravity;

%% 2. DEFINE PATHS

MainFolder = fileparts(mfilename('fullpath'));

addpath(genpath(fullfile(MainFolder, 'Functions')));

ResultsFolder = fullfile(MainFolder, 'Results', TrialName);
ProcessedFolder = fullfile(ResultsFolder, 'ProcessedData');

if ~exist(ProcessedFolder, 'dir')
    mkdir(ProcessedFolder);
end

%% 3. SELECT JOINT RESULTS FILE

[JointFile, JointPath] = uigetfile( ...
    '*.jnt', 'Select MuboDAP joint results');

if isequal(JointFile, 0)
    error('No .jnt file selected.');
end

JointFilePath = fullfile(JointPath, JointFile);

%% 4. IMPORT JOINT RESULTS

JointData = ImportJointResults(JointFilePath);

%% 5. SAVE IMPORTED DATA

OutputFile = fullfile(ProcessedFolder, ...
    'Gait_DriverActuation_JointData.mat');

save(OutputFile, ...
    'JointData', ...
    'BodyMass', ...
    'BodyWeight', ...
    'Gravity', ...
    'TrialName', ...
    'AnalysisMode');

fprintf('Processed data saved to:\n%s\n', OutputFile);
