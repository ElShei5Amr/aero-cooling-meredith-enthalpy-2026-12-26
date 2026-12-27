function r = lap_model(kind, d, o)
% LAP_MODEL  Repeated laps of a simple circuit with a radiator, louvres and heat storage.
%
%   r = lap_model(kind, d, o)
%
% kind = 'fixed'       louvres stay at one opening          d: 1 opening (0.12 to 1)
% kind = 'thermostat'  opening follows coolant temperature  d: 1 temperature where it starts to open [C]
%                                                              2 degrees from shut to fully open
% kind = 'aware'       a thermostat whose start temperature moves with the car's situation
%                      d: 1, 2 as above; how many degrees earlier it opens when 3 braking,
%                         4 slower than 130 km/h, 5 faster than 130 km/h
% kind = 'plan'        a separate opening for each part of the lap (d: 13 openings), see `part` below
% o    options: o.size (x radiator and inlet size, one number or one per row), o.laps, o.ds (step, m)
%
% The car is stepped along the track, so every design is at the same place at the same time and
% braking points are exact. Returns r.lap (time of the last lap, s), r.peak (hottest coolant in that
% lap, C), r.share (cooling drag / total drag), r.first (time of the first lap), r.first_peak.
    if nargin < 3, o = struct(); end
    sz = option(o, 'size', 1.2); laps = option(o, 'laps', 4); ds = option(o, 'ds', 2);

    m = 1120; g = 9.81; rho = 1.225; cp = 1005; S = 1.85; Cd = 0.34; Cl = 1.65;       % car
    P_max = 520e3; F_max = 12800; Crr = 0.011;
    A_rad = 0.32; A_in = 0.16 * sz; xi = 3.2; UA = 1850 * sz; T_air = 32;             % radiator
    C_core = 48000; C_cool = 36000; G = 2800;                                         % heat storage

    [v_max, part, brake] = circuit(ds, m, g, rho, S, Cl);
    n = size(d, 1); z = zeros(n, 1); N = numel(v_max);
    v = z + 60; Tc = z + 106; Tw = z + 94; u = z + 0.55;
    for lap = 1:laps
        t = z; peak = Tw; drag_sum = z; cool_sum = z;
        for i = 1:N
            q = 0.5 * rho * v.^2; braking = brake(i) & v >= v_max(i) - 0.01;
            switch kind
                case 'fixed',      want = d(:, 1);
                case 'thermostat', want = (Tw - d(:, 1)) ./ d(:, 2);
                case 'aware'
                    slow = v < 36;
                    early = braking .* d(:, 3) + ~braking .* (slow .* d(:, 4) + ~slow .* d(:, 5));
                    want = (Tw - d(:, 1) + early) ./ d(:, 2);
                case 'plan',       want = d(:, part(i));
            end
            step = ds ./ v;
            u = u + (1 - exp(-step / 0.08)) .* (min(1, max(0.12, want)) - u);

            % cooling air: flow, heat picked up, and the speed at which it leaves
            v_core = 0.82 * v .* A_in .* (0.05 + 0.95 * u) * 0.925 / A_rad;
            flow = rho * A_rad * v_core;
            Q = UA .* flow ./ (flow + 1.4) .* (Tw - T_air);
            T_in = T_air + 273.15; heat = sqrt(1 + Q ./ (flow * cp) / T_in);
            best = min(1, max(0.3, (0.05 + 0.95 * u) .* heat));
            eta = max(0.55, 0.97 - 0.28 * (0.85 - best).^2);
            left = max(0, (0.76 + 0.08 * eta) .* q - 0.5 * rho * xi * v_core.^2);
            v_out = sqrt(2 * left / rho) .* heat .* eta;              % heating the air speeds it up (Meredith), once
            F_cool = flow .* max(0, v - v_out) + q * S .* (0.008 + 0.044 * u);
            F_drag = q * S * Cd + F_cool;
            Fz = m * g + q * S * Cl .* (1 - 0.025 * u); roll = Crr * Fz;

            % drive: full power, or just enough to hold the corner speed, or braking
            F = min(F_max, P_max ./ v);
            v2 = v.^2 + 2 * ds * (F - F_drag - roll) / m;
            held = v2 > v_max(i)^2;
            v_new = sqrt(min(v2, v_max(i)^2));
            F(held) = max(0, F_drag(held) + roll(held) + m * (v_new(held).^2 - v(held).^2) / (2 * ds));
            heat_in = 18000 + 0.34 * F .* v + 4000 * braking;

            Tc = Tc + step .* (heat_in - G * (Tc - Tw)) / C_core;
            Tw = Tw + step .* (G * (Tc - Tw) - Q) / C_cool;
            t = t + 2 * ds ./ (v + v_new); v = v_new;
            peak = max(peak, Tw); drag_sum = drag_sum + F_drag; cool_sum = cool_sum + F_cool;
        end
        if lap == 1, r.first = t; r.first_peak = peak; end
    end
    r.lap = t; r.peak = peak; r.share = cool_sum ./ drag_sum;
end

function [v_max, part, brake] = circuit(ds, m, g, rho, S, Cl)
    % corners: start [m], end [m], speed [m/s]; everything else is full throttle
    c = [1150 1420 23; 2520 2780 26.5; 2780 3500 46; 4480 4880 43; 5480 5793 49];
    s = ds:ds:5793; N = numel(s); v_max = 200 * ones(1, N); part = zeros(1, N); brake = false(1, N);
    for i = 1:size(c, 1), v_max(s > c(i, 1) & s <= c(i, 2)) = c(i, 3); end
    corner = v_max < 200;
    for pass = 1:2                                                    % brake as late as grip allows
        next = v_max(1);
        for i = N:-1:1
            a = 1.65 * g + 0.5 * rho * next^2 * S * Cl * 0.9 / m;
            reach = sqrt(next^2 + 2 * a * ds);
            if v_max(i) > reach, v_max(i) = reach; brake(i) = true; end
            next = v_max(i);
        end
    end
    % parts of the lap for 'plan': each corner, and each full-throttle stretch cut in two
    edges = [0 575 1150 1420 1970 2520 2780 3500 3990 4480 4880 5180 5480 5793];
    for i = 1:13, part(s > edges(i) & s <= edges(i + 1)) = i; end
    brake = brake & ~corner;
end

function v = option(o, name, default)
    if isfield(o, name), v = o.(name); else, v = default; end
end
