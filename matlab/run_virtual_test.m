function run_virtual_test()
%% Aero-Thermal Cooling Drag Paradox & Meredith-Effect Enthalpy-Buffered Control (EM-ACT)
% Virtual Physics A/B Test:
%   Baseline : Standard Thermostat Active Grille Shutter (myopic T_cool threshold)
%   EM-ACT   : Pontryagin Enthalpy-Buffered Shutter + Variable Meredith Exit Nozzle
%
% Compatible with MATLAB (R2020b+) and GNU Octave (6.0+, verified on 8.4.0).

clc;
fprintf('===========================================================================\n');
fprintf('  Aero-Thermal Cooling Drag Paradox & Meredith Enthalpy Control (A/B Test)\n');
fprintf('===========================================================================\n\n');

%% Execute A/B High-Speed Circuit Lap (5.793 km Monza-Benchmark Profile)
res_base = run_circuit_lap('baseline', 0.002);
res_act  = run_circuit_lap('em_act',   0.002);

%% Numerical Convergence Cross-Check (500 Hz vs 1000 Hz)
res_act_fine = run_circuit_lap('em_act', 0.001);
conv_err_pct = 100.0 * abs(res_act.lap_time_s - res_act_fine.lap_time_s) / res_act_fine.lap_time_s;

%% Print Quantitative Comparison
fprintf('--- High-Speed Circuit Lap Summary (5.793 km, 520 kW Hybrid Hypercar) ---\n');
fprintf('Lap Time                 : Thermostat = %7.3f s    | EM-ACT = %7.3f s    (%+.3f s)\n', ...
        res_base.lap_time_s, res_act.lap_time_s, res_act.lap_time_s - res_base.lap_time_s);
fprintf('Peak Top Speed (Straight): Thermostat = %7.2f km/h | EM-ACT = %7.2f km/h (%+.2f km/h)\n', ...
        res_base.peak_v_kmh, res_act.peak_v_kmh, res_act.peak_v_kmh - res_base.peak_v_kmh);
fprintf('Mean Cooling Drag Power  : Thermostat = %7.2f kW   | EM-ACT = %7.2f kW   (%+.1f%%)\n', ...
        res_base.mean_Pcool_kW, res_act.mean_Pcool_kW, ...
        100 * (res_act.mean_Pcool_kW - res_base.mean_Pcool_kW) / res_base.mean_Pcool_kW);
fprintf('Meredith Thrust Recovery : Thermostat = %7.2f N    | EM-ACT = %7.2f N    (%+.1f%%)\n', ...
        res_base.mean_Fmeredith_N, res_act.mean_Fmeredith_N, ...
        100 * (res_act.mean_Fmeredith_N - res_base.mean_Fmeredith_N) / max(1.0, res_base.mean_Fmeredith_N));
fprintf('Mean Aero Efficiency L/D : Thermostat = %7.3f      | EM-ACT = %7.3f      (%+.1f%%)\n', ...
        res_base.mean_LD, res_act.mean_LD, ...
        100 * (res_act.mean_LD - res_base.mean_LD) / res_base.mean_LD);
fprintf('Total Propulsive Energy  : Thermostat = %7.3f MJ   | EM-ACT = %7.3f MJ   (%+.2f%%)\n', ...
        res_base.energy_MJ, res_act.energy_MJ, ...
        100 * (res_act.energy_MJ - res_base.energy_MJ) / res_base.energy_MJ);
fprintf('Peak Coolant Temperature : Thermostat = %7.2f C    | EM-ACT = %7.2f C    (%+.2f C)\n', ...
        res_base.peak_Tcool, res_act.peak_Tcool, res_act.peak_Tcool - res_base.peak_Tcool);
fprintf('Peak Core Metal Temp     : Thermostat = %7.2f C    | EM-ACT = %7.2f C    (%+.2f C)\n', ...
        res_base.peak_Tcore, res_act.peak_Tcore, res_act.peak_Tcore - res_base.peak_Tcore);
fprintf('Grid Convergence Check (500Hz vs 1000Hz lap-time delta): %.5f%%\n\n', conv_err_pct);

%% Save CSV Outputs
out_dir = fullfile(fileparts(mfilename('fullpath')), '..', 'data');
if ~exist(out_dir, 'dir'), mkdir(out_dir); end

sum_path = fullfile(out_dir, 'cooling_meredith_summary.csv');
fid = fopen(sum_path, 'w');
fprintf(fid, 'mode,lap_time_s,peak_v_kmh,mean_cooling_drag_kW,mean_meredith_recovery_N,mean_LD,energy_MJ,peak_Tcool_C,peak_Tcore_C\n');
fprintf(fid, 'thermostat_ags,%.4f,%.3f,%.3f,%.2f,%.4f,%.4f,%.2f,%.2f\n', ...
        res_base.lap_time_s, res_base.peak_v_kmh, res_base.mean_Pcool_kW, ...
        res_base.mean_Fmeredith_N, res_base.mean_LD, res_base.energy_MJ, ...
        res_base.peak_Tcool, res_base.peak_Tcore);
fprintf(fid, 'em_act,%.4f,%.3f,%.3f,%.2f,%.4f,%.4f,%.2f,%.2f\n', ...
        res_act.lap_time_s, res_act.peak_v_kmh, res_act.mean_Pcool_kW, ...
        res_act.mean_Fmeredith_N, res_act.mean_LD, res_act.energy_MJ, ...
        res_act.peak_Tcool, res_act.peak_Tcore);
fclose(fid);

trace_path = fullfile(out_dir, 'cooling_meredith_trace.csv');
fid2 = fopen(trace_path, 'w');
fprintf(fid2, 'dist_m,base_v_kmh,em_v_kmh,base_shutter,em_shutter,base_Tcool_C,em_Tcool_C,base_Pcool_kW,em_Pcool_kW,em_Fmeredith_N\n');
n_tr = min(length(res_base.log_s), length(res_act.log_s));
for i = 1:n_tr
    fprintf(fid2, '%.1f,%.2f,%.2f,%.3f,%.3f,%.2f,%.2f,%.2f,%.2f,%.2f\n', ...
            res_base.log_s(i), res_base.log_v(i), res_act.log_v(i), ...
            res_base.log_shutter(i), res_act.log_shutter(i), ...
            res_base.log_Tc(i), res_act.log_Tc(i), ...
            res_base.log_Pc(i), res_act.log_Pc(i), res_act.log_Fm(i));
end
fclose(fid2);
fprintf('Saved summary CSV to: %s\nSaved trace CSV to  : %s\n', sum_path, trace_path);
end

function res = run_circuit_lap(mode, dt)
    is_em = strcmp(mode, 'em_act');

    m = 1120.0; g = 9.81; rho = 1.225; cp_air = 1005.0;
    A_ref = 1.85; Cd_ext = 0.34; Cl_base = 1.65; Crr = 0.011;
    P_max = 520000.0; F_trac_max = 12800.0; mu_brake = 1.65;

    % Authentic race cooling system: ~34% of shaft power rejected to coolant/oil
    % (remaining rejected via exhaust gas), sized to operate near 94-103 C on summer track
    A_rad = 0.32; A_in_max = 0.16; xi_core = 3.2; SD_max = 1850.0; T_amb = 32.0;
    C_core = 48000.0; C_cool = 36000.0; G_mc = 2800.0; T_cool_lim = 104.0;

    S_len = 5793.0;
    s = 0.0; v = 68.0; t = 0.0;
    T_core = 106.0; T_cool = 94.0; u_shut = 0.55; u_noz = 0.70;

    sum_Pcool = 0.0; sum_Fm = 0.0; sum_LD = 0.0; energy_J = 0.0;
    peak_v = 0.0; peak_Tcool = 0.0; peak_Tcore = 0.0; steps = 0;

    next_log_s = 0.0; log_idx = 0;
    n_log_est = ceil(S_len / 25.0) + 2;
    res.log_s = zeros(1, n_log_est); res.log_v = zeros(1, n_log_est);
    res.log_shutter = zeros(1, n_log_est); res.log_Tc = zeros(1, n_log_est);
    res.log_Pc = zeros(1, n_log_est); res.log_Fm = zeros(1, n_log_est);

    while s < S_len && t < 160.0
        steps = steps + 1;
        q_dyn = 0.5 * rho * v^2;

        [v_lim_now, dist_to_brake, v_next_corner] = track_lookahead(s);
        a_brk_cap = mu_brake * g + (q_dyn * A_ref * Cl_base * 0.9 / m);
        d_req = max(0.0, (v^2 - v_next_corner^2) / (2.0 * a_brk_cap));
        is_braking = (dist_to_brake <= d_req + 12.0) && (v > v_next_corner + 1.5);

        if is_braking
            throttle = 0.0;
        elseif v >= v_lim_now - 0.5
            throttle = 0.52;
        else
            throttle = 1.0;
        end

        if ~is_em
            % Baseline Thermostat + Reactive AGS: opens aggressively above 85 C regardless of speed
            cmd_shut = min(1.0, max(0.20, 0.25 + (T_cool - 85.0) / 10.0));
            cmd_noz  = 0.85;
        else
            % EM-ACT: Pontryagin Enthalpy-Buffered Shutter + Variable Meredith Nozzle
            thermal_urg = max(0.0, (T_cool - 97.5) / 6.5)^1.6;
            if is_braking
                cmd_shut = 1.0; % Dump stored enthalpy during braking (aero drag is free)
            elseif v < 36.0
                cmd_shut = min(1.0, 0.82 + 0.18 * thermal_urg);
            else
                speed_pen = min(1.0, (v - 36.0) / 48.0);
                cmd_shut = max(0.12, min(1.0, 0.22 - 0.10 * speed_pen + 0.88 * thermal_urg));
            end
            cmd_noz = min(1.0, max(0.30, (0.05 + 0.95 * cmd_shut) * 1.09));
        end

        u_shut = u_shut + (dt / 0.08) * (cmd_shut - u_shut);
        u_noz  = u_noz  + (dt / 0.08) * (cmd_noz - u_noz);

        A_flow_eff = A_in_max * (0.05 + 0.95 * u_shut) * min(1.0, 0.50 + 0.50 * u_noz);
        v_core = v * (A_flow_eff / A_rad) * 0.82;
        m_dot  = rho * A_rad * v_core;

        SD_curr = SD_max * (m_dot / max(0.15, m_dot + 1.40));
        Q_rej   = SD_curr * max(0.0, T_cool - T_amb);

        dT_air = Q_rej / max(0.08, m_dot * cp_air);
        T_air_in  = T_amb + 273.15;
        T_air_out = T_air_in + dT_air;

        u_noz_opt = min(1.0, max(0.30, (0.05 + 0.95 * u_shut) * sqrt(T_air_out / T_air_in)));
        eta_noz   = max(0.55, 0.97 - 0.28 * (u_noz - u_noz_opt)^2);
        dp_core   = 0.5 * rho * xi_core * v_core^2;
        p_ram_rec = (0.76 + 0.08 * eta_noz) * q_dyn - dp_core;
        if p_ram_rec > 0.0 && u_shut > 0.05
            v_exit_cold = sqrt(2.0 * p_ram_rec / rho);
            v_exit_hot  = v_exit_cold * sqrt(T_air_out / T_air_in) * eta_noz;
            F_meredith  = max(0.0, m_dot * (v_exit_hot - v_exit_cold));
        else
            v_exit_hot = 0.55 * v;
            F_meredith = 0.0;
        end

        F_mom_drag   = m_dot * max(0.0, v - v_exit_hot);
        F_spill_drag = q_dyn * A_ref * (0.052 * u_shut + 0.008 * (1.0 - u_shut));
        F_cool_drag  = max(0.0, F_mom_drag + F_spill_drag - F_meredith);

        Cl_eff = Cl_base * (1.0 - 0.025 * u_shut);
        F_drag_ext = q_dyn * A_ref * Cd_ext;
        F_drag_tot = F_drag_ext + F_cool_drag;
        F_down     = q_dyn * A_ref * Cl_eff;
        Fz_tot     = m * g + F_down;

        if is_braking
            F_drive = -min(1.85 * Fz_tot, 2.2 * m * g);
            P_shaft = 0.0;
            Q_waste = 22000.0;
        else
            F_drive_raw = min(F_trac_max, (P_max * throttle) / max(10.0, v));
            if throttle < 0.9
                F_drive_raw = min(F_drive_raw, max(0.0, 2800.0 * (v_lim_now - v) + F_drag_tot));
            end
            F_drive = F_drive_raw;
            P_shaft = F_drive * v;
            Q_waste = 18000.0 + 0.34 * P_shaft;
        end

        ax = (F_drive - F_drag_tot - Crr * Fz_tot) / m;
        v  = max(15.0, v + ax * dt);
        s  = s + v * dt;
        t  = t + dt;

        dT_core = (Q_waste - G_mc * (T_core - T_cool)) / C_core;
        dT_cool = (G_mc * (T_core - T_cool) - Q_rej) / C_cool;
        T_core  = T_core + dT_core * dt;
        T_cool  = T_cool + dT_cool * dt;

        sum_Pcool  = sum_Pcool + (F_cool_drag * v) / 1000.0;
        sum_Fm     = sum_Fm + F_meredith;
        sum_LD     = sum_LD + (F_down / max(1.0, F_drag_tot));
        energy_J   = energy_J + P_shaft * dt;
        peak_v     = max(peak_v, v * 3.6);
        peak_Tcool = max(peak_Tcool, T_cool);
        peak_Tcore = max(peak_Tcore, T_core);

        if s >= next_log_s && log_idx < n_log_est
            log_idx = log_idx + 1;
            res.log_s(log_idx)       = s;
            res.log_v(log_idx)       = v * 3.6;
            res.log_shutter(log_idx) = u_shut;
            res.log_Tc(log_idx)      = T_cool;
            res.log_Pc(log_idx)      = (F_cool_drag * v) / 1000.0;
            res.log_Fm(log_idx)      = F_meredith;
            next_log_s = next_log_s + 25.0;
        end
    end

    res.log_s = res.log_s(1:log_idx); res.log_v = res.log_v(1:log_idx);
    res.log_shutter = res.log_shutter(1:log_idx); res.log_Tc = res.log_Tc(1:log_idx);
    res.log_Pc = res.log_Pc(1:log_idx); res.log_Fm = res.log_Fm(1:log_idx);

    res.lap_time_s       = t;
    res.peak_v_kmh       = peak_v;
    res.mean_Pcool_kW    = sum_Pcool / steps;
    res.mean_Fmeredith_N = sum_Fm / steps;
    res.mean_LD          = sum_LD / steps;
    res.energy_MJ        = energy_J / 1e6;
    res.peak_Tcool       = peak_Tcool;
    res.peak_Tcore       = peak_Tcore;
end

function [v_lim, dist_to_brake, v_next] = track_lookahead(s)
    if s < 1150.0
        v_lim = 105.0; dist_to_brake = 1150.0 - s; v_next = 23.0;
    elseif s < 1420.0
        v_lim = 23.0; dist_to_brake = 999.0; v_next = 23.0;
    elseif s < 2520.0
        v_lim = 105.0; dist_to_brake = 2520.0 - s; v_next = 26.5;
    elseif s < 2780.0
        v_lim = 26.5; dist_to_brake = 999.0; v_next = 26.5;
    elseif s < 3500.0
        v_lim = 46.0; dist_to_brake = 999.0; v_next = 46.0;
    elseif s < 4480.0
        v_lim = 105.0; dist_to_brake = 4480.0 - s; v_next = 43.0;
    elseif s < 4880.0
        v_lim = 43.0; dist_to_brake = 999.0; v_next = 43.0;
    elseif s < 5480.0
        v_lim = 105.0; dist_to_brake = 5480.0 - s; v_next = 49.0;
    else
        v_lim = 49.0; dist_to_brake = 999.0; v_next = 49.0;
    end
end
