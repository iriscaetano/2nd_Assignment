function MarkerData = ProcessMarkerData(Markers)

    Data = Markers.Data;
    
    MarkerData.Frame = Data(:,1);
    MarkerData.Time = Data(:,2);
    
    ColumnNames = Markers.ColumnNames;
    
    for i = 3:3:length(ColumnNames)
        markerName = extractBefore(ColumnNames(i), "X");
        markerName = extractAfter(markerName, " - ");
        markerName = matlab.lang.makeValidName(markerName);

        MarkerData.(markerName).X = Data(:,i);
        MarkerData.(markerName).Y = Data(:,i+1);
        MarkerData.(markerName).Z = Data(:,i+2);
    end

end
