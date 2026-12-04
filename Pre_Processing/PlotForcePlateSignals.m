
function PlotForcePlateSignals(ForcePlateData, ConditionName, PlateNames)

SignalNames = {
    'Force_X','Force_Y','Force_Z',...
    'Moment_X','Moment_Y','Moment_Z',...
    'COP_X','COP_Y','COP_Z'
};

YLabels = {
    'Force (local units)','Force (local units)','Force (local units)',...
    'Moment (local units)','Moment (local units)','Moment (local units)',...
    'COP (local units)','COP (local units)','COP (local units)'
};

for i = 1:numel(PlateNames)

    PlateName = PlateNames{i};
    Plate = ForcePlateData.(PlateName);

    Data = Plate.Data;
    ColumnNames = string(Plate.ColumnNames);

    Time = Data(:,find(ColumnNames == "Time",1));

    figure('Name',[ConditionName ' - ' PlateName],'Color','w');

    for j = 1:numel(SignalNames)

        SignalName = SignalNames{j};

        Column = find(ColumnNames == SignalName,1);

        if isempty(Column)
            continue;
        end

        Signal = Data(:,Column);

        subplot(3,3,j);

        plot(Time,Signal,'k','LineWidth',1.1);

        xlabel('Time (s)');
        ylabel(YLabels{j});
        title(SignalName,'Interpreter','none');

        grid on;
        box on;

    end

    sgtitle([ConditionName ' - ' PlateName]);

end

end
