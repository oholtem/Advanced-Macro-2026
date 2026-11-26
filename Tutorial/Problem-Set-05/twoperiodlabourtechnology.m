% ===============================================
% twoperiodlabourtechnology.m
% General Equilibrium in the Two-Period Model
% with Endogenous Labor Supply
% Problem Set: Production Technology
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
disp('*** Production Technology              ***');
disp('******************************************');
if MyEnv.Octave
    disp(['Start: ', strftime('%Y-%m-%d %H:%M', localtime(time()))]);
else
    disp(datetime('now','TimeZone','local','Format','yyyy-MM-dd HH:mm'));
end
disp(' ');

% Parameters
% ----------
% Keep time preference and the curvature of labor disutility unchanged.
params.rho   = 0.1;
params.gamma = 1;

% Technology and preference calibrations
% --------------------------------------
% alpha = 0:   linear production technology
% alpha = 0.3: diminishing marginal productivity of labor
% With alpha > 0, firms distribute their profits to the household.
% The aggregate resource constraint c = y remains unchanged.
alpha_values = [0, 0.3];
theta_values = [0.5, 1, 2];
nalpha = length(alpha_values);
ntheta = length(theta_values);

% Productivity scenarios
% ----------------------
% Each row contains productivity in periods 1 and 2.
% Only the temporary shock is required in this exercise.
A = [ 1.0  1.0;     % Baseline
      1.1  1.0 ];   % Temporary productivity shock
scenarios = {'Baseline', 'Temporary'};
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
% The first two loops vary alpha and theta. The innermost loop
% solves the baseline and the temporary shock for each calibration.
%
% results(i,j,k,l) stores endogenous variable i in scenario j,
% for technology calibration k and preference calibration l.
results = zeros(9,nscen,nalpha,ntheta);

% Rows of the following matrices refer to theta, columns to alpha.
% n1base and n2base store baseline hours worked.
% n1dev and n2dev store percentage responses to the temporary shock.
n1base = zeros(ntheta,nalpha);
n2base = zeros(ntheta,nalpha);
n1dev  = zeros(ntheta,nalpha);
n2dev  = zeros(ntheta,nalpha);

for k = 1:nalpha

    params.alpha = alpha_values(k);

    for l = 1:ntheta

        params.theta = theta_values(l);

        disp(' ');
        fprintf('alpha = %.1f, theta = %.1f, gamma = %.1f\n', ...
                params.alpha, params.theta, params.gamma);

        for j = 1:nscen

            % Set productivity in the current scenario.
            exog.A1 = A(j,1);
            exog.A2 = A(j,2);

            % First solve the baseline. Then use the baseline
            % solution as the initial guess for the shock scenario.
            if j == 1
                guess = initval;
            else
                guess = results(:,1,k,l);
            end

            % Solve the nine equilibrium equations for nine unknowns.
            [fsopt, fval, efl] = fsolve( ...
                @(x)twoperiodlabourequilibrium(x, exog, params), ...
                guess, options);

            % Check convergence and the maximum absolute residual.
            maxres = max(abs(fval));
            fprintf('%-12s: exit flag = %d, max. residual = %.2e\n', ...
                    scenarios{j}, efl, maxres);

            % All endogenous variables must be positive except the
            % net interest rate, which may be negative but must exceed -1.
            if efl <= 0 || ~isfinite(maxres) || maxres > 1e-8 || ...
               ~isreal(fsopt) || any(~isfinite(fsopt)) || ...
               any(fsopt([1:6,8:9]) <= 0) || fsopt(7) <= -1
                error('No valid equilibrium: alpha = %.1f, theta = %.1f, scenario = %s', ...
                      params.alpha, params.theta, scenarios{j});
            end

            % Store the equilibrium solution.
            results(:,j,k,l) = fsopt;
        end

        % Extract baseline hours worked (scenario 1).
        n1base(l,k) = results(8,1,k,l);
        n2base(l,k) = results(9,1,k,l);

        % Compare the shock (scenario 2) with the baseline (scenario 1)
        % for the SAME values of alpha and theta. Changing alpha also
        % changes baseline hours, so a common baseline would be incorrect.
        n1dev(l,k) = 100*(results(8,2,k,l)/n1base(l,k)-1);
        n2dev(l,k) = 100*(results(9,2,k,l)/n2base(l,k)-1);
    end
end

% Display results: the role of alpha
% ----------------------------------
% The columns compare the two technologies for each value of theta.
% Baseline hours are in levels; responses to the shock are in percent.
disp(' ');
disp('The role of production technology (gamma = 1):');
disp('Temporary productivity shock: A1 = 1.1, A2 = 1');
fprintf('%8s %38s %38s\n', '', 'alpha = 0', 'alpha = 0.3');
fprintf('%8s %12s %12s %12s %12s %12s %12s\n', ...
        'theta', 'n1 baseline', 'n1 (%)', 'n2 (%)', ...
                 'n1 baseline', 'n1 (%)', 'n2 (%)');

for l = 1:ntheta
    fprintf('%8.1f %12.4f %12.2f %12.2f %12.4f %12.2f %12.2f\n', ...
            theta_values(l), ...
            n1base(l,1), n1dev(l,1), n2dev(l,1), ...
            n1base(l,2), n1dev(l,2), n2dev(l,2));
end

% Baseline hours are identical in both periods since A1 = A2 = 1.
% A temporary shock affects hours in period 1 only in this model.

disp(' ');
if MyEnv.Octave
    disp(['End: ', strftime('%Y-%m-%d %H:%M', localtime(time()))]);
else
    disp(datetime('now','TimeZone','local','Format','yyyy-MM-dd HH:mm'));
end
disp('******************************************');
