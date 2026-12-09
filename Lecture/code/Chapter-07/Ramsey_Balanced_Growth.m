% ==========================================================
% Ramsey Growth Model: Balanced Growth without Shocks
% Hands-on Exercise 2, Advanced Macroeconomics, Chapter 7
%
% A steady state in efficiency units can coexist with
% sustained growth in aggregate and per-worker variables.
%
% No Dynare or additional toolboxes required.
% ==========================================================

clear;
close all;
clc;

% 1. Parameters (consistent with the Chapter 7 baseline)
alpha = 0.30;   % Capital share
rho   = 0.01;   % Pure rate of time preference
delta = 0.02;   % Depreciation rate
theta = 1;      % CRRA parameter (1 = log utility)
Z     = 1;      % Constant total factor productivity level
a     = 0.01;   % Growth rate of labor efficiency
n     = 0;      % Population growth rate; try n = 0.005
T     = 50;     % Last period plotted

% 2. Balanced-growth steady state (per effective worker)
required_return = (1 + rho)*(1 + a)^theta - (1 - delta);
k_star = (alpha*Z/required_return)^(1/(1 - alpha));
y_star = Z*k_star^alpha;
required_investment = ((1 + n)*(1 + a) - (1 - delta))*k_star;
c_star = y_star - required_investment;

if c_star <= 0
    error('Steady-state consumption must be positive.');
end

% 3. Exogenous population and labor-efficiency trends
Time = (0:T)';
N = (1 + n).^Time;   % N_0 = 1
A = (1 + a).^Time;   % A_0 = 1

% 4. Three representations of the same balanced-growth path
% Capital, output and consumption per effective worker are constant.
K = k_star .* A .* N;
Y = y_star .* A .* N;
C = c_star .* A .* N;

Y_per_worker = Y ./ N;
Y_per_eff_worker = Y ./ (A .* N);

% 5. Show numerical results and exact growth rates
fprintf('\nRAMSEY MODEL: BALANCED GROWTH WITHOUT SHOCKS\n');
fprintf('------------------------------------------------\n');
fprintf('Technology growth (a)          : %6.3f %%\n', 100*a);
fprintf('Population growth (n)          : %6.3f %%\n', 100*n);
fprintf('Steady-state capital (k*)      : %8.4f\n', k_star);
fprintf('Steady-state output (y*)       : %8.4f\n', y_star);
fprintf('Steady-state consumption (c*)  : %8.4f\n', c_star);
fprintf('Aggregate output growth        : %6.3f %%\n', 100*((1 + a)*(1 + n) - 1));
fprintf('Output growth per worker       : %6.3f %%\n', 100*a);
fprintf('Output growth per eff. worker  : %6.3f %%\n', 0);
fprintf('------------------------------------------------\n\n');

% 6. Plot three measures of output
figure(1);
subplot(1,3,1);
plot(Time, Y, 'LineWidth', 2);
title('Aggregate output');
xlabel('Period'); ylabel('Output'); grid on;

subplot(1,3,2);
plot(Time, Y_per_worker, 'LineWidth', 2);
title('Per worker');
xlabel('Period'); ylabel('Output per worker'); grid on;

subplot(1,3,3);
plot(Time, Y_per_eff_worker, 'LineWidth', 2);
title('Per effective worker');
xlabel('Period'); ylabel('Normalized output'); grid on;

% Additional variables K and C are available in the workspace.
% Exercise: Change n from 0 to 0.005 and run this script again.
% Which growth rates change? What happens to k_star and c_star?
