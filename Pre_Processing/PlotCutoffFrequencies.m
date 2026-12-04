function PlotCutoffFrequencies(GaitResidualResults, SLSResidualResults)

    Conditions = {'Gait', 'SLS'};

    Results = {GaitResidualResults, SLSResidualResults};

    figure('Name', 'Optimal Cutoff Frequencies', ...
        'Color', 'w');

    tiledlayout(2, 1, 'TileSpacing', 'compact');

    for c = 1:2

        CurrentResults = Results{c};

        MarkerNames = fieldnames(CurrentResults);

        CutoffValues = [];
        Labels = {};

        for i = 1:numel(MarkerNames)

            markerName = MarkerNames{i};

            AxisNames = fieldnames(CurrentResults.(markerName));

            for j = 1:numel(AxisNames)

                axisName = AxisNames{j};

                Analysis = CurrentResults.(markerName).(axisName);

                CutoffValues(end+1) = ...
                    Analysis.OptimalCutoffFrequency;

                Labels{end+1} = [markerName, '-', axisName];

            end
        end

        % Plot cutoff frequencies
        nexttile;

        x = 1:numel(CutoffValues);

        stem(x, CutoffValues, 'k', ...
            'Marker', 'o', ...
            'MarkerFaceColor', 'w', ...
            'LineWidth', 1);

        grid on;
        box on;

        xticks(x);
        xticklabels(Labels);

        xtickangle(90);

        ylabel('Cutoff Frequency (Hz)');

        title([Conditions{c}, ' - Optimal Cutoff Frequencies']);

        xlim([0, numel(CutoffValues) + 1]);

    end

    sgtitle('Optimal Cutoff Frequencies - Marker Coordinates');

end
