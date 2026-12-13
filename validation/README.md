# Validation against PSAT

Step 3 of the plan: the Modelica SVC models are compared with PSAT 2.1.11 in the time domain and with small-signal
analysis, on the same SMIB network and operating point.

## How the reference was made

| Item | Where |
|---|---|
| PSAT cases (twins of `SVCProject.Tests.SVC_Type{1,2}_SMIBPSAT`) | `psat/svc1_smib_mdl.m`, `psat/svc2_smib_mdl.m` |
| Voltage-reference step (-0.1 pu, 10-14 s), as a PSAT perturbation function | `psat/svc_pert.m` |
| Power flow, time domain (fixed 1 ms step, 20 s), state matrix and eigenvalues | `psat/run_psat_svc.m` |
| Sweep of the regulator gain and time constant (eigenvalues) | `psat/sweep_psat_svc.m` |
| Trajectory comparison (plots, error table) | `compare.py` |
| Eigenvalue comparison and root-locus plot | `compare_eigs.py` |
| Error plots against time (vs PSAT, and block-diagram vs original type 2) | `error_plots.py` |
| Dymola: simulate, export CSV, linearize | `dymola/run_dymola.mos` |

PSAT ran in GNU Octave 10.3 with the Octave build of the corrected PSAT 2.1.11 (`ALSETLab/psat`, folder `psat-oct`).
That repository's corrections report shows that the Octave and MATLAB builds give the same result files to the last
digit. The same scripts run unchanged in MATLAB:
`run_psat_svc('psat/svc1_smib_mdl.m', '<PSAT folder>', 'results/psat')`.

Both sides use 50 Hz, 100 MVA, and a constant-impedance load. PSAT converts its PQ loads to constant impedances
for a time-domain run with faults or breakers, and `Settings.pq2z = 1` does the same for the small-signal analysis.
Without that setting the modes move by about 0.1 %.

## Results (OpenModelica 1.27.2)

### Time domain

The largest and RMS differences are taken over 0-20 s, leaving out ±20 ms around each switching instant. At those
instants PSAT's fixed-step events and the Modelica tool's located events are a step apart.

| Signal | Type 1 max | Type 1 RMS | Type 2 max | Type 2 RMS |
|---|---|---|---|---|
| SHUNT voltage [pu] | 3.3e-4 | 8.2e-6 | 4.7e-4 | 1.5e-5 |
| SVC reactive power [pu] | 4.5e-3 | 1.1e-4 | 5.1e-3 | 2.0e-4 |
| SVC susceptance [pu] | 4.8e-3 | 1.2e-4 | 5.4e-3 | 2.2e-4 |
| Firing angle [rad] | - | - | 4.5e-3 | 1.8e-4 |
| Machine speed [pu] | 3.7e-6 | 1.6e-6 | 4.5e-6 | 1.3e-6 |
| Machine angle [rad] | 1.9e-4 | 8.1e-5 | 2.3e-4 | 6.5e-5 |

Plots: `results/svc1_psat_vs_openmodelica.png` and `results/svc2_psat_vs_openmodelica.png`. The curves lie on top
of each other, including the limit hits during the fault and the reference step. The largest differences fall just
outside the 20 ms guard after a switching instant, while the fast SVC states are still moving.

### Small-signal (at the power flow)

| Mode | PSAT | OpenModelica | Difference |
|---|---|---|---|
| Type 1 electromechanical | -0.0762 ± 6.3132j | -0.0762 ± 6.3132j | 1e-6 |
| Type 1 SVC regulator | -45.4593 | -45.4593 | 4e-7 |
| Type 2 electromechanical | -0.0733 ± 6.3118j | -0.0733 ± 6.3118j | 1e-6 |
| Type 2 measurement | -92.2488 | -92.2488 | 8e-7 |
| Type 2 regulator | -7.7685 | -7.7685 | 1e-6 |

Tables: `results/svc{1,2}_eigs_psat_vs_openmodelica.csv`.

### Gain and time-constant sweep (PSAT; three points also checked in OpenModelica, which match to 4 decimals)

`results/sweep_root_locus.png`, data in `results/psat/sweep_eigs.csv`.

- **Type 1.** The regulator mode sits at -(1 + Kr·∂v/∂b)/Tr, with ∂v/∂b ≈ 0.071 pu/pu at bus SHUNT. It moves
  left with Kr and with 1/Tr: -13.5 at Kr = 5, -294 at Kr = 400. The electromechanical mode hardly moves: its
  damping stays between 1.18 % and 1.22 % over the whole sweep.
- **Type 2.** The ratio K/T2 sets the modes: the sweeps of K and of 1/T2 give the same eigenvalues to within 0.1 % (the small Kd/T2 term differs). Up to
  K/T2 = 200 the regulator and measurement modes stay real. At K/T2 = 500 they merge into a complex pair
  (-50 ± 33j, about 84 % damping), and at K/T2 = 1000 the pair is at -50 ± 68j, about 59 % damping.
- **Both types.** The electromechanical mode (about 1 Hz, 1.2 % damping) barely depends on the SVC regulator. A
  voltage regulator at a bus this close to the infinite bus adds almost no damping. Damping that mode would take a
  supplementary signal (a POD on `v_POD`), which is a good point for the relational discussion.

## Results (Dymola)

emma ran `dymola/run_dymola.mos` with OpenIPSL `master`. The raw output is in `dymola/results/`, and the comparison
was made with the same scripts and the same 20 ms guard as for OpenModelica:

```
python compare.py results/psat/svc1_smib_mdl_td.csv dymola/results/svc1_td.csv 1 results/svc1_psat_vs_dymola
python compare_eigs.py table results/psat/svc1_smib_mdl_eig.csv dymola/results/svc1_A.csv results/svc1_eigs_psat_vs_dymola.csv
```

(and the same for type 2).

| Signal | Type 1 max | Type 1 RMS | Type 2 max | Type 2 RMS |
|---|---|---|---|---|
| SHUNT voltage [pu] | 3.3e-4 | 8.2e-6 | 4.7e-4 | 1.5e-5 |
| SVC reactive power [pu] | 4.5e-3 | 1.1e-4 | 5.1e-3 | 2.0e-4 |
| SVC susceptance [pu] | 4.8e-3 | 1.2e-4 | 5.4e-3 | 2.2e-4 |
| Firing angle [rad] | - | - | 4.5e-3 | 1.8e-4 |
| Machine speed [pu] | 4.9e-6 | 1.7e-6 | 1.4e-6 | 4.0e-7 |
| Machine angle [rad] | 2.4e-4 | 8.7e-5 | 6.9e-5 | 2.0e-5 |

Eigenvalues: every Dymola eigenvalue is within 2e-6 of PSAT's
(`results/svc{1,2}_eigs_psat_vs_dymola.csv`). Dymola's state matrix has the same states as OpenModelica's:
`machine.delta`, `machine.w` and `svc.regulator.state` for type 1, plus `svc.vM` and `svc.alpha` for type 2.

**Summary.** PSAT, OpenModelica and Dymola agree. The voltage differs by less than 5e-4 pu and the eigenvalues
by less than 2e-6 for both SVC types. The SVC's own variables differ most (up to 5e-3 pu) in the few tens of
milliseconds after a switching instant, where PSAT's fixed 1 ms step puts the event up to one step later than
the Modelica tools do.

## Error plots

`error_plots.py` draws the absolute error of every signal against time on a logarithmic axis, for the report.

```
python error_plots.py psat 1 results/psat/svc1_smib_mdl_td.csv results/svc1_error_vs_psat.png OpenModelica=results/openmodelica/svc1_td.csv Dymola=dymola/results/svc1_td.csv
python error_plots.py psat 2 results/psat/svc2_smib_mdl_td.csv results/svc2_error_vs_psat.png OpenModelica=results/openmodelica/svc2_td.csv Dymola=dymola/results/svc2_td.csv
python error_plots.py pair results/openmodelica/svc2_td.csv results/openmodelica/svc2bd_td.csv results/svc2bd_vs_svc2
```

- `results/svc1_error_vs_psat.png`, `results/svc2_error_vs_psat.png`: |OpenModelica - PSAT| and |Dymola - PSAT|.
  The grey bands are the 20 ms windows around the switching instants that the error tables leave out. The spikes
  in them reach 0.1-0.3 pu for the voltage: PSAT and the Modelica tools switch up to one 1 ms step apart, so for
  that step one of them is still pre-fault and the other post-fault. Outside the bands the error is 1e-6 to 1e-4
  and decays after each event; the machine angle error grows slowly (to about 2e-4 rad) because the 1 Hz mode is
  lightly damped and a small phase difference accumulates. The flat Dymola floor near 1e-8 is the single-precision
  CSV export of Dymola's result file.
- `results/svc2bd_vs_svc2.png`, `results/svc2bd_vs_svc2_errors.csv`: |SVC_Type2_BlockDiagram - SVC_Type2|.

## Block-diagram type 2 (`SVC_Type2_BlockDiagram`)

The same type 2 SVC built from blocks in the diagram layer: `Modelica.Blocks.Continuous.FirstOrder` for the
measurement, `Add3` for the summing junction, `SVCProject.Models.Controls.AlphaRegulator` (the lead-lag
`K (T1 s + 1)/(T2 s + Kd)` with non-windup limits) and `TCRFCSusceptance`. Checked in OpenModelica 1.27.2 with
OpenIPSL master:

| Check | Result |
|---|---|
| Time domain, block diagram vs original type 2 (same test, tolerance 1e-6) | largest difference 1.5e-9 rad (machine angle), 3e-10 on alpha, Q and b_SVC, 2e-11 pu on the voltage |
| Time domain, block diagram vs PSAT | same as the original: voltage 4.7e-4 pu max, 1.5e-5 RMS (`results/svc2bd_psat_vs_openmodelica.png`) |
| Eigenvalues, block diagram vs PSAT | within 1.2e-6 (`results/svc2bd_eigs_psat_vs_openmodelica.csv`); the states are `svc.measurement.y` and `svc.regulator.alpha` |
| Lead term active (`svc.T1 = 0.05` in both models, not part of the committed results) | same trajectories to 5e-5 at tolerance 1e-6 and to 7e-7 at tolerance 1e-9, so the difference is the solver's |

The test case uses `T1 = 0` (PSAT's default), so the lead term is not exercised by the committed results; the
`T1 = 0.05` run checks that the block's `der(u)` gives PSAT's `K T1/(T2 Tm) (vM - Km v)` term.

Commands:

```
python compare.py results/psat/svc2_smib_mdl_td.csv results/openmodelica/svc2bd_td.csv 2 results/svc2bd_psat_vs_openmodelica
python compare_eigs.py table results/psat/svc2_smib_mdl_eig.csv results/openmodelica/svc2bd_A.csv results/svc2bd_eigs_psat_vs_openmodelica.csv
```

`dymola/run_dymola.mos` now also simulates and linearizes the block-diagram test (`svc2bd_td.csv`, `svc3_A.csv`).
