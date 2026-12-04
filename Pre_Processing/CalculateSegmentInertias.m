function [Model, InertiaResults] = CalculateSegmentInertias(Model, Anthropometry)

    InertiaResults = struct();

    for i = 1:Model.NumberOfBodies
        BodyName = Model.Bodies(i).Name;

        AnthropometricIndex = find(...
            strcmp({Anthropometry.Name}, BodyName),1);

        Mass = Anthropometry(AnthropometricIndex).Mass;

        RadiusFraction = ...
            Anthropometry(AnthropometricIndex).RadiusOfGyrationFraction;

        if Mass == 0
            Inertia = 0;

        elseif isnan(RadiusFraction)
            Inertia = NaN;
            warning('Radius of gyration not available for %s.', BodyName);
        else
            
            if ~isfield(Model.Bodies(i), 'Length') || ... 
                    isempty(Model.Bodies(i).Length)

                error('Segment length not available for %s.', BodyName);
            end

            SegmentLength = Model.Bodies(i).Length;

            Inertia = Mass * ...
                (RadiusFraction * SegmentLength)^2;
        end

        Model.Bodies(i).Mass = Mass;
        Model.Bodies(i).Inertia = Inertia;

        InertiaResults.(BodyName).Mass = Mass;
        InertiaResults.(BodyName).SegmentLength = ...
            Model.Bodies(i).Length;
        InertiaResults.(BodyName).RadiusOfGyrationFraction = ...
            RadiusFraction;
        InertiaResults.(BodyName).Inertia = Inertia;
    end

    fprintf('\nSEGMENT MOMENTS OF INERTIA\n');

    for i = 1:Model.NumberOfBodies
    
        BodyName = Model.Bodies(i).Name;
        Inertia = Model.Bodies(i).Inertia;
    
        if isnan(Inertia)
            fprintf('%-12s Inertia not available\n', BodyName);
        else
            fprintf('%-12s %.6f kg.m^2\n', BodyName, Inertia);
        end
    end
end



