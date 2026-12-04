function lambda = IDUnderdeterminedProblem(q, qd, qdd, t)
%
%Summary: This function performs an inverse dynamic analysis using an
%         optimization procedure.
%
%Input:   q      - Matrix of positions of the system
%         qd     - Matrix of velocities of the system
%         qdd    - Matrix of accelerations of the system
%         t      - Vector of time frames
%
%Output:  lambda - Vector with Lagrange multipliers of the system
% 
% Jorge Ambrosio
% Version 1.0     May, 2020
%
%% ... Access memory
global Ntime NConstraints parameters Flag
global M Jnt MSKDrivers

%% ... Updates muscle kinematics
% Computes muscle kinematics
MuscleKinematics(q, t);
%
%% ... Allocates memory for the output
lambda = zeros(NConstraints, Ntime);
for i = 1 : Jnt.NMuscles
    Jnt.Muscle(i).lM          = zeros(Ntime,1);
    Jnt.Muscle(i).lMd         = zeros(Ntime,1);
    Jnt.Muscle(i).Activations = zeros(Ntime,1);
    Jnt.Muscle(i).ForcesPE      = zeros(Ntime, 1);
    Jnt.Muscle(i).ForcesCE      = zeros(Ntime, 1);
end
%
%% ... Scaling parameters for the design variables
DesScale = ones(NConstraints, 1);
% ...  The OPTI algorithm works better if instead of penalizing directly
% the drivers using weights, they are penalized by being scaled. For
% Fmincon, it works either way. If the scaling were 1, then the weight
% would have to be 1e8.
DesScale(parameters.drivspan) = 1e-4;
%% ... Weight functions for the drivers
WeightObj = ones(NConstraints, 1);
WeightObj(parameters.drivspan) = 1;
%
%% ... Defines the optimization options
if (strcmpi(parameters.optalgorithm, 'OPTI'))
    OptionsOptimization = optiset('solver', 'IPOPT',...
        'display','off',...
        'maxtime', 2e4,...%'maxtime', 2e3,...
        'maxiter', 3e3,...
        'maxfeval', 2e4,...
        'derivCheck', 'off');
else
    OptionsOptimization = optimoptions('fmincon',...
        'Algorithm', 'interior-point',...
        'display', 'off',...
        'CheckGradients', false,...
        'MaxFunctionEvaluations', 2e4,...
        'MaxIterations', 3e3,...
        'SpecifyObjectiveGradient', true,...
        'FiniteDifferenceType', 'central');
end
%
%% ... Creates waitbar to provide feedback on the process
w = waitbar(0,'Please wait...');
%
%% ... Setup the analysis flags
Flag.Transfer     = 1;
Flag.Position     = 0;
Flag.Jacobian     = 1;
Flag.Velocity     = 0;
Flag.Acceleration = 1;
Flag.General      = 1;
Flag.Reaction     = 0;
%
%% Goes through all steps
%
for i = 1 : Ntime

    % ... Creates a waitbar to provide feedback
    waitbar(i / Ntime, w, ['time: ',num2str(t(i),'%10.5f')]);
    %
    % ... Evaluate vectors and matrices
    [ ~,Jac,~,~] = KinemEval(t(i), q(:,i), qd(:,i));
    
    %% ... Create the force vectors of bodies and nodes
    g   = Force(t(i));

    %% ... Define boundary conditions for optimization problem
    [lb, ub, optmusc] = OptimizationBoundaries(t(i));
    %
    %% ... Initial solution
    if (i == 1)
        x0 = rand(NConstraints, 1);
    else
        x0 = lambda(:, i - 1) ./ DesScale; % The division results from the fact that lambda was stored using unscaled design variables
    end
    %
    %% ... Solves the optimization problem. The objective function is the 
    %      square sum of muscle forces plus an additional 
    %      term to penalize joint actuators. The constraints are the 
    %      equations of motion.   
    if (strcmpi(parameters.optalgorithm, 'OPTI'))
        % ... Builds the optimization problem
        OptProblem = opti('fun', @(x) PhysiolCriter(x, 0),...
            'grad', @(x) PhysiolCriter(x, 1),...
            'eq', (diag(DesScale) * Jac)', (g - M * qdd(:,i) - (Jac(parameters.muscspan,:)' * optmusc.fpe)),...
            'bounds', lb ./ DesScale, ub .* (optmusc.scalJac ./ DesScale),...
            'x0', x0,...
            'options', OptionsOptimization);
        %
        % ... Optimization
        [lambda(:,i), fval , exitflag] = solve(OptProblem);
    else
        [lambda(:,i), fval, exitflag, ~] = fmincon(@(x) PhysiolCriterFmincon(x),...
            x0, [], [], (diag(DesScale) * Jac)', ...
            (g - M * qdd(:,i) - (Jac(parameters.muscspan,:)' * optmusc.fpe)),...
            lb ./ DesScale, ub .* (optmusc.scalJac ./ DesScale),...
            [], OptionsOptimization);
    end
    %
    % If not solution was found. It attempts other initial solutions before 
    % giving up.
    %
    if (exitflag < 0)
        % Runs the algorithm two more times using a random initial solution
        % to try to find a solution
        BestSolution = lambda(:,i);
        BestFval = fval;
        
        % Variable that control the while loop
        SolutionFound = 0;
        InterIter = 1;
        while (InterIter < 3 && SolutionFound == 0)
            % Defines a novel initial solution
            x0 = rand(NConstraints, 1);
            
            if (strcmpi(parameters.optalgorithm, 'OPTI'))
                % ... Builds the optimization problem
                OptProblem = opti('fun', @(x) PhysiolCriter(x, 0),...
                    'grad', @(x) PhysiolCriter(x, 1),...
                    'eq', (diag(DesScale) * Jac)', (g - M * qdd(:,i) - (Jac(parameters.muscspan,:)' * optmusc.fpe)),...
                    'bounds', lb ./ DesScale, ub .* (optmusc.scalJac ./ DesScale),...
                    'x0', x0,...
                    'options', OptionsOptimization);
                %
                % ... Optimization
                [x_r, fval_r , exitflag_r] = solve(OptProblem);
            else
                [x_r, fval_r, exitflag_r, ~] = fmincon(@(x) PhysiolCriterFmincon(x),...
                    x0, [], [], (diag(DesScale) * Jac)', ...
                    (g - M * qdd(:,i) - (Jac(parameters.muscspan,:)' * optmusc.fpe)),...
                    lb ./ DesScale, ub .* (optmusc.scalJac ./ DesScale),...
                    [], OptionsOptimization);
            end            
            %
            % Checks the conditions to stop the loop
            if (exitflag_r < 0)
                if (fval_r < BestFval)
                    BestFval = fval_r;
                    BestSolution = x_r;
                end
            else
                SolutionFound = 1;
                BestFval = fval_r;
                BestSolution = x_r;
            end
            % Updates the iteration index
            InterIter = InterIter + 1;
        end
        % Saves the best solution
        lambda(:,i) = BestSolution;
        
        if (SolutionFound == 0)
            warning(['The optimization problem did not converge for the time step ', num2str(i), '.\nPlease check if the biomechanical model is properly defined.']);
%             pause
        end
    end
    % Descales the lambda
    lambda(:,i) = lambda(:,i) .* DesScale;
    
    % Updates muscle force data for the report
    for m = 1 : Jnt.NMuscles
        if (optmusc.scalJac(parameters.muscspan(m)) == 1e-4)
            Jnt.Muscle(m).Activations(i) = 0;
        else
            Jnt.Muscle(m).Activations(i) = lambda(parameters.muscspan(m), i) /...
                optmusc.scalJac(parameters.muscspan(m));
        end
        Jnt.Muscle(m).ForcesCE(i) = lambda(parameters.muscspan(m), i);
        Jnt.Muscle(m).ForcesPE(i) = optmusc.fpe(m);
        Jnt.Muscle(m).lM(i) = Jnt.Muscle(m).Param(3);
        Jnt.Muscle(m).lMd(i) = Jnt.Muscle(m).Param(4);        
    end
    
    % End of the loop that goes through all steps
end
%% ... Closes waitbar
close(w);

%% ... Definition of the nested objective function
    function output = PhysiolCriter(x, grad)
        
        % Initilizes the objective function
        f = 0;
        df = zeros(NConstraints, 1);
        
        % Goes through all muscles
        for k = 1 : Jnt.NMuscles
            
            f = f + WeightObj(parameters.muscspan(k)) * x(parameters.muscspan(k))^2;
            % Updates the gradient of the objective function
            df(parameters.muscspan(k)) = df(parameters.muscspan(k)) +...
                2 * WeightObj(parameters.muscspan(k)) * x(parameters.muscspan(k));
            
            % End of the loop that goes through all muscles
        end
        
        % Penalizes the driver actuators. The variable MSKDrivers contains
        % the number of the drivers that are associated with the degrees of
        % freedom that are now driven by muscles
        f = f + ((WeightObj(parameters.drivspan(MSKDrivers)) .* x(parameters.drivspan(MSKDrivers)))' *...
            x(parameters.drivspan(MSKDrivers)));
        df(parameters.drivspan(MSKDrivers)) = df(parameters.drivspan(MSKDrivers)) +...
            2 * WeightObj(parameters.drivspan(MSKDrivers)) .* x(parameters.drivspan(MSKDrivers));

        % Returns the output depending on the value of grad
        if (grad == 0)
            output = f;
        else
            output = df';
        end

        % End of the nested function
    end    

    % Function for fmincon (it has to have to explicit outputs)
    function [f, df] = PhysiolCriterFmincon(x)
        
        % Definition of the objective function
        f = PhysiolCriter(x, 0);
        
        % Definition of the gradient function
        df = PhysiolCriter(x, 1);
        % End of the nested function
    end

% End of the dynamic analysis
end