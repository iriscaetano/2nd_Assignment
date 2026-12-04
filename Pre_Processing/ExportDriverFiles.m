
function ExportDriverFiles(DriverData, OutputFolder)

% EXPORTDRIVERFILES
% Exports 16 individual MuboDAP driver files.
% Format identical to MuboKAP:
% Column 1: Time (s)
% Column 2: Driver value
% Tab-separated, no header, %.10g

if ~isfolder(OutputFolder)
    mkdir(OutputFolder);
end

Time = DriverData.Time(:);

% Define driver order
DriverNames = {
    'Trunk_X'
    'Trunk_Z'
    'Trunk_Theta'
    'Cervical'
    'L_Shoulder'
    'R_Shoulder'
    'L_Elbow'
    'R_Elbow'
    'L_Hip'
    'R_Hip'
    'L_Knee'
    'R_Knee'
    'L_Ankle'
    'R_Ankle'
    'L_Metatarsal'
    'R_Metatarsal'
};

% Collect driver values in the correct order
DriverValues = cell(16,1);

DriverValues{1} = DriverData.Trunk.X.Values(:);
DriverValues{2} = DriverData.Trunk.Z.Values(:);
DriverValues{3} = DriverData.Trunk.Theta.Values(:);

JointNames = DriverNames(4:end);

for i = 1:numel(JointNames)
    JointName = JointNames{i};
    DriverValues{i+3} = DriverData.Joints.(JointName).Values(:);
end

% Export individual files
for i = 1:16

    Values = DriverValues{i};

    if numel(Values) ~= numel(Time)
        error('Driver %03d has a different number of samples.', i);
    end

    if any(~isfinite(Values))
        error('Driver %03d contains NaN or Inf values.', i);
    end

    FileName = sprintf('Driver_%03d.txt', i);
    FilePath = fullfile(OutputFolder, FileName);

    FileID = fopen(FilePath, 'w');

    if FileID == -1
        error('Could not create file: %s', FilePath);
    end

    for j = 1:numel(Time)
        fprintf(FileID, '%.10g\t%.10g\n', Time(j), Values(j));
    end

    fclose(FileID);

    fprintf('Generated: %s\n', FileName);

end

fprintf('\n16 DRIVER FILES EXPORTED SUCCESSFULLY\n');
fprintf('Folder: %s\n', OutputFolder);

end
