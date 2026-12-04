function Analysis = AnalyzeMarkerResiduals(MarkerData, MarkerName, AxisName)

Signal = MarkerData.(MarkerName).(AxisName)(:);
Time = MarkerData.Time(:);

if numel(Time) ~= numel(Signal) || numel(Time) < 2
    error('Marker time and coordinate samples are inconsistent.');
end

TimeSteps = diff(Time);
if any(~isfinite(TimeSteps)) || any(TimeSteps <= 0)
    error('Marker timestamps must be finite and strictly increasing.');
end

SamplingFrequency = 1/median(TimeSteps);
[Cutoff, ResidualInfo] = AnalyzeResidualCutoff( ...
    Signal, SamplingFrequency, ...
    'MinTestedCutoff', 1, ...
    'MaxTestedCutoff', 20, ...
    'Step', 0.1, ...
    'NoiseBand', [10 18], ...
    'MinRSquared', 0.94, ...
    'ShrinkBand', true);

Analysis.Marker = MarkerName;
Analysis.Axis = AxisName;
Analysis.SamplingFrequency = SamplingFrequency;
Analysis.CutoffGrid = ResidualInfo.CutoffGrid;
Analysis.ResidualRMS = ResidualInfo.ResidualRMS;
Analysis.NoiseLevel = ResidualInfo.NoiseLevel;
Analysis.NoiseBand = ResidualInfo.NoiseBand;
Analysis.InitialNoiseBand = ResidualInfo.InitialNoiseBand;
Analysis.BandWasShrunk = ResidualInfo.BandWasShrunk;
Analysis.RSquared = ResidualInfo.RSquared;
Analysis.LineCoefficients = ResidualInfo.LineCoefficients;
Analysis.OptimalCutoffFrequency = Cutoff;
Analysis.CutoffUsed = Cutoff;
end
