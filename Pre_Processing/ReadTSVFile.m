function FileData = ReadTSVFile(filePath)

    if ~isfile(filePath)
        error('File not found: %s, filePath');
    end

    lines = readlines(filePath);

    dataHeaderLine = [];

    dataHeaderLine = find(contains(lines, "Sample") | ...
        contains(lines, "Frame"), 1);

    if isempty(dataHeaderLine)
        error('Could not identify the data header in: %s', filePath);
    end

    headerLines = lines(1:dataHeaderLine-1);
    Header = struct();

    for i = 1:length(headerLines)
        %srtrim remove espaços brancos
        currentLine = strtrim(headerLines(i));
        if strlength(currentLine) == 0
            continue;
        end

        parts = split(currentLine, sprintf('\t'));
        fieldName = matlab.lang.makeValidName(strtrim(parts(1)));

        if numel(parts) > 1
            Header.(fieldName) = strtrim(join(parts(2:end), ' '));
        end
    end

    ColumnNames = split(lines(dataHeaderLine), sprintf('\t'));
    ColumnNames = strtrim(ColumnNames);
    ColumnNames(ColumnNames == "") = [];

    Data = readmatrix(filePath, ...
        'FileType','text', ...
        'Delimiter','\t', ...
        'NumHeaderLines', dataHeaderLine);

    if startsWith(ColumnNames(1), "Frame")
        DataType = "Markers";

    elseif startsWith(ColumnNames(1), "Sample")
        DataType = "ForcePlate";
    else
        DataType = "EMGData";
    end

    FileData.Filename = string(filePath);
    FileData.Header = Header;
    FileData.ColumnNames = ColumnNames;
    FileData.DataType = DataType;
    FileData.Data = Data;

    if isempty(Data)
        error('No numerical data was imported from: %s', filePath);
    end
    if size(Data, 2) ~= numel(ColumnNames)
        warning(['The number of imported columns does not match', ...
            'the number of column names in: %s'], filePath);
    end 
end


        