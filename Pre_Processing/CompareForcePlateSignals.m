
function CompareForcePlateSignals( ...
    OriginalData, FilteredData, ConditionName, PlateNames, OutputFolder)

if nargin < 5
    OutputFolder = '';
end

if ~isempty(OutputFolder) && ~isfolder(OutputFolder)
    mkdir(OutputFolder);
end

%% Compare each selected platform

for p = 1:numel(PlateNames)

    PlateName = PlateNames{p};

    if ~isfield(OriginalData, PlateName) || ...
            ~isfield(FilteredData, PlateName)
        error('Missing raw or filtered data for %s - %s.', ...
            ConditionName, PlateName);
    end

    OriginalPlate = OriginalData.(PlateName);
    FilteredPlate = FilteredData.(PlateName);

    DataOriginal = OriginalPlate.Data;
    ColumnNames = string(OriginalPlate.ColumnNames);
    TimeColumn = find(ColumnNames == "Time", 1);
    if isempty(TimeColumn)
        error('Time column is missing for %s - %s.', ...
            ConditionName, PlateName);
    end
    Time = DataOriginal(:,TimeColumn);

    if numel(Time) ~= numel(FilteredPlate.Time) || ...
            any(abs(Time(:) - FilteredPlate.Time(:)) > 1e-8)
        error('Raw and filtered time vectors differ for %s - %s.', ...
            ConditionName, PlateName);
    end

    Contact = logical(FilteredPlate.Contact(:));
    if numel(Contact) ~= numel(Time)
        error('Contact vector has the wrong length for %s - %s.', ...
            ConditionName, PlateName);
    end

    RawCOPGlobal = FilteredPlate.COPGlobal;
    FilteredCOP = FilteredPlate.COPFiltered;

    RawSignals = { ...
        FilteredPlate.ForceGlobal(:,1), ...
        FilteredPlate.ForceGlobal(:,2), ...
        FilteredPlate.ForceGlobal(:,3), ...
        RawCOPGlobal(:,1), ...
        RawCOPGlobal(:,2)};
    FilteredSignals = { ...
        FilteredPlate.ForceFiltered(:,1), ...
        FilteredPlate.ForceFiltered(:,2), ...
        FilteredPlate.ForceFiltered(:,3), ...
        FilteredCOP(:,1), ...
        FilteredCOP(:,2)};
    SignalLabels = { ...
        'Force X (global)', 'Force Y (global)', 'Force Z (global)', ...
        'COP X (global)', ...
        'COP Y (global)'};
    YLabels = { ...
        'Force (N)', 'Force (N)', 'Force (N)', ...
        'COP (mm)', 'COP (mm)'};

    %% Create figure

    Figure = figure( ...
        'Name',[ConditionName ' - ' PlateName], ...
        'Color','w', ...
        'WindowState','maximized');

    Tiled = tiledlayout(Figure,3,2, ...
        'TileSpacing','compact', ...
        'Padding','compact');

    ForceCutoff = FilteredPlate.FilteringInfo.ForceCutoff;
    if isscalar(ForceCutoff)
        ForceLabel = sprintf('force %.1f Hz', ForceCutoff);
    else
        ForceLabel = sprintf( ...
            'Fx/Fy/Fz %.1f/%.1f/%.1f Hz', ...
            ForceCutoff(1), ForceCutoff(2), ForceCutoff(3));
    end

    title(Tiled,sprintf( ...
        '%s - %s | Raw vs filtered (%s; CoP %.1f Hz)', ...
        ConditionName, PlateName, ForceLabel, ...
        FilteredPlate.FilteringInfo.COPCutoff));

    %% Plot each signal

    for i = 1:numel(SignalLabels)

        Axes = nexttile(Tiled);
        plot(Axes, Time, RawSignals{i}, ...
            'Color',[0.55 0.55 0.55], 'LineWidth',0.9);
        hold(Axes,'on');
        plot(Axes, Time, FilteredSignals{i}, ...
            'Color',[0.00 0.35 0.65], 'LineWidth',1.5);

        xlabel(Axes,'Time (s)');
        ylabel(Axes,YLabels{i});
        title(Axes,SignalLabels{i},'Interpreter','none');
        grid(Axes,'on');
        box(Axes,'on');
        set(Axes,'FontSize',10);

        if i == 1
            legend(Axes,'Raw','Filtered','Location','best');
        end

    end

    if ~isempty(OutputFolder)
        OutputFile = fullfile(OutputFolder, ...
            sprintf('%s_%s_RawVsFiltered.png', ConditionName, PlateName));
        exportgraphics(Figure, OutputFile, 'Resolution', 200);
        fprintf('Saved force-plate comparison: %s\n', OutputFile);
    end

end

end
