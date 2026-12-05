
function FilteredForcePlateData = FilterForcePlateData( ...
    ConditionData, ConditionName, PlateNames, CutoffFrequencies)

%% 1. Configuration

FilterOrder = 2;
ContactThreshold = 20; % N

FilteredForcePlateData = struct();
UsedCutoffFrequencies = CutoffFrequencies;
ForceCutoffAnalysis = struct();

if isscalar(CutoffFrequencies.Force) && isnan(CutoffFrequencies.Force)
    ForceCutoffCandidates = zeros(1, 2*numel(PlateNames));
    ForceCutoffIndex = 0;
    switch lower(ConditionName)
        case 'gait'
            SagittalAxes = [1 3];
            SagittalAxisNames = {'X', 'Z'};
        case 'sls'
            SagittalAxes = [2 3];
            SagittalAxisNames = {'Y', 'Z'};
        otherwise
            error('Automatic force filtering is not configured for %s.', ...
                ConditionName);
    end

    for p = 1:numel(PlateNames)
        PlateName = PlateNames{p};
        OriginalData = ConditionData.(PlateName);
        RawData = OriginalData.Data;
        ColumnNames = string(OriginalData.ColumnNames);
        Time = RawData(:, find(ColumnNames == "Time", 1));
        ForceLocal = RawData(:, ...
            [find(ColumnNames == "Force_X",1), ...
             find(ColumnNames == "Force_Y",1), ...
             find(ColumnNames == "Force_Z",1)]);

        Fs = 1 / median(diff(Time));
        ForceGlobal = [-ForceLocal(:,2), -ForceLocal(:,1), ForceLocal(:,3)];
        Contact = ForceGlobal(:,3) > ContactThreshold;

        for axisIndex = 1:numel(SagittalAxes)
            c = SagittalAxes(axisIndex);
            Signal = ForceGlobal(:,c);
            Signal(~Contact) = 0;
            [Cutoff, Analysis] = AnalyzeResidualCutoff( ...
                Signal, Fs, ...
                'MinTestedCutoff', 1, ...
                'MaxTestedCutoff', 45, ...
                'Step', 0.1, ...
                'NoiseBand', [25 40], ...
                'MinRSquared', 0.94, ...
                'ShrinkBand', true);

            ForceCutoffAnalysis.(PlateName).(SagittalAxisNames{axisIndex}) = ...
                Analysis;
            ForceCutoffIndex = ForceCutoffIndex + 1;
            ForceCutoffCandidates(ForceCutoffIndex) = Cutoff;
        end
    end

    if ForceCutoffIndex == 0
        error('No valid force signals were available for cutoff analysis.');
    end
    UsedCutoffFrequencies.Force = max(ForceCutoffCandidates);
end

if ~isscalar(UsedCutoffFrequencies.Force) || ...
        ~isfinite(UsedCutoffFrequencies.Force) || ...
        UsedCutoffFrequencies.Force <= 0 || ...
        ~isscalar(UsedCutoffFrequencies.Moment) || ...
        ~isfinite(UsedCutoffFrequencies.Moment) || ...
        UsedCutoffFrequencies.Moment <= 0 || ...
        ~isscalar(UsedCutoffFrequencies.COP) || ...
        ~isfinite(UsedCutoffFrequencies.COP) || ...
        UsedCutoffFrequencies.COP <= 0
    error('Force, moment, and CoP cutoff frequencies must be finite and positive.');
end

%% 2. Process each active force plate

for p = 1:numel(PlateNames)

    PlateName = PlateNames{p};

    fprintf('\nProcessing %s - %s\n', ...
        ConditionName, PlateName);

    %% 2.1. Read original imported data

    OriginalData = ConditionData.(PlateName);

    RawData = OriginalData.Data;
    ColumnNames = string(OriginalData.ColumnNames);
    Header = OriginalData.Header;

    % Extract columns using their names

    Time = RawData(:, find(ColumnNames == "Time", 1));
    
    ForceLocal = RawData(:, ...
        [find(ColumnNames == "Force_X",1), ...
         find(ColumnNames == "Force_Y",1), ...
         find(ColumnNames == "Force_Z",1)]);

    MomentLocal = RawData(:, ...
        [find(ColumnNames == "Moment_X",1), ...
         find(ColumnNames == "Moment_Y",1), ...
         find(ColumnNames == "Moment_Z",1)]);

    COPLocal = RawData(:, ...
        [find(ColumnNames == "COP_X",1), ...
         find(ColumnNames == "COP_Y",1), ...
         find(ColumnNames == "COP_Z",1)]);

    %% 2.2. Validate data

    if any(~isfinite(ForceLocal),'all') || ...
       any(~isfinite(MomentLocal),'all') || ...
       any(~isfinite(COPLocal),'all') || ...
       any(~isfinite(Time))

        error('%s contains NaN or Inf values.', PlateName);

    end

    %% 2.3. Sampling frequency

    Fs = 1 / median(diff(Time));

    if ~isfinite(Fs) || Fs <= 0
        error('Invalid sampling frequency in %s.', PlateName);
    end

    if UsedCutoffFrequencies.Force >= Fs/2 || ...
       UsedCutoffFrequencies.Moment >= Fs/2 || ...
       UsedCutoffFrequencies.COP >= Fs/2

        error('Cutoff frequency must be below Nyquist frequency.');

    end

    %% 3. Transform local forces into global coordinates

    ForceGlobal = [ ...
        -ForceLocal(:,2), ...
        -ForceLocal(:,1), ...
         ForceLocal(:,3)];

    %% 4. Transform COP into global coordinates

    CornerX = ReadHeaderNumber(Header, ...
        'FORCE_PLATE_CORNER_NEGX_NEGY_X');

    CornerY = ReadHeaderNumber(Header, ...
        'FORCE_PLATE_CORNER_NEGX_NEGY_Y');

    CornerZ = ReadHeaderNumber(Header, ...
        'FORCE_PLATE_CORNER_NEGX_NEGY_Z');

    PlateLength = ReadHeaderNumber(Header, ...
        'FORCE_PLATE_LENGTH');

    PlateWidth = ReadHeaderNumber(Header, ...
        'FORCE_PLATE_WIDTH');

    COPGlobal = [ ...
        CornerX + COPLocal(:,2) + PlateLength/2, ...
        CornerY + COPLocal(:,1) + PlateWidth/2, ...
        COPLocal(:,3) + CornerZ];

    %% 5. Contact detection

    Contact = ForceGlobal(:,3) > ContactThreshold;

    %% 6. Filter forces

    [bForce,aForce] = butter( ...
        FilterOrder, ...
        UsedCutoffFrequencies.Force/(Fs/2), ...
        'low');

    ForceFiltered = zeros(size(ForceGlobal));

    for c = 1:3

        Signal = ForceGlobal(:,c);

        FilteredSignal = filtfilt( ...
            bForce,aForce,Signal);

        FilteredSignal(~Contact) = 0;

        ForceFiltered(:,c) = FilteredSignal;

    end

    %% 7. Filter plate moments in the local coordinate system

    [bMoment,aMoment] = butter( ...
        FilterOrder, ...
        UsedCutoffFrequencies.Moment/(Fs/2), ...
        'low');

    MomentFilteredLocal = zeros(size(MomentLocal));

    for c = 1:3
        MomentFilteredLocal(:,c) = filtfilt( ...
            bMoment, aMoment, MomentLocal(:,c));
    end

    %% 8. Prepare COP before filtering

    COPPrepared = COPGlobal;
    for c = 1:3
        Signal = COPPrepared(:,c);
        Signal(~Contact) = NaN;
        if any(Contact)
            COPPrepared(:,c) = fillmissing( ...
                Signal, 'linear', 'EndValues', 'nearest');
        else
            COPPrepared(:,c) = 0;
        end
    end

    %% 9. Filter COP

    [bCOP,aCOP] = butter( ...
        FilterOrder, ...
        UsedCutoffFrequencies.COP/(Fs/2), ...
        'low');

    COPFiltered = zeros(size(COPPrepared));

    for c = 1:3

        Signal = COPPrepared(:,c);

        FilteredSignal = filtfilt( ...
            bCOP,aCOP,Signal);

        COPFiltered(:,c) = FilteredSignal;

    end

    %% 10. Combine filtered data used by the GRF pipeline

    FilteredData = [ForceFiltered, COPFiltered];
    OriginalGlobalData = [ForceGlobal, COPGlobal];

    %% 11. Store results

    FilteredForcePlateData.(PlateName).Time = Time;

    FilteredForcePlateData.(PlateName).OriginalData = ...
        OriginalGlobalData;

    FilteredForcePlateData.(PlateName).FilteredData = ...
        FilteredData;

    FilteredForcePlateData.(PlateName).ForceLocal = ...
        ForceLocal;

    FilteredForcePlateData.(PlateName).ForceGlobal = ...
        ForceGlobal;

    FilteredForcePlateData.(PlateName).ForceFiltered = ...
        ForceFiltered;

    FilteredForcePlateData.(PlateName).MomentLocal = ...
        MomentLocal;

    FilteredForcePlateData.(PlateName).MomentFilteredLocal = ...
        MomentFilteredLocal;

    FilteredForcePlateData.(PlateName).COPLocal = ...
        COPLocal;

    FilteredForcePlateData.(PlateName).COPGlobal = ...
        COPGlobal;

    FilteredForcePlateData.(PlateName).COPFiltered = ...
        COPFiltered;

    FilteredForcePlateData.(PlateName).Contact = Contact;

    FilteredForcePlateData.(PlateName).FilteringInfo.Fs = Fs;
    FilteredForcePlateData.(PlateName).FilteringInfo.FilterOrder = FilterOrder;
    FilteredForcePlateData.(PlateName).FilteringInfo.ForceCutoff = ...
        UsedCutoffFrequencies.Force;
    FilteredForcePlateData.(PlateName).FilteringInfo.MomentCutoff = ...
        UsedCutoffFrequencies.Moment;
    FilteredForcePlateData.(PlateName).FilteringInfo.COPCutoff = ...
        UsedCutoffFrequencies.COP;
    FilteredForcePlateData.(PlateName).FilteringInfo.ContactThreshold = ...
        ContactThreshold;
    FilteredForcePlateData.(PlateName).FilteringInfo.ForceCutoffAutomatic = ...
        isscalar(CutoffFrequencies.Force) && isnan(CutoffFrequencies.Force);
    if isfield(ForceCutoffAnalysis, PlateName)
        FilteredForcePlateData.(PlateName).FilteringInfo.ForceCutoffAnalysis = ...
            ForceCutoffAnalysis.(PlateName);
    else
        FilteredForcePlateData.(PlateName).FilteringInfo.ForceCutoffAnalysis = ...
            struct();
    end

    %% 12. Display results

    fprintf('Sampling frequency: %.2f Hz\n', Fs);
    if isscalar(CutoffFrequencies.Force) && isnan(CutoffFrequencies.Force)
        fprintf('Force cutoff frequency (automatic, shared): %.2f Hz\n', ...
            UsedCutoffFrequencies.Force);
    else
        fprintf('Force cutoff frequency (fixed): %.2f Hz\n', ...
            UsedCutoffFrequencies.Force);
    end
    fprintf('Contact samples: %d / %d\n', ...
        sum(Contact), length(Contact));
    fprintf('Contact duration: %.3f s\n', sum(Contact)/Fs);
    fprintf('Maximum vertical force: %.2f N\n', ...
        max(ForceFiltered(:,3)));
    fprintf('Moment cutoff frequency: %.2f Hz\n', ...
        UsedCutoffFrequencies.Moment);

    fprintf('Filtering completed.\n');

end

end


%% =========================================================
% LOCAL FUNCTION: READ NUMERIC HEADER VALUE
% =========================================================

function Value = ReadHeaderNumber(Header, FieldName)

    if ~isfield(Header, FieldName)
        error('Missing force plate header field: %s', FieldName);
    end

    Value = str2double(Header.(FieldName));

    if ~isfinite(Value)
        error('Invalid numeric value in header field: %s', FieldName);
    end

end
