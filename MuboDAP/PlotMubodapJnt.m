function PlotMubodapJnt(jntFilePath)
% PLOTMUBODAPJNT
% Lê o ficheiro .jnt do MUBODAP e gera 4 figuras limpas:
%   1) Força Resultante |F| das 13 Juntas de Revolução
%   2) Momento com sinal das 13 Juntas de Revolução
%   3) Força Resultante |F| dos 16 Drivers
%   4) Momento com sinal dos 16 Drivers

if nargin < 1 || isempty(jntFilePath)
    [file, path] = uigetfile( ...
        {'*.jnt', 'Ficheiros MUBODAP Joint Reactions (*.jnt)'}, ...
        'Seleciona o ficheiro .jnt');
    if isequal(file, 0), return; end
    jntFilePath = fullfile(path, file);
end

lines = readlines(jntFilePath);
numericRows = cell(numel(lines), 1);
rowCount = 0;

for k = 1:numel(lines)
    ln = strtrim(char(lines(k)));
    if isempty(ln)
        continue;
    end

    vals = sscanf(ln, '%f');
    if ~isempty(vals)
        rowCount = rowCount + 1;
        numericRows{rowCount} = vals(:)';
    end
end

if rowCount == 0
    error('Não foram encontrados dados numéricos no ficheiro.');
end

numericRows = numericRows(1:rowCount);
columnCounts = cellfun(@numel, numericRows);
if any(columnCounts ~= columnCounts(1))
    error('O ficheiro .jnt tem linhas numéricas com diferentes números de colunas.');
end

DataMat = vertcat(numericRows{:});
totalCols = size(DataMat, 2);
ExpectedColumnCount = 166;
if totalCols ~= ExpectedColumnCount
    error(['O ficheiro tem %d colunas por instante; este modelo requer %d. ' ...
        'Confirma que selecionaste o .jnt correspondente ao modelo completo.'], ...
        totalCols, ExpectedColumnCount);
end

nSteps = size(DataMat, 1);
Time = DataMat(:, 1);
if any(~isfinite(DataMat), 'all') || any(diff(Time) <= 0)
    error('O ficheiro .jnt contém valores inválidos ou tempos não crescentes.');
end

fprintf('Sucesso! Lidos %d instantes (%.4f s a %.4f s) | %d colunas por instante.\n', ...
    nSteps, Time(1), Time(end), totalCols);

jointNames = { ...
    'Cervical', 'L_Shoulder', 'R_Shoulder', 'L_Elbow', 'R_Elbow', ...
    'L_Hip', 'R_Hip', 'L_Knee', 'R_Knee', 'L_Ankle', 'R_Ankle', ...
    'L_Metatarsal', 'R_Metatarsal'};

driverNames = { ...
    'Trunk X', 'Trunk Z', 'Trunk Theta', ...
    'Cervical', 'L_Shoulder', 'R_Shoulder', 'L_Elbow', 'R_Elbow', ...
    'L_Hip', 'R_Hip', 'L_Knee', 'R_Knee', 'L_Ankle', 'R_Ankle', ...
    'L_Metatarsal', 'R_Metatarsal'};

%% FIGURA 1: JUNTAS — FORÇA RESULTANTE |F| (N)
figure('Name', '1. Juntas — Força Resultante |F|', 'Color', 'w', 'Position', [50 100 1300 700]);
tiledlayout('flow', 'TileSpacing', 'compact', 'Padding', 'compact');

for i = 1:13
    cStart = 2 + (i - 1) * 6;
    if cStart + 2 > size(DataMat, 2), break; end
    F_res = hypot(DataMat(:, cStart), DataMat(:, cStart + 1));

    nexttile;
    plot(Time, F_res, 'b-', 'LineWidth', 1.3);
    grid on;
    title(sprintf('Rev%03d (%s)', i, jointNames{i}), 'Interpreter', 'none', 'FontSize', 9);
    xlabel('Tempo (s)', 'FontSize', 8);
    ylabel('|F| (N)', 'FontSize', 8);
end
sgtitle('Juntas de Revolução: Força Resultante |F| em função do Tempo', 'FontWeight', 'bold');

%% FIGURA 2: JUNTAS — MOMENTO COM SINAL (N·m)
figure('Name', '2. Juntas — Momento com sinal', 'Color', 'w', 'Position', [90 80 1300 700]);
tiledlayout('flow', 'TileSpacing', 'compact', 'Padding', 'compact');

for i = 1:13
    cStart = 2 + (i - 1) * 6;
    if cStart + 2 > size(DataMat, 2), break; end
    Mom = DataMat(:, cStart + 2);

    nexttile;
    plot(Time, Mom, 'r-', 'LineWidth', 1.3);
    grid on;
    title(sprintf('Rev%03d (%s)', i, jointNames{i}), 'Interpreter', 'none', 'FontSize', 9);
    xlabel('Tempo (s)', 'FontSize', 8);
    ylabel('Mom (N·m)', 'FontSize', 8);
end
sgtitle('Juntas de Revolução: Momento com sinal em função do Tempo', 'FontWeight', 'bold');

%% FIGURA 3: DRIVERS — FORÇA |F| (N)
figure('Name', '3. Drivers — Força Resultante |F|', 'Color', 'w', 'Position', [130 60 1300 700]);
tiledlayout('flow', 'TileSpacing', 'compact', 'Padding', 'compact');

for i = 1:16
    if i <= 3
        cStart = 80 + (i - 1) * 3;  % Drivers 001-003 (3 colunas cada)
    else
        cStart = 89 + (i - 4) * 6;  % Drivers 004-016 (6 colunas cada: pai + filho)
    end
    if cStart + 2 > size(DataMat, 2), break; end
    
    F_res = hypot(DataMat(:, cStart), DataMat(:, cStart + 1));

    nexttile;
    plot(Time, F_res, 'b-', 'LineWidth', 1.3);
    grid on;
    title(sprintf('Drv%03d (%s)', i, driverNames{i}), 'Interpreter', 'none', 'FontSize', 9);
    xlabel('Tempo (s)', 'FontSize', 8);
    ylabel('|F| (N)', 'FontSize', 8);
end
sgtitle('Drivers: Força Resultante |F| em função do Tempo', 'FontWeight', 'bold');

%% FIGURA 4: DRIVERS — BINÁRIO ARTICULAR / MOMENTO COM SINAL (N·m)
figure('Name', '4. Drivers — Momento com sinal', 'Color', 'w', 'Position', [170 40 1300 700]);
tiledlayout('flow', 'TileSpacing', 'compact', 'Padding', 'compact');

for i = 1:16
    if i <= 3
        cStart = 80 + (i - 1) * 3;
    else
        cStart = 89 + (i - 4) * 6;
    end
    if cStart + 2 > size(DataMat, 2), break; end
    
    Mom = DataMat(:, cStart + 2);

    nexttile;
    plot(Time, Mom, 'r-', 'LineWidth', 1.3);
    grid on;
    title(sprintf('Drv%03d (%s)', i, driverNames{i}), 'Interpreter', 'none', 'FontSize', 9);
    xlabel('Tempo (s)', 'FontSize', 8);
    ylabel('Mom (N·m)', 'FontSize', 8);
end
sgtitle('Drivers: Binário articular / momento com sinal em função do Tempo', 'FontWeight', 'bold');

end
