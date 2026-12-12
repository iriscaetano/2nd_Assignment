
function PlotJointForces(JointMetrics, JointNames, OutputFolder, Movement)
% PLOTJOINTFORCES
% Plots resultant joint force over time.

    if nargin < 4
        Movement = '';
    end

    if ~isfolder(OutputFolder)
        mkdir(OutputFolder);
    end

    figure('Color','w','Position',[100 100 900 600]);

    hold on;

    for i = 1:numel(JointNames)

        Joint = JointMetrics.Joints.(JointNames{i});

        plot(Joint.Time, Joint.FR, ...
            'LineWidth',1.5, ...
            'DisplayName',JointNames{i});

    end

    xlabel('Time (s)');
    ylabel('Resultant joint reaction force (N)');

    if isempty(Movement)
        title('Joint Resultant Forces');
    else
        title(['Joint Resultant Forces - ' Movement]);
    end

    legend('Location','best');
    grid on;
    box on;

    saveas(gcf,fullfile(OutputFolder, ...
        'Joint_Resultant_Forces.png'));

end

