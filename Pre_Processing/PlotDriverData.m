
function PlotDriverData(DriverData, MovementName)

% PLOTDRIVERDATA
% Plots the 16 kinematic drivers of one movement.

Time = DriverData.Time;

JointNames = fieldnames(DriverData.Joints);

figure('Name', ['Drivers - ' MovementName], ...
       'Color', 'w');

tiledlayout(4,4, ...
    'TileSpacing', 'compact', ...
    'Padding', 'compact');

%% Trunk drivers

nexttile;
plot(Time, DriverData.Trunk.X.Values, 'LineWidth', 1.2);
title('Trunk X');
xlabel('Time (s)');
ylabel('Position (m)');
grid on;

nexttile;
plot(Time, DriverData.Trunk.Z.Values, 'LineWidth', 1.2);
title('Trunk Z');
xlabel('Time (s)');
ylabel('Position (m)');
grid on;

nexttile;
plot(Time, rad2deg(DriverData.Trunk.Theta.Values), ...
    'LineWidth', 1.2);
title('Trunk Theta');
xlabel('Time (s)');
ylabel('Angle (deg)');
grid on;

%% Joint drivers

for i = 1:numel(JointNames)

    JointName = JointNames{i};

    JointTime = DriverData.Joints.(JointName).Time;
    JointAngle = DriverData.Joints.(JointName).Values;

    nexttile;

    plot(JointTime, rad2deg(JointAngle), ...
        'LineWidth', 1.2);

    title(strrep(JointName, '_', ' '));
    xlabel('Time (s)');
    ylabel('Angle (deg)');
    grid on;

end

sgtitle(['Kinematic Drivers - ' MovementName]);

end
