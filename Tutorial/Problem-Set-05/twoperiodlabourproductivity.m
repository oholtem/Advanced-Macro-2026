% ===============================================
% twoperiodlabourproductivity.m
% General Equilibrium in the Two-Period Model
% with Endogenous Labor Supply
% Problem Set: Productivity Shocks
% ===============================================

clear all;
close all;

% Check for Matlab/Octave
% -----------------------
MyEnv.Octave = exist('OCTAVE_VERSION', 'builtin') ~= 0;
MyEnv.Matlab = ~MyEnv.Octave;

disp(' ');
disp('******************************************');
disp('*** Two-Period Model                   ***');
disp('*** Productivity Shocks                ***');
disp('******************************************');
if MyEnv.Octave
    disp(['Start: ', strftime('%Y-%m-%d %H:%M', localtime(time()))]);
else
    disp(datetime('now','TimeZone','local','Format','yyyy-MM-dd HH:mm'));
end
disp(' ');

% Parameters
% ----------
params.alpha = 0;
params.rho   = 0.1;
params.theta = 1;
params.gamma = 1;

% Productivity scenarios
% ----------------------
% Each row contains productivity in periods 1 and 2.
% The first row is the baseline; the other rows are shock scenarios.
% The same structural parameters are used in all four scenarios.
A = [ 1.0  1.0;     % Baseline
      1.1  1.0;     % Temporary productivity shock
      1.0  1.1;     % Anticipated productivity shock
      1.1  1.1 ];   % Permanent productivity shock

scenarios = {'Baseline', 'Temporary', 'Anticipated', 'Permanent'};

% Specify initial values and solver options
% -----------------------------------------
% Order of endogenous variables in twoperiodlabourequilibrium.m:
% y1, y2, c1, c2, w1, w2, r, n1, n2
initval = [ 1; 1; 1; 1; 0.5; 0.5; 0.05; 0.5; 0.5 ];
options = optimset('MaxIter', 10000, 'MaxFunEvals', 90000, ...
                   'TolFun', 1e-10, 'TolX', 1e-10);

% Solve the nonlinear system for all scenarios
% --------------------------------------------
% Store the nine endogenous variables in rows and the four scenarios
% in columns. Column 1 contains the baseline equilibrium.
results = zeros(9,4);

for j = 1:4

    % Set productivity for the current scenario.
    exog.A1 = A(j,1);
    exog.A2 = A(j,2);

    % Solve the nine equilibrium equations for the nine unknowns.
    [fsopt, fval, efl] = fsolve( ...
        @(x)twoperiodlabourequilibrium(x, exog, params), ...
        initval, options);

    % Check the numerical solution before storing the results.
    % Taking the maximum absolute residual avoids cancellation of
    % positive and negative residuals.
    maxres = max(abs(fval));
    fprintf('%-12s: exit flag = %d, max. residual = %.2e\n', ...
            scenarios{j}, efl, maxres);

    % Consumption, output, wages and hours must be positive;
    % the gross interest rate (1+r) must also be positive.
    % The net interest rate r itself may be zero or negative.
    if efl <= 0 || ~isfinite(maxres) || maxres > 1e-8 || ...
       ~isreal(fsopt) || any(~isfinite(fsopt)) || ...
       any(fsopt([1:6,8:9]) <= 0) || fsopt(7) <= -1
        error('No valid equilibrium found for scenario: %s', scenarios{j});
    end

    % Store the equilibrium solution in column j.
    results(:,j) = fsopt;
end

% Extract variables of interest
% -----------------------------
c1 = results(3,:);
c2 = results(4,:);
r  = results(7,:);
n1 = results(8,:);
n2 = results(9,:);

% Calculate deviations from the baseline equilibrium
% ---------------------------------------------------
% For consumption and hours worked, calculate percentage deviations.
% For the interest rate, calculate changes in percentage points.
% The first element of each vector is the baseline value.
c1dev = 100*(c1/c1(1)-1);
c2dev = 100*(c2/c2(1)-1);
n1dev = 100*(n1/n1(1)-1);
n2dev = 100*(n2/n2(1)-1);
rdev  = 100*(r-r(1));

% Display equilibrium levels
% --------------------------
disp(' ');
disp('Equilibrium levels (interest rate in percent):');
fprintf('%-12s %10s %10s %10s %10s %10s\n', ...
        'Scenario', 'n1', 'n2', 'c1', 'c2', 'r (%)');
for j = 1:4
    fprintf('%-12s %10.4f %10.4f %10.4f %10.4f %10.2f\n', ...
            scenarios{j}, n1(j), n2(j), c1(j), c2(j), 100*r(j));
end

% Display deviations from the baseline
% ------------------------------------
disp(' ');
disp('Deviations from baseline (percent, interest rate in pp):');
fprintf('%-12s %10s %10s %10s %10s %10s\n', ...
        'Scenario', 'n1 (%)', 'n2 (%)', 'c1 (%)', 'c2 (%)', 'r (pp)');
for j = 2:4
    fprintf('%-12s %10.2f %10.2f %10.2f %10.2f %10.2f\n', ...
            scenarios{j}, n1dev(j), n2dev(j), c1dev(j), c2dev(j), rdev(j));
end

disp(' ');
if MyEnv.Octave
    disp(['End: ', strftime('%Y-%m-%d %H:%M', localtime(time()))]);
else
    disp(datetime('now','TimeZone','local','Format','yyyy-MM-dd HH:mm'));
end
disp('******************************************');
