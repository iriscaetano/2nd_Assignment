function JointLocalCoordinates = CalculateJointLocalCoordinates(...
    LandmarkData, CoMData, LocalFrameData, Joints)

JointLocalCoordinates = struct([]);

for i = 1:numel(Joints)

    JointName = Joints(i).Name;
    JointPoint = Joints(i).Landmark;

    ParentBody = Joints(i).ParentBody;
    ChildBody = Joints(i).ChildBody;
    if ~isfield(LocalFrameData.Bodies, ParentBody) || ...
            ~isfield(LocalFrameData.Bodies, ChildBody)
        warning('Skipping joint %s: local frame unavailable.', JointName);
        continue;
    end

    Axes = fieldnames(...
        LandmarkData.Points.(JointPoint));

    if numel(Axes) ~= 2
        error('Expected two coordinates axes for %s.', JointName);
    end

    VerticalAxis = 'Z';

    HorizontalAxis = Axes{~strcmp(Axes, VerticalAxis)};

    Joint_H = LandmarkData.Points.(JointPoint).(HorizontalAxis);
    Joint_V = LandmarkData.Points.(JointPoint).(VerticalAxis);

    Bodies = {ParentBody, ChildBody};

    for j = 1:2
        BodyName = Bodies{j};

        CoM_H = CoMData.Points.(BodyName).(HorizontalAxis);
        CoM_V = CoMData.Points.(BodyName).(VerticalAxis);

        e1_H = LocalFrameData.Bodies.(BodyName).e1.(HorizontalAxis);
        e1_V = LocalFrameData.Bodies.(BodyName).e1.(VerticalAxis);

        e2_H = LocalFrameData.Bodies.(BodyName).e2.(HorizontalAxis);
        e2_V = LocalFrameData.Bodies.(BodyName).e2.(VerticalAxis);

        Delta_H = Joint_H - CoM_H;
        Delta_V = Joint_V - CoM_V;

        Local_1 = Delta_H .* e1_H + Delta_V .* e1_V;
        Local_2 = Delta_H .* e2_H + Delta_V .* e2_V;


        if j == 1
            SideName = 'Parent';
        else
            SideName = 'Child';
        end

        JointLocalCoordinates(i).Name = JointName;

        JointLocalCoordinates(i).(SideName).Body = BodyName;

        JointLocalCoordinates(i).(SideName).Coordinate1 = ...
            mean(Local_1, 'omitnan');

        JointLocalCoordinates(i).(SideName).Coordinate2 = ...
            mean(Local_2, 'omitnan');

        JointLocalCoordinates(i).(SideName).StdCoordinate1 = ...
            std(Local_1, 'omitnan');

        JointLocalCoordinates(i).(SideName).StdCoordinate2 = ...
            std(Local_2, 'omitnan');
    end

    JointLocalCoordinates(i).Landmark = JointPoint;
end

fprintf('\nJOINT LOCAL COORDINATES\n');

for i = 1:numel(JointLocalCoordinates)

    fprintf('\n%s\n', JointLocalCoordinates(i).Name);

    fprintf('Parent: %s | (%.4f, %.4f) m\n', ...
        JointLocalCoordinates(i).Parent.Body, ...
        JointLocalCoordinates(i).Parent.Coordinate1, ...
        JointLocalCoordinates(i).Parent.Coordinate2);

    fprintf('Child:  %s | (%.4f, %.4f) m\n', ...
        JointLocalCoordinates(i).Child.Body, ...
        JointLocalCoordinates(i).Child.Coordinate1, ...
        JointLocalCoordinates(i).Child.Coordinate2);
end
end

