
function ValidateDriverData(DriverData, MovementName)

fprintf('\n');
fprintf('============================================\n');
fprintf('DRIVER VALIDATION - %s\n', upper(MovementName));
fprintf('============================================\n');

Time = DriverData.Time(:);

%% 1. Time vector

fprintf('\n--- TIME VECTOR ---\n');

fprintf('Number of frames: %d\n', numel(Time));
fprintf('Duration: %.3f s\n', Time(end)-Time(1));
fprintf('Mean sampling frequency: %.2f Hz\n', ...
    1/mean(diff(Time)));

if any(diff(Time) <= 0)
    warning('Time vector is not strictly increasing.');
end

%% 2. Trunk drivers

fprintf('\n--- TRUNK DRIVERS ---\n');

TrunkSignals = {'X','Z','Theta'};

for i = 1:numel(TrunkSignals)

    SignalName = TrunkSignals{i};

    Signal = DriverData.Trunk.(SignalName);
    Values = Signal.Values(:);

    if strcmp(Signal.Unit,'rad')
        DisplayValues = rad2deg(Values);
        Unit = 'deg';
    else
        DisplayValues = Values;
        Unit = Signal.Unit;
    end

    fprintf('\n%s:\n', SignalName);

    fprintf('  Minimum: %.4f %s\n', ...
        min(DisplayValues,[],'omitnan'), Unit);

    fprintf('  Maximum: %.4f %s\n', ...
        max(DisplayValues,[],'omitnan'), Unit);

    fprintf('  Range: %.4f %s\n', ...
        max(DisplayValues,[],'omitnan') - ...
        min(DisplayValues,[],'omitnan'), Unit);

    fprintf('  NaN values: %d\n', sum(isnan(Values)));
    fprintf('  Inf values: %d\n', sum(isinf(Values)));

end

%% 3. Joint angles

fprintf('\n--- JOINT ANGLES ---\n');

JointNames = fieldnames(DriverData.Joints);

for i = 1:numel(JointNames)

    JointName = JointNames{i};

    Signal = DriverData.Joints.(JointName);
    Values = Signal.Values(:);

    if strcmp(Signal.Unit,'rad')
        DisplayValues = rad2deg(Values);
        Unit = 'deg';
    else
        DisplayValues = Values;
        Unit = Signal.Unit;
    end

    fprintf('\n%s (%s -> %s):\n', ...
        JointName, Signal.ParentBody, Signal.ChildBody);

    fprintf('  Minimum: %.2f %s\n', ...
        min(DisplayValues,[],'omitnan'), Unit);

    fprintf('  Maximum: %.2f %s\n', ...
        max(DisplayValues,[],'omitnan'), Unit);

    fprintf('  Range: %.2f %s\n', ...
        max(DisplayValues,[],'omitnan') - ...
        min(DisplayValues,[],'omitnan'), Unit);

    fprintf('  NaN values: %d\n', sum(isnan(Values)));
    fprintf('  Inf values: %d\n', sum(isinf(Values)));

    Differences = abs(diff(DisplayValues));

    fprintf('  Maximum frame-to-frame change: %.2f %s\n', ...
        max(Differences,[],'omitnan'), Unit);

end

fprintf('\n============================================\n');
fprintf('VALIDATION REPORT COMPLETED\n');
fprintf('============================================\n');

end
