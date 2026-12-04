
function Results = CheckFootGroundContact( ...
    LandmarkData, ForceData, StaticLandmarkData, MovementName)

% Check foot-ground compatibility during force plate contact.
% Uses static acquisition to estimate the reference height
% of the lowest marker on each foot.

ContactThreshold = 20; % N
HeightTolerance = 0.010; % m (10 mm)

Feet = {'L', 'R'};

Markers = {
    'Heel', 'Meta_V', 'Toe_II'
};

% Detect force plate contact
Fz = ForceData(:,3);
Contact = Fz > ContactThreshold;

if numel(Contact) ~= numel(LandmarkData.Time)
    error('Force and marker data have different lengths.');
end

fprintf('\n========== %s FOOT-GROUND CHECK ==========\n', ...
    upper(MovementName));

fprintf('Contact frames: %d / %d\n', ...
    sum(Contact), numel(Contact));

Results = struct();

for f = 1:numel(Feet)

    Side = Feet{f};

    % Static reference: lowest of the three markers per frame
    StaticZ = zeros(numel(StaticLandmarkData.Time), 3);

    % Dynamic marker heights
    DynamicZ = zeros(numel(LandmarkData.Time), 3);

    for m = 1:3

        MarkerName = [Side '_' Markers{m}];

        StaticZ(:,m) = ...
            StaticLandmarkData.Points.(MarkerName).Z;

        DynamicZ(:,m) = ...
            LandmarkData.Points.(MarkerName).Z;

    end

    StaticMinimum = min(StaticZ, [], 2);
    GroundReference = median(StaticMinimum);

    DynamicMinimum = min(DynamicZ, [], 2);

    % Compare only during force plate contact
    ContactHeight = DynamicMinimum(Contact);

    LowerLimit = GroundReference - HeightTolerance;
    UpperLimit = GroundReference + HeightTolerance;

    Penetration = ContactHeight < LowerLimit;
    Compatible = ContactHeight >= LowerLimit & ...
                 ContactHeight <= UpperLimit;
    Floating = ContactHeight > UpperLimit;

    Results.(Side).GroundReference = GroundReference;
    Results.(Side).DynamicMinimum = DynamicMinimum;
    Results.(Side).Contact = Contact;
    Results.(Side).Penetration = Penetration;
    Results.(Side).Compatible = Compatible;
    Results.(Side).Floating = Floating;

    fprintf('\n%s FOOT:\n', Side);
    fprintf('Static reference: %.2f mm\n', ...
        GroundReference*1000);

    fprintf('Compatible: %d (%.1f%%)\n', ...
        sum(Compatible), 100*mean(Compatible));

    fprintf('Possible penetration: %d (%.1f%%)\n', ...
        sum(Penetration), 100*mean(Penetration));

    fprintf('Possible floating: %d (%.1f%%)\n', ...
        sum(Floating), 100*mean(Floating));

end

end
