% ----------------------------------------------------------
% Plot impulse responses to a labor-efficiency shock
% ----------------------------------------------------------

% Endogenous variables and corresponding plot titles
VarNames = {'y', 'c', 'i', 'h', 'w', 'x', 'k', 'r', 'a'};

VarTitles = {'Output', 'Consumption', 'Investment', ...
             'Hours Worked', 'Real Wage', ...
             'Labor Productivity', 'Capital', ...
             'Real Interest Rate', 'Labor Efficiency'};

% Exogenous shock
ShockName = 'eps_a';

% Create figure
figure;

for j = 1:length(VarNames)

    % Retrieve the impulse response from Dynare
    FieldName = [VarNames{j} '_' ShockName];
    Response = oo_.irfs.(FieldName);
    Response = Response(:);

    % Time axis: shock occurs in period 1
    Time = 1:length(Response);

    % Convert log deviations to approximate percentages.
    % Interest rate is in levels: convert to percentage points.
    Response = 100 * Response;

    % Plot
    subplot(3,3,j);
    hold on;

    plot(Time, Response, 'b-', 'LineWidth', 2);
    plot([Time(1), Time(end)], [0, 0], 'k:', ...
         'LineWidth', 0.5);

    hold off;

    title(VarTitles{j});
    xlabel('Period');

    if strcmp(VarNames{j}, 'r')
        ylabel('Percentage points');
    else
        ylabel('% deviation');
    end

    xlim([Time(1), Time(end)]);
    grid on;

end


