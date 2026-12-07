
function PlotSLS_EMGFiltering(OriginalEMG, FilteredEMG, OutputFolder)

MuscleNames = fieldnames(OriginalEMG.RMS);

if ~exist(OutputFolder, 'dir')
    mkdir(OutputFolder);
end

for m = 1:numel(MuscleNames)

    Muscle = MuscleNames{m};

    OriginalSignal = OriginalEMG.RMS.(Muscle)(:);
    FilteredSignal = FilteredEMG.RMS.(Muscle)(:);
    Time = OriginalEMG.Time(:);

    Fig = figure('Color','w', ...
                 'Name',['EMG Filtering - ' Muscle]);

    plot(Time, OriginalSignal, ...
        'Color',[0.75 0.75 0.75], ...
        'LineWidth',0.8);

    hold on;

    plot(Time, FilteredSignal, ...
        'b','LineWidth',1.3);

    xlabel('Time (s)');
    ylabel('EMG RMS (\muV)');
    title(['EMG RMS Filtering - ' Muscle]);

    legend('Original RMS','Filtered RMS', ...
        'Location','best');

    grid on;
    xlim([Time(1) Time(end)]);

    exportgraphics(Fig, ...
        fullfile(OutputFolder,[Muscle '_Filtering.png']), ...
        'Resolution',300);

end

end
