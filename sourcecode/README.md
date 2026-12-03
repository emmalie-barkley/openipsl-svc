# SVCProject (Modelica)

`SVCProject` holds the two PSAT SVC models and their SMIB tests:

| Class | What it is |
|---|---|
| `SVCProject.Models.SVC_Type1` | PSAT SVC type 1: lag regulator on the susceptance, non-windup limit on `b_SVC` |
| `SVCProject.Models.SVC_Type2` | PSAT SVC type 2: TCR with fixed capacitor, firing-angle regulator, non-windup limit on `alpha` |
| `SVCProject.Models.Functions` | firing-angle initialization (Newton, as `setx0.m`) and `b_SVC(alpha)` (as `bsvc.m`) |
| `SVCProject.Tests.SVC_Type1_SMIBPSAT` | SVC type 1 at bus SHUNT of `OpenIPSL.Tests.BaseClasses.SMIBPSAT` |
| `SVCProject.Tests.SVC_Type2_SMIBPSAT` | SVC type 2 at the same place |
| `SVCProject.BaseClasses` | copies of OpenIPSL's `LagLimWindupGuard` and `SMIBPSAT` (OpenIPSL `master`), so the package also runs with OpenIPSL 3.1.0 |

The tests use the operating point of the PSAT STATCOM unit test (bus SHUNT held at 1 pu by a zero-power PV generator
that delivers 6.0099 Mvar). The disturbances are a fault from 2 to 2.15 s, a line opening from 6 to 8 s, and a
-0.1 pu step of the voltage reference from 10 to 14 s, which drives each SVC to its lower limit and back.

## Opening it in Dymola

1. Load OpenIPSL first: **File > Open > Load**, then pick `OpenIPSL/package.mo` of OpenIPSL 3.1.0 or later. The
   two classes the package needs that 3.1.0 does not have, `LagLimWindupGuard` and `SMIBPSAT`, are copied into
   `SVCProject.BaseClasses`.
2. Load this package the same way: `sourcecode/SVCProject/package.mo`.
3. In the package browser open `SVCProject > Tests > SVC_Type1_SMIBPSAT`, switch to **Simulation** and press
   **Simulate**. The stop time (20 s) and the tolerance (1e-6) come from the model.
4. Plot `SHUNT.v`, `svc.Q`, and `svc.b_SVC` (type 1) or `svc.alpha` (type 2).

## Checked so far

OpenModelica 1.27.2 with MSL 4.0.0, once with OpenIPSL 3.1.0 and once with OpenIPSL `master` (commit f3cfe27), with identical results: both tests pass `checkModel`, initialize
without homotopy, start exactly at the power-flow point (`SHUNT.v` = 1.00000, `svc.Q` = 0.06010 pu until the fault)
and run to 20 s. Each SVC reaches its upper limit during the fault and its lower limit during the reference step, and
leaves each limit when the error turns back. Dymola and the comparison with PSAT are step 3.
