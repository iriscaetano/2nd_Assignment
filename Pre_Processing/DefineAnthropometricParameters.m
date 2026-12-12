
function Anthropometry = DefineAnthropometricParameters(BodyMass, SubjectSex)

    % Winter (2009), Table 4.1
    % de Leva (1996), Table 4
    %
    % BodyMass: kg
    % SubjectSex: 'Female' or 'Male'
    %
    % Radius of gyration used for the trunk:
    % transverse axis, for sagittal-plane dynamics.

    if nargin < 1 || isempty(BodyMass)
        error('Body mass must be provided in kg.');
    end

    if nargin < 2 || isempty(SubjectSex)
        error(['Subject sex must be specified as ', ...
               '''Female'' or ''Male''.']);
    end

    SubjectSex = validatestring(SubjectSex, ...
        {'Female','Male'});

    % Name | Mass fraction | CoM fraction | Radius of gyration

    Data = {
        'Head',       0.081,  0.495, 0.116;
        'Trunk',      0.497,  0.500, 0.339; % de Leva (1996)

        'L_UpperArm', 0.028,  0.436, 0.322;
        'R_UpperArm', 0.028,  0.436, 0.322;

        'L_Forearm',  0.022,  0.682, 0.468;
        'R_Forearm',  0.022,  0.682, 0.468;

        'L_Thigh',    0.100,  0.433, 0.323;
        'R_Thigh',    0.100,  0.433, 0.323;

        'L_Leg',      0.0465, 0.433, 0.302;
        'R_Leg',      0.0465, 0.433, 0.302;

        'L_Foot',     0.0120, 0.500, 0.475;
        'R_Foot',     0.0120, 0.500, 0.475;

        'L_Toes',     0.0025, 0.500, 0.289;
        'R_Toes',     0.0025, 0.500, 0.289
    };

    % de Leva (1996): trunk transverse radius of gyration
    switch SubjectSex
        case 'Female'
            TrunkRadius = 0.339;
        case 'Male'
            TrunkRadius = 0.347;
    end

    % Assign anthropometric parameters
    for i = 1:size(Data,1)

        Anthropometry(i).Name = Data{i,1};
        Anthropometry(i).MassFraction = Data{i,2};
        Anthropometry(i).Mass = Data{i,2} * BodyMass;
        Anthropometry(i).CoMFromProximal = Data{i,3};
        Anthropometry(i).RadiusOfGyrationFraction = Data{i,4};

        if strcmp(Data{i,1}, 'Trunk')
            Anthropometry(i).RadiusOfGyrationFraction = ...
                TrunkRadius;
            Anthropometry(i).RadiusOfGyrationSource = ...
                'de Leva (1996)';
        else
            Anthropometry(i).RadiusOfGyrationSource = ...
                'Winter (2009)';
        end
    end

    TotalSegmentMass = sum([Anthropometry.Mass]);

    if abs(TotalSegmentMass - BodyMass) > 1e-10
        error('Segment masses do not sum to total body mass.');
    end

    fprintf('\nANTHROPOMETRIC PARAMETERS\n');
    fprintf('Body mass: %.2f kg\n', BodyMass);
    fprintf('Sex parameter set: %s\n', SubjectSex);
    fprintf('Sum of segment masses: %.2f kg\n\n', ...
        TotalSegmentMass);

    for i = 1:numel(Anthropometry)
        fprintf('%-12s %.3f kg | CoM: %.3f | k: %.3f\n', ...
            Anthropometry(i).Name, ...
            Anthropometry(i).Mass, ...
            Anthropometry(i).CoMFromProximal, ...
            Anthropometry(i).RadiusOfGyrationFraction);
    end
end
