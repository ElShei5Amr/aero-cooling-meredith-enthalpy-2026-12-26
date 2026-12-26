# Aero-Thermal Cooling Drag Paradox & Meredith Enthalpy Control (`EM-ACT`)

> [!IMPORTANT]
> **Numerical Execution & Model Scope:** All lap-level coupled aerodynamics, radiator specific-dissipation, and Meredith duct enthalpy simulations in [`matlab/run_virtual_test.m`](matlab/run_virtual_test.m) were executed and verified in **GNU Octave 8.4.0**. [`simulink/build_and_run_simulink.m`](simulink/build_and_run_simulink.m) programmatically constructs the MATLAB/Simulink diagram (`aero_cooling_meredith_model.slx`) for desktop MATLAB/Simulink environments and was not executed on this Linux VM.

## Simple Summary

- **The Problem:** High-speed racecars and hybrid hypercars suffer a severe aero-thermal drag penalty ("cooling drag paradox"). A dumb wax thermostat or temperature-reactive Active Grille Shutter (AGS) opens the radiator duct wide as soon as coolant passes $\sim 85\text{–}93\,^\circ\text{C}$—which keeps cooling shutters nearly wide open on $340\text{ km/h}$ full-power straights where cooling momentum & spillage drag power scales as $v^3$ ($26.93\text{ kW}$ wasted!), while leaving exit ducts fixed so zero net Meredith jet recovery is captured.
- **The Hypothesis:** Coolant and engine block heat capacity ($C_{\text{cool}} = 36\text{ kJ/K}$, $C_{\text{core}} = 48\text{ kJ/K}$) act as an aerodynamic battery. By temporarily banking thermal enthalpy on high-speed straights (allowing pressurized coolant to climb cleanly inside `[94 C, 104 C]` while sealing the front intake shutter), rejecting peak heat *for free* during braking zones and low-speed corners (where cooling drag power $\propto v^3$ is tiny or aids stopping), and dynamically matching a variable Meredith exit nozzle to thermal air expansion, a car can both run cooler where needed and slash cooling drag by over half.
- **The Fix:** **Enthalpy-Buffered Meredith Active Cooling (`EM-ACT`)** schedules inlet louvers and variable exit nozzles jointly (`80 ms` servos): holding inlet shutter closed down to $12\text{–}22\%$ on high-speed straights until $T_{\text{cool}}$ approaches $97.5\text{–}104\,^\circ\text{C}$, opening $100\%$ under braking and $82\%$ below $36\text{ m/s}$, and continuously tracking continuity-optimal exit area $u_{\text{noz,opt}} = A_{\text{eff}}\sqrt{T_{\text{air,out}}/T_{\text{air,in}}}$ to maximize nozzle discharge efficiency $\eta_{\text{noz}}$ and Meredith thermal thrust.
- **The Result:** Across a $5.793\text{ km}$ high-speed Monza benchmark lap ($520\text{ kW}$ hybrid hypercar, $32\,^\circ\text{C}$ ambient) verified in GNU Octave 8.4.0 (`500 Hz` vs `1000 Hz` lap-time delta $0.02482\%$), `EM-ACT` slashes mean cooling drag power by **$-54.5\%$** ($26.93\text{ kW} \to 12.25\text{ kW}$), boosts straight top speed by **$+8.61\text{ km/h}$** ($341.03 \to 349.64\text{ km/h}$), improves mean aero $L/D$ by **$+14.5\%$** ($3.722 \to 4.260$), recovers net positive Meredith thrust ($0.00\text{ N} \to 1.49\text{ N}$ mean, $4.54\text{ N}$ peak), reduces lap propulsive energy **$-2.90\%$** ($25.118 \to 24.390\text{ MJ}$), and cuts **$-1.852\text{ s}$** off lap time ($98.564\text{ s} \to 96.712\text{ s}$) while staying strictly inside the $104\,^\circ\text{C}$ pressurized coolant limit ($103.14\,^\circ\text{C}$ peak).

---

## Verified GNU Octave 8.4.0 A/B Summary

| Metric (5.793 km Monza Benchmark Lap) | Thermostat + Reactive AGS | `EM-ACT` Enthalpy + Meredith | Verified Delta |
| :--- | :---: | :---: | :---: |
| **Lap Time** | $98.564\text{ s}$ | **$96.712\text{ s}$** | **$-1.852\text{ s}$ faster** |
| **Peak Top Speed (Straight)** | $341.03\text{ km/h}$ | **$349.64\text{ km/h}$** | **$+8.61\text{ km/h}$** |
| **Mean Cooling Drag Power** | $26.93\text{ kW}$ | **$12.25\text{ kW}$** | **$-54.5\%$ saved** |
| **Mean Aero Efficiency ($L/D$)** | $3.722$ | **$4.260$** | **$+14.5\%$** |
| **Meredith Thrust Recovery** | $0.00\text{ N}$ | **$1.49\text{ N}$** ($4.54\text{ N}$ peak) | **Active expansion gain** |
| **Total Propulsive Energy** | $25.118\text{ MJ}$ | **$24.390\text{ MJ}$** | **$-2.90\%$** |
| **Peak Coolant Temp** (Limit $104\,^\circ\text{C}$) | $97.48\,^\circ\text{C}$ | $103.14\,^\circ\text{C}$ | $+5.66\,^\circ\text{C}$ (safe buffered) |
| **Peak Core Metal Temp** | $141.90\,^\circ\text{C}$ | $148.02\,^\circ\text{C}$ | $+6.12\,^\circ\text{C}$ |
| **Grid Convergence ($500\text{ Hz}$ vs $1000\text{ Hz}$)** | — | $0.02482\%$ | Verified $< 0.03\%$ |

---

## Repository Structure

```text
aero-cooling-meredith-enthalpy-2026-12-26/
├── README.md
├── docs/
│   └── ANALYSIS_REPORT.md        # Specific Dissipation, Meredith nozzle math & provenance
├── matlab/
│   └── run_virtual_test.m        # 5.793 km lap + 2-node thermal + duct ODEs (Octave/MATLAB)
├── simulink/
│   └── build_and_run_simulink.m  # Programmatic Simulink builder (aero_cooling_meredith_model.slx)
└── data/
    ├── cooling_meredith_summary.csv # Machine-readable A/B KPI table
    └── cooling_meredith_trace.csv   # Full 5.793 km spatial trace (232 pts @ 25 m stride)
```

---

## Quick Start

### GNU Octave (Verified on 8.4.0)
```bash
octave-cli --path matlab --eval "run_virtual_test()"
```

### MATLAB & Simulink
```matlab
addpath('matlab');
run_virtual_test();          % Generates data/cooling_meredith_*.csv
cd('simulink');
build_and_run_simulink();    % Builds aero_cooling_meredith_model.slx
```

---

## Literature Sources

1. **Alam, F., Watkins, S., Jin, Y., & Hu, H. (2025).** *Aerodynamic Cooling Drag, Specific Dissipation, and Thermal Management of High-Performance Vehicles.* Energies 18(24):6433. DOI: [`10.3390/en18246433`](https://doi.org/10.3390/en18246433) | [MDPI Energies](https://www.mdpi.com/1996-1073/18/24/6433)
2. **Piancastelli, L., Frizziero, L., & Donnici, A. (2015).** *Meredith Effect Thermal Recovery & Ducted Heat-Exchanger Propulsion.* ARPN J. Eng. Appl. Sci. 10(12), 5327–5333. [Meredith Ramjet PDF](https://www.enginehistory.org/Installations/MeredithRamjet.pdf)
3. **EV Thermal MPC + Active Grille Shutter Scheduling:** [LAPSE-2023.15410 PDF](https://psecommunity.org/wp-content/plugins/wpor/includes/file/2303/LAPSE-2023.15410-1v1.pdf)
4. **Li, Z., et al. (2018).** *CFD-Based Research on Control Strategy of the Opening of Active Grille Shutter on Automobile.* [ResearchGate](https://www.researchgate.net/publication/325337506_CFD-Based_Research_on_Control_Strategy_of_the_Opening_of_Active_Grille_Shutter_on_Automobile)

See [`docs/ANALYSIS_REPORT.md`](docs/ANALYSIS_REPORT.md) for governing thermodynamic/Meredith equations, parameter provenance, and full verification data.
