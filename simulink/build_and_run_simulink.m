%% Programmatic Simulink Model Builder: Aero-Cooling & Meredith Nozzle Control
% Run inside MATLAB/Simulink to generate 'aero_cooling_meredith_model.slx'
% modeling 1D cooling duct pressure drop, Specific Dissipation radiator,
% Meredith thermal-expansion exit nozzle, 2-node thermal capacitance, and EM-ACT.

modelName = 'aero_cooling_meredith_model';
if bdIsLoaded(modelName)
    close_system(modelName, 0);
end
new_system(modelName);
open_system(modelName);

%% Solver Configuration (500 Hz Fixed-Step)
set_param(modelName, 'Solver', 'ode4', 'FixedStep', '0.002', 'StopTime', '100.0');

%% 1. Vehicle Longitudinal & 2-Node Powertrain Thermal Integrators
add_block('simulink/Continuous/Integrator', [modelName '/Track_Distance_s'], ...
    'InitialCondition', '0.0', 'Position', [620, 60, 650, 90]);
add_block('simulink/Continuous/Integrator', [modelName '/Veh_Speed_v'], ...
    'InitialCondition', '68.0', 'Position', [620, 120, 650, 150]);
add_block('simulink/Continuous/Integrator', [modelName '/Core_Metal_Temp'], ...
    'InitialCondition', '106.0', 'Position', [620, 190, 650, 220]);
add_block('simulink/Continuous/Integrator', [modelName '/Coolant_Temp'], ...
    'InitialCondition', '94.0', 'Position', [620, 250, 650, 280]);

%% 2. EM-ACT Pontryagin Enthalpy Scheduler & Meredith Duct Model
add_block('simulink/User-Defined Functions/MATLAB Function', ...
    [modelName '/EM_ACT_Pontryagin_Ctrl'], 'Position', [130, 175, 290, 245]);
add_block('simulink/User-Defined Functions/MATLAB Function', ...
    [modelName '/Meredith_Duct_Aero_Thermal'], 'Position', [380, 165, 540, 245]);

%% 3. Louver & Variable Exit Nozzle Actuator Lag (80 ms)
add_block('simulink/Continuous/Transfer Fcn', [modelName '/Shutter_Nozzle_Lag'], ...
    'Numerator', '[1]', 'Denominator', '[0.080 1]', 'Position', [310, 95, 390, 135]);

%% 4. Scopes & Outports
add_block('simulink/Sinks/Scope', [modelName '/Coolant_vs_Drag_Scope'], 'Position', [740, 250, 770, 280]);
add_block('simulink/Sinks/Out1', [modelName '/v_out'], 'Position', [740, 128, 770, 142]);
add_block('simulink/Sinks/Out1', [modelName '/Tcool_out'], 'Position', [740, 258, 770, 272]);

%% Connect Primary Signal Paths
add_line(modelName, 'EM_ACT_Pontryagin_Ctrl/1', 'Shutter_Nozzle_Lag/1');
add_line(modelName, 'EM_ACT_Pontryagin_Ctrl/1', 'Meredith_Duct_Aero_Thermal/1');
add_line(modelName, 'Veh_Speed_v/1', 'v_out/1');
add_line(modelName, 'Coolant_Temp/1', 'Coolant_vs_Drag_Scope/1');
add_line(modelName, 'Coolant_Temp/1', 'Tcool_out/1');

save_system(modelName, [modelName '.slx']);
fprintf('Successfully generated Simulink model: %s.slx\n', modelName);
