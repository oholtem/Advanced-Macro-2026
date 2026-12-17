function fileName = rbc_find_file(baseName, scriptDir)
    candidates = {fullfile(pwd, baseName), ...
                  fullfile(scriptDir, baseName), ...
                  fullfile(scriptDir, 'data', baseName), ...
                  fullfile(scriptDir, '..', '..', 'data', baseName), ...
                  fullfile(pwd, '..', '..', 'data', baseName)};
    fileName = '';
    for j = 1:numel(candidates)
        if exist(candidates{j}, 'file') == 2
            fileName = candidates{j};
            return;
        end
    end
end
