% =================================================
% twoperiodlabourpreferences.m
% General Equilibrium in the Two-Period Model
% with Endogenous Labor Supply
% Problem Set: Household Preferences
% =================================================

clear all;
close all;

% Check for Matlab/Octave
% -----------------------
MyEnv.Octave = exist('OCTAVE_VERSION', 'builtin') ~= 0;
MyEnv.Matlab = ~MyEnv.Octave;

disp(' ');
disp('******************************************');
disp('*** Two-Period Model                   ***');
disp('*** Household Preferences              ***');
disp('******************************************');
if MyEnv.Octave
    disp(['Start: ', strftime('%Y-%m-%d %H:%M', localtime(time()))]);
else
    disp(datetime('now','TimeZone','local','Format','yyyy-MM-dd HH:mm'));
end
disp(' ');

% Parameters
% ----------
% Keep technology and time preference unchanged.
params.alpha = 0;
params.rho   = 0.1;

% Preference calibrations
% -----------------------
% Each row contains one combination of theta and gamma.
% The first three rows vary theta, holding gamma constant.
% The fourth row is used to study the effect of a higher gamma.
preferences = [ 0.5  1;
                1.0  1;
                2.0  1;
                0.5  2 ];
ncal = size(preferences,1);

% Productivity scenarios
% ----------------------
% Each row contains productivity in periods 1 and 2.
A = [ 1.0  1.0;     % Baseline
      1.1  1.0;     % Temporary productivity shock
      1.0  1.1;     % Anticipated productivity shock
      1.1  1.1 ];   % Permanent productivity shock
scenarios = {'Baseline', 'Temporary', 'Anticipated', 'Permanent'};
nscen = size(A,1);

% Specify initial values and solver options
% -----------------------------------------
% Order of endogenous variables in twoperiodlabourequilibrium.m:
% y1, y2, c1, c2, w1, w2, r, n1, n2
initval = [ 1; 1; 1; 1; 0.5; 0.5; 0.05; 0.5; 0.5 ];
options = optimset('MaxIter', 10000, 'MaxFunEvals', 90000, ...
                   'TolFun', 1e-10, 'TolX', 1e-10);

% Solve the nonlinear system for all parameter combinations
% ---------------------------------------------------------
% The outer loop changes preferences; the inner loop changes productivity.
% For simplicity, solve all four scenarios for every calibration, even
% though the gamma experiment only requires the temporary shock.
%
% results(i,j,k) stores endogenous variable i in productivity scenario j
% and preference calibration k. Column 1 is always the baseline.
results = zeros(9,nscen,ncal);

% Each row of n1dev and n2dev refers to one preference calibration.
% Each column refers to one productivity scenario.
n1dev = zeros(ncal,nscen);
n2dev = zeros(ncal,nscen);

for k = 1:ncal

    % Set the utility parameters for the current calibration.
    params.theta = preferences(k,1);
    params.gamma = preferences(k,2);

    disp(' ');
    fprintf('theta = %.1f, gamma = %.1f\n', params.theta, params.gamma);

    for j = 1:nscen

        % Set productivity for the current scenario.
        exog.A1 = A(j,1);
        exog.A2 = A(j,2);

        % Start from the original initial values for the baseline.
        % For the shock scenarios, use the baseline solution as the
        % initial guess for fsolve.
        if j == 1
            guess = initval;
        else
            guess = results(:,1,k);
        end

        % Solve the nine equilibrium equations for the nine unknowns.
        [fsopt, fval, efl] = fsolve( ...
            @(x)twoperiodlabourequilibrium(x, exog, params), ...
            guess, options);

        % Check convergence and the maximum absolute residual.
        maxres = max(abs(fval));
        fprintf('%-12s: exit flag = %d, max. residual = %.2e\n', ...
                scenarios{j}, efl, maxres);

        % Check economic admissibility: all endogenous variables must
        % be positive except the net interest rate, which must exceed -1.
        if efl <= 0 || ~isfinite(maxres) || maxres > 1e-8 || ...
           ~isreal(fsopt) || any(~isfinite(fsopt)) || ...
           any(fsopt([1:6,8:9]) <= 0) || fsopt(7) <= -1
            error('No valid equilibrium: theta = %.1f, gamma = %.1f, scenario = %s', ...
                  params.theta, params.gamma, scenarios{j});
        end

        % Store the equilibrium solution.
        results(:,j,k) = fsopt;
    end

    % Extract hours worked in the two periods for all four scenarios.
    n1 = results(8,:,k);
    n2 = results(9,:,k);

    % Calculate percentage deviations from the baseline for the SAME
    % preference calibration. Never compare across different baselines.
    n1dev(k,:) = 100*(n1/n1(1)-1);
    n2dev(k,:) = 100*(n2/n2(1)-1);
end

% Display results: the role of theta
% ----------------------------------
% The first three calibrations have gamma = 1. The columns refer to
% temporary (2), anticipated (3), and permanent (4) shocks.
disp(' ');
disp('The role of theta (gamma = 1):');
disp('Hours worked: percentage deviations from the respective baseline');
fprintf('%8s %21s %21s %21s\n', ...
        '', 'Temporary', 'Anticipated', 'Permanent');
fprintf('%8s %10s %10s %10s %10s %10s %10s\n', ...
        'theta', 'n1 (%)', 'n2 (%)', 'n1 (%)', 'n2 (%)', 'n1 (%)', 'n2 (%)');

for k = 1:3
    fprintf('%8.1f %10.2f %10.2f %10.2f %10.2f %10.2f %10.2f\n', ...
            preferences(k,1), ...
            n1dev(k,2), n2dev(k,2), ...
            n1dev(k,3), n2dev(k,3), ...
            n1dev(k,4), n2dev(k,4));
end

% Display results: the role of gamma
% ----------------------------------
% Calibrations 1 and 4 have the same theta but different gamma.
% Column 2 corresponds to the temporary productivity shock.
disp(' ');
disp('The role of gamma (theta = 0.5, temporary productivity shock):');
fprintf('%8s %12s %12s %12s\n', ...
        'gamma', '1/gamma', 'n1 (%)', 'n2 (%)');

for k = [1,4]
    gamma = preferences(k,2);
    fprintf('%8.1f %12.2f %12.2f %12.2f\n', ...
            gamma, 1/gamma, n1dev(k,2), n2dev(k,2));
end

disp(' ');
if MyEnv.Octave
    disp(['End: ', strftime('%Y-%m-%d %H:%M', localtime(time()))]);
else
    disp(datetime('now','TimeZone','local','Format','yyyy-MM-dd HH:mm'));
end
disp('******************************************');
