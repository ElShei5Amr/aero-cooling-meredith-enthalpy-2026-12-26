function [best, lap, peak] = tune_case(kind, size, limit)
% TUNE_CASE  Fastest settings for one kind of louvre control that keep the coolant at or below `limit` [C].
    o = struct('size', size);
    switch kind
        case 'fixed',      lo = 0.12;                hi = 1;                n = 40; rounds = 12;
        case 'thermostat', lo = [80 0.5];            hi = [106 40];         n = 40; rounds = 24;
        case 'aware',      lo = [80 0.5 -10 -10 -15]; hi = [110 40 20 20 10]; n = 60; rounds = 50;
        case 'plan',       lo = 0.12 * ones(1, 13);  hi = ones(1, 13);      n = 60; rounds = 90;
    end
    best = tune(@cost, lo, hi, n, rounds);
    r = lap_model(kind, best, o); lap = r.lap; peak = r.peak;

    function c = cost(d)
        r = lap_model(kind, d, o);
        c = r.lap + 5 * max(0, r.peak - limit);
    end
end
