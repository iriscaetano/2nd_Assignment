
function FilteredForcePlateData = FilterForcePlateData( ...
    ConditionData, ConditionName, PlateNames, CutoffFrequencies, ...
    FootConfiguration)

if nargin < 5
    FootConfiguration = struct();
end

%% 1. Configuration

FilterOrder = 2;
ContactThreshold = 20; % N

FilteredForcePlateData = struct();
UsedCutoffFrequencies = CutoffFrequencies;
ForceCutoffAnalysis = struct();
COPCutoffAnalysis = struct();
AutomaticForceCutoff = isscalar(CutoffFrequencies.Force) && ...
    isnan(CutoffFrequencies.Force);
AutomaticCOPCutoff = isscalar(CutoffFrequencies.COP) && ...
    isnan(CutoffFrequencies.COP);

if AutomaticForceCutoff || AutomaticCOPCutoff
    FootSignals = BuildFootSignals( ...
        ConditionData, ConditionName, PlateNames, ...
        FootConfiguration, ContactThreshold);

    FootSides = {'Left', 'Right'};
end

if AutomaticForceCutoff
    switch lower(ConditionName)
        case 'gait'
            SagittalAxes = [1 3];
            SagittalAxisNames = {'Fx', 'Fz'};
        case 'sls'
            SagittalAxes = [2 3];
            SagittalAxisNames = {'Fx', 'Fz'};
        otherwise
            error('Automatic force filtering is not configured for %s.', ...
                ConditionName);
    end

    ForceCutoffCandidates = zeros(1, 2*numel(FootSides));
    ForceCutoffIndex = 0;
    for f = 1:numel(FootSides)
        FootSide = FootSides{f};
        FootData = FootSignals.(FootSide);
        for axisIndex = 1:numel(SagittalAxes)
            c = SagittalAxes(axisIndex);
            Signal = FootData.Force(:,c);
            [Cutoff, Analysis] = AnalyzeResidualCutoff( ...
                Signal, FootData.Fs, ...
                'MinTestedCutoff', 1, ...
                'MaxTestedCutoff', 45, ...
                'Step', 0.1, ...
                'NoiseBand', [25 40], ...
                'MinRSquared', 0.94, ...
                'ShrinkBand', true);

            ForceCutoffAnalysis.(FootSide).(SagittalAxisNames{axisIndex}) = ...
                Analysis;
            ForceCutoffIndex = ForceCutoffIndex + 1;
            ForceCutoffCandidates(ForceCutoffIndex) = Cutoff;
        end
    end

    if ForceCutoffIndex ~= numel(ForceCutoffCandidates)
        error('No valid force signals were available for cutoff analysis.');
    end
    UsedCutoffFrequencies.Force = max(ForceCutoffCandidates);
end

if AutomaticCOPCutoff
    COPCutoffCandidates = zeros(1, numel(FootSides));
    for f = 1:numel(FootSides)
        FootSide = FootSides{f};
        FootData = FootSignals.(FootSide);
        [Cutoff, Analysis] = AnalyzeResidualCutoff( ...
            FootData.COP, FootData.Fs, ...
            'MinTestedCutoff', 1, ...
            'MaxTestedCutoff', 20, ...
            'Step', 0.1, ...
            'NoiseBand', [10 18], ...
            'MinRSquared', 0.94, ...
            'ShrinkBand', true);
        COPCutoffAnalysis.(FootSide) = Analysis;
        COPCutoffCandidates(f) = Cutoff;
    end
    UsedCutoffFrequencies.COP = max(COPCutoffCandidates);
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
    FilteredForcePlateData.(PlateName).FilteringInfo.COPCutoffAutomatic = ...
        AutomaticCOPCutoff;
    FilteredForcePlateData.(PlateName).FilteringInfo.ContactThreshold = ...
        ContactThreshold;
    FilteredForcePlateData.(PlateName).FilteringInfo.ForceCutoffAutomatic = ...
        AutomaticForceCutoff;
    FilteredForcePlateData.(PlateName).FilteringInfo.ForceCutoffAnalysis = ...
        ForceCutoffAnalysis;
    FilteredForcePlateData.(PlateName).FilteringInfo.COPCutoffAnalysis = ...
        COPCutoffAnalysis;

    %% 12. Display results

    fprintf('Sampling frequency: %.2f Hz\n', Fs);
    if AutomaticForceCutoff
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
    fprintf('CoP cutoff frequency: %.2f Hz\n', ...
        UsedCutoffFrequencies.COP);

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


function FootSignals = BuildFootSignals( ...
        ConditionData, ConditionName, PlateNames, ...
        FootConfiguration, ContactThreshold)

    if isempty(fieldnames(FootConfiguration))
        error(['A force-plate-to-foot mapping is required for automatic ' ...
            'force or CoP cutoff selection.']);
    end

    switch lower(ConditionName)
        case 'gait'
            SagittalCOPAxis = 1;
        case 'sls'
            SagittalCOPAxis = 2;
        otherwise
            error('Automatic cutoff selection is not configured for %s.', ...
                ConditionName);
    end

    FootSides = {'Left', 'Right'};
    CommonTime = [];
    for f = 1:numel(FootSides)
        FootSide = FootSides{f};
        FootSignals.(FootSide).Force = [];
        FootSignals.(FootSide).COPNumerator = [];
        FootSignals.(FootSide).COPDenominator = [];
        FootSignals.(FootSide).Fs = [];
    end

    for p = 1:numel(PlateNames)
        PlateName = PlateNames{p};
        if ~isfield(FootConfiguration, PlateName)
            error('No foot assignment was supplied for %s - %s.', ...
                ConditionName, PlateName);
        end

        FootSide = FootConfiguration.(PlateName);
        if isstring(FootSide)
            FootSide = char(FootSide);
        end
        if ~ischar(FootSide) || ...
                (~strcmpi(FootSide, 'Left') && ...
                 ~strcmpi(FootSide, 'Right'))
            error('Invalid foot assignment for %s - %s.', ...
                ConditionName, PlateName);
        end
        if strcmpi(FootSide, 'Left')
            FootSide = 'Left';
        else
            FootSide = 'Right';
        end

        OriginalData = ConditionData.(PlateName);
        RawData = OriginalData.Data;
        ColumnNames = string(OriginalData.ColumnNames);
        TimeColumn = find(ColumnNames == "Time", 1);
        ForceColumns = [ ...
            find(ColumnNames == "Force_X", 1), ...
            find(ColumnNames == "Force_Y", 1), ...
            find(ColumnNames == "Force_Z", 1)];
        COPColumns = [ ...
            find(ColumnNames == "COP_X", 1), ...
            find(ColumnNames == "COP_Y", 1), ...
            find(ColumnNames == "COP_Z", 1)];
        if isempty(TimeColumn) || numel(ForceColumns) ~= 3 || ...
                any(ForceColumns == 0) || numel(COPColumns) ~= 3 || ...
                any(COPColumns == 0)
            error('Required force-plate columns are missing for %s.', PlateName);
        end

        Time = RawData(:,TimeColumn);
        Fs = 1 / median(diff(Time));
        if ~isfinite(Fs) || Fs <= 0
            error('Invalid sampling frequency in %s.', PlateName);
        end
        if isempty(CommonTime)
            CommonTime = Time;
            for f = 1:numel(FootSides)
                FootSideName = FootSides{f};
                FootSignals.(FootSideName).Force = zeros(numel(Time),3);
                FootSignals.(FootSideName).COPNumerator = zeros(numel(Time),3);
                FootSignals.(FootSideName).COPDenominator = zeros(numel(Time),1);
                FootSignals.(FootSideName).Fs = Fs;
            end
        elseif numel(Time) ~= numel(CommonTime) || ...
                any(abs(Time(:) - CommonTime(:)) > 1e-8)
            error('Force plates in %s do not share the same time vector.', ...
                ConditionName);
        end

        ForceLocal = RawData(:,ForceColumns);
        ForceGlobal = [-ForceLocal(:,2), -ForceLocal(:,1), ForceLocal(:,3)];
        Contact = ForceGlobal(:,3) > ContactThreshold;
        ForceGlobal(~Contact,:) = 0;
        FootSignals.(FootSide).Force = ...
            FootSignals.(FootSide).Force + ForceGlobal;

        COPLocal = RawData(:,COPColumns);
        Header = OriginalData.Header;
        CornerX = ReadHeaderNumber(Header, ...
            'FORCE_PLATE_CORNER_NEGX_NEGY_X');
        CornerY = ReadHeaderNumber(Header, ...
            'FORCE_PLATE_CORNER_NEGX_NEGY_Y');
        CornerZ = ReadHeaderNumber(Header, ...
            'FORCE_PLATE_CORNER_NEGX_NEGY_Z');
        PlateLength = ReadHeaderNumber(Header, 'FORCE_PLATE_LENGTH');
        PlateWidth = ReadHeaderNumber(Header, 'FORCE_PLATE_WIDTH');
        COPGlobal = [ ...
            CornerX + COPLocal(:,2) + PlateLength/2, ...
            CornerY + COPLocal(:,1) + PlateWidth/2, ...
            COPLocal(:,3) + CornerZ];

        Weight = max(RawData(:,ForceColumns(3)), 0);
        Weight(~Contact) = 0;
        FootSignals.(FootSide).COPNumerator = ...
            FootSignals.(FootSide).COPNumerator + ...
            COPGlobal .* Weight;
        FootSignals.(FootSide).COPDenominator = ...
            FootSignals.(FootSide).COPDenominator + Weight;
    end

    for f = 1:numel(FootSides)
        FootSide = FootSides{f};
        FootData = FootSignals.(FootSide);
        FootContact = FootData.Force(:,3) > ContactThreshold;
        FootData.Force(~FootContact,:) = 0;

        COP = NaN(size(FootData.COPDenominator));
        ValidCOP = FootData.COPDenominator > 0 & FootContact;
        COP(ValidCOP) = ...
            FootData.COPNumerator(ValidCOP,SagittalCOPAxis) ./ ...
            FootData.COPDenominator(ValidCOP);
        COP = fillmissing(COP, 'linear', 'EndValues', 'nearest');
        if any(~isfinite(COP))
            error('Could not fill CoP gaps for the %s foot in %s.', ...
                FootSide, ConditionName);
        end

        FootData.COP = COP;
        FootSignals.(FootSide) = FootData;
    end

end
