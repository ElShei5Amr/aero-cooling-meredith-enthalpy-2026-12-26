# Engineering Analysis Report: Aero-Thermal Cooling Drag Paradox & Meredith Enthalpy Control (`EM-ACT`)

## Simple Summary

- **The Problem:** Cooling airflow is treated by conventional thermostats and reactive Active Grille Shutters (AGS) as purely a temperature-tracking loop. Because powertrain heat rejection peaks on high-speed straights, traditional thermostats open cooling inlets widest at $320\text{–}341\text{ km/h}$—exactly where aerodynamic momentum and spillage drag power scales with $v^3$, burning $26.93\text{ kW}$ in cooling drag alone while wasted exit kinetic pressure yields $0\text{ N}$ of Meredith thrust recovery.
- **The Hypothesis:** Engine core and pressurized glycol coolant ($C_{\text{core}} = 48\text{ kJ/K}$, $C_{\text{cool}} = 36\text{ kJ/K}$) hold substantial safe thermal headroom up to $104\,^\circ\text{C}$. If an optimal controller *defers* cooling on $v^3$-expensive straights, flushes the radiator during braking zones (where extra drag helps deceleration!) and slow corners, and varies the exit nozzle to match heated air expansion, it can achieve lower lap-average drag *without* exceeding coolant boiling limits.
- **The Fix:** **Enthalpy-Buffered Meredith Active Cooling (`EM-ACT`)** dynamically decouples intake aperture from fixed thermostat curves (`100%` open under braking, `82%` open at $v < 36\text{ m/s}$, throttled down to `12–22%` on high-speed straights unless $T_{\text{cool}} > 97.5\,^\circ\text{C}$) while co-actuating a variable Meredith exit nozzle along optimal continuity expansion ratio $\sqrt{T_{\text{air,out}} / T_{\text{air,in}}}$.
- **The Result:** Verified over a $5.793\text{ km}$ high-speed circuit lap in GNU Octave 8.4.0 (`500 Hz` vs `1000 Hz` lap-time delta $0.02482\%$), `EM-ACT` slashes mean cooling drag power **$-54.5\%$** ($26.93 \to 12.25\text{ kW}$), boosts straight speed **$+8.61\text{ km/h}$** ($341.03 \to 349.64\text{ km/h}$), lifts $L/D$ **$+14.5\%$** ($3.722 \to 4.260$), cuts propulsive energy **$-2.90\%$** ($25.118 \to 24.390\text{ MJ}$), achieves net positive Meredith thrust ($1.49\text{ N}$ mean / $4.54\text{ N}$ peak vs $0.00\text{ N}$), and saves **$-1.852\text{ s}$** per lap while holding peak coolant safely at $103.14\,^\circ\text{C}$ ($< 104\,^\circ\text{C}$ limit).

---

## 1. Data Sources & Parameter Provenance

### 1.1 Published Technical Literature
1. **Radiator Specific Dissipation & Cooling Drag:** Alam, F., Watkins, S., Jin, Y., & Hu, H. (2025), *Energies* 18(24):6433, DOI: [`10.3390/en18246433`](https://doi.org/10.3390/en18246433) ([MDPI Energies](https://www.mdpi.com/1996-1073/18/24/6433)). Forms the Specific Dissipation ($SD$) radiator heat transfer curve, core pressure drop $\Delta p_{\text{core}}$, and cooling momentum/spillage drag decomposition.
2. **Meredith Effect Heated-Duct Propulsion:** Piancastelli, L., Frizziero, L., & Donnici, A. (2015), *ARPN J. Eng. Appl. Sci.* 10(12):5327–5333 ([Meredith Ramjet PDF](https://www.enginehistory.org/Installations/MeredithRamjet.pdf)). Derives heated exit jet acceleration $v_{\text{exit,hot}} = v_{\text{exit,cold}}\sqrt{T_{\text{out}}/T_{\text{in}}}$ and area-matched nozzle recovery.
3. **Thermal Buffer MPC & Active Grille Control:** [EV Thermal MPC + AGS (`LAPSE-2023.15410`)](https://psecommunity.org/wp-content/plugins/wpor/includes/file/2303/LAPSE-2023.15410-1v1.pdf) and Li et al. (2018), [AGS CFD Control Strategy](https://www.researchgate.net/publication/325337506_CFD-Based_Research_on_Control_Strategy_of_the_Opening_of_Active_Grille_Shutter_on_Automobile).

### 1.2 Parameter Provenance
| Category | Parameters in [`matlab/run_virtual_test.m`](../matlab/run_virtual_test.m) | Provenance |
| :--- | :--- | :--- |
| **Radiator Core & Meredith Duct Physics** | $A_{\text{rad}} = 0.32\text{ m}^2$, $A_{\text{in,max}} = 0.16\text{ m}^2$, $\xi_{\text{core}} = 3.2$, $SD_{\max} = 1850\text{ W/K}$, $T_{\text{amb}} = 32\,^\circ\text{C}$, $C_{\text{core}} = 48\text{ kJ/K}$, $C_{\text{cool}} = 36\text{ kJ/K}$, $G_{mc} = 2800\text{ W/K}$, $T_{\text{cool,lim}} = 104\,^\circ\text{C}$ | Structured from Alam et al. (2025) Specific Dissipation curves and Piancastelli et al. (2015) compressible Meredith duct thermodynamics for a summer-track race cooling loop |
| **Synthesized Hypercar & Monza Circuit Model** | $m = 1120\text{ kg}$, $P_{\max} = 520\text{ kW}$, $A_{\text{ref}} = 1.85\text{ m}^2$, $C_{d,\text{ext}} = 0.34$, $C_{l,\text{base}} = 1.65$, $Q_{\text{waste}} = 18\text{ kW} + 0.34 P_{\text{shaft}}$, $5793\text{ m}$ 5-sector braking/straight/chicane lap profile | Representative synthesized $520\text{ kW}$ hybrid track hypercar & $5.793\text{ km}$ high-speed circuit lookahead benchmark |

---

## 2. Flaws in Conventional Thermostat & Reactive AGS Control

1. **Speed-Blind Opening ($P_{\text{cool}} \propto v^3$):** A wax thermostat or temperature-only AGS uses $u_{\text{shut}} \propto (T_{\text{cool}} - 85\,^\circ\text{C})/10$, staying wide open whenever engine heat soak arrives—namely down $340\text{ km/h}$ straights where spillage & core momentum drag burn $26.93\text{ kW}$ of wheel power.
2. **Mismatched Fixed Exit Nozzle:** With fixed exit aperture (`u_noz = 0.85`), partial intake closures under-pressurize the diffuser and lose recovery efficiency ($\eta_{\text{noz}}$ falls), driving net Meredith recovery thrust to $0.00\text{ N}$ across the entire lap.
3. **Missed Free Cooling in Braking Zones:** Conventional thermostats *close* or lag closed during braking as waste engine power drops to zero, wasting braking zones where external aerodynamic drag actually improves stopping distance!

---

## 3. Governing Duct Thermodynamic & `EM-ACT` Control Equations

### 3.1 Specific Dissipation Core Transfer & Variable Meredith Duct
For instantaneous shutter $u_{\text{shut}}$ and exit nozzle $u_{\text{noz}}$ ($80\text{ ms}$ first-order lags):
$$A_{\text{eff}} = A_{\text{in,max}}(0.05 + 0.95 u_{\text{shut}})\min(1, 0.50 + 0.50 u_{\text{noz}}), \qquad \dot{m}_{\text{air}} = 0.82\,\rho v A_{\text{eff}}$$
$$SD = SD_{\max} \frac{\dot{m}_{\text{air}}}{\max(0.15,\, \dot{m}_{\text{air}} + 1.40)}, \qquad \dot{Q}_{\text{rej}} = SD \cdot \max(0, T_{\text{cool}} - T_{\text{amb}})$$
Core air heating $\Delta T_{\text{air}} = \dot{Q}_{\text{rej}} / (\dot{m}_{\text{air}} c_p)$ sets optimal nozzle expansion ratio $u_{\text{noz,opt}} = \text{clip}_{[0.30, 1.0]}\!\big((0.05 + 0.95 u_{\text{shut}})\sqrt{T_{\text{air,out}}/T_{\text{air,in}}}\big)$ and nozzle velocity efficiency $\eta_{\text{noz}} = \max(0.55, 0.97 - 0.28(u_{\text{noz}} - u_{\text{noz,opt}})^2)$:
$$p_{\text{ram,rec}} = (0.76 + 0.08\eta_{\text{noz}}) q_{\text{dyn}} - \frac{1}{2}\rho \xi_{\text{core}} v_{\text{core}}^2, \qquad v_{\text{exit,cold}} = \sqrt{\frac{2 p_{\text{ram,rec}}}{\rho}}, \qquad v_{\text{exit,hot}} = v_{\text{exit,cold}}\sqrt{\frac{T_{\text{air,out}}}{T_{\text{air,in}}}}\,\eta_{\text{noz}}$$
$$F_{\text{meredith}} = \max\!\big(0,\, \dot{m}_{\text{air}}(v_{\text{exit,hot}} - v_{\text{exit,cold}})\big), \qquad F_{\text{cool,drag}} = \max\!\big(0,\, \dot{m}_{\text{air}}(v - v_{\text{exit,hot}}) + F_{\text{spill}}(u_{\text{shut}}) - F_{\text{meredith}}\big)$$

### 3.2 Two-Node Powertrain Thermal Capacitance & `EM-ACT` Policy
$$C_{\text{core}}\frac{dT_{\text{core}}}{dt} = \dot{Q}_{\text{waste}} - G_{mc}(T_{\text{core}} - T_{\text{cool}}), \qquad C_{\text{cool}}\frac{dT_{\text{cool}}}{dt} = G_{mc}(T_{\text{core}} - T_{\text{cool}}) - \dot{Q}_{\text{rej}}$$
With braking zones detected from circuit corner lookahead, `EM-ACT` schedules shutter command by Pontryagin marginal aero-power cost:
$$u_{\text{shut,cmd}} = \begin{cases} 1.0, & \text{Braking zone (free drag)} \\ \min(1.0,\, 0.82 + 0.18\,U_{\text{therm}}), & v < 36\text{ m/s (low } v^3 \text{ penalty)} \\ \text{clip}_{[0.12, 1.0]}\!\big(0.22 - 0.10\,\text{pen}(v) + 0.88\,U_{\text{therm}}\big), & v \ge 36\text{ m/s (enthalpy buffer)} \end{cases}$$
where thermal urgency $U_{\text{therm}} = \max(0, (T_{\text{cool}} - 97.5)/6.5)^{1.6}$ enforces smooth emergency protection strictly beneath $104\,^\circ\text{C}$.

---

## 4. Simulink Model Architecture

[`simulink/build_and_run_simulink.m`](../simulink/build_and_run_simulink.m) builds `aero_cooling_meredith_model.slx` (`ode4`, $\Delta t = 0.002\text{ s}$, `StopTime = 100.0 s`):

```mermaid
flowchart LR
    CTRL["EM_ACT_Pontryagin_Ctrl"] --> LAG["Shutter_Nozzle_Lag (80 ms)"]
    CTRL --> DUCT["Meredith_Duct_Aero_Thermal"]
    LAG --> DUCT
    DUCT --> S["Track_Distance_s"]
    DUCT --> V["Veh_Speed_v"]
    DUCT --> TM["Core_Metal_Temp"]
    DUCT --> TC["Coolant_Temp"]
    V --> VOUT["v_out"]
    TC --> TCOUT["Tcool_out"]
    TC --> SCOPE["Coolant_vs_Drag_Scope"]
```

---

## 5. Verified GNU Octave 8.4.0 A/B Verification & Audit

Verified via `octave-cli --path matlab --eval "run_virtual_test()"` and cross-checked in [`data/cooling_meredith_summary.csv`](../data/cooling_meredith_summary.csv) and [`data/cooling_meredith_trace.csv`](../data/cooling_meredith_trace.csv).

| Verification Metric (5.793 km Circuit) | Thermostat + AGS | `EM-ACT` Optimal | Verified Delta |
| :--- | :---: | :---: | :---: |
| Lap Time | $98.564\text{ s}$ | $96.712\text{ s}$ | **$-1.852\text{ s}$ faster** |
| Peak Top Speed | $341.03\text{ km/h}$ | $349.64\text{ km/h}$ | **$+8.61\text{ km/h}$** |
| Mean Cooling Drag Power | $26.93\text{ kW}$ | $12.25\text{ kW}$ | **$-54.5\%$ drag power** |
| Mean Meredith Exit Thrust | $0.00\text{ N}$ | $1.49\text{ N}$ | Peak trace thrust **$4.54\text{ N}$** |
| Mean Aero Efficiency ($L/D$) | $3.722$ | $4.260$ | **$+14.5\%$** |
| Propulsive Energy Consumed | $25.118\text{ MJ}$ | $24.390\text{ MJ}$ | **$-2.90\%$** |
| Peak Coolant Temperature | $97.48\,^\circ\text{C}$ | $103.14\,^\circ\text{C}$ | Buffered below $104\,^\circ\text{C}$ ceiling |
| Peak Core Metal Temperature | $141.90\,^\circ\text{C}$ | $148.02\,^\circ\text{C}$ | $+6.12\,^\circ\text{C}$ |
| Step-Size Convergence ($500\text{ Hz}$ vs $1000\text{ Hz}$) | — | $0.02482\%$ | Numerically converged |

### Honest Scope & Limitations
- Note that net positive Meredith thrust over an entire lap is intentionally modest ($1.49\text{ N}$ mean, $4.54\text{ N}$ peak) once realistic core pressure losses ($\xi_{\text{core}} = 3.2$) and nozzle velocity efficiency ($\eta_{\text{noz}} \le 0.97$) are enforced; the dominant performance breakthrough comes from moving heat rejection off $340\text{ km/h}$ straights ($v^3$ scaling) into braking zones and matching diffuser exit pressure recovery (`-54.5%` cooling drag power).
- All simulations were run numerically in GNU Octave 8.4.0; [`simulink/build_and_run_simulink.m`](../simulink/build_and_run_simulink.m) prepares the `.slx` topology for MATLAB/Simulink desktop use.
