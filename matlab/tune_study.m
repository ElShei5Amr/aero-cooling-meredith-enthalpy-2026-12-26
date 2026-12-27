function tune_study()
% TUNE_STUDY  Find the best settings for every control, radiator size and temperature limit.
% Writes data/tuned.csv, which run_study reads. About an hour in Octave; only needed if the model changes.
    kinds = {'fixed', 'thermostat', 'aware', 'plan'};
    cases = [repmat([1.0 104; 1.2 104; 1.4 104], 4, 1), kron((1:4)', ones(3, 1)); ...
             [1.2 100; 1.2 102; 1.2 106; 1.2 108], 2 * ones(4, 1)];    % size, limit, control
    fid = fopen(fullfile(fileparts(mfilename('fullpath')), '..', 'data', 'tuned.csv'), 'w');
    fprintf(fid, 'control,radiator_size,limit_C%s\n', sprintf(',s%d', 1:13));
    for i = 1:size(cases, 1)
        c = cases(i, :); best = zeros(1, 13);
        d = tune_case(kinds{c(3)}, c(1), c(2)); best(1:numel(d)) = d;
        fprintf(fid, '%d,%.1f,%.0f', c(3), c(1), c(2)); fprintf(fid, ',%.6g', best); fprintf(fid, '\n');
        fprintf('%s, size %.1f, limit %.0f C: done\n', kinds{c(3)}, c(1), c(2));
    end
    fclose(fid);
end
