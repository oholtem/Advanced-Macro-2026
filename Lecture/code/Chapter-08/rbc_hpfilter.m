function [trend, cycle] = rbc_hpfilter(x, lambda)
    % Hodrick-Prescott filter (standard second-difference penalty).
    x = x(:);
    n = numel(x);
    if n < 4, error('HP filter requires at least four observations.'); end
    % Sparse matrices keep this fast for long simulated series.
    D = sparse(n-2, n);
    for t = 1:n-2
        D(t,t:t+2) = [1, -2, 1];
    end
    trend = (speye(n) + lambda*(D'*D)) \ x;
    cycle = x - trend;
end
