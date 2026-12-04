
function Model = DefineBiomechanicalModel()

%% 1. Define virtual anatomical landmarks

Model.Landmarks.MidShoulder = {'L_Shoulder', 'R_Shoulder'};
Model.Landmarks.MidHip = {'L_Hip', 'R_Hip'};

%% 2. Define the 14 rigid bodies
%
% Body name | Proximal point | Distal point | Parent body
%
% Important:
% The Leg and Foot share the Ankle landmark.
% The Heel remains an anatomical landmark used for
% foot contact analysis, but is not the proximal
% reference point of the Foot body.

BodyDefinitions = {

    'Head',       'MidShoulder', 'Head',       'Trunk';
    'Trunk',      'MidShoulder', 'MidHip',     'Ground';

    'L_UpperArm', 'MidShoulder',  'L_Elbow',    'Trunk';
    'R_UpperArm', 'MidShoulder',  'R_Elbow',    'Trunk';

    'L_Forearm',  'L_Elbow',     'L_Wrist',    'L_UpperArm';
    'R_Forearm',  'R_Elbow',     'R_Wrist',    'R_UpperArm';

    'L_Thigh',    'MidHip',       'L_Knee',     'Trunk';
    'R_Thigh',    'MidHip',       'R_Knee',     'Trunk';

    'L_Leg',      'L_Knee',      'L_Ankle',    'L_Thigh';
    'R_Leg',      'R_Knee',      'R_Ankle',    'R_Thigh';

    'L_Foot',     'L_Ankle',     'L_Meta_V',   'L_Leg';
    'R_Foot',     'R_Ankle',     'R_Meta_V',   'R_Leg';

    'L_Toes',     'L_Meta_V',    'L_Toe_II',   'L_Foot';
    'R_Toes',     'R_Meta_V',    'R_Toe_II',   'R_Foot'

    };

%% 3. Create body structure

NumberOfBodies = size(BodyDefinitions, 1);

for i = 1:NumberOfBodies

    Model.Bodies(i).Name = BodyDefinitions{i,1};

    Model.Bodies(i).ProximalPoint = BodyDefinitions{i,2};

    Model.Bodies(i).DistalPoint = BodyDefinitions{i,3};

    Model.Bodies(i).Parent = BodyDefinitions{i,4};

    Model.Bodies(i).ID = i;

end

Model.NumberOfBodies = NumberOfBodies;

Model.CoordinateSystem = '2D';

%% 4. Validate number of bodies

if Model.NumberOfBodies ~= 14

    error('The biomechanical model must contain exactly 14 bodies.');

end

%% 5. Display model definition

fprintf('\n====================================\n');
fprintf('BIOMECHANICAL MODEL DEFINED\n');
fprintf('====================================\n');

fprintf('Number of rigid bodies: %d\n\n', ...
    Model.NumberOfBodies);

for i = 1:NumberOfBodies

    fprintf('%2d - %-12s | %s -> %s\n', ...
        i, ...
        Model.Bodies(i).Name, ...
        Model.Bodies(i).ProximalPoint, ...
        Model.Bodies(i).DistalPoint);

end

fprintf('====================================\n');

end
