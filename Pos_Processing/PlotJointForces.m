
function PlotJointForces(JointMetrics, JointNames, OutputFolder)
% PLOTJOINTFORCES
% Plots resultant joint force over time.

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

    title('Joint Resultant Forces - Gait');

    legend('Location','best');
    grid on;
    box on;

    saveas(gcf,fullfile(OutputFolder, ...
        'Joint_Resultant_Forces.png'));

end

