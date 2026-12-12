function DriverData = CorrectTrunkHeightForFootContact( ...
    DriverData, Model, StaticLandmarkData, OrientationResults, Movement)
% CORRECTTRUNKHEIGHTFORFOOTCONTACT
% Corrige o driver vertical do tronco (Trunk.Z) para garantir que os pés de apoio
% não afundam abaixo do nível do solo devido ao encurtamento/flexão do tronco rígido.
%
% No SLS: mantém o tornozelo direito (apoio) na sua altura estática de referência.
% No Gait: corrige continuamente sempre que qualquer um dos tornozelos (esquerdo ou direito)
%          desce abaixo da sua altura estática de referência, evitando degraus artificiais.

Time = DriverData.Time(:);
N = numel(Time);

% 1. Obter comprimentos rígidos do modelo (calculados no ensaio estático)
BodyNames = {Model.Bodies.Name};
L_Trunk  = Model.Bodies(strcmp(BodyNames, 'Trunk')).Length;
L_RThigh = Model.Bodies(strcmp(BodyNames, 'R_Thigh')).Length;
L_RLeg   = Model.Bodies(strcmp(BodyNames, 'R_Leg')).Length;
L_RFoot  = Model.Bodies(strcmp(BodyNames, 'R_Foot')).Length;
L_LThigh = Model.Bodies(strcmp(BodyNames, 'L_Thigh')).Length;
L_LLeg   = Model.Bodies(strcmp(BodyNames, 'L_Leg')).Length;

% 2. Reconstruir a altura cinemática rígida de AMBOS os tornozelos
Theta_Trunk  = OrientationResults.Trunk.ThetaUnwrapped(:);
Theta_RThigh = OrientationResults.R_Thigh.ThetaUnwrapped(:);
Theta_RLeg   = OrientationResults.R_Leg.ThetaUnwrapped(:);
Theta_RFoot  = OrientationResults.R_Foot.ThetaUnwrapped(:);
Theta_LThigh = OrientationResults.L_Thigh.ThetaUnwrapped(:);
Theta_LLeg   = OrientationResults.L_Leg.ThetaUnwrapped(:);

X_Trunk_CoM = DriverData.Trunk.X.Values(:);
Z_Trunk_CoM = DriverData.Trunk.Z.Values(:);

% Reconstruct the right metatarsal point for the planted support foot.
X_MidHip_Rigid = X_Trunk_CoM + 0.5 * L_Trunk .* cos(Theta_Trunk);
X_RMeta_Rigid = X_MidHip_Rigid ...
    + L_RThigh .* cos(Theta_RThigh) ...
    + L_RLeg .* cos(Theta_RLeg) ...
    + L_RFoot .* cos(Theta_RFoot);

% Posição vertical do MidHip (Trunk definido de MidShoulder para MidHip, CoM = 0.5)
Z_MidHip_Rigid = Z_Trunk_CoM + 0.5 * L_Trunk .* sin(Theta_Trunk);

% Cadeia rígida Direita e Esquerda
Z_RAnkle_Rigid = Z_MidHip_Rigid + L_RThigh .* sin(Theta_RThigh) + L_RLeg .* sin(Theta_RLeg);
Z_LAnkle_Rigid = Z_MidHip_Rigid + L_LThigh .* sin(Theta_LThigh) + L_LLeg .* sin(Theta_LLeg);

% 3. Alturas de referência dos tornozelos no solo (a partir do ensaio estático)
Z_Ref_R = mean(StaticLandmarkData.Points.R_Ankle.Z, 'omitnan');
Z_Ref_L = mean(StaticLandmarkData.Points.L_Ankle.Z, 'omitnan');

% 4. Calcular o desvio vertical contínuo (DeltaZ) sem filtros adicionais
switch lower(Movement)
    case 'sls'
        % No SLS, o pé direito está sempre em contacto com o chão
        HorizontalCorrection = X_RMeta_Rigid(1) - X_RMeta_Rigid;
        DriverData.Trunk.X.Values = X_Trunk_CoM + HorizontalCorrection;

        DeltaZ = Z_Ref_R - Z_RAnkle_Rigid;

        % O DeltaZ bruto mistura duas coisas:
        %  (a) o encurtamento lento do modelo rígido, que acompanha a
        %      profundidade do agachamento (~0.2 Hz, até ~8 cm): é isto
        %      que queremos corrigir;
        %  (b) variações rápidas que não são o pé a afundar (variação do
        %      comprimento MidHip-R_Knee quando o pé esquerdo toca no chão,
        %      elevação real do calcanhar ~146 s): corrigi-las injeta
        %      M*d2(DeltaZ)/dt2 (até ~290 N) no driver do tronco.
        % Butterworth 2.ª ordem a 1 Hz, fase nula, mantém só (a).
        % (A gaussiana de 12 frames tinha corte ~8 Hz, igual aos marcadores,
        %  por isso não removia nada.)
        CorrectionCutoff = 1; % Hz
        fs = 1 / median(diff(Time));
        [b, a] = butter(2, CorrectionCutoff/(fs/2), 'low');
        DeltaZ = filtfilt(b, a, DeltaZ);

    case 'gait'
        % Afundamento contínuo de cada tornozelo abaixo da altura estática (0 se estiver acima)
        Sink_R = max(0, Z_Ref_R - Z_RAnkle_Rigid);
        Sink_L = max(0, Z_Ref_L - Z_LAnkle_Rigid);

        % Subir o tronco pelo máximo afundamento detetado nos dois pés em cada frame
        DeltaZ = max(Sink_R, Sink_L);

        % Gait inalterado por agora (testar uma alteração de cada vez)
        DeltaZ = smoothdata(DeltaZ, 'gaussian', 12);

    otherwise
        error('Movement must be ''Gait'' or ''SLS''.');
end

% 5. Aplicar correção ao Driver vertical do Trunk
DriverData.Trunk.Z.Values = Z_Trunk_CoM + DeltaZ;

fprintf('Trunk Z corrected for %s (Max vertical shift: %.4f m)\n', ...
    Movement, max(abs(DeltaZ)));

if strcmpi(Movement, 'SLS')
    fprintf('SLS support metatarsal anchored (Max horizontal shift: %.4f m)\n', ...
        max(abs(HorizontalCorrection)));
end

end