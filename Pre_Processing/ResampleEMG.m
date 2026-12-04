
function EMGData = ResampleEMG(EMGFile, MarkerTime, OutputFile)

    %% 1. IMPORT RMS DATA

    Data = readmatrix(EMGFile);

    % Remove possible header/invalid rows
    Data = Data(all(isfinite(Data), 2), :);

    EMGTime = Data(:,1);
    EMGRMS = Data(:,2:end);

    MarkerTime = MarkerTime(:);

    %% 2. VERIFY TIME VECTORS

    MarkerTimeRelative = MarkerTime - MarkerTime(1);

    EMGDuration = EMGTime(end) - EMGTime(1);
    MarkerDuration = MarkerTimeRelative(end);

    fprintf('\nEMG duration: %.4f s\n', EMGDuration);
    fprintf('Marker duration: %.4f s\n', MarkerDuration);

    if abs(EMGDuration - MarkerDuration) > 0.01
        error('EMG and marker durations do not match.');
    end

    %% 3. RESAMPLE EMG TO 100 Hz

    EMGResampled = interp1( ...
        EMGTime, EMGRMS, ...
        MarkerTimeRelative, 'linear');

    %% 4. ASSIGN MUSCLE NAMES

    MuscleNames = {
        'R_MedialGastrocnemius'
        'R_TibialisAnterior'
        'R_RectusFemoris'
        'R_Semitendinosus'
    };

    %% 5. STORE RESULTS

    EMGData.Time = MarkerTime;
    EMGData.TimeRelative = MarkerTimeRelative;

    EMGData.MuscleNames = MuscleNames;

    EMGData.RMS_Original = EMGRMS;
    EMGData.RMS_100Hz = EMGResampled;

    EMGData.FsOriginal = 2000;
    EMGData.FsResampled = 100;

    %% 6. SAVE

    save(OutputFile, 'EMGData');

end
