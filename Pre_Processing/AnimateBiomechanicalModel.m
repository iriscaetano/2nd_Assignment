
function AnimateBiomechanicalModel( ...
    LandmarkData, Model, MovementName, GroundHeight, CoMData)

% ANIMATEBIOMECHANICALMODEL
% Animates the experimental 2D biomechanical model.
%
% Displays:
%   - 14 body segments
%   - Anatomical landmarks
%   - Trunk centre of mass
%   - Ground reference
%   - Foot contact landmarks
%
% Horizontal coordinate:
%   Gait: X
%   SLS:  Y
%
% Vertical coordinate:
%   Z

%% 1. Validate inputs

if nargin < 4 || isempty(GroundHeight)
    error('GroundHeight must be provided.');
end

if nargin < 5
    CoMData = [];
end

Time = LandmarkData.Time(:);
NumberOfFrames = numel(Time);

if NumberOfFrames < 1
    error('No frames available for animation.');
end

%% 2. Identify coordinate axes

FirstPoint = fieldnames(LandmarkData.Points);
FirstPoint = FirstPoint{1};

if isfield(LandmarkData.Points.(FirstPoint), 'X')
    HorizontalAxis = 'X';
elseif isfield(LandmarkData.Points.(FirstPoint), 'Y')
    HorizontalAxis = 'Y';
else
    error('Horizontal coordinate not found.');
end

VerticalAxis = 'Z';

%% 3. Prepare figure

Figure = figure( ...
    'Name', ['Biomechanical Model - ' MovementName], ...
    'Color', 'w');

Axes = axes(Figure);

hold(Axes, 'on');
grid(Axes, 'on');
axis(Axes, 'equal');

xlabel(Axes, 'Horizontal position (m)');
ylabel(Axes, 'Vertical position (m)');

title(Axes, MovementName);

%% 4. Determine plotting limits

AllHorizontal = [];
AllVertical = [];

for i = 1:Model.NumberOfBodies

    ProximalPoint = Model.Bodies(i).ProximalPoint;
    DistalPoint = Model.Bodies(i).DistalPoint;

    AllHorizontal = [AllHorizontal; ...
        LandmarkData.Points.(ProximalPoint).(HorizontalAxis)(:); ...
        LandmarkData.Points.(DistalPoint).(HorizontalAxis)(:)];

    AllVertical = [AllVertical; ...
        LandmarkData.Points.(ProximalPoint).Z(:); ...
        LandmarkData.Points.(DistalPoint).Z(:)];

end

XMargin = 0.15;
ZMargin = 0.15;

xlim(Axes, [min(AllHorizontal)-XMargin, ...
            max(AllHorizontal)+XMargin]);

ylim(Axes, [min([AllVertical; GroundHeight])-ZMargin, ...
            max(AllVertical)+ZMargin]);

%% 5. Draw ground

plot(Axes, ...
    xlim(Axes), [GroundHeight GroundHeight], ...
    'k--', 'LineWidth', 2);

%% 6. Initialize body segments

BodyLines = gobjects(Model.NumberOfBodies, 1);

for i = 1:Model.NumberOfBodies

    BodyLines(i) = plot(Axes, nan, nan, ...
        'LineWidth', 3);

end

%% 7. Initialize anatomical landmarks

LandmarkNames = {};

for i = 1:Model.NumberOfBodies

    LandmarkNames{end+1} = Model.Bodies(i).ProximalPoint;
    LandmarkNames{end+1} = Model.Bodies(i).DistalPoint;

end

LandmarkNames = unique(LandmarkNames, 'stable');

LandmarkX = zeros(numel(LandmarkNames), 1);
LandmarkZ = zeros(numel(LandmarkNames), 1);

LandmarkPlot = plot(Axes, nan, nan, ...
    'ko', 'MarkerFaceColor', 'k', 'MarkerSize', 5);

%% 8. Initialize foot landmarks

FootNames = {'L_Heel', 'L_Meta_V', 'L_Toe_II', ...
             'R_Heel', 'R_Meta_V', 'R_Toe_II'};

FootPlot = plot(Axes, nan, nan, ...
    'ro', 'MarkerFaceColor', 'r', 'MarkerSize', 7);

%% 9. Initialize trunk CoM

CoMPlot = plot(Axes, nan, nan, ...
    'rx', 'MarkerSize', 12, 'LineWidth', 2);

%% 10. Animation

for Frame = 1:NumberOfFrames

    if ~isvalid(Figure)
        break;
    end

    %% Update body segments

    for i = 1:Model.NumberOfBodies

        ProximalPoint = Model.Bodies(i).ProximalPoint;
        DistalPoint = Model.Bodies(i).DistalPoint;

        X = [
            LandmarkData.Points.(ProximalPoint).(HorizontalAxis)(Frame)
            LandmarkData.Points.(DistalPoint).(HorizontalAxis)(Frame)
        ];

        Z = [
            LandmarkData.Points.(ProximalPoint).Z(Frame)
            LandmarkData.Points.(DistalPoint).Z(Frame)
        ];

        set(BodyLines(i), 'XData', X, 'YData', Z);

    end

    %% Update anatomical landmarks

    for i = 1:numel(LandmarkNames)

        PointName = LandmarkNames{i};

        LandmarkX(i) = ...
            LandmarkData.Points.(PointName).(HorizontalAxis)(Frame);

        LandmarkZ(i) = ...
            LandmarkData.Points.(PointName).Z(Frame);

    end

    set(LandmarkPlot, ...
        'XData', LandmarkX, ...
        'YData', LandmarkZ);

    %% Update foot landmarks

    FootX = [];
    FootZ = [];

    for i = 1:numel(FootNames)

        PointName = FootNames{i};

        if isfield(LandmarkData.Points, PointName)

            FootX(end+1) = ...
                LandmarkData.Points.(PointName).(HorizontalAxis)(Frame);

            FootZ(end+1) = ...
                LandmarkData.Points.(PointName).Z(Frame);

        end

    end

    set(FootPlot, 'XData', FootX, 'YData', FootZ);

    %% Update trunk CoM

    if ~isempty(CoMData)

        CoMX = CoMData.Points.Trunk.(HorizontalAxis)(Frame);
        CoMZ = CoMData.Points.Trunk.Z(Frame);

        set(CoMPlot, 'XData', CoMX, 'YData', CoMZ);

    end

    %% Display frame information

    title(Axes, sprintf( ...
        '%s | Frame %d/%d | Time %.3f s', ...
        MovementName, Frame, NumberOfFrames, Time(Frame)));

    drawnow;
    pause(0.02);

end

end
