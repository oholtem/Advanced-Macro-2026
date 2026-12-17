function S = rbc_read_csv(fileName)
% RBC_READ_CSV  Import the numerical columns used in RBC_Revised.m.
% Handles CSV headers after introductory lines, comma/semicolon/tab
% separators, quoted names, UTF-8 BOM, and decimal commas.
%
% Usage: VGRDE = rbc_read_csv('vgrqde.csv');

    required = {'ETI_SA_DE', 'AVETI_SA_DE', 'BIP_SA_DE', ...
                'BIPVOL_SA_DE', 'CPR_SA_DE', 'CPRVOL_SA_DE', ...
                'BAI_SA_DE', 'BAIVOL_SA_DE', 'VERDH_SA_DE', ...
                'BIPP_SA_DE', 'PRODH_SA_DE'};

    fid = fopen(fileName, 'rt');
    if fid < 0
        error('Cannot open CSV file: %s', fileName);
    end

    separators = {',', ';', sprintf('\t')};
    bestCount = -1;
    bestLine = 0;
    bestSep = '';
    bestNames = {};
    rawFirstLine = '';

    % Find the actual header: some exports start with "sep=;" or metadata.
    for lineNo = 1:25
        raw = fgetl(fid);
        if ~ischar(raw)
            break;
        end
        if lineNo == 1
            rawFirstLine = raw;
        end

        for d = 1:numel(separators)
            parts = strsplit(raw, separators{d}, 'collapsedelimiters', false);
            names = cell(size(parts));
            for j = 1:numel(parts)
                name = strtrim(strrep(parts{j}, '"', ''));
                % Remove a UTF-8 byte order mark if present.
                if numel(name) >= 3 && isequal(double(name(1:3)), [239 187 191])
                    name = name(4:end);
                end
                names{j} = upper(strtrim(name));
            end
            count = sum(ismember(required, names));
            if count > bestCount
                bestCount = count;
                bestLine = lineNo;
                bestSep = separators{d};
                bestNames = names;
            end
        end

        if bestCount == numel(required)
            break;
        end
    end

    if bestCount < 3
        fclose(fid);
        fprintf('File examined: %s\n', fileName);
        fprintf('First line: %s\n', rawFirstLine);
        fprintf('Most likely column names found:\n');
        disp(bestNames(:));
        error(['Could not recognize the expected VGR columns. ' ...
               'Check that the correct vgrqde.csv was selected.']);
    end

    % Rewind and position immediately after the detected header row.
    frewind(fid);
    for k = 1:bestLine
        fgetl(fid);
    end

    ncols = numel(bestNames);
    fmt = repmat('%q', 1, ncols);
    cols = textscan(fid, fmt, 'Delimiter', bestSep, ...
                    'MultipleDelimsAsOne', false);
    fclose(fid);

    S = struct();
    for j = 1:ncols
        name = bestNames{j};
        if ~isvarname(name)
            continue;
        end
        entries = cols{j};
        numbers = NaN(numel(entries), 1);
        for t = 1:numel(entries)
            value = strtrim(entries{t});
            if ~strcmp(bestSep, ',')
                value = strrep(value, ',', '.');
            end
            numbers(t) = str2double(value);
        end
        S.(name) = numbers;
    end

    missing = required(~cellfun(@(x) isfield(S, x), required));
    if ~isempty(missing)
        fprintf('CSV file: %s\n', fileName);
        fprintf('Header identified on line %d. Columns found:\n', bestLine);
        disp(bestNames(:));
        fprintf('Missing required variables: %s\n', strjoin(missing, ', '));
        error('The CSV header does not match the data expected by RBC.m.');
    end

    fprintf('CSV loaded: %s (header line %d; %d columns).\n', ...
            fileName, bestLine, ncols);
end
