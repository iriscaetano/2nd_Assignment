function GroundReference = CalculateFootGroundReference(StaticLandmarkData)

Feet = {'L', 'R'};
MarkerTypes = {'Heel', 'Meta_V', 'Toe_II'};

GroundReference = struct();

for i = 1:numel(Feet)
    Side = Feet{i};
    for j = 1:numel(MarkerTypes)
        MarkerName = [Side '_' MarkerTypes{j}];
        Z = StaticLandmarkData.Points.(MarkerName).Z;
        Z = Z(isfinite(Z));
        GroundReference.(Side).(MarkerTypes{j}).MeanZ = mean(Z);
        GroundReference.(Side).(MarkerTypes{j}).StdZ = std(Z);
        GroundReference.(Side).(MarkerTypes{j}).MinZ = min(Z);
        GroundReference.(Side).(MarkerTypes{j}).MaxZ = max(Z);
    end
end
end
