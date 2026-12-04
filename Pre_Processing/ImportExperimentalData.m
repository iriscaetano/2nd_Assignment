function ExperimentalData = ImportExperimentalData(dataFolder)

    conditions = ["Static", "Gait", "SLS"];
    
    for i = 1:length(conditions)
        condition = conditions(i);
        fprintf('\nImporting %s data...\n', condition);
        
        conditionFolder = fullfile(dataFolder, condition);

        if ~isfolder(conditionFolder)
            error('Folder not found: %s', conditionFolder);
        end

        markerFile = fullfile(conditionFolder, ...
            lower(condition) + "_data.tsv");

        if ~isfile(markerFile)
            error('Marker file not found: %s.', markerFile);
        end

        ExperimentalData.(condition).Markers = ReadTSVFile(markerFile);

        for j = 1:3
            forceFile = fullfile(conditionFolder, ...
                lower(condition) + "_f_" + j + ".tsv");
            if ~isfile(forceFile)
                error('Force file not found: %s.', forceFile);
            end

            fieldname = sprintf('ForcePlate%d', j);

            ExperimentalData.(condition).(fieldname) = ReadTSVFile(forceFile);
        end
        fprintf('%s data imported succefully.\n', condition);
    end
    fprintf('\nAll experimental data imported succefully!\n');
end