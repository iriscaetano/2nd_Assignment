function ForcePlateData = ProcessForcePlateData(ResultsFolder)

Conditions = {'Static', 'Gait', 'SLS'};

for i = 1:length(Conditions)

    Condition = Conditions{i};

    fprintf('\nProcessing %s force plates...\n', Condition);

    [FP1, FP2, FP3] = tsv2mat(...
        0, ...
        [Condition 'Forces'], ...
        0);

    ForcePlateData.(Condition).FP1 = FP1;
    ForcePlateData.(Condition).FP2 = FP2;
    ForcePlateData.(Condition).FP3 = FP3;

end
    save(fullfile(ResultsFolder, 'ForcePlateData.mat'), ...
        'ForcePlateData');

    fprintf('\nAll force plate data saved successfully.\n');
end
