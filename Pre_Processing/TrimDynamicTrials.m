
function [GaitMarkers, SLSMarkers, ...
          GaitMarkersFiltered, SLSMarkersFiltered, ...
          GaitForceData, SLSForceData, ...
          FilteredForcePlateData] = ...
          TrimDynamicTrials(GaitMarkers, SLSMarkers, ...
                            GaitMarkersFiltered, SLSMarkersFiltered, ...
                            GaitForceData, SLSForceData, ...
                            FilteredForcePlateData, GaitTrim, SLSTrim)

% ============================================================
% TRIM DYNAMIC TRIALS
% Removes GaitTrim frames from each end of Gait and SLSTrim frames
% from each end of SLS.
% Static data remain unchanged.
% The same frame indices are applied to markers and force data.
% ============================================================

if nargin < 8
    GaitTrim = 7;
end

if nargin < 9
    SLSTrim = 15;
end

%% 1. Determine number of frames

NGait = numel(GaitMarkersFiltered.Time);
NSLS  = numel(SLSMarkersFiltered.Time);

GaitIdx = (GaitTrim + 1):(NGait - GaitTrim);
SLSIdx  = (SLSTrim + 1):(NSLS - SLSTrim);

if NGait <= 2*GaitTrim || NSLS <= 2*SLSTrim
    error('Trim amounts are too large for one of the dynamic trials.');
end

fprintf('\n========================================\n');
fprintf('       TRIMMING DYNAMIC TRIALS\n');
fprintf('========================================\n');

fprintf('Gait: %d -> %d frames (trim start %d, end %d)\n', ...
    NGait, numel(GaitIdx), GaitTrim, GaitTrim);
fprintf('SLS:  %d -> %d frames (trim start %d, end %d)\n', ...
    NSLS, numel(SLSIdx), SLSTrim, SLSTrim);

%% 2. Trim marker data

GaitMarkers = TrimRowsRecursive(GaitMarkers, GaitIdx, NGait);
SLSMarkers  = TrimRowsRecursive(SLSMarkers, SLSIdx, NSLS);

GaitMarkersFiltered = TrimRowsRecursive( ...
    GaitMarkersFiltered, GaitIdx, NGait);

SLSMarkersFiltered = TrimRowsRecursive( ...
    SLSMarkersFiltered, SLSIdx, NSLS);

%% 3. Trim raw force plate data

GaitForceData = TrimRowsRecursive( ...
    GaitForceData, GaitIdx, NGait);

SLSForceData = TrimRowsRecursive( ...
    SLSForceData, SLSIdx, NSLS);

%% 4. Trim filtered force plate data
% FilteringInfo is metadata and must not be trimmed.

FilteredForcePlateData.Gait = TrimRowsRecursive( ...
    FilteredForcePlateData.Gait, GaitIdx, NGait);

FilteredForcePlateData.SLS = TrimRowsRecursive( ...
    FilteredForcePlateData.SLS, SLSIdx, NSLS);

%% 5. Verify synchronization

assert(numel(GaitMarkersFiltered.Time) == numel(GaitIdx), ...
    'Gait marker trimming failed.');

assert(numel(SLSMarkersFiltered.Time) == numel(SLSIdx), ...
    'SLS marker trimming failed.');

fprintf('\nTrimming completed successfully.\n');
fprintf('Static data were not modified.\n');
fprintf('========================================\n\n');

end


%% ============================================================
% RECURSIVE FUNCTION: TRIM ROWS OF STRUCT DATA
% ============================================================

function S = TrimRowsRecursive(S, Idx, NOriginal)

if isstruct(S)

    Fields = fieldnames(S);

    for i = 1:numel(S)
        for k = 1:numel(Fields)

            Field = Fields{k};

            % Do not modify filtering metadata
            if strcmp(Field, 'FilteringInfo')
                continue;
            end

            S(i).(Field) = TrimRowsRecursive( ...
                S(i).(Field), Idx, NOriginal);

        end
    end

elseif isnumeric(S) || islogical(S)

    % Trim column or row vectors
    if isvector(S) && numel(S) == NOriginal

        if size(S,1) == 1
            S = S(Idx);
        else
            S = S(Idx,:);
        end

    % Trim matrices whose first dimension is the frame dimension
    elseif size(S,1) == NOriginal

        S = S(Idx,:);

    end

end

end
