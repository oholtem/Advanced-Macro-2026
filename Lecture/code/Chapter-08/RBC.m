% =====================================================================
% RBC model: observed versus simulated business-cycle moments
% Revised for MATLAB and GNU Octave (tested: Octave 11.3.0)
%
% Files needed: vgrqde.csv
%               rbc_find_file.m
%               rbc_read_csv.m
%               rbc_hpfilter.m
%               rbc_save_figure.m
%               ramseygrowthext_stoch.mod
%
% The data file may be in the script directory, data/, or ../../data/.
% =====================================================================

close all;
clearvars;

% Options
% -------
LoadData       = 1;
PlotOverview   = 1;    % 1: GDP trends and six observed cycle series
DoDynare       = 0;    % 1: compare model-implied and observed moments
DoSavePlots    = 0;    % 1: save figures as 300-dpi PNG files
HP_lambda      = 1600; % Quarterly data

% Colorblind-friendly colors
BfBlue   = [0, 114, 178]/255;
BfOrange = [230, 159, 0]/255;
StdLineWidth = 1.2;

% Find files relative to the script directory or working directory
scriptDir = fileparts(mfilename('fullpath'));
if isempty(scriptDir), scriptDir = pwd; end
DataFile = rbc_find_file('vgrqde.csv', scriptDir);

if LoadData
    if isempty(DataFile)
        error(['Cannot find vgrqde.csv. Put it beside RBC_Revised.m, ' ...
               'in data/, or in ../../data/.']);
    end
    fprintf('Reading CSV file: %s\n', DataFile);
    VGRDE = rbc_read_csv(DataFile);

    % National accounts: data begin in 1991 Q1 in the original dataset
    FirstYear = 1991;
    Nobs = numel(VGRDE.BIP_SA_DE);
    Time = FirstYear + (0:Nobs-1)'/4;

    % Input series: use the same definitions as the original RBC.m
    obs.N  = VGRDE.ETI_SA_DE(:);
    obs.H  = VGRDE.AVETI_SA_DE(:);
    obs.YN = VGRDE.BIP_SA_DE(:);
    obs.CN = VGRDE.CPR_SA_DE(:);
    obs.IN = VGRDE.BAI_SA_DE(:);

    Baseyear = Time >= 2020 & Time < 2021;
    if ~any(Baseyear)
        error('The data need observations for 2020 to construct volume levels.');
    end
    BIPMean = mean(obs.YN(Baseyear));
    CPRMean = mean(obs.CN(Baseyear));
    BAIMean = mean(obs.IN(Baseyear));

    obs.Y = VGRDE.BIPVOL_SA_DE(:) * BIPMean/100;
    obs.C = VGRDE.CPRVOL_SA_DE(:) * CPRMean/100;
    obs.I = VGRDE.BAIVOL_SA_DE(:) * BAIMean/100;
    obs.W = VGRDE.VERDH_SA_DE(:) ./ VGRDE.BIPP_SA_DE(:) * 100;
    obs.X = VGRDE.PRODH_SA_DE(:);
    obs.hours = 1000*obs.H./obs.N/(90*24);

    % The HP filter requires positive, finite, uninterrupted series.
    rawSeries = [obs.hours obs.Y obs.C obs.I obs.W obs.X];
    if any(~isfinite(rawSeries(:))) || any(rawSeries(:) <= 0)
        error('Missing, nonfinite, or nonpositive data in required CSV series.');
    end

    [obs.ytrend, obs.y] = rbc_hpfilter(log(obs.Y), HP_lambda);
    [obs.ctrend, obs.c] = rbc_hpfilter(log(obs.C), HP_lambda);
    [obs.itrend, obs.i] = rbc_hpfilter(log(obs.I), HP_lambda);
    [obs.ntrend, obs.n] = rbc_hpfilter(log(obs.hours), HP_lambda);
    [obs.wtrend, obs.w] = rbc_hpfilter(log(obs.W), HP_lambda);
    [obs.xtrend, obs.x] = rbc_hpfilter(log(obs.X), HP_lambda);

    % IMPORTANT: The same order is used for observed and simulated data.
    VarNames = {'y','c','i','h','w','x'};
    obsData = [obs.y obs.c obs.i obs.n obs.w obs.x];
    sdobs = std(obsData, 0, 1)';
    corrObs = corrcoef(obsData);
    rhoobs = corrObs(:,1);

    if PlotOverview
        [trend100, ~] = rbc_hpfilter(log(obs.Y), 100);
        [trend160000, ~] = rbc_hpfilter(log(obs.Y), 160000);

        f = figure;
        plot(Time, log(obs.Y), 'color', BfBlue, 'linewidth', StdLineWidth);
        hold on;
        plot(Time, obs.ytrend, 'color', BfOrange, 'linewidth', StdLineWidth);
        plot(Time, trend100, 'color', [0.3 0.6 0.4]);
        plot(Time, trend160000, 'color', [0.7 0.3 0.3]);
        hold off;
        title('Log Real GDP and Alternative HP Trends');
        legend('Observed', 'lambda = 1600', 'lambda = 100', ...
               'lambda = 160000', 'location', 'northwest');
        xlim([Time(1), Time(end)]);
        if DoSavePlots, rbc_save_figure(f, 'fig_RBC-HP-Trends.png'); end

        titles = {'Output','Consumption','Investment', ...
                  'Hours Worked','Real Wage','Labor Productivity'};
        f = figure;
        for j = 1:6
            subplot(2,3,j);
            plot(Time, 100*obsData(:,j), 'color', BfBlue, ...
                 'linewidth', StdLineWidth);
            hold on;
            plot(Time, zeros(Nobs,1), 'k-', 'linewidth', 0.5);
            hold off;
            xlim([Time(1), Time(end)]);
            ylabel('Percent dev.');
            title(titles{j});
        end
        if DoSavePlots, rbc_save_figure(f, 'fig_VGRQ_DEU.png'); end
    end
end

if DoDynare
    if ~LoadData
        error('Set LoadData = 1 to compare the model with observed data.');
    end
    if exist('dynare', 'file') == 0
        error('Dynare is not on the MATLAB/Octave search path.');
    end

    % Must be run from the directory containing the .mod file, or
    % after changing the current directory to that location.
    dynare ramseygrowthext_stoch.mod noclearall;

    % Dynare stores simulated variables by rows, in declaration order.
    % Use names, not fragile hard-coded numeric column positions.
    DynareNames = cellstr(M_.endo_names);
    [found, variableIndex] = ismember(VarNames, DynareNames);
    if ~all(found)
        error('Could not find all six expected variables in M_.endo_names.');
    end

    % The model variables y,c,i,h,w,x are expressed in logs.
    % Extract only the simulation periods (not initial/terminal values).
    startCol = 1 + M_.maximum_lag;
    stopCol = size(oo_.endo_simul, 2) - M_.maximum_lead;
    simData = oo_.endo_simul(variableIndex, startCol:stopCol)';

    % Use the same HP filter as for the observed series.
    simCycle = zeros(size(simData));
    for j = 1:6
        [~, simCycle(:,j)] = rbc_hpfilter(simData(:,j), HP_lambda);
    end

    % Match the Dynare model's drop=100 setting when forming moments.
    BurnIn = 100;
    if size(simCycle,1) <= BurnIn+10
        warning('Short simulation: using all observations for moments.');
        BurnIn = 0;
    end
    simCycle = simCycle(BurnIn+1:end, :);

    sdsim = std(simCycle, 0, 1)';
    corrSim = corrcoef(simCycle);
    rhosim = corrSim(:,1);

    % Display numerical moments, in a consistent variable order.
    fprintf('\nRBC moments (HP lambda = %d):\n', HP_lambda);
    fprintf('Variable   SD model  SD observed   Corr model  Corr observed\n');
    for j = 1:6
        fprintf('%-8s   %7.3f    %7.3f      %7.3f      %7.3f\n', ...
            VarNames{j}, 100*sdsim(j), 100*sdobs(j), ...
            rhosim(j), rhoobs(j));
    end
    fprintf('Standard deviations are in percent.\n');

    f = figure;
    h = bar([100*sdsim, 100*sdobs]);
    set(h(1), 'facecolor', BfBlue);
    set(h(2), 'facecolor', BfOrange);
    set(gca, 'XTick', 1:6, 'XTickLabel', VarNames);
    ylabel('Standard deviation (%)');
    title('Business-Cycle Volatility');
    legend('Simulated', 'Observed');
    if DoSavePlots, rbc_save_figure(f, 'fig_RBC-SD.png'); end

    f = figure;
    h = bar([rhosim, rhoobs]);
    set(h(1), 'facecolor', BfBlue);
    set(h(2), 'facecolor', BfOrange);
    set(gca, 'XTick', 1:6, 'XTickLabel', VarNames);
    ylabel('Correlation with output');
    title('Business-Cycle Comovement');
    legend('Simulated', 'Observed', 'location', 'southwest');
    if DoSavePlots, rbc_save_figure(f, 'fig_RBC-Cor.png'); end
end







