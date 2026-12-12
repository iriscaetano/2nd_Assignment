
function PlotMuscleEMGComparison(ComparisonData, MuscleNames, FiguresFolder)

if ~exist(FiguresFolder, 'dir')
    mkdir(FiguresFolder);
end

for i = 1:numel(MuscleNames)

    CurrentMuscle = MuscleNames{i};
    MuscleResult = ComparisonData.Muscles.(CurrentMuscle);

    Figure = figure('Color', 'w', ...
        'Name', CurrentMuscle, ...
        'Position', [100 100 1000 600]);

    plot(ComparisonData.TimeNormalized, ...
        MuscleResult.EMGNormalized, ...
        'Color', [0.00 0.39 0.62], ...
        'LineWidth', 2.5);

    hold on;

    plot(ComparisonData.TimeNormalized, ...
        MuscleResult.ModelNormalized, ...
        'Color', [0.83 0.35 0.10], ...
        'LineWidth', 2.5);

    hold off;

    xlabel('Gait cycle (%)');
    ylabel('Normalized amplitude (% of maximum)');

    title([strrep(CurrentMuscle, '_', ' ') ' muscle activation']);

    legend('Experimental EMG RMS', ...
        'MuboDAP muscle activation', ...
        'Location', 'best');

    xlim([0 100]);
    xticks(0:10:100);
    ylim([0 105]);
    set(gca, 'FontName', 'Arial', 'FontSize', 12, ...
        'LineWidth', 1, 'TickDir', 'out');

    grid on;
    box on;

    exportgraphics(Figure, fullfile(FiguresFolder, ...
        [CurrentMuscle '_EMG_Comparison.png']), ...
        'Resolution', 300);
    exportgraphics(Figure, fullfile(FiguresFolder, ...
        [CurrentMuscle '_EMG_Comparison.pdf']), ...
        'ContentType', 'vector');
end

fprintf('\nMuscle comparison plots saved successfully.\n');

end
