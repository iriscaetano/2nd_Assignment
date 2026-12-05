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
L_LThigh = Model.Bodies(strcmp(BodyNames, 'L_Thigh')).Length;
L_LLeg   = Model.Bodies(strcmp(BodyNames, 'L_Leg')).Length;

% 2. Reconstruir a altura cinemática rígida de AMBOS os tornozelos
Theta_Trunk  = OrientationResults.Trunk.ThetaUnwrapped(:);
Theta_RThigh = OrientationResults.R_Thigh.ThetaUnwrapped(:);
Theta_RLeg   = OrientationResults.R_Leg.ThetaUnwrapped(:);
Theta_LThigh = OrientationResults.L_Thigh.ThetaUnwrapped(:);
Theta_LLeg   = OrientationResults.L_Leg.ThetaUnwrapped(:);

Z_Trunk_CoM = DriverData.Trunk.Z.Values(:);

% Posição vertical do MidHip (Trunk definido de MidShoulder para MidHip, CoM = 0.5)[cite: 13, 43]
Z_MidHip_Rigid = Z_Trunk_CoM + 0.5 * L_Trunk .* sin(Theta_Trunk);

% Cadeia rígida Direita e Esquerda
Z_RAnkle_Rigid = Z_MidHip_Rigid + L_RThigh .* sin(Theta_RThigh) + L_RLeg .* sin(Theta_RLeg);
Z_LAnkle_Rigid = Z_MidHip_Rigid + L_LThigh .* sin(Theta_LThigh) + L_LLeg .* sin(Theta_LLeg);

% 3. Alturas de referência dos tornozelos no solo (a partir do ensaio estático)
Z_Ref_R = mean(StaticLandmarkData.Points.R_Ankle.Z, 'omitnan');
Z_Ref_L = mean(StaticLandmarkData.Points.L_Ankle.Z, 'omitnan');

% 4. Calcular e aplicar o desvio vertical de acordo com o movimento
switch lower(Movement)
    case 'sls'
        % No SLS, o pé direito está sempre em contacto com o chão:
        % cadeia rígida direta sem smoothdata e sem misturar o Z dos marcadores
        S = Z_RAnkle_Rigid - Z_Trunk_CoM;
        DriverData.Trunk.Z.Values = Z_Ref_R - S;
        DeltaZ = DriverData.Trunk.Z.Values - Z_Trunk_CoM;

    case 'gait'
        % Afundamento contínuo de cada tornozelo abaixo da altura estática (0 se estiver acima)
        Sink_R = max(0, Z_Ref_R - Z_RAnkle_Rigid);
        Sink_L = max(0, Z_Ref_L - Z_LAnkle_Rigid);

        % Subir o tronco pelo máximo afundamento detetado nos dois pés em cada frame
        DeltaZ = max(Sink_R, Sink_L);
        DeltaZ = smoothdata(DeltaZ, 'gaussian', 12);

        % Aplicar correção ao Driver vertical do Trunk
        DriverData.Trunk.Z.Values = Z_Trunk_CoM + DeltaZ;

    otherwise
        error('Movement must be ''Gait'' or ''SLS''.');
end

fprintf('Trunk Z corrected for %s (Max vertical shift: %.4f m)\n', ...
    Movement, max(abs(DeltaZ)));

end