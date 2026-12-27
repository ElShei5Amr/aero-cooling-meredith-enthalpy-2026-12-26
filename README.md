# How much lap time can smart radiator louvres save?

> **Corrected on 27 December 2026.** The first version of this study claimed that a smart louvre controller saved 1.852 s
> per lap. That was wrong.
> [What was wrong](#what-was-wrong-in-the-first-version) is listed below, and the old files are in the git history.

Cooling air slows a car down. Louvres that close when the radiator needs less air save drag. This study asks how much
lap time a cleverer controller can find over an ordinary thermostat.

## Answer

**A few hundredths of a second. The size of the radiator matters more.**

![Lap time gain](figures/lap_time_gain.svg)

| Radiator size | Thermostat | Speed-aware thermostat | 13-part plan | Louvres always shut (limit) |
|---|---|---|---|---|
| 1.0 | 108.084 s | 0.031 s faster | 0.075 s faster | 0.415 s faster |
| 1.2 | 107.730 s | 0.025 s faster | 0.044 s faster | 0.054 s faster |
| 1.4 | 107.685 s | 0.000 s | 0.001 s slower | 0.000 s |

- The 13-part plan chooses the louvre setting separately in 13 parts of the lap. Its search did not fully settle: at size 1.4 it ends
  0.001 s behind the thermostat, although it could have copied it.
- "Always shut" overheats the engine. It is there to show the most that any controller could win.
- **Making the radiator 20% bigger is worth 0.354 s with a plain thermostat.** That is about five times what the best
  controller finds on the small one. The model gives a bigger radiator no weight or packaging cost, so the true gain is smaller.
- Letting the coolant run hotter helps a little: 107.769 s at a 100 °C limit, 107.707 s at 108 °C.

## How the test was made fair

- Every controller has the same radiator, louvres and coolant limit (104 °C), and is tuned by the same search.
- The car obeys the corner speeds, and laps are repeated so that no heat is "borrowed" at the start.
- Halving the step along the track changes no gain by more than 0.002 s.

## What was wrong in the first version

1. **The thermostat was made to open far too early.** It opened from 85 °C, its rival from 97.5 °C. Change that one number and **the
   ordinary thermostat wins**: 96.034 s against 96.712 s (the new controller was not retuned here; the fair test is the table above), with slightly cooler coolant (102.5 against 103.1 °C).
2. **The cars ignored the corner speeds.** In the published data they went through an 83 km/h corner at over 120 km/h, and the new controller
   was faster there. More than half of its gain came in corners.
3. **It drove one lap,** so heat stored at the start counted as a free gain.
4. **The thrust from hot air (the Meredith effect) was counted twice.** This one hardly matters: 0.014 s.
5. **There is no sign the Simulink model was ever run,** and it could not have worked: its controller block held no code and most of its
   integrators had no input. It has been removed.
6. **Sources did not match.** The Meredith paper is about aircraft, and two titles were made up.

## What this does not show

- Nothing here is measured. The track is made up, and so is the radiator.
- Louvres that stay open when they fail, their weight, and the engine's own response to temperature are not included.

## Where the numbers come from

- **Assumed, without a source:** the car (1120 kg, 520 kW), radiator size and heat capacity, and how much drag the louvres add.
  All are at the top of [`matlab/lap_model.m`](matlab/lap_model.m).
- **A check on the size of the effect:** Alam and co-authors (2025) put cooling at roughly 5 to 15% of a road car's drag. Here it is
  7.3% with the middle radiator and a thermostat.

## Is it legal in F1?

**Not the moving louvres.** Article C3.2.2 of the 2026 technical regulations bans moving bodywork, apart from the permitted wing systems.
Teams choose fixed openings for each race, and for that the "radiator size" result is the useful one.

## Run it

```matlab
cd matlab
run_study     % writes data/*.csv from the tuned settings
tune_study    % only to redo the tuning
```

Tested in GNU Octave 11.3. It is written to run in MATLAB R2016b or newer too, but that has not been tried.

## Sources

- Firoz Alam; Simon Watkins; Yingai Jin; Xingjun Hu. *Passenger Car Aerodynamic Drag, Thermal Cooling: A Perspective for Energy Saving and Improving Environment*. Energies 18(24): 6433 (2025). [10.3390/en18246433](https://doi.org/10.3390/en18246433)
  Used for: share of drag caused by cooling.
- FIA. *2026 Formula 1 Regulations, Section C: Technical*. Issue 19, 25 June 2026 (2026). [link](https://api.fia.com/system/files/documents/fia_2026_f1_regulations_-_section_c_technical_-_iss_19_-_2026-06-25.pdf)
  Used for: what the rules allow (C3.2.2).
