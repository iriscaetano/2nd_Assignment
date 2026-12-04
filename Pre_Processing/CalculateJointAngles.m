function JointAngleResults = CalculateJointAngles(...
    OrientationResults, Joints)

%De acordo com as conveções do Winter

JointAngleResults = struct();

for i = 1:numel(Joints)

    JointName = Joints(i).Name;
    ParentBody = Joints(i).ParentBody;
    ChildBody = Joints(i).ChildBody;

    ThetaParent = ...
        OrientationResults.(ParentBody).ThetaUnwrapped;
    ThetaChild = ...
        OrientationResults.(ChildBody).ThetaUnwrapped;
    
    switch JointName
        case {'L_Hip', 'R_Hip'}
            Angle = ThetaChild - ThetaParent + pi;
            Convention = 'Flexion Positive';

        case {'L_Knee', 'R_Knee'}
            Angle = ThetaParent - ThetaChild;
            Convention = 'Flexion Positive';

        case {'L_Ankle', 'R_Ankle'}
            Angle = ThetaParent - ThetaChild + pi/2;
            Convention = 'Plantarflexion Positive';

        otherwise
            % cálculos dos restantes angulos
            continue;
    end
    
    Angle = unwrap(Angle);

    JointAngleResults.(JointName).ParentBody = ParentBody;

    JointAngleResults.(JointName).ChildBody = ChildBody;

    JointAngleResults.(JointName).AngleRadians = Angle;

    JointAngleResults.(JointName).AngleDegrees = rad2deg(Angle);

    JointAngleResults.(JointName).Convention = Convention;

end 
end
