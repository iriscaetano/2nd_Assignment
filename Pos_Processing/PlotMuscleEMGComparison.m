
function PlotMuscleEMGComparison(ComparisonData, MuscleNames, FiguresFolder)

if ~exist(FiguresFolder, 'dir')
    mkdir(FiguresFolder);
end

for i = 1:numel(MuscleNames)

    CurrentMuscle = MuscleNames{i};
    MuscleResult = ComparisonData.Muscles.(CurrentMuscle);

    Figure = figure('Color', 'w', ...
        'Name', CurrentMuscle, ...
        'Position', [100 100 900 500]);

    plot(ComparisonData.TimeNormalized, ...
        MuscleResult.EMGNormalized, ...
        'LineWidth', 1.8);

    hold on;

    plot(ComparisonData.TimeNormalized, ...
        MuscleResult.ModelNormalized, ...
        'LineWidth', 1.8);

    hold off;

    xlabel('Normalized analysis interval (%)');
    ylabel('Normalized amplitude (% of maximum)');

    title(strrep(CurrentMuscle, '_', ' '));

    legend('Experimental EMG RMS', ...
        'MuboDAP muscle activation', ...
        'Location', 'best');

    xlim([0 100]);
    ylim([0 105]);

    grid on;
    box on;

    exportgraphics(Figure, fullfile(FiguresFolder, ...
        [CurrentMuscle '_EMG_Comparison.png']), ...
        'Resolution', 300);
end

fprintf('\nMuscle comparison plots saved successfully.\n');

end
