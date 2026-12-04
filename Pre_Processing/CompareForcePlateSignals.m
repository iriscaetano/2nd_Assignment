
function CompareForcePlateSignals( ...
    OriginalData, FilteredData, ConditionName, PlateNames)

%% Signals to compare

SignalNames = {
    'Force_X'
    'Force_Y'
    'Force_Z'
    'Moment_X'
    'Moment_Y'
    'Moment_Z'
    'COP_X'
    'COP_Y'
};

SignalLabels = {
    'Force X'
    'Force Y'
    'Force Z'
    'Moment X'
    'Moment Y'
    'Moment Z'
    'COP X'
    'COP Y'
};

%% Compare each selected platform

for p = 1:numel(PlateNames)

    PlateName = PlateNames{p};

    OriginalPlate = OriginalData.(PlateName);
    FilteredPlate = FilteredData.(PlateName);

    DataOriginal = OriginalPlate.Data;
    DataFiltered = FilteredPlate.FilteredData;

    ColumnNames = string(OriginalPlate.ColumnNames);

    TimeColumn = find(ColumnNames == "Time",1);
    Time = DataOriginal(:,TimeColumn);

    %% Create figure

    Figure = figure( ...
        'Name',[ConditionName ' - ' PlateName], ...
        'Color','w');

    Tiled = tiledlayout(Figure,4,2, ...
        'TileSpacing','compact', ...
        'Padding','compact');

    title(Tiled,[ConditionName ' - ' PlateName ...
        ' | Original vs Filtered']);

    %% Plot each signal

    for i = 1:numel(SignalNames)

        SignalName = SignalNames{i};

        Column = find(ColumnNames == SignalName,1);

        if isempty(Column)
            continue;
        end

        OriginalSignal = DataOriginal(:,Column);
        FilteredSignal = DataFiltered(:,Column);

        nexttile;

        plot(Time,OriginalSignal, ...
            'Color',[0.65 0.65 0.65], ...
            'LineWidth',0.9);

        hold on;

        plot(Time,FilteredSignal, ...
            'k', ...
            'LineWidth',1.3);

        xlabel('Time (s)');
        ylabel('Amplitude');

        title(SignalLabels{i});

        legend('Original','Filtered', ...
            'Location','best');

        grid on;
        box on;

    end

end

end
