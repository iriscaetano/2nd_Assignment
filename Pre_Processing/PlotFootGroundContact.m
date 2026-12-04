
function PlotFootGroundContact(LandmarkData, Contact, ...
    StaticLandmarkData, MovementName)

Feet = {'L','R'};
Markers = {'Heel','Meta_V','Toe_II'};

Figure = figure('Name', MovementName, 'Color', 'w');

for f = 1:2

    Side = Feet{f};

    StaticZ = zeros(numel(StaticLandmarkData.Time),3);
    DynamicZ = zeros(numel(LandmarkData.Time),3);

    for m = 1:3

        MarkerName = [Side '_' Markers{m}];

        StaticZ(:,m) = ...
            StaticLandmarkData.Points.(MarkerName).Z;

        DynamicZ(:,m) = ...
            LandmarkData.Points.(MarkerName).Z;

    end

    Reference = median(min(StaticZ,[],2));

    subplot(2,1,f);
    hold on;

    for m = 1:3
        plot(LandmarkData.Time, DynamicZ(:,m)*1000, ...
            'LineWidth',1);
    end

    yline(Reference*1000,'k--','Static reference');
    yline((Reference+0.010)*1000,'k:','Upper tolerance');
    yline((Reference-0.010)*1000,'k:','Lower tolerance');

    % Mark force plate contact periods
    ContactTime = LandmarkData.Time(Contact);

    if ~isempty(ContactTime)
        for k = 1:numel(ContactTime)
            xline(ContactTime(k),'Color',[0.75 0.75 0.75]);
        end
    end

    title([Side ' Foot']);
    xlabel('Time (s)');
    ylabel('Height (mm)');
    legend('Heel','Meta V','Toe II','Location','best');
    grid on;

end

sgtitle([MovementName ' - Foot Marker Heights']);
end
