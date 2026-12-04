function FreeMomentResults = AnalyzeFreeMoment(...
    ForcePlateData, ActivePlateNames, ConditionNames)

ContactThreshold = 20;
FreeMomentResults = struct();

for c = 1:numel(ConditionNames)
    Condition = ConditionNames{c};
    Plates = ActivePlateNames.(Condition);

    for p = 1:numel(Plates)
        PlateName = Plates{p};
        Data = ForcePlateData.(Condition).(PlateName);

        Force = Data.ForceLocal;
        Moment = Data.MomentLocal;
        COP = Data.COPLocal / 1000;

        Contact = Force(:,3) > ContactThreshold;

        PositionCrossForce = cross(COP, Force, 2);

        MomentAtCOP = Moment - PositionCrossForce;

        Residual = MomentAtCOP(Contact, :);
        MeanResidual = mean(Residual,1);
        MaxAbsResidual = max(abs(Residual),[],1);
        RMSResidual = sqrt(mean(Residual.^2,1));


        FreeMomentResults.(Condition).(PlateName).MomentAtCOP = ...
            MomentAtCOP;

        FreeMomentResults.(Condition).(PlateName).Contact = Contact;

        FreeMomentResults.(Condition).(PlateName).MeanResidual = ...
            MeanResidual;

        FreeMomentResults.(Condition).(PlateName).MaxAbsResidual = ...
            MaxAbsResidual;

        FreeMomentResults.(Condition).(PlateName).RMSResidual = ...
            RMSResidual;

        fprintf('\n%s\n', PlateName);

        fprintf('Contact samples: %d\n', sum(Contact));

        fprintf('Mean residual moment [Nm]:\n');
        fprintf('Mx: %.3f | My: %.3f | Mz: %.3f\n', ...
            MeanResidual);

        fprintf('Maximum absolute residual [Nm]:\n');
        fprintf('Mx: %.3f | My: %.3f | Mz: %.3f\n', ...
            MaxAbsResidual);

        fprintf('RMS residual [Nm]:\n');
        fprintf('Mx: %.3f | My: %.3f | Mz: %.3f\n', ...
            RMSResidual);
    end 
end
end