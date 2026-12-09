% ================================================================
% Ramsey Growth Model with Dynare: Productivity Shocks
% Advanced Macroeconomics, Chapter 7
%
% ShockSpec = 1: Temporary productivity increase
% ShockSpec = 2: Permanent, unanticipated productivity increase
% ShockSpec = 3: Anticipated permanent productivity increase
%
% Main figures:
%   Figure 1: Variables per effective worker (levels)
%   Figure 2: Percentage deviations from the baseline path
% Optional Figure 3: Aggregate levels (with correct capital timing)
%
% The script uses Dynare's oo_.endo_simul and oo_.exo_simul.
% Thus, it does not depend on send_endogenous_variables_to_workspace.
% ================================================================

clear all;
close all;
clc;

% Uncomment and adjust if Dynare is not on the MATLAB/Octave path:
% addpath('c:/dynare/7.2/matlab');

% 1. Options
% ----------
ShockSpec             = 1;      % Choose 1, 2, or 3
DoSavePlots           = 0;      % Set to 1 to export PNG figures
DoPlotAggregateLevels = 1;      % Optional third figure
MaxPlotPeriod         = 100;    % Display periods 0, ..., 100
PlotDirectory         = '../../figures';

% Colors (colorblind-friendly palette)
BfBlack = [  0,   0,   0]/255;
BfBlue  = [  0, 114, 178]/255;
StdLineWidth = 1;

fprintf('\n******************************************\n');
fprintf('*** Ramsey Growth Model                ***\n');
fprintf('******************************************\n\n');

% 2. Run the selected Dynare model
% --------------------------------
% Keep these filenames consistent with the names on your computer.
if ShockSpec == 1
    ScenarioName = 'Temporary productivity shock';
    dynare RamseyGrowth_Temp.mod noclearall;
elseif ShockSpec == 2
    ScenarioName = 'Permanent productivity shock';
    dynare RamseyGrowth_Perm.mod noclearall;
elseif ShockSpec == 3
    ScenarioName = 'Anticipated permanent productivity shock';
    dynare RamseyGrowth_Expd.mod noclearall;
else
    error('ShockSpec must equal 1, 2, or 3.');
end

% Check whether Dynare reports a successful solution.
if isfield(oo_, 'deterministic_simulation')
    if isfield(oo_.deterministic_simulation, 'status')
        if ~oo_.deterministic_simulation.status
            error('Dynare did not find a perfect-foresight solution.');
        end
    end
end

% 3. Read parameters and simulated series from Dynare
% --------------------------------------------------
% Using names makes this independent of the order of variable declarations.
ParameterNames  = cellstr(M_.param_names);
EndogenousNames = cellstr(M_.endo_names);
ExogenousNames  = cellstr(M_.exo_names);

alpha = M_.params(strcmp(ParameterNames, 'alpha'));
rho   = M_.params(strcmp(ParameterNames, 'rho'));
delta = M_.params(strcmp(ParameterNames, 'delta'));
theta = M_.params(strcmp(ParameterNames, 'theta'));
a     = M_.params(strcmp(ParameterNames, 'a'));
n     = M_.params(strcmp(ParameterNames, 'n'));

% Dynare includes initial and terminal conditions in oo_.endo_simul.
% Here we keep the initial condition (t=0) and all simulation periods,
% but exclude the terminal boundary observation.
FirstColumn = M_.maximum_lag;
LastColumn  = size(oo_.endo_simul, 2) - M_.maximum_lead;
Columns     = FirstColumn:LastColumn;
T           = length(Columns);
TimeFull    = (0:T-1)';

% Endogenous variables are ROWS of oo_.endo_simul.
% Transpose the selected rows so every series is a column vector.
endog_1.k = oo_.endo_simul(strcmp(EndogenousNames, 'k'), Columns)';
endog_1.c = oo_.endo_simul(strcmp(EndogenousNames, 'c'), Columns)';
endog_1.y = oo_.endo_simul(strcmp(EndogenousNames, 'y'), Columns)';
endog_1.i = oo_.endo_simul(strcmp(EndogenousNames, 'i'), Columns)';

% Exogenous variables are COLUMNS of oo_.exo_simul.
exog_1.Z = oo_.exo_simul(Columns, strcmp(ExogenousNames, 'Z'));

% 4. Construct the baseline balanced growth path
% ----------------------------------------------
% The baseline is the steady state corresponding to initial productivity.
% Unlike the old script, it is calculated independently of the simulated
% initial observations.
Z0 = exog_1.Z(1);

RequiredReturn0 = (1+rho)*(1+a)^theta - (1-delta);
if RequiredReturn0 <= 0
    error('Parameters do not imply a positive steady-state capital stock.');
end

k0 = (alpha*Z0/RequiredReturn0)^(1/(1-alpha));
y0 = Z0*k0^alpha;
i0 = ((1+n)*(1+a) - (1-delta))*k0;
c0 = y0 - i0;

if c0 <= 0
    error('Baseline steady-state consumption must be positive.');
end

% Constant values per effective worker in the baseline scenario.
exog_0.Z = Z0*ones(T,1);
endog_0.k = k0*ones(T,1);
endog_0.c = c0*ones(T,1);
endog_0.y = y0*ones(T,1);
endog_0.i = i0*ones(T,1);

% Exogenous trends: N_0 = A_0 = 1.
exog_0.N = (1+n).^TimeFull;
exog_0.A = (1+a).^TimeFull;
exog_1.N = exog_0.N;
exog_1.A = exog_0.A;

% Aggregate output and consumption in period t.
endog_0.Y = endog_0.y .* exog_0.A .* exog_0.N;
endog_1.Y = endog_1.y .* exog_1.A .* exog_1.N;
endog_0.C = endog_0.c .* exog_0.A .* exog_0.N;
endog_1.C = endog_1.c .* exog_1.A .* exog_1.N;

% Capital timing in the .mod files:
%   y(t) = Z(t)*k(t-1)^alpha
%   k(t) is capital chosen at t for production in t+1.
% Its aggregate counterpart is K(t+1) = k(t)*A(t+1)*N(t+1).
A_next = (1+a).^(TimeFull+1);
N_next = (1+n).^(TimeFull+1);
endog_0.K_next = endog_0.k .* A_next .* N_next;
endog_1.K_next = endog_1.k .* A_next .* N_next;

% 5. Print key results and simple checks
% --------------------------------------
Zfinal = exog_1.Z(end);
kfinal = (alpha*Zfinal/RequiredReturn0)^(1/(1-alpha));
yfinal = Zfinal*kfinal^alpha;
cfinal = yfinal - ((1+n)*(1+a)-(1-delta))*kfinal;

fprintf('Scenario: %s\n', ScenarioName);
fprintf('Initial steady state (Z = %.3f):\n', Z0);
fprintf('  Capital per effective worker     k* = %10.6f\n', k0);
fprintf('  Consumption per effective worker c* = %10.6f\n', c0);
fprintf('  Output per effective worker      y* = %10.6f\n', y0);
fprintf('Terminal steady state (Z = %.3f):\n', Zfinal);
fprintf('  Capital per effective worker     k* = %10.6f\n', kfinal);
fprintf('  Consumption per effective worker c* = %10.6f\n', cfinal);

InitialCapitalDifference = abs(endog_1.k(1)-k0);
fprintf('Difference: Dynare initial k minus computed k*: %.2e\n', ...
    endog_1.k(1)-k0);
if InitialCapitalDifference > 1e-5
    warning('Dynare initial capital differs from the computed steady state.');
end

FirstShock = find(abs(exog_1.Z-Z0)>1e-10, 1, 'first');
if ~isempty(FirstShock)
    fprintf('First period with changed productivity: t = %d\n', ...
        TimeFull(FirstShock));
end
fprintf('\n');

% 6. Select plotted periods (t=0 is the initial steady state)
% -----------------------------------------------------------
PlotIdx = 1:min(T,MaxPlotPeriod+1);
Time = TimeFull(PlotIdx);

% 7. Figure 1: Levels per effective worker
% ----------------------------------------
figure(1);

subplot(2,2,1);
plot(Time, endog_1.k(PlotIdx), 'Color', BfBlue, ...
    'LineWidth', StdLineWidth);
hold on;
plot(Time, endog_0.k(PlotIdx), 'Color', BfBlack, ...
    'LineWidth', StdLineWidth/3);
hold off;
title('Capital per Effective Worker');
xlabel('Period');
grid on;
% legend('Shock scenario','Baseline','Location','best');

subplot(2,2,2);
plot(Time, endog_1.c(PlotIdx), 'Color', BfBlue, ...
    'LineWidth', StdLineWidth);
hold on;
plot(Time, endog_0.c(PlotIdx), 'Color', BfBlack, ...
    'LineWidth', StdLineWidth/3);
hold off;
title('Consumption per Effective Worker');
xlabel('Period');
grid on;

subplot(2,2,3);
plot(Time, endog_1.y(PlotIdx), 'Color', BfBlue, ...
    'LineWidth', StdLineWidth);
hold on;
plot(Time, endog_0.y(PlotIdx), 'Color', BfBlack, ...
    'LineWidth', StdLineWidth/3);
hold off;
title('Output per Effective Worker');
xlabel('Period');
grid on;

subplot(2,2,4);
plot(Time, exog_1.Z(PlotIdx), 'Color', BfBlue, ...
    'LineWidth', StdLineWidth);
hold on;
plot(Time, exog_0.Z(PlotIdx), 'Color', BfBlack, ...
    'LineWidth', StdLineWidth/3);
hold off;
title('Total Factor Productivity');
xlabel('Period');
grid on;

if DoSavePlots
    if ~exist(PlotDirectory,'dir')
        mkdir(PlotDirectory);
    end
    print(1, fullfile(PlotDirectory, ...
        ['fig_Ramsey-Growth-',num2str(ShockSpec),'.png']), ...
        '-dpng','-r300');
end

% 8. Figure 2: Percentage deviations from the baseline path
% ----------------------------------------------------------
% Because A(t) and N(t) are identical in both scenarios,
% relative deviations are the same in aggregate and efficiency units.
figure(2);

subplot(2,2,1);
plot(Time, 100*(endog_1.k(PlotIdx)./endog_0.k(PlotIdx)-1), ...
    'Color', BfBlue, 'LineWidth', StdLineWidth);
hold on;
plot(Time, zeros(length(Time),1), 'Color', BfBlack, ...
    'LineWidth', StdLineWidth/3);
hold off;
title('Capital');
ylabel('% deviation');
xlabel('Period');
grid on;

subplot(2,2,2);
plot(Time, 100*(endog_1.c(PlotIdx)./endog_0.c(PlotIdx)-1), ...
    'Color', BfBlue, 'LineWidth', StdLineWidth);
hold on;
plot(Time, zeros(length(Time),1), 'Color', BfBlack, ...
    'LineWidth', StdLineWidth/3);
hold off;
title('Consumption');
ylabel('% deviation');
xlabel('Period');
grid on;

subplot(2,2,3);
plot(Time, 100*(endog_1.y(PlotIdx)./endog_0.y(PlotIdx)-1), ...
    'Color', BfBlue, 'LineWidth', StdLineWidth);
hold on;
plot(Time, zeros(length(Time),1), 'Color', BfBlack, ...
    'LineWidth', StdLineWidth/3);
hold off;
title('Output');
ylabel('% deviation');
xlabel('Period');
grid on;

subplot(2,2,4);
plot(Time, 100*(exog_1.Z(PlotIdx)./exog_0.Z(PlotIdx)-1), ...
    'Color', BfBlue, 'LineWidth', StdLineWidth);
hold on;
plot(Time, zeros(length(Time),1), 'Color', BfBlack, ...
    'LineWidth', StdLineWidth/3);
hold off;
title('Total Factor Productivity');
ylabel('% deviation');
xlabel('Period');
grid on;

if DoSavePlots
    print(2, fullfile(PlotDirectory, ...
        ['fig_Ramsey-Growth-Rel-',num2str(ShockSpec),'.png']), ...
        '-dpng','-r300');
end

% 9. Optional Figure 3: Aggregate levels
% --------------------------------------
% Here K(t+1) is the end-of-period stock, as defined above.
if DoPlotAggregateLevels
    figure(3);

    subplot(2,2,1);
    plot(Time, endog_1.K_next(PlotIdx), 'Color', BfBlue, ...
        'LineWidth', StdLineWidth);
    hold on;
    plot(Time, endog_0.K_next(PlotIdx), 'Color', BfBlack, ...
        'LineWidth', StdLineWidth/3);
    hold off;
    title('Capital K(t+1)');
    xlabel('Decision period t');
    grid on;

    subplot(2,2,2);
    plot(Time, endog_1.C(PlotIdx), 'Color', BfBlue, ...
        'LineWidth', StdLineWidth);
    hold on;
    plot(Time, endog_0.C(PlotIdx), 'Color', BfBlack, ...
        'LineWidth', StdLineWidth/3);
    hold off;
    title('Aggregate Consumption C(t)');
    xlabel('Period');
    grid on;

    subplot(2,2,3);
    plot(Time, endog_1.Y(PlotIdx), 'Color', BfBlue, ...
        'LineWidth', StdLineWidth);
    hold on;
    plot(Time, endog_0.Y(PlotIdx), 'Color', BfBlack, ...
        'LineWidth', StdLineWidth/3);
    hold off;
    title('Aggregate Output Y(t)');
    xlabel('Period');
    grid on;

    subplot(2,2,4);
    plot(Time, exog_1.Z(PlotIdx), 'Color', BfBlue, ...
        'LineWidth', StdLineWidth);
    hold on;
    plot(Time, exog_0.Z(PlotIdx), 'Color', BfBlack, ...
        'LineWidth', StdLineWidth/3);
    hold off;
    title('Total Factor Productivity');
    xlabel('Period');
    grid on;

    if DoSavePlots
        print(3, fullfile(PlotDirectory, ...
            ['fig_Ramsey-Growth-Aggregate-',num2str(ShockSpec),'.png']), ...
            '-dpng','-r300');
    end
end

fprintf('Simulation and figures completed.\n');
