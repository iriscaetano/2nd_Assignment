
function plotGaitGRFComparisons(dataFolder, forceUnit)
% Compare literature and experimental curves over the stance phase.
% Experimental CSV x values are stance percent; literature x values are stride percent.

if nargin < 1 || isempty(dataFolder)
    dataFolder = pwd;
end
if nargin < 2 || isempty(forceUnit)
    forceUnit = 'N/kg';
end
if ~strcmpi(strtrim(char(forceUnit)), 'N/kg')
    error('These comparison CSVs contain force per body mass (N/kg).');
end

fileNames = { ...
    'Fx_gait_experimental.csv', 'Fx_gait_groundtruth.csv', ...
    'Fz_gait_experimental.csv', 'Fz_gait_groundtruth.csv'};
for i = 1:numel(fileNames)
    filePath = fullfile(dataFolder, fileNames{i});
    if ~isfile(filePath)
        error('Required comparison data file not found: %s', filePath);
    end
end

FxExperimental = readEuropeanCSV(fullfile(dataFolder, fileNames{1}));
FxLiterature = readEuropeanCSV(fullfile(dataFolder, fileNames{2}));
FzExperimental = readEuropeanCSV(fullfile(dataFolder, fileNames{3}));
FzLiterature = readEuropeanCSV(fullfile(dataFolder, fileNames{4}));

FxExperimental = cropExperimentalStance(FxExperimental, fileNames{1});
FzExperimental = cropExperimentalStance(FzExperimental, fileNames{3});

% The literature Fx curve ends at toe-off; use that event to isolate and
% remap the literature stance from stride percent to stance percent.
LiteratureToeOffStridePercent = max(FxLiterature(:,1));
if LiteratureToeOffStridePercent < 40 || LiteratureToeOffStridePercent > 80
    error('The literature Fx data do not define a plausible stance endpoint.');
end
FxLiterature = cropAndNormalizeLiteratureStance( ...
    FxLiterature, LiteratureToeOffStridePercent);
FzLiterature = cropAndNormalizeLiteratureStance( ...
    FzLiterature, LiteratureToeOffStridePercent);

writeComparisonCSV(FxExperimental, ...
    fullfile(dataFolder, 'Fx_gait_experimental_stance.csv'));
writeComparisonCSV(FxLiterature, ...
    fullfile(dataFolder, 'Fx_gait_groundtruth_stance.csv'));
writeComparisonCSV(FzExperimental, ...
    fullfile(dataFolder, 'Fz_gait_experimental_stance.csv'));
writeComparisonCSV(FzLiterature, ...
    fullfile(dataFolder, 'Fz_gait_groundtruth_stance.csv'));

plotComparison(FxLiterature, FxExperimental, dataFolder, ...
    'Fx', 'Horizontal GRF (N/kg)', [-2.2 2.2], -2:0.5:2, false);
plotComparison(FzLiterature, FzExperimental, dataFolder, ...
    'Fz', 'Vertical GRF (N/kg)', [0 12], 0:2:12, true);

fprintf(['Literature stance remapped from 0-%.2f%% stride to 0-100%% ' ...
    'stance. Experimental curves remain on their measured stance scale.\n'], ...
    LiteratureToeOffStridePercent);
end

function data = readEuropeanCSV(fileName)
lines = strtrim(readlines(fileName));
lines(lines == "") = [];
parts = split(lines, ';');
if size(parts,2) ~= 2
    error('Expected two semicolon-separated columns in %s.', fileName);
end

parts = strrep(parts, ',', '.');
data = str2double(parts);
if size(data,1) < 2 || any(~isfinite(data(:)))
    error('The comparison file contains invalid or insufficient numeric data: %s', ...
        fileName);
end
data = sortrows(data, 1);
end

function data = cropExperimentalStance(data, fileName)
data = data(data(:,1) >= 0 & data(:,1) <= 100, :);
if size(data,1) < 2 || data(1,1) > 1 || data(end,1) < 99
    error('Experimental stance data must cover approximately 0-100%%: %s', ...
        fileName);
end
end

function data = cropAndNormalizeLiteratureStance(data, ToeOffStridePercent)
data = data(data(:,1) >= 0 & data(:,1) <= ToeOffStridePercent, :);
if size(data,1) < 2
    error('Literature data do not contain enough samples during stance.');
end
data(:,1) = data(:,1) ./ ToeOffStridePercent .* 100;
end

function writeComparisonCSV(data, fileName)
ComparisonTable = table(data(:,1), data(:,2), ...
    'VariableNames', {'StancePercent', 'Force_N_per_kg'});
writetable(ComparisonTable, fileName);
end

function plotComparison(Literature, Experimental, dataFolder, ...
        Component, ForceLabel, YLimits, YTicks, ShowBodyWeight)
Figure = figure('Name', ['Gait GRF comparison ', Component], ...
    'Color', 'w', 'Units', 'centimeters', ...
    'Position', [2 2 17.5 12], 'ToolBar', 'none', 'MenuBar', 'none');
Axes = axes(Figure);
hold(Axes, 'on');
yline(Axes, 0, '-', 'Color', [0.75 0.75 0.75], ...
    'LineWidth', 0.6, 'HandleVisibility', 'off');
plot(Axes, Literature(:,1), Literature(:,2), 'k-', ...
    'LineWidth', 1.2, 'DisplayName', 'Literature (stance)');
plot(Axes, Experimental(:,1), Experimental(:,2), 'k--', ...
    'LineWidth', 1.2, 'DisplayName', 'Experimental (stance)');
if ShowBodyWeight
    yline(Axes, 9.81, 'k:', 'BW', ...
        'LineWidth', 0.8, 'LabelHorizontalAlignment', 'right', ...
        'HandleVisibility', 'off');
end
hold(Axes, 'off');

xlim(Axes, [0 100]);
xticks(Axes, 0:10:100);
ylim(Axes, YLimits);
yticks(Axes, YTicks);
xlabel(Axes, 'Stance phase (%)');
ylabel(Axes, ForceLabel);
legend(Axes, 'Location', 'northoutside', 'Orientation', 'horizontal', ...
    'Box', 'off', ...
    'FontName', 'Times New Roman', 'FontSize', 9);
formatAxes(Axes);

set(findall(Figure, '-property', 'FontName'), ...
    'FontName', 'Times New Roman');
set(findall(Figure, '-property', 'FontSize'), 'FontSize', 9);
set(Figure, 'PaperUnits', 'centimeters', 'PaperSize', [17.5 12], ...
    'PaperPosition', [0 0 17.5 12], 'PaperPositionMode', 'manual');
print(Figure, fullfile(dataFolder, ['Gait_GRF_', Component, '.pdf']), ...
    '-dpdf', '-vector');
print(Figure, fullfile(dataFolder, ['Gait_GRF_', Component, '.png']), ...
    '-dpng', '-r600');
end

function formatAxes(Axes)
set(Axes, 'FontName', 'Times New Roman', 'FontSize', 9, ...
    'LineWidth', 0.75, 'TickDir', 'out', 'Box', 'off', ...
    'XColor', 'k', 'YColor', 'k', 'Color', 'w');
grid(Axes, 'off');
end
