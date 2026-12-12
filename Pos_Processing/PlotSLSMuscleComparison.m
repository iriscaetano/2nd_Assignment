
function PlotSLSMuscleComparison(NormalizedData, MuscleNames, FiguresFolder)

% PLOT SLS MUSCLE COMPARISON
% Repetitions are shown as light lines; the four-repetition mean is bold.

if ~exist(FiguresFolder, 'dir')
    mkdir(FiguresFolder);
end

NRepetitions = NormalizedData.NRepetitions;

for m = 1:numel(MuscleNames)

    Muscle = MuscleNames{m};

    Figure = figure( ...
        'Color', 'w', ...
        'Name', Muscle, ...
        'Position', [100 100 900 750]);

    X = NormalizedData.TimeNormalized(:);
    RepetitionColor = [0.68 0.78 0.84];

    Tiled = tiledlayout(Figure, 2, 1, ...
        'TileSpacing', 'compact', 'Padding', 'compact');

    AxesEMG = nexttile(Tiled);
    hold(AxesEMG, 'on');

    for r = 1:NRepetitions
        EMGSignal = NormalizedData.Repetitions(r). ...
            Muscles.(Muscle).EMGNormalized;
        if r == 1
            plot(AxesEMG, X, EMGSignal, ...
                'Color', RepetitionColor, 'LineWidth', 1.1, ...
                'DisplayName', 'Individual repetitions');
        else
            plot(AxesEMG, X, EMGSignal, ...
                'Color', RepetitionColor, 'LineWidth', 1.1, ...
                'HandleVisibility', 'off');
        end
    end

    plot(AxesEMG, X, ...
        NormalizedData.Mean.Muscles.(Muscle).EMGNormalized, ...
        'Color', [0.00 0.39 0.62], 'LineWidth', 2.8, ...
        'DisplayName', 'Mean of 4 repetitions');
    title(AxesEMG, 'Experimental EMG RMS');
    ylabel(AxesEMG, 'Normalized amplitude (%)');
    ylim(AxesEMG, [0 105]);
    xlim(AxesEMG, [0 100]);
    xticks(AxesEMG, 0:10:100);
    grid(AxesEMG, 'on');
    box(AxesEMG, 'on');
    legend(AxesEMG, 'Location', 'best');
    AxesEMG.Toolbar.Visible = 'off';

    AxesModel = nexttile(Tiled);
    hold(AxesModel, 'on');

    for r = 1:NRepetitions
        ModelSignal = NormalizedData.Repetitions(r). ...
            Muscles.(Muscle).ModelNormalized;
        if r == 1
            plot(AxesModel, X, ModelSignal, ...
                'Color', [0.91 0.73 0.62], 'LineWidth', 1.1, ...
                'DisplayName', 'Individual repetitions');
        else
            plot(AxesModel, X, ModelSignal, ...
                'Color', [0.91 0.73 0.62], 'LineWidth', 1.1, ...
                'HandleVisibility', 'off');
        end
    end

    plot(AxesModel, X, ...
        NormalizedData.Mean.Muscles.(Muscle).ModelNormalized, ...
        'Color', [0.83 0.35 0.10], 'LineWidth', 2.8, ...
        'DisplayName', 'Mean of 4 repetitions');
    title(AxesModel, 'MuboDAP muscle activation');
    xlabel(AxesModel, 'Single-leg squat cycle (%)');
    ylabel(AxesModel, 'Normalized amplitude (%)');
    ylim(AxesModel, [0 105]);
    xlim(AxesModel, [0 100]);
    xticks(AxesModel, 0:10:100);
    grid(AxesModel, 'on');
    box(AxesModel, 'on');
    legend(AxesModel, 'Location', 'best');
    AxesModel.Toolbar.Visible = 'off';

    title(Tiled, [strrep(Muscle, '_', ' ') ' muscle signals']);
    set([AxesEMG AxesModel], 'FontName', 'Arial', ...
        'FontSize', 11, 'LineWidth', 1, 'TickDir', 'out');

    % Export high-resolution figure
    exportgraphics(Figure, ...
        fullfile(FiguresFolder, ...
        [Muscle '_SLS_Comparison.png']), ...
        'Resolution', 300);
    exportgraphics(Figure, ...
        fullfile(FiguresFolder, ...
        [Muscle '_SLS_Comparison.pdf']), ...
        'ContentType', 'vector');

end

fprintf('\nSLS muscle comparison plots saved successfully.\n');

end
