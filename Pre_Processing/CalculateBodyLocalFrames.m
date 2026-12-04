function LocalFrameData = CalculateBodyLocalFrames(...
    LandmarkData, CoMData, Model)

%Cálculo dos referenciais locais de todos os corpos
%origem: centro de massa do segmento
%Eixo X local- direção proximal-distal
%Eixo Z local- perpendicular ao plano do movimento

LocalFrameData.Frame = LandmarkData.Frame;
LocalFrameData.Time = LandmarkData.Time;

for i = 1:Model.NumberOfBodies
    BodyName = Model.Bodies(i).Name;
    ProximalPoint = Model.Bodies(i).ProximalPoint;
    DistalPoint = Model.Bodies(i).DistalPoint;

    if isfield(LandmarkData.Points.(ProximalPoint), 'X')
        HorizontalAxis = 'X';
    elseif isfield(LandmarkData.Points.(ProximalPoint), 'Y')
        HorizontalAxis = 'Y';
    else
        error('Could not identify horizontal axis for %s.', BodyName);
    end
    
    VerticalAxis = 'Z';

    P_H = LandmarkData.Points.(ProximalPoint).(HorizontalAxis);
    P_V = LandmarkData.Points.(ProximalPoint).(VerticalAxis);

    D_H = LandmarkData.Points.(DistalPoint).(HorizontalAxis);
    D_V = LandmarkData.Points.(DistalPoint).(VerticalAxis);

    Delta_H = D_H - P_H;
    Delta_V = D_V - P_V;

    SegmentLength = sqrt(Delta_H.^2 + Delta_V.^2);

    if any(SegmentLength == 0)
        error('Zero Segment length detected in %s', BodyName);
    end

    e1_H = Delta_H./SegmentLength;
    e1_V = Delta_V./SegmentLength;

    e2_H = -e1_V;
    e2_V = e1_H;

    if isfield(CoMData.Points, BodyName)

        CoM_H = CoMData.Points.(BodyName).(HorizontalAxis);
        CoM_V = CoMData.Points.(BodyName).(VerticalAxis);

    else
        warning('CoM unavailable for %s.', BodyName);
        continue;
    end

    LocalFrameData.Bodies.(BodyName).Origin.(HorizontalAxis) = CoM_H;
    LocalFrameData.Bodies.(BodyName).Origin.(VerticalAxis) = CoM_V;

    LocalFrameData.Bodies.(BodyName).e1.(HorizontalAxis) = e1_H;
    LocalFrameData.Bodies.(BodyName).e1.(VerticalAxis) = e1_V;

    LocalFrameData.Bodies.(BodyName).e2.(HorizontalAxis) = e2_H;
    LocalFrameData.Bodies.(BodyName).e2.(VerticalAxis) = e2_V;
    
    LocalFrameData.Bodies.(BodyName).Theta = ...
        atan2(Delta_V, Delta_H);
end
fprintf('\nLocal coordinate frames calculated.\n');
end
