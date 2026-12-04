
function Inspection = InspectForcePlateData(ForcePlateData, ConditionName)

PlateNames = {'ForcePlate1','ForcePlate2','ForcePlate3'};

Inspection = struct();

fprintf('\n========== %s FORCE PLATE INSPECTION ==========\n', ...
    upper(ConditionName));

for i = 1:numel(PlateNames)

    PlateName = PlateNames{i};
    Plate = ForcePlateData.(PlateName);

    Data = Plate.Data;
    ColumnNames = string(Plate.ColumnNames);

    Time = Data(:,find(ColumnNames == "Time",1));

    DeltaTime = diff(Time);
    Fs = 1/median(DeltaTime);

    fprintf('\n%s\n',PlateName);
    fprintf('Number of samples: %d\n',size(Data,1));
    fprintf('Sampling frequency: %.2f Hz\n',Fs);
    fprintf('Time interval: %.4f - %.4f s\n',Time(1),Time(end));
    fprintf('Duration: %.4f s\n',Time(end)-Time(1));

    Inspection.(PlateName).Time = Time;
    Inspection.(PlateName).SamplingFrequency = Fs;
    Inspection.(PlateName).TimeStepSD = std(DeltaTime);

    if any(abs(DeltaTime-median(DeltaTime)) > 1e-6)
        warning('%s: Non-uniform time intervals detected.',PlateName);
    end

    SignalNames = {
        'Force_X','Force_Y','Force_Z',...
        'Moment_X','Moment_Y','Moment_Z',...
        'COP_X','COP_Y','COP_Z'
    };

    for j = 1:numel(SignalNames)

        SignalName = SignalNames{j};

        Column = find(ColumnNames == SignalName,1);

        if isempty(Column)
            continue;
        end

        Signal = Data(:,Column);
        ValidSignal = Signal(isfinite(Signal));

        if isempty(ValidSignal)
            warning('%s: %s contains no valid values.', ...
                PlateName,SignalName);
            continue;
        end

        Inspection.(PlateName).(SignalName).Minimum = min(ValidSignal);
        Inspection.(PlateName).(SignalName).Maximum = max(ValidSignal);
        Inspection.(PlateName).(SignalName).Mean = mean(ValidSignal);
        Inspection.(PlateName).(SignalName).StandardDeviation = std(ValidSignal);
        Inspection.(PlateName).(SignalName).MissingValues = sum(~isfinite(Signal));

        fprintf('%-10s | Min: %10.3f | Max: %10.3f | Mean: %10.3f | Missing: %d\n',...
            SignalName,min(ValidSignal),max(ValidSignal),...
            mean(ValidSignal),sum(~isfinite(Signal)));

    end
end

% Verify synchronization between force plates

fprintf('\n========== TIME SYNCHRONIZATION ==========\n');

ReferenceTime = ForcePlateData.ForcePlate1.Data(:,2);

for i = 2:3

    PlateName = PlateNames{i};
    Time = ForcePlateData.(PlateName).Data(:,2);

    if numel(Time) == numel(ReferenceTime)

        fprintf('%s: Maximum time difference = %.9f s\n',...
            PlateName,max(abs(Time-ReferenceTime)));

    else

        fprintf('%s: Different number of samples.\n',PlateName);

    end
end

end
