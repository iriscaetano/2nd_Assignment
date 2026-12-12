function MarkerData = ProjectToSagittal(MarkerData, condition)

    switch lower(condition)
        case {'static', 'gait'}
            axesUsed = {'X', 'Z'};
        case 'sls'
            axesUsed = {'Y', 'Z'};
        otherwise
            axesUsed = {'X', 'Z'};
    end

    markerNames = fieldnames(MarkerData);
    for i = 1:length(markerNames)
        markerName = markerNames{i};
        if ismember(markerName, {'Time', 'Frame'})
            continue;
        end

        for j = 1:length(axesUsed)
            axisName = axesUsed{j};
            AxisSign = 1;
            if strcmpi(condition, 'sls') && strcmp(axisName, 'Y')
                AxisSign = -1;
            end
            MarkerData.(markerName).(axisName) = ...
                AxisSign .* MarkerData.(markerName).(axisName) ./ 1000;
        end

        allAxes = {'X', 'Y', 'Z'};
        axisToRemove = setdiff(allAxes, axesUsed);
        
        MarkerData.(markerName) = rmfield(MarkerData.(markerName), axisToRemove);
    end
end

           