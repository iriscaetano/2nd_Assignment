clear all
restoredefaultpath
%
%DynamicAnalysisProgram
%
%Summary: This program preforms the dynamic analysis of a general planar
%         mechanism for which the model is supplied with a plain text file.
%
%
% Jorge Ambrosio and Carlos Quental
% Version 1.0     July, 2024
%
%% ... Install the optimization solver (only if the optimization toolbox of 
%      Matlab is not available).
OPTIInstallation();

%% ... Access memory
global NCoordinates parameters

%% Inverse dynamic analysis
%% ... Read the model input data and analysis profile
[Filename] = ReadInputData();
%
%% ... Pre-process the input data
[tspan,y_init] = PreProcessData();
%
%% ... Performs a kinematic analysis to ensure consistency of the 
%      data with the biomechanical model
%
[ t,q , qd, qdd ] = Kinematic_Analysis( y_init(1 : NCoordinates, 1) );
%% ... Selects the method to be used for the solution of the equations of 
%      motion based on the input file
%
switch parameters.mode
    case 1
        %% ... Determinate problem (using joint torques)
        %% ... Solves the equations of motion and identifies the Lagrange 
        %      multipliers
        lambda = IDDeterminedProblem(q, qd, qdd, t);
        %
        %% ... Post-Process the analysis results
        PostProcessResults(q, qd, qdd, lambda, t, Filename);
    case 2
        %% ... Indeterminate problem (using muscles)
        %  ... For simplicity, passive muscle properties will be
        %      disregarded
        parameters.passelem = 0;
        %
        %% ... Calibrates muscle data
        MuscleCalibration(Filename);
        %
        %% ... Read the model input data again to reset the data read 
        %      for which there were no muscles
        [Filename] = ReadInputData(Filename, 0);        
        %
        %% ... Pre-processes the input data again to make sure everything 
        %      is ready for the dynamic analysis
        [tspan,y_init] = PreProcessData();
        %
        %% ... Perform the Dynamic Analysis
        lmult = IDUnderdeterminedProblem(q, qd, qdd, t);
        %
        %% ... Post-Process the analysis results
        PostProcessMSKResults (t, q, qd, qdd, lmult, Filename);
        %        
        % End of the switch case
end