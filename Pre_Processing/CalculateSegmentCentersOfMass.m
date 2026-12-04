
function CoMData = CalculateSegmentCentersOfMass(LandmarkData, Model, Anthropometry)

    CoMData.Frame = LandmarkData.Frame;
    CoMData.Time = LandmarkData.Time;

    for i = 1:Model.NumberOfBodies

        BodyName = Model.Bodies(i).Name;

        ProximalPoint = Model.Bodies(i).ProximalPoint;
        DistalPoint = Model.Bodies(i).DistalPoint;

        AnthropometricIndex = find( ...
            strcmp({Anthropometry.Name}, BodyName), 1);

        if isempty(AnthropometricIndex)
            error('Anthropometric parameters missing for %s.', BodyName);
        end

        CoMFraction = Anthropometry(AnthropometricIndex).CoMFromProximal;
        SegmentMass = Anthropometry(AnthropometricIndex).Mass;

        CoMData.Parameters.(BodyName).Mass = SegmentMass;
        CoMData.Parameters.(BodyName).CoMFraction = CoMFraction;
        CoMData.Parameters.(BodyName).ProximalPoint = ProximalPoint;
        CoMData.Parameters.(BodyName).DistalPoint = DistalPoint;

        % Massless segments do not require an anthropometric CoM.
        if SegmentMass == 0
            continue;
        end

        if isnan(CoMFraction)
    
            if Anthropometry(AnthropometricIndex).Mass == 0
                CoMFraction = 0.5;
            else
                error('CoM fraction not defined for %s.', BodyName);
            end
    
        end


        Axes = fieldnames(LandmarkData.Points.(ProximalPoint));

        for j = 1:numel(Axes)

            AxisName = Axes{j};

            ProximalCoordinates = ...
                LandmarkData.Points.(ProximalPoint).(AxisName);

            DistalCoordinates = ...
                LandmarkData.Points.(DistalPoint).(AxisName);

            CoMCoordinates = ProximalCoordinates + ...
                CoMFraction .* ...
                (DistalCoordinates - ProximalCoordinates);

            CoMData.Points.(BodyName).(AxisName) = CoMCoordinates;

        end
    end

    fprintf('\nSegment centers of mass calculated.\n');

end
