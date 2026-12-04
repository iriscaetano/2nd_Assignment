
function NoiseResults = AnalyzeForcePlateNoise(PlateData, PlateName, Fs)

%% 1. Configuration

SignalNames = {'Force_X', 'Force_Y', 'Force_Z'};
SignalColumns = 1:3;

NoiseResults = struct();

fprintf('\n');
fprintf('====================================================\n');
fprintf('       FORCE PLATE NOISE ANALYSIS\n');
fprintf('====================================================\n');

fprintf('Platform: %s\n', PlateName);
fprintf('Number of samples: %d\n', size(PlateData,1));
fprintf('Sampling frequency: %.2f Hz\n', Fs);
fprintf('Duration: %.3f s\n', (size(PlateData,1)-1)/Fs);

%% 2. Analyse force signals

for i = 1:numel(SignalNames)

    SignalName = SignalNames{i};
    Signal = PlateData(:,SignalColumns(i));

    Valid = isfinite(Signal);
    Signal = Signal(Valid);

    if numel(Signal) < 10
        warning('Not enough valid samples for %s.', SignalName);
        continue;
    end

    %% Time-domain analysis

    SignalMean = mean(Signal);
    SignalSD = std(Signal);
    SignalRange = max(Signal) - min(Signal);

    %% Frequency-domain analysis

    SignalCentered = Signal - SignalMean;

    WindowLength = min(128, length(SignalCentered));

    [Pxx,F] = pwelch( ...
        SignalCentered, ...
        WindowLength, ...
        floor(WindowLength/2), ...
        [], ...
        Fs);

    TotalPower = trapz(F,Pxx);

    if TotalPower > 0

        Index10 = F >= 10;
        Index20 = F >= 20;

        PowerAbove10Hz = trapz(F(Index10),Pxx(Index10));
        PowerAbove20Hz = trapz(F(Index20),Pxx(Index20));

        PercentageAbove10Hz = ...
            100 * PowerAbove10Hz / TotalPower;

        PercentageAbove20Hz = ...
            100 * PowerAbove20Hz / TotalPower;

        PositiveIndices = F > 0;

        [~,PeakIndex] = max(Pxx(PositiveIndices));

        PositiveFrequencies = F(PositiveIndices);
        PeakFrequency = PositiveFrequencies(PeakIndex);

    else

        PercentageAbove10Hz = 0;
        PercentageAbove20Hz = 0;
        PeakFrequency = NaN;

    end

    %% Store results

    NoiseResults.(SignalName).Mean = SignalMean;
    NoiseResults.(SignalName).StandardDeviation = SignalSD;
    NoiseResults.(SignalName).PeakToPeak = SignalRange;
    NoiseResults.(SignalName).DominantFrequency = PeakFrequency;

    NoiseResults.(SignalName).PowerAbove10Hz = ...
        PercentageAbove10Hz;

    NoiseResults.(SignalName).PowerAbove20Hz = ...
        PercentageAbove20Hz;

    NoiseResults.(SignalName).Frequency = F;
    NoiseResults.(SignalName).PSD = Pxx;

    %% Display results

    fprintf('\n--------------------------------------------\n');
    fprintf('%s\n',SignalName);
    fprintf('--------------------------------------------\n');

    fprintf('Mean: %.4f N\n',SignalMean);
    fprintf('Standard deviation: %.4f N\n',SignalSD);
    fprintf('Peak-to-peak amplitude: %.4f N\n',SignalRange);
    fprintf('Dominant frequency: %.2f Hz\n',PeakFrequency);

    fprintf('Spectral power above 10 Hz: %.2f %%\n', ...
        PercentageAbove10Hz);

    fprintf('Spectral power above 20 Hz: %.2f %%\n', ...
        PercentageAbove20Hz);

end

%% 3. Plot Power Spectral Density

FigureName = sprintf('%s - %s', PlateName, 'Force PSD');

figure('Name',FigureName);

for i = 1:numel(SignalNames)

    SignalName = SignalNames{i};

    if ~isfield(NoiseResults,SignalName)
        continue;
    end

    subplot(3,1,i);

    F = NoiseResults.(SignalName).Frequency;
    Pxx = NoiseResults.(SignalName).PSD;

    plot(F,10*log10(Pxx + eps),'LineWidth',1);

    xline(10,'--','10 Hz');
    xline(20,'--','20 Hz');

    xlim([0 Fs/2]);

    xlabel('Frequency (Hz)');
    ylabel('Power/Frequency (dB/Hz)');

    title(SignalName);
    grid on;

end

fprintf('\n====================================================\n');
fprintf('       ANALYSIS COMPLETED\n');
fprintf('====================================================\n');

end
