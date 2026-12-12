
function [FilteredMarkerData, ResidualResults] = ...
    FilterMarkerData(MarkerData, CutoffFrequency)

% FILTERMARKERDATA
% Low-pass filtering of marker coordinates.
%
% If CutoffFrequency is omitted, each coordinate uses its own
% residual-optimal cutoff. A numeric cutoff applies the same fixed
% frequency to all coordinates.

    FilteredMarkerData = MarkerData;
    ResidualResults = struct();

    FilterOrder = 2;

    if nargin < 2
        CutoffFrequency = [];
    end

    UseResidualAnalysis = isempty(CutoffFrequency);

    if ~UseResidualAnalysis && ...
            (~isnumeric(CutoffFrequency) || ~isscalar(CutoffFrequency) || ...
             ~isfinite(CutoffFrequency) || CutoffFrequency <= 0)
        error('CutoffFrequency must be a positive scalar or empty.');
    end

    Time = MarkerData.Time(:);
    TimeSteps = diff(Time);
    if numel(Time) < 2 || any(~isfinite(TimeSteps)) || any(TimeSteps <= 0)
        error('Marker timestamps must be finite and strictly increasing.');
    end
    fs = 1 / median(TimeSteps);

    AllFields = fieldnames(MarkerData);
    MarkerNames = setdiff(AllFields, {'Frame','Time'}, 'stable');
    % Select cutoffs and retain residual diagnostics before filtering.
    for i = 1:numel(MarkerNames)

        MarkerName = MarkerNames{i};
        AxisNames = fieldnames(MarkerData.(MarkerName));

        for j = 1:numel(AxisNames)

            AxisName = AxisNames{j};

            OriginalPosition = ...
                MarkerData.(MarkerName).(AxisName)(:);

            if any(~isfinite(OriginalPosition))
                error('NaN or Inf in marker %s - %s.', ...
                    MarkerName, AxisName);
            end

            if UseResidualAnalysis
                Analysis = AnalyzeMarkerResiduals( ...
                    MarkerData, MarkerName, AxisName);
            else
                fc = CutoffFrequency;
                Analysis = struct();
                Analysis.Marker = MarkerName;
                Analysis.Axis = AxisName;
                Analysis.NoiseBand = [];
                Analysis.InitialNoiseBand = [];
                Analysis.BandWasShrunk = false;
                Analysis.RSquared = NaN;
                Analysis.OptimalCutoffFrequency = fc;
                Analysis.SamplingFrequency = fs;
                Analysis.CutoffUsed = fc;
            end

            if UseResidualAnalysis
                fc = Analysis.OptimalCutoffFrequency;
            end

            if ~isscalar(fc) || ~isfinite(fc) || fc <= 0 || fc >= fs/2
                error('Invalid cutoff frequency for %s - %s.', ...
                    MarkerName, AxisName);
            end

            [b,a] = butter(FilterOrder, fc/(fs/2), 'low');
            FilteredPosition = filtfilt(b, a, OriginalPosition);
            FilteredMarkerData.(MarkerName).(AxisName) = ...
                reshape(FilteredPosition, ...
                size(MarkerData.(MarkerName).(AxisName)));

            Analysis.CutoffUsed = fc;
            ResidualResults.(MarkerName).(AxisName) = Analysis;

        end
    end

    fprintf('\nMARKER FILTERING COMPLETED\n');
    fprintf('Sampling frequency: %.2f Hz\n', fs);

    if isempty(CutoffFrequency)
        fprintf('Cut-off: residual analysis per coordinate\n');
        NumberOfCutoffs = 0;
        for i = 1:numel(MarkerNames)
            NumberOfCutoffs = NumberOfCutoffs + ...
                numel(fieldnames(ResidualResults.(MarkerNames{i})));
        end
        Cutoffs = zeros(1, NumberOfCutoffs);
        CutoffIndex = 0;
        for i = 1:numel(MarkerNames)
            AxisNames = fieldnames(ResidualResults.(MarkerNames{i}));
            for j = 1:numel(AxisNames)
                CutoffIndex = CutoffIndex + 1;
                Analysis = ResidualResults.(MarkerNames{i}).(AxisNames{j});
                Cutoffs(CutoffIndex) = Analysis.OptimalCutoffFrequency;
            end
        end
        fprintf('Cutoff range: %.2f - %.2f Hz\n', ...
            min(Cutoffs), max(Cutoffs));
    else
        fprintf('Cut-off frequency: %.2f Hz\n', CutoffFrequency);
    end

end
