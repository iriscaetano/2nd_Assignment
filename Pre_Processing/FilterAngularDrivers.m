
function DriverData = FilterAngularDrivers(DriverData, fc)

% Filter the 13 angular joint drivers using a zero-phase
% second-order Butterworth low-pass filter.

Time = DriverData.Time(:);
fs = 1 / median(diff(Time));

FilterOrder = 2;

if fc >= fs/2
    error('Cutoff frequency must be below Nyquist frequency.');
end

[b,a] = butter(FilterOrder, fc/(fs/2), 'low');

JointNames = fieldnames(DriverData.Joints);

for k = 1:numel(JointNames)

    JointName = JointNames{k};

    Original = DriverData.Joints.(JointName).Values(:);

    Filtered = filtfilt(b, a, Original);

    DriverData.Joints.(JointName).Values = ...
        reshape(Filtered, size(DriverData.Joints.(JointName).Values));

end

fprintf('\nAngular drivers filtered:\n');
fprintf('Cutoff frequency: %.2f Hz\n', fc);
fprintf('Sampling frequency: %.2f Hz\n', fs);
fprintf('Number of filtered drivers: %d\n', numel(JointNames));

end
