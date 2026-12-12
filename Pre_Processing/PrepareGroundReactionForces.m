
function PreparedGRF = PrepareGroundReactionForces( ...
    FilteredForcePlateData, ActivePlateNames, SamplingFrequency, HorizontalSign)

% PREPAREGROUNDREACTIONFORCES
% Prepares filtered force plate data for a 2D sagittal biomechanical model.
%
% Gait: X-Z plane -> Fx, Fz, COP_X, COP_Z
% SLS:  Y-Z plane -> Fy, Fz, COP_Y, COP_Z
%
% Force units: N
% COP units: m
%
% HorizontalSign:
%   +1 = preserve horizontal force and COP directions
%   -1 = invert horizontal force and COP directions
%
% Original filtered data are not modified.

%% 1. Default parameters

if nargin < 3 || isempty(SamplingFrequency)
    SamplingFrequency = 100;
end

if nargin < 4 || isempty(HorizontalSign)

    HorizontalSign.Gait = 1;
    HorizontalSign.SLS = -1;

end

Conditions = {'Gait', 'SLS'};

PreparedGRF = struct();

%% 2. Process each condition

for c = 1:numel(Conditions)

    Condition = Conditions{c};

    fprintf('\n====================================\n');
    fprintf('PREPARING GRF: %s\n', upper(Condition));
    fprintf('====================================\n');

    %% 2.1 Define sagittal plane

    switch lower(Condition)

        case 'gait'

            HorizontalAxis = 'X';

            ForceHorizontalColumn = 1;
            COPHorizontalColumn = 4;

        case 'sls'

            HorizontalAxis = 'Y';

            ForceHorizontalColumn = 2;
            COPHorizontalColumn = 5;

        otherwise

            error('Unsupported condition: %s.', Condition);

    end

    ForceVerticalColumn = 3;
    COPVerticalColumn = 6;

    %% 2.2 Define horizontal direction

    if isstruct(HorizontalSign)

        if ~isfield(HorizontalSign, Condition)

            error('HorizontalSign not defined for %s.', Condition);

        end

        Sign = HorizontalSign.(Condition);

    else

        Sign = HorizontalSign;

    end

    if ~ismember(Sign, [-1, 1])

        error('HorizontalSign must be +1 or -1.');

    end

    %% 2.3 Process active force plates

    PlateNames = ActivePlateNames.(Condition);

    for p = 1:numel(PlateNames)

        PlateName = PlateNames{p};

        if ~isfield(FilteredForcePlateData.(Condition), PlateName)

            error('Missing filtered data for %s - %s.', ...
                Condition, PlateName);

        end

        PlateData = FilteredForcePlateData.(Condition).(PlateName);

        Data = PlateData.FilteredData;

        Contact = logical(PlateData.Contact(:));

        %% Validate dimensions

        if size(Data, 2) ~= 6

            error('%s - %s must contain six columns.', ...
                Condition, PlateName);

        end

        NumberOfSamples = size(Data, 1);

        if numel(Contact) ~= NumberOfSamples

            error('Contact vector has incorrect length for %s.', ...
                PlateName);

        end

        %% Extract sagittal force components

        ForceHorizontal = Sign .* Data(:, ForceHorizontalColumn);

        ForceVertical = Data(:, ForceVerticalColumn);

        Force2D = [ForceHorizontal, ForceVertical];

        %% Extract COP and convert mm to m

        COPHorizontal = Sign .* ...
            Data(:, COPHorizontalColumn) ./ 1000;

        COPVertical = ...
            Data(:, COPVerticalColumn) ./ 1000;

        COP2D = [COPHorizontal, COPVertical];

        %% Set COP to zero outside contact

        COP2D(~Contact, :) = 0;

        %% Set forces to zero outside contact

        Force2D(~Contact, :) = 0;

        %% Generate time vector

        Time = (0:NumberOfSamples-1)' ./ SamplingFrequency;

        %% Store prepared data

        PreparedGRF.(Condition).(PlateName).Time = Time;

        PreparedGRF.(Condition).(PlateName).Force = Force2D;

        PreparedGRF.(Condition).(PlateName).COP = COP2D;

        PreparedGRF.(Condition).(PlateName).Contact = Contact;

        PreparedGRF.(Condition).(PlateName).HorizontalAxis = ...
            HorizontalAxis;

        PreparedGRF.(Condition).(PlateName).HorizontalSign = Sign;

        PreparedGRF.(Condition).(PlateName).SamplingFrequency = ...
            SamplingFrequency;

        PreparedGRF.(Condition).(PlateName).ForceUnits = 'N';

        PreparedGRF.(Condition).(PlateName).COPUnits = 'm';

        %% Display results

        fprintf('\n%s\n', PlateName);

        fprintf('Horizontal axis: %s\n', HorizontalAxis);

        fprintf('Horizontal sign: %+d\n', Sign);

        fprintf('Samples: %d\n', NumberOfSamples);

        fprintf('Contact samples: %d\n', sum(Contact));

        fprintf('Maximum horizontal force: %.2f N\n', ...
            max(abs(ForceHorizontal)));

        fprintf('Maximum vertical force: %.2f N\n', ...
            max(abs(ForceVertical)));

        if any(Contact)

            fprintf('COP horizontal range: %.4f to %.4f m\n', ...
                min(COPHorizontal(Contact)), ...
                max(COPHorizontal(Contact)));

            fprintf('COP vertical range: %.4f to %.4f m\n', ...
                min(COPVertical(Contact)), ...
                max(COPVertical(Contact)));

        end

    end

end

fprintf('\nGRF PREPARATION COMPLETED.\n');

end
