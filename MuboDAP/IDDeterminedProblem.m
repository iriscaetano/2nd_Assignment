function lambda = IDDeterminedProblem(q, qd, qdd, t)
%
%Summary: This function performs an inverse dynamic analysis for a 
%         determined problem.
%
%Input:   q      - Matrix of positions of the system
%         qd     - Matrix of velocities of the system
%         qdd    - Matrix of accelerations of the system
%         t      - Vector of time frames
%
%Output:  lambda - Vector with Lagrange multipliers of the system
% 
% Carlos Quental
% Version 1.0     July, 2024
%
%% ... Access memory
global Flag Ntime NConstraints
global M
%
%% ... Allocates memory for the output
lambda = zeros(NConstraints, Ntime);
%
%% ... Setup the analysis flags
Flag.Transfer     = 1;
Flag.Position     = 0;
Flag.Jacobian     = 1;
Flag.Velocity     = 0;
Flag.Acceleration = 1;
Flag.General      = 1;
%% Goes through all steps
%
for i = 1 : Ntime

    % ... Evaluate vectors and matrices
    [ ~,Jac,~,~] = KinemEval(t(i), q(:,i), qd(:,i));
    
    %% ... Create the force vectors of bodies and nodes
    g   = Force(t(i));
    
    % Solves the equations of motion for the current time
    lambda(:, i) = (Jac' \ (g - M * qdd(:,i)));

    % End of the loop that goes through all steps
end

% End of the dynamic analysis
end