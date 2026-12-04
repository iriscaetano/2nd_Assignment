function [Cutoff, AnalysisInfo] = AnalyzeResidualCutoff( ...
    Signal, SamplingFrequency, varargin)

OptionsParser = inputParser;
addParameter(OptionsParser, 'MinTestedCutoff', 1);
addParameter(OptionsParser, 'MaxTestedCutoff', 20);
addParameter(OptionsParser, 'Step', 0.1);
addParameter(OptionsParser, 'NoiseBand', [10 18]);
addParameter(OptionsParser, 'MinRSquared', 0.94);
addParameter(OptionsParser, 'ShrinkBand', true);
addParameter(OptionsParser, 'ShrinkStep', 1);
addParameter(OptionsParser, 'MinBandWidth', 4);
parse(OptionsParser, varargin{:});
Options = OptionsParser.Results;

Signal = Signal(:);
if numel(Signal) < 10 || any(~isfinite(Signal))
    error('Residual analysis requires at least 10 finite signal samples.');
end
if ~isfinite(SamplingFrequency) || SamplingFrequency <= 0
    error('Sampling frequency must be finite and positive.');
end
if Options.MinTestedCutoff <= 0 || ...
        Options.MaxTestedCutoff <= Options.MinTestedCutoff || ...
        Options.MaxTestedCutoff >= SamplingFrequency/2 || ...
        Options.Step <= 0
    error('Invalid residual-analysis cutoff range or frequency step.');
end
if numel(Options.NoiseBand) ~= 2 || ...
        Options.NoiseBand(1) < Options.MinTestedCutoff || ...
        Options.NoiseBand(2) > Options.MaxTestedCutoff || ...
        Options.NoiseBand(1) >= Options.NoiseBand(2)
    error('The noise band must lie within the tested cutoff range.');
end

CutoffGrid = (Options.MinTestedCutoff:Options.Step: ...
    Options.MaxTestedCutoff)';
ResidualRMS = zeros(size(CutoffGrid));

for i = 1:numel(CutoffGrid)
    [b, a] = butter(2, CutoffGrid(i)/(SamplingFrequency/2), 'low');
    FilteredSignal = filtfilt(b, a, Signal);
    ResidualRMS(i) = sqrt(mean((Signal - FilteredSignal).^2));
end

InitialNoiseBand = Options.NoiseBand;
NoiseBand = InitialNoiseBand;
InNoiseBand = CutoffGrid >= NoiseBand(1) & CutoffGrid <= NoiseBand(2);
if nnz(InNoiseBand) < 3
    error('The noise band must contain at least three tested cutoffs.');
end

 [LineCoefficients, RSquared] = FitResidualLine( ...
    CutoffGrid(InNoiseBand), ResidualRMS(InNoiseBand));
BandWasShrunk = false;

 % Shorten the lower edge when the configured noise band is not linear enough.
if (RSquared < Options.MinRSquared || ...
        LineCoefficients(1) >= 0 || LineCoefficients(2) <= 0) && ...
        Options.ShrinkBand
    LastLowerLimit = InitialNoiseBand(2) - Options.MinBandWidth;
    for LowerLimit = InitialNoiseBand(1) + Options.ShrinkStep : ...
            Options.ShrinkStep : LastLowerLimit
        InTrialBand = CutoffGrid >= LowerLimit & ...
            CutoffGrid <= InitialNoiseBand(2);
        if nnz(InTrialBand) < 3
            continue;
        end

        [TrialCoefficients, TrialRSquared] = FitResidualLine( ...
            CutoffGrid(InTrialBand), ResidualRMS(InTrialBand));
        if TrialRSquared >= Options.MinRSquared && ...
                TrialCoefficients(1) < 0 && TrialCoefficients(2) > 0
            LineCoefficients = TrialCoefficients;
            RSquared = TrialRSquared;
            NoiseBand = [LowerLimit, InitialNoiseBand(2)];
            BandWasShrunk = true;
            break;
        end
    end
end

if RSquared < Options.MinRSquared
    error(['No linear noise band reached R^2 >= %.2f ' ...
        '(best band [%g, %g] Hz: R^2 = %.3f).'], ...
        Options.MinRSquared, NoiseBand(1), NoiseBand(2), RSquared);
end
if LineCoefficients(1) >= 0 || LineCoefficients(2) <= 0
    error('Residual noise-band fit must have negative slope and positive intercept.');
end

NoiseLevel = LineCoefficients(2);
FirstIndexBelowNoise = find(ResidualRMS <= NoiseLevel, 1, 'first');
if isempty(FirstIndexBelowNoise)
    error('Residual curve does not intersect the fitted noise level.');
elseif FirstIndexBelowNoise == 1
    Cutoff = CutoffGrid(1);
else
    PreviousResidual = ResidualRMS(FirstIndexBelowNoise - 1);
    CurrentResidual = ResidualRMS(FirstIndexBelowNoise);
    if PreviousResidual == CurrentResidual
        error('Cannot interpolate the residual/noise-level intersection.');
    end
    Fraction = (PreviousResidual - NoiseLevel) / ...
        (PreviousResidual - CurrentResidual);
    Cutoff = CutoffGrid(FirstIndexBelowNoise - 1) + ...
        Fraction * (CutoffGrid(FirstIndexBelowNoise) - ...
        CutoffGrid(FirstIndexBelowNoise - 1));
end

AnalysisInfo.CutoffGrid = CutoffGrid;
AnalysisInfo.ResidualRMS = ResidualRMS;
AnalysisInfo.NoiseLevel = NoiseLevel;
AnalysisInfo.LineCoefficients = LineCoefficients;
AnalysisInfo.NoiseBand = NoiseBand;
AnalysisInfo.InitialNoiseBand = InitialNoiseBand;
AnalysisInfo.BandWasShrunk = BandWasShrunk;
AnalysisInfo.RSquared = RSquared;
AnalysisInfo.Cutoff = Cutoff;
AnalysisInfo.CutoffUsed = Cutoff;
end

function [Coefficients, RSquared] = FitResidualLine(X, Y)
Coefficients = polyfit(X, Y, 1);
ResidualSumOfSquares = sum((Y - polyval(Coefficients, X)).^2);
TotalSumOfSquares = sum((Y - mean(Y)).^2);
if TotalSumOfSquares == 0
    RSquared = 1;
else
    RSquared = 1 - ResidualSumOfSquares/TotalSumOfSquares;
end
end
