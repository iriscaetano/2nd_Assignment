function CompareMomentCutoffs( ...
    ConditionData, ConditionName, PlateNames, ...
    CutoffCandidates, NTrim, OutputFolder)

if nargin < 5 || isempty(NTrim)
    NTrim = 0;
end
if nargin < 6
    OutputFolder = '';
end

if ~isnumeric(CutoffCandidates) || ...
        numel(CutoffCandidates) < 2 || ...
        any(~isfinite(CutoffCandidates)) || ...
        any(CutoffCandidates <= 0) || ...
        numel(unique(CutoffCandidates)) ~= numel(CutoffCandidates)
    error('Provide at least two unique, finite positive cutoff frequencies.');
end

if ~isscalar(NTrim) || ~isfinite(NTrim) || ...
        NTrim < 0 || NTrim ~= floor(NTrim)
    error('NTrim must be a non-negative integer.');
end

if ~isempty(OutputFolder) && ~isfolder(OutputFolder)
    mkdir(OutputFolder);
end

MomentAxes = {'X', 'Y', 'Z'};
CutoffColors = lines(numel(CutoffCandidates));
CutoffLabels = cell(1, numel(CutoffCandidates));
for k = 1:numel(CutoffCandidates)
    CutoffLabels{k} = sprintf('%.1f Hz', CutoffCandidates(k));
end
LegendLabels = [{'Raw'}, CutoffLabels];

Figure = figure( ...
    'Name', [ConditionName ' - Moment cutoff comparison'], ...
    'Color', 'w', ...
    'WindowState', 'maximized');
Layout = tiledlayout(Figure, numel(PlateNames), 3, ...
    'TileSpacing', 'compact', ...
    'Padding', 'compact');

for p = 1:numel(PlateNames)
    PlateName = PlateNames{p};
    if ~isfield(ConditionData, PlateName)
        error('Missing force-plate data for %s - %s.', ...
            ConditionName, PlateName);
    end

    Plate = ConditionData.(PlateName);
    ColumnNames = string(Plate.ColumnNames);
    TimeColumn = find(ColumnNames == "Time", 1);
    MomentColumns = [ ...
        find(ColumnNames == "Moment_X", 1), ...
        find(ColumnNames == "Moment_Y", 1), ...
        find(ColumnNames == "Moment_Z", 1)];

    if isempty(TimeColumn) || numel(MomentColumns) ~= 3
        error('Time or moment columns are missing for %s - %s.', ...
            ConditionName, PlateName);
    end

    Time = Plate.Data(:,TimeColumn);
    RawMoments = Plate.Data(:,MomentColumns);
    TimeSteps = diff(Time);
    if numel(Time) < 2 || any(~isfinite(Time)) || ...
            any(~isfinite(RawMoments), 'all') || ...
            any(~isfinite(TimeSteps)) || any(TimeSteps <= 0)
        error('Invalid time or moment samples for %s - %s.', ...
            ConditionName, PlateName);
    end

    if numel(Time) <= 2*NTrim
        error('NTrim is too large for %s - %s.', ...
            ConditionName, PlateName);
    end

    SamplingFrequency = 1 / median(TimeSteps);
    if any(CutoffCandidates >= SamplingFrequency/2)
        error(['All candidate cutoffs must be below Nyquist ' ...
            'for %s - %s (Fs = %.2f Hz).'], ...
            ConditionName, PlateName, SamplingFrequency);
    end

    FilteredMoments = zeros( ...
        numel(Time), 3, numel(CutoffCandidates));
    for k = 1:numel(CutoffCandidates)
        [b,a] = butter(2, ...
            CutoffCandidates(k)/(SamplingFrequency/2), 'low');
        for axisIndex = 1:3
            FilteredMoments(:,axisIndex,k) = filtfilt( ...
                b, a, RawMoments(:,axisIndex));
        end
    end

    PlotIndices = (NTrim + 1):(numel(Time) - NTrim);
    for axisIndex = 1:3
        Axes = nexttile(Layout);
        plot(Axes, Time(PlotIndices), ...
            RawMoments(PlotIndices,axisIndex), ...
            'Color', [0.55 0.55 0.55], 'LineWidth', 0.9);
        hold(Axes, 'on');

        for k = 1:numel(CutoffCandidates)
            plot(Axes, Time(PlotIndices), ...
                FilteredMoments(PlotIndices,axisIndex,k), ...
                'Color', CutoffColors(k,:), 'LineWidth', 1.4);
        end

        title(Axes, sprintf('%s - Moment %s (plate local)', ...
            PlateName, MomentAxes{axisIndex}), ...
            'Interpreter', 'none');
        xlabel(Axes, 'Time (s)');
        ylabel(Axes, 'Moment (N m)');
        grid(Axes, 'on');
        box(Axes, 'on');
        set(Axes, 'FontSize', 10);

        if p == 1 && axisIndex == 1
            legend(Axes, LegendLabels, 'Location', 'best');
        end
    end
end

sgtitle(Layout, sprintf( ...
    '%s - Raw moments vs cutoff candidates: %s', ...
    ConditionName, strjoin(CutoffLabels, ', ')), ...
    'FontWeight', 'bold');

if ~isempty(OutputFolder)
    OutputFile = fullfile(OutputFolder, ...
        [ConditionName '_MomentCutoffComparison.png']);
    exportgraphics(Figure, OutputFile, 'Resolution', 200);
    fprintf('Saved moment cutoff comparison: %s\n', OutputFile);
end

end
