
function PlotSLSMuscleComparison(NormalizedData, MuscleNames, FiguresFolder)

% PLOT SLS MUSCLE COMPARISON
% Four repetitions overlaid for each muscle.
% Solid lines: experimental EMG RMS.
% Dashed lines: MuboDAP muscle activation.

if ~exist(FiguresFolder, 'dir')
    mkdir(FiguresFolder);
end

NRepetitions = NormalizedData.NRepetitions;

for m = 1:numel(MuscleNames)

    Muscle = MuscleNames{m};

    Figure = figure( ...
        'Color', 'w', ...
        'Name', Muscle, ...
        'Position', [100 100 1100 600]);

    Axes = axes(Figure);
    hold(Axes, 'on');

    Colors = Axes.ColorOrder;

    LegendEntries = {};

    for r = 1:NRepetitions

        Repetition = NormalizedData.Repetitions(r);

        X = Repetition.TimeNormalized(:);

        EMGSignal = Repetition.Muscles.(Muscle).EMGNormalized;
        ModelSignal = Repetition.Muscles.(Muscle).ModelNormalized;

        CurrentColor = Colors(mod(r-1, size(Colors,1))+1, :);

        % Experimental EMG
        plot(Axes, X, EMGSignal, ...
            '-', ...
            'Color', CurrentColor, ...
            'LineWidth', 1.8);

        LegendEntries{end+1} = sprintf('EMG - Rep %d', r);

        % MuboDAP activation
        plot(Axes, X, ModelSignal, ...
            '--', ...
            'Color', CurrentColor, ...
            'LineWidth', 1.8);

        LegendEntries{end+1} = sprintf('MuboDAP - Rep %d', r);

    end

    xlabel(Axes, 'Normalized repetition (%)');
    ylabel(Axes, 'Normalized amplitude (% of maximum)');

    title(Axes, strrep(Muscle, '_', ' '));

    legend(Axes, LegendEntries, ...
        'Location', 'eastoutside');

    xlim(Axes, [0 100]);
    ylim(Axes, [0 105]);

    grid(Axes, 'on');
    box(Axes, 'on');

    hold(Axes, 'off');

    % Export high-resolution figure
    exportgraphics(Figure, ...
        fullfile(FiguresFolder, ...
        [Muscle '_SLS_Comparison.png']), ...
        'Resolution', 300);

end

fprintf('\nSLS muscle comparison plots saved successfully.\n');

end
