% ===============================================================
% Advanced Macroeconomics - Chapter 7
% Hands-on Exercise 1: Planner vs. Market Equilibrium
%
% Compatible with MATLAB and GNU Octave (no toolboxes needed)
% ===============================================================

clear;
close all;

fprintf('\n');
fprintf('*****************************************************\n');
fprintf('*** Ramsey Model: Planner vs. Market Equilibrium  ***\n');
fprintf('*****************************************************\n\n');

% ---------------------------------------------------------------
% 1. Parameters (identical to Ramsey_Static.m in Chapter 6)
% ---------------------------------------------------------------
alpha = 0.30;   % Capital elasticity of output
rho   = 0.01;   % Rate of time preference
delta = 0.02;  % Capital depreciation rate
Z     = 1.00;   % Total factor productivity
beta  = 1/(1+rho);

% Production function with exogenous labor supply N = 1:
% y = Z*k^alpha

% ---------------------------------------------------------------
% 2. Central planner's optimal steady-state allocation
% ---------------------------------------------------------------
% Euler equation in steady state:
%   alpha*Z*k^(alpha-1) = rho + delta
k_planner = (alpha*Z/(rho+delta))^(1/(1-alpha));

y_planner = Z*k_planner^alpha;
i_planner = delta*k_planner;              % Replacement investment
c_planner = y_planner-i_planner;          % Resource constraint

% ---------------------------------------------------------------
% 3. Decentralized competitive market equilibrium
% ---------------------------------------------------------------
% Household Euler equation in steady state:
%   beta*(1+r) = 1, i.e. r = rho
r_household = 1/beta-1;

% Firm's optimal capital demand:
%   alpha*Z*k^(alpha-1) = r + delta
k_market = (alpha*Z/(r_household+delta))^(1/(1-alpha));

% Competitive factor prices
r_market = alpha*Z*k_market^(alpha-1)-delta;
w_market = (1-alpha)*Z*k_market^alpha;

% With household assets a = k, the steady-state budget is
%   c = w + r*k (because a(t+1) = a(t)).
c_market = w_market+r_market*k_market;

% ---------------------------------------------------------------
% 4. Numerical results
% ---------------------------------------------------------------
fprintf('Central planner:\n');
fprintf('  Capital k*              = %12.6f\n',k_planner);
fprintf('  Output y*               = %12.6f\n',y_planner);
fprintf('  Investment i*           = %12.6f\n',i_planner);
fprintf('  Consumption c*          = %12.6f\n\n',c_planner);

fprintf('Competitive market:\n');
fprintf('  Capital k*              = %12.6f\n',k_market);
fprintf('  Consumption c*          = %12.6f\n',c_market);
fprintf('  Real interest rate r*   = %12.6f\n',r_market);
fprintf('  Real wage w*            = %12.6f\n\n',w_market);

% ---------------------------------------------------------------
% 5. Check the equilibrium conditions and the equivalence
% ---------------------------------------------------------------
check_capital  = k_market-k_planner;
check_consum  = c_market-c_planner;
check_euler   = beta*(1+r_market)-1;
check_budget  = c_market-(w_market+r_market*k_market);
check_resource = Z*k_market^alpha-c_market-delta*k_market;
check_profit  = Z*k_market^alpha-(r_market+delta)*k_market-w_market;

fprintf('Equilibrium checks (all should be close to zero):\n');
fprintf('  Capital: market - planner      = % .3e\n',check_capital);
fprintf('  Consumption: market - planner  = % .3e\n',check_consum);
fprintf('  Household Euler equation      = % .3e\n',check_euler);
fprintf('  Household budget constraint   = % .3e\n',check_budget);
fprintf('  Aggregate resource constraint = % .3e\n',check_resource);
fprintf('  Firm profits (CRS)            = % .3e\n',check_profit);

checks = [check_capital; check_consum; check_euler; ...
          check_budget; check_resource; check_profit];
tolerance = 1e-10;
if max(abs(checks)) < tolerance
    fprintf('\nPASS: Planner and competitive allocations coincide.\n');
else
    fprintf('\nWARNING: At least one check exceeds the tolerance.\n');
end
fprintf('*****************************************************\n');
