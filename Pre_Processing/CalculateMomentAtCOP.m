function MomentResults = CalculateMomentAtCOP(FilteredForcePlateData, ActivePlateNames, ConditionNames)

    CutoffFrequency = 10; % Hz
    FilterOrder = 2;

    for c = 1:numel(ConditionNames)

        Condition = ConditionNames{c};
        PlateNames = ActivePlateNames.(Condition);

        fprintf('\n========== %s ==========\n', Condition);

        for p = 1:numel(PlateNames)

            Plate = PlateNames{p};
            Data = FilteredForcePlateData.(Condition).(Plate);

            Time = Data.Time;
            Fs = 1 / median(diff(Time));

            Contact = Data.Contact;

            % Raw local data
            MomentLocalRaw = Data.MomentLocal;
            COPLocalRaw = Data.COPLocal;

            % Filter design (a usar CutoffFrequency = 10 Hz e FilterOrder = 2)
            [bMoment, aMoment] = butter(FilterOrder, CutoffFrequency/(Fs/2), 'low');
            [bCOP, aCOP]       = butter(FilterOrder, CutoffFrequency/(Fs/2), 'low');

            % Original local data
            MomentLocalFiltered = MomentLocalRaw;
            COPLocalFiltered = COPLocalRaw;

            % Identify individual contact intervals
            Transitions = diff([false; Contact; false]);

            StartFrames = find(Transitions == 1);
            EndFrames = find(Transitions == -1)-1;

            % Mínimo técnico exigido pelo filtfilt para FilterOrder = 2 (3 * 3 = 9 amostras)
            MinSamples = 3 * (FilterOrder + 1);

            for k = 1:numel(StartFrames)

                FirstFrame = StartFrames(k);
                LastFrame = EndFrames(k);

                IntervalLength = LastFrame-FirstFrame+1;

                if IntervalLength >= MinSamples

                    % Filter moments at CutoffFrequency (10 Hz)
                    MomentLocalFiltered(FirstFrame:LastFrame,:) = ...
                        filtfilt(bMoment, aMoment, ...
                        MomentLocalRaw(FirstFrame:LastFrame,:));

                    % Filter COP at CutoffFrequency (10 Hz)
                    COPLocalFiltered(FirstFrame:LastFrame,:) = ...
                        filtfilt(bCOP, aCOP, ...
                        COPLocalRaw(FirstFrame:LastFrame,:));

                else
                    % Intervalos demasiado curtos para filtrar são ruído/toques espúrios
                    Contact(FirstFrame:LastFrame) = false;
                end
            end

            % Convert filtered global force back to local coordinates
            ForceGlobalFiltered = Data.ForceFiltered;

            ForceLocalFiltered = [ ...
                -ForceGlobalFiltered(:,2), ...
                -ForceGlobalFiltered(:,1), ...
                ForceGlobalFiltered(:,3)];

            % Convert COP from mm to m
            COPLocalFiltered_m = COPLocalFiltered/1000;

            % Calculate moment at COP
            PositionCrossForce = cross( ...
                COPLocalFiltered_m,ForceLocalFiltered,2);

            MomentAtCOPLocal = ...
                MomentLocalFiltered-PositionCrossForce;

            % Transform axial moment to global coordinates
            MomentAtCOPGlobal = [ ...
                MomentAtCOPLocal(:,2), ...
                MomentAtCOPLocal(:,1), ...
                -MomentAtCOPLocal(:,3)];

            % Zero values outside contact
            ForceGlobalFiltered(~Contact,:) = 0;
            ForceLocalFiltered(~Contact,:) = 0;
            MomentLocalFiltered(~Contact,:) = 0;
            COPLocalFiltered(~Contact,:) = 0;
            MomentAtCOPLocal(~Contact,:) = 0;
            MomentAtCOPGlobal(~Contact,:) = 0;

            % Select relevant out-of-plane moment
            switch lower(Condition)

                case 'gait'
                    RelevantMoment = MomentAtCOPGlobal(:,2);
                    RelevantAxis = 'Global Y';

                case 'sls'
                    RelevantMoment = MomentAtCOPGlobal(:,1);
                    RelevantAxis = 'Global X';

                case 'static'
                    RelevantMoment = [];

                otherwise
                    error('Unknown condition: %s',Condition);
            end

            % Store results
            MomentResults.(Condition).(Plate).Time = Time;
            MomentResults.(Condition).(Plate).Contact = Contact;
            MomentResults.(Condition).(Plate).ForceFiltered = ForceGlobalFiltered;

            MomentResults.(Condition).(Plate).MomentLocalFiltered = ...
                MomentLocalFiltered;

            MomentResults.(Condition).(Plate).COPLocalFiltered = ...
                COPLocalFiltered;

            MomentResults.(Condition).(Plate).MomentAtCOP_Local = ...
                MomentAtCOPLocal;

            MomentResults.(Condition).(Plate).MomentAtCOP_Global = ...
                MomentAtCOPGlobal;

            if ~isempty(RelevantMoment)

                RelevantMoment(~Contact) = 0;

                MomentResults.(Condition).(Plate).RelevantMoment = ...
                    RelevantMoment;

                MomentResults.(Condition).(Plate).RelevantAxis = ...
                    RelevantAxis;

                fprintf('\n%s\n',Plate);
                fprintf('Sampling frequency: %.2f Hz\n',Fs);
                fprintf('Moment cutoff: %.1f Hz\n',CutoffFrequency);
                fprintf('Relevant axis: %s\n',RelevantAxis);

                fprintf('Mean absolute moment: %.3f Nm\n', ...
                    mean(abs(RelevantMoment(Contact))));

                fprintf('Minimum: %.3f Nm\n', ...
                    min(RelevantMoment(Contact)));

                fprintf('Maximum: %.3f Nm\n', ...
                    max(RelevantMoment(Contact)));
            end
        end
    end
end