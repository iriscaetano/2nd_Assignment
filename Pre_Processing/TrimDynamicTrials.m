
function [GaitMarkers, SLSMarkers, ...
          GaitMarkersFiltered, SLSMarkersFiltered, ...
          GaitForceData, SLSForceData, ...
          FilteredForcePlateData] = ...
          TrimDynamicTrials(GaitMarkers, SLSMarkers, ...
                            GaitMarkersFiltered, SLSMarkersFiltered, ...
                            GaitForceData, SLSForceData, ...
                            FilteredForcePlateData, NTrim)

% ============================================================
% TRIM DYNAMIC TRIALS
% Removes the first and last NTrim frames from Gait and SLS.
% Static data remain unchanged.
% The same frame indices are applied to markers and force data.
% ============================================================

if nargin < 8
    NTrim = 10;
end

%% 1. Determine number of frames

NGait = numel(GaitMarkersFiltered.Time);
NSLS  = numel(SLSMarkersFiltered.Time);

GaitIdx = (NTrim + 1):(NGait - NTrim);
SLSIdx  = (NTrim + 1):(NSLS - NTrim);

if NGait <= 2*NTrim || NSLS <= 2*NTrim
    error('NTrim is too large for one of the dynamic trials.');
end

fprintf('\n========================================\n');
fprintf('       TRIMMING DYNAMIC TRIALS\n');
fprintf('========================================\n');

fprintf('Gait: %d -> %d frames\n', NGait, numel(GaitIdx));
fprintf('SLS:  %d -> %d frames\n', NSLS, numel(SLSIdx));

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
