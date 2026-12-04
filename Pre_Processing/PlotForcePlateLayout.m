
function PlotForcePlateLayout(ExperimentalData)

figure('Name', 'Force Plate Layout');
hold on;
axis equal;
grid on;

PlateColors = {'k', [0.35 0.35 0.35], [0.65 0.65 0.65]};

for i = 1:3

    PlateName = sprintf('ForcePlate%d', i);
    Plate = ExperimentalData.Gait.(PlateName);
    Header = Plate.Header;

    % Read global coordinates of the four corners
    CornerNames = {
        'POSX_POSY';
        'NEGX_POSY';
        'NEGX_NEGY';
        'POSX_NEGY'
    };

    Corners = zeros(4,2);

    for j = 1:4

        FieldX = ['FORCE_PLATE_CORNER_' ...
            CornerNames{j} '_X'];

        FieldY = ['FORCE_PLATE_CORNER_' ...
            CornerNames{j} '_Y'];

        Corners(j,1) = str2double(Header.(FieldX));
        Corners(j,2) = str2double(Header.(FieldY));

    end

    % Close the polygon
    Corners = [Corners; Corners(1,:)];

    % Plot platform
    plot(Corners(:,1), Corners(:,2), ...
        'Color', PlateColors{i}, ...
        'LineWidth', 1.5);

    % Calculate geometric centre
    Centre = mean(Corners(1:4,:),1);

    plot(Centre(1), Centre(2), 'ko', ...
        'MarkerFaceColor', PlateColors{i});

    text(Centre(1), Centre(2), ...
        sprintf('  FP%d',i), ...
        'FontSize', 11, ...
        'FontWeight', 'bold');

end

xlabel('Global X (mm)');
ylabel('Global Y (mm)');
title('Force Plate Arrangement - Gait');

hold off;

end
