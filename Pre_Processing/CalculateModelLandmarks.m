function LandmarkData = CalculateModelLandmarks(MarkerData, Model)

    LandmarkData.Frame = MarkerData.Frame;
    LandmarkData.Time = MarkerData.Time;
    
    FirstMarker = fieldnames(MarkerData);
    FirstMarker = setdiff(FirstMarker, {'Frame', 'Time'}, 'stable');
    
    AxisNames = intersect({'X','Y','Z'}, ...
    fieldnames(MarkerData.(FirstMarker{1})), 'stable');
    
    PointNames = {};

    for i = 1:Model.NumberOfBodies
        PointNames{end+1} = Model.Bodies(i).ProximalPoint;
        PointNames{end+1} = Model.Bodies(i).DistalPoint;
    end

% Additional anatomical landmarks required for foot analysis

AdditionalPoints = {
    'L_Heel'
    'R_Heel'
};

PointNames = [PointNames, AdditionalPoints'];
PointNames = unique(PointNames, 'stable');

    for i = 1:numel(PointNames)
        PointName = PointNames{i};

        if isfield(Model.Landmarks, PointName)
            MarkerPair = Model.Landmarks.(PointName);
            Marker1 = MarkerPair{1};
            Marker2 = MarkerPair{2};

            for j = 1:numel(AxisNames)
                AxisName = AxisNames{j};

                Position1 = MarkerData.(Marker1).(AxisName);
                Position2 = MarkerData.(Marker2).(AxisName);
                LandmarkData.Points.(PointName).(AxisName) = ...
                    (Position1(:) + Position2(:)) / 2;
            end
        else
            if ~isfield(MarkerData, PointName)
                error('Marker %s was not found in MarkerData.', PointName);
            end

            for j = 1:numel(AxisNames)
                AxisName = AxisNames{j};
                LandmarkData.Points.(PointName).(AxisName) = ...
                    MarkerData.(PointName).(AxisName)(:);
            end
        end
    end
    fprintf('\nAnatomical landmarks calculated successfully.\n');

    fprintf('Number of points: %d\n', numel(PointNames));

    fprintf('Coordinate axes: %s\n', strjoin(AxisNames, ', '));

end