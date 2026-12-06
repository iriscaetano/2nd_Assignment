
function [NormalizedTime, NormalizedData, Info] = ...
    NormalizeGaitCycle(Time, Data, CycleStart, CycleEnd, NPoints)
% =========================================================
% NORMALIZEGAITCYCLE
%
% Normalizes time-series data to a percentage of a gait cycle.
%
% INPUTS:
%   Time       - Original time vector [Nx1]
%   Data       - Data matrix [NxM]
%   CycleStart - Start time of the gait cycle [s]
%   CycleEnd   - End time of the gait cycle [s]
%   NPoints    - Number of normalized samples (default = 101)
%
% OUTPUTS:
%   NormalizedTime - Gait cycle percentage [0-100]
%   NormalizedData - Interpolated data [NPoints x M]
%   Info           - Information about data coverage
%
% IMPORTANT:
%   No extrapolation is performed.
%   Missing portions of the cycle are represented by NaN.
% =========================================================

    %% Default number of points

    if nargin < 5 || isempty(NPoints)
        NPoints = 101;
    end

    %% Validate inputs

    Time = Time(:);

    if size(Data,1) ~= numel(Time)
        error('Time and Data must have the same number of rows.');
    end

    if numel(Time) < 2
        error('At least two time samples are required.');
    end

    if any(~isfinite(Time))
        error('Time contains non-finite values.');
    end

    if any(diff(Time) <= 0)
        error('Time must be strictly increasing.');
    end

    if CycleEnd <= CycleStart
        error('CycleEnd must be greater than CycleStart.');
    end

    if Time(1) < CycleStart || Time(end) > CycleEnd
        % Data outside the selected cycle is allowed.
        % It will be excluded below.
    end

    %% Define normalized cycle time

    CycleDuration = CycleEnd - CycleStart;

    NormalizedTime = linspace(0,100,NPoints)';

    %% Convert original timestamps to cycle percentage

    TimePercent = ...
        (Time - CycleStart) ./ CycleDuration .* 100;

    %% Keep only samples inside the selected cycle

    ValidSamples = ...
        Time >= CycleStart & Time <= CycleEnd;

    TimeCycle = TimePercent(ValidSamples);
    DataCycle = Data(ValidSamples,:);

    %% Initialize output

    NormalizedData = nan(NPoints,size(Data,2));

    %% Interpolate each data column

    for j = 1:size(Data,2)

        CurrentData = DataCycle(:,j);

        ValidData = isfinite(TimeCycle) & isfinite(CurrentData);

        CurrentTime = TimeCycle(ValidData);
        CurrentValues = CurrentData(ValidData);

        if numel(CurrentTime) >= 2

            [CurrentTime, UniqueIndices] = unique(CurrentTime);

            CurrentValues = CurrentValues(UniqueIndices);

            if numel(CurrentTime) >= 2

                NormalizedData(:,j) = interp1( ...
                    CurrentTime, ...
                    CurrentValues, ...
                    NormalizedTime, ...
                    'pchip', ...
                    NaN);

            end

        end

    end

    %% Coverage information

    AvailableSamples = ...
        Time >= CycleStart & Time <= CycleEnd;

    if any(AvailableSamples)

        AvailableStart = min(Time(AvailableSamples));
        AvailableEnd = max(Time(AvailableSamples));

        Info.AvailableStart_s = AvailableStart;
        Info.AvailableEnd_s = AvailableEnd;

        Info.AvailableStartPercent = ...
            (AvailableStart-CycleStart)/CycleDuration*100;

        Info.AvailableEndPercent = ...
            (AvailableEnd-CycleStart)/CycleDuration*100;

    else

        Info.AvailableStart_s = NaN;
        Info.AvailableEnd_s = NaN;

        Info.AvailableStartPercent = NaN;
        Info.AvailableEndPercent = NaN;

    end

    Info.CycleStart_s = CycleStart;
    Info.CycleEnd_s = CycleEnd;
    Info.CycleDuration_s = CycleDuration;

    Info.NPoints = NPoints;
    Info.NAvailableSamples = sum(AvailableSamples);

    Info.CoveragePercent = ...
        sum(isfinite(NormalizedData(:,1))) / NPoints * 100;

end
