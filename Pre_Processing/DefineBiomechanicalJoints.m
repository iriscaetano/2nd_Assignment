function Joints = DefineBiomechanicalJoints()


% Nome da joint | Corpo Proximal | Corpo Distal | Centro da joint
JointDefinitions = {
    'Cervical',       'Trunk',      'Head',       'MidShoulder';

    'L_Shoulder',     'Trunk',      'L_UpperArm',  'MidShoulder';
    'R_Shoulder',     'Trunk',      'R_UpperArm',  'MidShoulder';

    'L_Elbow',        'L_UpperArm', 'L_Forearm',   'L_Elbow';
    'R_Elbow',        'R_UpperArm', 'R_Forearm',   'R_Elbow';

    'L_Hip',          'Trunk',      'L_Thigh',     'MidHip';
    'R_Hip',          'Trunk',      'R_Thigh',     'MidHip';

    'L_Knee',         'L_Thigh',    'L_Leg',       'L_Knee';
    'R_Knee',         'R_Thigh',    'R_Leg',       'R_Knee';

    'L_Ankle',        'L_Leg',      'L_Foot',      'L_Ankle';
    'R_Ankle',        'R_Leg',      'R_Foot',      'R_Ankle';

    'L_Metatarsal',   'L_Foot',     'L_Toes',      'L_Meta_V';
    'R_Metatarsal',   'R_Foot',     'R_Toes',      'R_Meta_V'

};

for i = 1:size(JointDefinitions,1)
    Joints(i).Name = JointDefinitions{i,1};

    Joints(i).ParentBody = JointDefinitions{i,2};

    Joints(i).ChildBody = JointDefinitions{i,3};

    Joints(i).Landmark = JointDefinitions{i,4};

    Joints(i).Type = 'Revolute';
end

fprintf('\nBIOMECHANICAL JOINTS DEFINED\n');
fprintf('Number of joints: %d\n', numel(Joints));

for i = 1:numel(Joints)
    fprintf('%-16s %s - %s\n', ...
        Joints(i).Name, ...
        Joints(i).ParentBody, ...
        Joints(i).ChildBody);
end
end