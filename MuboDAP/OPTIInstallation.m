function OPTIInstallation()
%
%Summary: This function checks if the optimization toolbox of Matlab is
%         avaliable. If it is, it will use fmincon to solve the
%         indeterminate problem. Otherwise, it will use OPTI, and it will
%         have to install it.
%
% Carlos Quental
% Version 1.0     July, 2024
%% ... Access memory
global parameters
%
if (license('test','optimization_toolbox') == 0)
    % Installs the optimization solver if it is not yet installed
    if (~contains(path, 'OPTI'))
        % Current path
        p = cd;
        % Changes the directory to the OPTI folder
        cd([p,'\OPTI']);
        
        % Install the toolbox
        opti_Install;
        
        % Changes back to the previous directory
        cd(p);
        % Add the optimization solver folder to the path
        addpath([cd,'\OPTI']);
    end
    % Updates the optimization algorithm in the parameters
    parameters.optalgorithm = 'OPTI';
else
    % Updates the optimization algorithm in the parameters
    parameters.optalgorithm = 'fmincon';
end

% End of function
end