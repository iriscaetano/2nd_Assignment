
function FilteredForcePlateData = FilterForcePlateData( ...
    ConditionData, ConditionName, PlateNames, CutoffFrequencies)

%% 1. Configuration

FilterOrder = 2;
ContactThreshold = 20; % N

FilteredForcePlateData = struct();
AutomaticForceCutoff = isscalar(CutoffFrequencies.Force) && ...
    isnan(CutoffFrequencies.Force);
AutomaticCOPCutoff = isscalar(CutoffFrequencies.COP) && ...
    isnan(CutoffFrequencies.COP);

switch lower(ConditionName)
    case {'gait', 'static'}
        SagittalCOPAxis = 1;
    case 'sls'
        SagittalCOPAxis = 2;
    otherwise
        error('Unsupported force-plate condition: %s.', ConditionName);
end

ForceAxisNames = {'Fx', 'Fy', 'Fz'};

PerPlateCutoffs = struct();
PerPlateForceCutoffAnalysis = struct();
PerPlateCOPCutoffAnalysis = struct();

if AutomaticForceCutoff || AutomaticCOPCutoff
    for p = 1:numel(PlateNames)
        PlateName = PlateNames{p};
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
        ForceLocal = RawData(:,ForceColumns);
        COPLocal = RawData(:,COPColumns);
        if any(~isfinite(Time)) || any(~isfinite(ForceLocal),'all') || ...
                any(~isfinite(COPLocal),'all')
            error('%s contains NaN or Inf values.', PlateName);
        end

        Fs = 1 / median(diff(Time));
        if ~isfinite(Fs) || Fs <= 0
            error('Invalid sampling frequency in %s.', PlateName);
        end
        ForceGlobal = [-ForceLocal(:,2), -ForceLocal(:,1), ForceLocal(:,3)];
        Contact = ForceGlobal(:,3) > ContactThreshold;
        PlateCutoffs = CutoffFrequencies;

        if AutomaticForceCutoff
            ForceCutoffs = zeros(1, 3);
            for c = 1:3
                Signal = ForceGlobal(:,c);
                Signal(~Contact) = 0;
                [ForceCutoffs(c), Analysis] = ...
                    AnalyzeResidualCutoff( ...
                    Signal, Fs, ...
                    'MinTestedCutoff', 1, ...
                    'MaxTestedCutoff', 45, ...
                    'Step', 0.1, ...
                    'NoiseBand', [25 40], ...
                    'MinRSquared', 0.94, ...
                    'ShrinkBand', true);
                PerPlateForceCutoffAnalysis.(PlateName).( ...
                    ForceAxisNames{c}) = Analysis;
            end
            PlateCutoffs.Force = ForceCutoffs;
        end

        if AutomaticCOPCutoff
            Header = OriginalData.Header;
            CornerX = ReadHeaderNumber(Header, ...
                'FORCE_PLATE_CORNER_NEGX_NEGY_X');
            CornerY = ReadHeaderNumber(Header, ...
                'FORCE_PLATE_CORNER_NEGX_NEGY_Y');
            PlateLength = ReadHeaderNumber(Header, 'FORCE_PLATE_LENGTH');
            PlateWidth = ReadHeaderNumber(Header, 'FORCE_PLATE_WIDTH');
            if SagittalCOPAxis == 1
                COPGlobalSagittal = ...
                    CornerX + COPLocal(:,2) + PlateLength/2;
            else
                COPGlobalSagittal = ...
                    CornerY + COPLocal(:,1) + PlateWidth/2;
            end
            if ~any(Contact)
                error('No contact samples are available for CoP analysis in %s.', ...
                    PlateName);
            end
            COPGlobalSagittal = PrepareCOPForFiltering( ...
                COPGlobalSagittal, Contact);
            [PlateCutoffs.COP, PerPlateCOPCutoffAnalysis.(PlateName)] = ...
                AnalyzeResidualCutoff( ...
                COPGlobalSagittal, Fs, ...
                'MinTestedCutoff', 1, ...
                'MaxTestedCutoff', 20, ...
                'Step', 0.1, ...
                'NoiseBand', [10 18], ...
                'MinRSquared', 0.94, ...
                'ShrinkBand', true);
        end

        PerPlateCutoffs.(PlateName) = PlateCutoffs;
    end
end

%% 2. Process each active force plate

for p = 1:numel(PlateNames)

    PlateName = PlateNames{p};
    PlateCutoffs = CutoffFrequencies;
    PlateForceCutoffAnalysis = struct();
    PlateCOPCutoffAnalysis = struct();
    if AutomaticForceCutoff || AutomaticCOPCutoff
        PlateCutoffs = PerPlateCutoffs.(PlateName);
        if AutomaticForceCutoff
            PlateForceCutoffAnalysis = ...
                PerPlateForceCutoffAnalysis.(PlateName);
        end
        if AutomaticCOPCutoff
            PlateCOPCutoffAnalysis = ...
                PerPlateCOPCutoffAnalysis.(PlateName);
        end
    end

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

    COPLocal = RawData(:, ...
        [find(ColumnNames == "COP_X",1), ...
         find(ColumnNames == "COP_Y",1), ...
         find(ColumnNames == "COP_Z",1)]);

    %% 2.2. Validate data

    if any(~isfinite(ForceLocal),'all') || ...
       any(~isfinite(COPLocal),'all') || ...
       any(~isfinite(Time))

        error('%s contains NaN or Inf values.', PlateName);

    end

    %% 2.3. Sampling frequency

    Fs = 1 / median(diff(Time));

    if ~isfinite(Fs) || Fs <= 0
        error('Invalid sampling frequency in %s.', PlateName);
    end

    ForceCutoffs = PlateCutoffs.Force;
    if isscalar(ForceCutoffs)
        ForceCutoffs = repmat(ForceCutoffs, 1, 3);
    elseif ~isrow(ForceCutoffs) || numel(ForceCutoffs) ~= 3
        error('Force cutoff must be a scalar or one cutoff per force component.');
    end
    if any(~isfinite(ForceCutoffs)) || any(ForceCutoffs <= 0) || ...
            ~isscalar(PlateCutoffs.COP) || ...
            ~isfinite(PlateCutoffs.COP) || PlateCutoffs.COP <= 0
        error('Force and CoP cutoffs must be finite and positive.');
    end
    if any(ForceCutoffs >= Fs/2) || PlateCutoffs.COP >= Fs/2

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

    ForceFiltered = zeros(size(ForceGlobal));

    for c = 1:3
        [bForce,aForce] = butter( ...
            FilterOrder, ...
            ForceCutoffs(c)/(Fs/2), ...
            'low');
        ForceFiltered(:,c) = FilterContactSegments( ...
            ForceGlobal(:,c), Contact, bForce, aForce);
    end

    %% 7. Prepare COP before filtering

    COPPrepared = PrepareCOPForFiltering(COPGlobal, Contact);

    %% 8. Filter COP

    [bCOP,aCOP] = butter( ...
        FilterOrder, ...
        PlateCutoffs.COP/(Fs/2), ...
        'low');

    if size(COPPrepared,1) < 3*max(1, numel(aCOP)-1)
        COPFiltered = COPPrepared;
    else
        COPFiltered = filtfilt(bCOP, aCOP, COPPrepared);
    end
    COPFiltered(~Contact,:) = 0;

    %% 9. Combine filtered data used by the GRF pipeline

    FilteredData = [ForceFiltered, COPFiltered];
    OriginalGlobalData = [ForceGlobal, COPGlobal];

    %% 10. Store results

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
        ForceCutoffs;
    FilteredForcePlateData.(PlateName).FilteringInfo.COPCutoff = ...
        PlateCutoffs.COP;
    FilteredForcePlateData.(PlateName).FilteringInfo.COPCutoffAutomatic = ...
        AutomaticCOPCutoff;
    FilteredForcePlateData.(PlateName).FilteringInfo.ContactThreshold = ...
        ContactThreshold;
    FilteredForcePlateData.(PlateName).FilteringInfo.ForceCutoffAutomatic = ...
        AutomaticForceCutoff;
    FilteredForcePlateData.(PlateName).FilteringInfo.ForceCutoffAnalysis = ...
        PlateForceCutoffAnalysis;
    FilteredForcePlateData.(PlateName).FilteringInfo.COPCutoffAnalysis = ...
        PlateCOPCutoffAnalysis;

    %% 11. Display results

    fprintf('Sampling frequency: %.2f Hz\n', Fs);
    if AutomaticForceCutoff
        fprintf(['Force cutoff frequencies (automatic, plate-specific, ', ...
            'per component): Fx=%.2f Hz, Fy=%.2f Hz, Fz=%.2f Hz\n'], ...
            ForceCutoffs);
    else
        fprintf(['Force cutoff frequencies (fixed, per component): ', ...
            'Fx=%.2f Hz, Fy=%.2f Hz, Fz=%.2f Hz\n'], ForceCutoffs);
    end
    fprintf('Contact samples: %d / %d\n', ...
        sum(Contact), length(Contact));
    fprintf('Contact duration: %.3f s\n', sum(Contact)/Fs);
    fprintf('Maximum vertical force: %.2f N\n', ...
        max(ForceFiltered(:,3)));
    fprintf('CoP cutoff frequency: %.2f Hz\n', ...
        PlateCutoffs.COP);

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


%% =========================================================
% LOCAL FUNCTION: FILTER INDEPENDENT CONTACT SEGMENTS
% =========================================================

function FilteredSignal = FilterContactSegments( ...
    Signal, Contact, b, a)

    FilteredSignal = zeros(size(Signal));
    Contact = logical(Contact(:));
    Signal = Signal(:);

    Boundaries = find(diff([0; Contact; 0]) ~= 0);
    SegmentStarts = Boundaries(1:2:end);
    SegmentEnds = Boundaries(2:2:end) - 1;

    for segment = 1:numel(SegmentStarts)
        StartIndex = SegmentStarts(segment);
        EndIndex = SegmentEnds(segment);

        Segment = Signal(StartIndex:EndIndex);
        if numel(Segment) < 3*max(1, numel(a)-1)
            FilteredSignal(StartIndex:EndIndex) = Segment;
        else
            FilteredSignal(StartIndex:EndIndex) = ...
                filtfilt(b,a,Segment);
        end
    end

end


%% =========================================================
% LOCAL FUNCTION: HOLD COP THROUGH NO-CONTACT FRAMES
% =========================================================

function COPPrepared = PrepareCOPForFiltering(COP, Contact)

    Contact = logical(Contact(:));
    if ~any(Contact)
        COPPrepared = zeros(size(COP));
        return;
    end

    COPPrepared = COP;
    COPPrepared(~Contact,:) = NaN;
    COPPrepared = fillmissing( ...
        COPPrepared, 'previous', 1, 'EndValues', 'nearest');

end
