// Extended Ramsey Growth Model
// Oliver Holtemoeller 16.12.2026
// Temporary Productivity Shock
// Deterministic Extended Path Solution
// Tested: Dynare 7.2

var kV cV hV yV wV rV cyV lcV;
varexo ZV;
parameters alphaP, rhoP, deltaP, bP, gamma_aP, gamma_nP;
alphaP = 0.3;
rhoP = 0.02;
bP = 2;
deltaP = 0.03;
gamma_aP = 0.001;
gamma_nP = 0;

model;
(cV(+1)/cV) = (1+rV(+1))/(1+rhoP)/(1+gamma_aP);
kV = (yV + (1-deltaP)*kV(-1) - cV)/(1+gamma_nP)/(1+gamma_aP);
yV = ZV*kV(-1)^alphaP*hV^(1-alphaP);
cV = wV*(1-hV)/bP;
wV = (1-alphaP)*yV/hV;
rV = alphaP*yV/kV(-1)-deltaP;
cyV = cV/yV;
lcV = log(cV);
end;

initval;
kV = 3;
cV = 0.4;
hV = 0.25;
yV = 0.6;
wV = 1.5;
rV = 0.1;
cyV = cV/yV;
ZV = 1;
end;

steady;

// check;

// Specify temporary shock
shocks;
var ZV;
periods 1:1;
values 1.1;
end;

perfect_foresight_setup(periods=100);
perfect_foresight_solver;


verbatim;

% ----------------------------------------------------------
% Plot deterministic simulation results
% ----------------------------------------------------------

% Read simulated paths from Dynare
sim = oo_.endo_simul;

% Exclude the terminal boundary condition.
% Keep the initial steady state (period 0).
sim = sim(:, 1:end-1);

Time = 0:(size(sim,2)-1);

% Variable order follows the var declaration:
% var kV cV hV yV wV rV cyV lcV;
k_path = sim(1,:);
c_path = sim(2,:);
h_path = sim(3,:);
y_path = sim(4,:);

% Figure 1: Capital
figure;
plot(Time, k_path, 'LineWidth', 2);
title('Capital per Effective Worker');
xlabel('Period');
ylabel('Capital');
grid on;

% Figure 2: Hours Worked
figure;
plot(Time, h_path, 'LineWidth', 2);
title('Hours Worked');
xlabel('Period');
ylabel('Hours');
grid on;

% Figure 3: Consumption
figure;
plot(Time, c_path, 'LineWidth', 2);
title('Consumption per Effective Worker');
xlabel('Period');
ylabel('Consumption');
grid on;

% Figure 4: Consumption and Output
figure;
plot(Time, c_path, 'LineWidth', 2);
hold on;
plot(Time, y_path, 'LineWidth', 2);
hold off;
title('Consumption and Output per Effective Worker');
xlabel('Period');
ylabel('Level');
legend('Consumption', 'Output', 'Location', 'best');
grid on;

end;

