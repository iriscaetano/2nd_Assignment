
function FootPenetration = DetectFootPenetration(LandmarkData, MovementName)

%% Configuration

GroundLevel = 0;

FootMarkers = {
    'L_Heel', 'L_Meta_V', 'L_Toe_II';
    'R_Heel', 'R_Meta_V', 'R_Toe_II'
};

FootNames = {'Left', 'Right'};

Time = LandmarkData.Time;
Frame = LandmarkData.Frame;

NumberOfFrames = length(Time);

FootPenetration = struct();

%% Analyse each foot

figure('Name', [MovementName ' - Foot Penetration']);

for f = 1:2

    FootName = FootNames{f};

    Markers = FootMarkers(f,:);

    MarkerZ = NaN(NumberOfFrames, numel(Markers));

    %% Retrieve vertical coordinates

    for m = 1:numel(Markers)

        MarkerName = Markers{m};

        MarkerZ(:,m) = ...
            LandmarkData.Points.(MarkerName).Z;

    end

    %% Lowest point of the foot at each frame

    MinimumZ = min(MarkerZ, [], 2, 'omitnan');

    %% Detect penetration below the ground

    PenetrationFrames = MinimumZ < GroundLevel;

    PenetrationDepth = zeros(NumberOfFrames,1);

    PenetrationDepth(PenetrationFrames) = ...
        GroundLevel - MinimumZ(PenetrationFrames);

    %% Store results

    FootPenetration.(FootName).MinimumZ = MinimumZ;

    FootPenetration.(FootName).PenetrationFrames = ...
        PenetrationFrames;

    FootPenetration.(FootName).PenetrationDepth = ...
        PenetrationDepth;

    FootPenetration.(FootName).FrameNumbers = ...
        Frame(PenetrationFrames);

    FootPenetration.(FootName).Times = ...
        Time(PenetrationFrames);

    FootPenetration.(FootName).MaximumDepth = ...
        max(PenetrationDepth);

    FootPenetration.(FootName).NumberOfFrames = ...
        sum(PenetrationFrames);

    %% Print results

    fprintf('\n========================================\n');
    fprintf('%s - %s\n', MovementName, FootName);
    fprintf('========================================\n');

    fprintf('Frames below ground: %d / %d\n', ...
        sum(PenetrationFrames), NumberOfFrames);

    fprintf('Maximum penetration: %.4f m (%.2f mm)\n', ...
        max(PenetrationDepth), ...
        max(PenetrationDepth)*1000);

    if any(PenetrationFrames)

        fprintf('First affected frame: %d\n', ...
            Frame(find(PenetrationFrames,1,'first')));

        fprintf('Last affected frame: %d\n', ...
            Frame(find(PenetrationFrames,1,'last')));

        fprintf('Time interval: %.4f - %.4f s\n', ...
            Time(find(PenetrationFrames,1,'first')), ...
            Time(find(PenetrationFrames,1,'last')));

    else

        fprintf('No penetration detected.\n');

    end

    %% Plot

    subplot(2,1,f);

    hold on;

    for m = 1:numel(Markers)

        plot(Time, MarkerZ(:,m), ...
            'LineWidth', 1);

    end

    yline(GroundLevel, 'k--', 'Ground level');

    xlabel('Time (s)');
    ylabel('Vertical coordinate Z (m)');

    title([MovementName ' - ' FootName ' Foot']);

    legend(Markers, 'Location', 'best');

    grid on;
    box on;

end

sgtitle([MovementName ' - Foot Penetration Analysis']);

end
