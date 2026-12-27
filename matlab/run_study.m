function run_study()
% RUN_STUDY  Is a clever louvre controller worth it, compared with a well-set thermostat?
%
% Four ways to move the same louvres on the same car, each tuned with the same routine to the fastest
% lap that keeps the coolant at or below a limit (tune_study.m, saved in data/tuned.csv):
%   fixed        never moves                       thermostat   follows coolant temperature
%   aware        thermostat that also reacts to    plan         a free choice of opening for each of
%                speed and braking                              13 parts of the lap
% "always shut" ignores the heat completely. No louvre control can be faster, so it is the ceiling.
% Writes data/results.csv and data/checks.csv. About a minute in Octave.
    data = fullfile(fileparts(mfilename('fullpath')), '..', 'data');
    s = csvread(fullfile(data, 'tuned.csv'), 1, 0);                   % control, size, limit, 13 settings
    names = {'fixed', 'thermostat', 'aware', 'plan', 'always shut'};
    models = {'fixed', 'thermostat', 'aware', 'plan', 'fixed'}; used = [1 2 5 13 1];
    for size_now = unique(s(:, 2))'
        s(end + 1, :) = [5 size_now 104 0.12 zeros(1, 12)];           % 0.12 is as far as the louvres close
    end
    n = size(s, 1); lap = zeros(n, 1); peak = lap; share = lap; fine = lap;
    for k = 1:5
        i = find(s(:, 1) == k); o = struct('size', s(i, 2)); d = s(i, 4:3 + used(k));
        r = lap_model(models{k}, d, o); lap(i) = r.lap; peak(i) = r.peak; share(i) = r.share;
        o.ds = 1; r = lap_model(models{k}, d, o); fine(i) = r.lap;    % half the step length
    end
    thermostat = zeros(n, 1);                                         % the row each one is compared with
    for i = 1:n, thermostat(i) = find(s(:, 1) == 2 & s(:, 2) == s(i, 2) & s(:, 3) == s(i, 3)); end
    gain = lap(thermostat) - lap; gain_fine = fine(thermostat) - fine;

    fid = fopen(fullfile(data, 'results.csv'), 'w');
    fprintf(fid, 'control,radiator_size,limit_C,lap_s,gain_over_thermostat_s,hottest_coolant_C,cooling_share_of_drag_pct\n');
    fprintf('%-12s %5s %7s %10s %22s %9s %14s\n', 'control', 'size', 'limit', 'lap', 'gain over thermostat', 'hottest', 'cooling drag');
    for i = 1:n
        fprintf(fid, '%s,%.1f,%.0f,%.3f,%.3f,%.2f,%.1f\n', names{s(i, 1)}, s(i, 2:3), lap(i), gain(i), peak(i), 100 * share(i));
        fprintf('%-12s %5.1f %5.0f C %8.3f s %+20.3f s %7.1f C %12.1f %%\n', names{s(i, 1)}, s(i, 2:3), lap(i), gain(i), peak(i), 100 * share(i));
    end
    fclose(fid);

    % Lap times shift a little with the step length. What matters is that the gains do not.
    fid = fopen(fullfile(data, 'checks.csv'), 'w');
    fprintf(fid, 'control,radiator_size,limit_C,lap_with_2m_steps_s,lap_with_1m_steps_s,gain_2m_s,gain_1m_s\n');
    for i = 1:n
        fprintf(fid, '%s,%.1f,%.0f,%.4f,%.4f,%.4f,%.4f\n', names{s(i, 1)}, s(i, 2:3), lap(i), fine(i), gain(i), gain_fine(i));
    end
    fclose(fid);
    fprintf('\nHalving the step length changes the gains by at most %.3f s\n', max(abs(gain - gain_fine)));
end
