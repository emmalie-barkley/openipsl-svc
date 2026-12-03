# PSAT SVC Type 1 and Type 2: equations, limits and initialization

Step 1 of the project plan. These equations were taken from the PSAT 2.1.11 source code (`psat/@SVclass/*.m` in
`ALSETLab/psat`, which is identical to the distributed PSAT for this class) and from the PSAT 2.1.11 manual,
Chapter 20.1 (`psat2p1p11.pdf`, pp. 225-228). Where the code and the manual differ, this note says which one
is right and why. **Check each equation by hand against the cited source before using it in the report.**

Notation: $v$ is the bus voltage magnitude (pu, system base), $q$ is the reactive power the SVC injects into
the network (pu, system base, positive means capacitive), and $b_{SVC}$ is the SVC's equivalent susceptance
(positive means capacitive).

---

## 1. Data format (`Svc.con`, 17 columns)

| Col | Type 1 | Type 2 | Unit |
|---|---|---|---|
| 1 | bus number | bus number | int |
| 2 | $S_n$ power rating | $S_n$ | MVA |
| 3 | $V_n$ voltage rating | $V_n$ | kV |
| 4 | $f_n$ frequency rating | $f_n$ | Hz |
| 5 | model type = 1 | model type = 2 | int |
| 6 | $T_r$ regulator time constant | $T_2$ regulator time constant | s |
| 7 | $K_r$ regulator gain | $K$ regulator gain | pu/pu |
| 8 | $v_{ref}$ reference voltage | $v_{ref}$ | pu |
| 9 | $b_{max}$ | $\alpha_{max}$ | pu / rad |
| 10 | $b_{min}$ | $\alpha_{min}$ | pu / rad |
| 11 | (unused) | $K_D$ integral deviation | pu |
| 12 | (unused) | $T_1$ transient regulator time constant | s |
| 13 | (unused) | $K_M$ measurement gain | - |
| 14 | (unused) | $T_M$ measurement time constant | s |
| 15 | (unused) | $x_L$ inductive reactance | pu |
| 16 | (unused) | $x_C$ capacitive reactance | pu |
| 17 | $u$ connection status | $u$ | {0,1} |

Source: manual Tables 20.1 and 20.2; `SVclass.m` (`ncol = 17`).

### Base conversion (`base.m`)

PSAT converts the device data to the system base before anything else runs:

- $v_{ref} \leftarrow v_{ref}\,V_n / V_b$, where $V_b$ is the bus base voltage.
- **Type 1**: $b_{max}, b_{min} \leftarrow b \cdot \dfrac{V_b^2\,S_n}{V_n^2\,S_b}$. The limits are on the device base.
- **Type 2**: $x_L, x_C \leftarrow x \cdot \dfrac{S_b\,V_n^2}{S_n\,V_b^2}$. The reactances are on the device base.
  The firing-angle limits are in radians and are not converted.

---

## 2. Type 1: susceptance regulator

Block diagram (manual Fig. 20.1): $v_{ref} + v_{sPOD} - v \;\rightarrow\; \dfrac{K_r}{T_r s + 1} \;\rightarrow\; b_{SVC}$,
with a non-windup limit $[b_{min}, b_{max}]$.

**Differential equation** (`fcall.m`, manual eq. 20.1):

$$\dot b_{SVC} = \frac{K_r\,(v_{ref} - v) - b_{SVC}}{T_r}$$

($v_{sPOD}$ is the input from a power oscillation damper. It is zero when there is no POD, and the source code
adds it separately.)

**Algebraic equation** (`gcall.m`, manual eq. 20.2):

$$q = b_{SVC}\,v^2$$

**Limit** (`fm_windup.m`, type `'f'`): a non-windup (anti-windup) limit on the state. If $b_{SVC} \ge b_{max}$
and $\dot b_{SVC} > 0$, then the state is held at $b_{max}$ and $\dot b_{SVC} = 0$. The lower limit works the
same way. The state leaves the limit as soon as the derivative changes sign. This is the same limiter OpenIPSL
already has as `NonElectrical.Continuous.LagLimWindupGuard`, which the PSAT STATCOM uses.

---

## 3. Type 2: firing-angle regulator (TCR with fixed capacitor)

Block diagram (manual Fig. 20.2):
$v \rightarrow \dfrac{K_M}{T_M s + 1} \rightarrow v_M$; then $v_{ref} + v_{sPOD} - v_M \rightarrow \dfrac{K(T_1 s + 1)}{T_2 s + K_D} \rightarrow \alpha$,
with a non-windup limit $[\alpha_{min}, \alpha_{max}]$.

**Differential equations** (`fcall.m`):

$$\dot v_M = \frac{K_M\,v - v_M}{T_M}$$

$$\dot\alpha = -\frac{K_D}{T_2}\,\alpha + \frac{K\,T_1}{T_2\,T_M}\,(v_M - K_M v) + \frac{K}{T_2}\,(v_{ref} - v_M)$$

**Algebraic equations** (`bsvc.m`, `gcall.m`):

$$b_{SVC}(\alpha) = \frac{2\alpha - \sin 2\alpha - \pi\,(2 - x_L/x_C)}{\pi\,x_L}, \qquad q = b_{SVC}(\alpha)\,v^2$$

Rewritten, this is $b_{SVC} = \dfrac{1}{x_C} - \dfrac{2(\pi-\alpha) + \sin 2\alpha}{\pi x_L}$: the fixed capacitor minus
the standard TCR susceptance (Hingorani and Gyugyi, Ch. 5). So $\alpha$ runs from $\pi/2$ (full conduction,
$b = 1/x_C - 1/x_L$, inductive) to $\pi$ (TCR blocked, $b = 1/x_C$, capacitive).

**Limit**: the same non-windup limit on $\alpha$ as in Type 1. $v_M$ has no limit.

### Finding 1: the manual's eq. 20.3 has a typo, and the code is right

The manual prints
$\dot\alpha = \big(-K_D\alpha + K\frac{T_1}{T_2 T_M}(v_M - K_M v) + K(v_{ref} - v_M)\big)/T_2$,
which divides the $T_1$ term by $T_2$ twice. Deriving it from the block in Fig. 20.2, with $e = v_{ref} - v_M$:

$$T_2\dot\alpha + K_D\alpha = K T_1 \dot e + K e, \qquad \dot e = -\dot v_M = \frac{v_M - K_M v}{T_M}$$

$$\Rightarrow\; \dot\alpha = -\frac{K_D}{T_2}\alpha + \frac{K T_1}{T_2 T_M}(v_M - K_M v) + \frac{K}{T_2}e$$

This matches `fcall.m`. **Implement the code's form and cite this derivation in the report.**

---

## 4. Network interface

`gcall.m` subtracts $q$ from the reactive-power balance of the SVC bus. So $q$ is an **injection**: PSAT
treats the SVC like a generator, and it draws no active power ($p = 0$).

In OpenIPSL the pin current is positive *into* the device. The PSAT STATCOM
(`OpenIPSL.Electrical.FACTS.PSAT.STATCOM`) writes the same kind of interface as follows, and the SVC can use
the same two equations:

```
0  = p.vr*p.ir + p.vi*p.ii;      // no active power
-Q = p.vi*p.ir - p.vr*p.ii;      // Q injected into the network
Q  = b_SVC*v^2;
```

(The `//` comments are only for this note. OpenIPSL models must use description strings instead.)

---

## 5. Initialization (`setx0.m`)

PSAT initializes the SVC from a power flow in which **a PV generator with $P = 0$** holds the SVC bus voltage.
After the power flow, PSAT removes that PV generator and uses the SVC equations in its place. The SVC cannot
share a bus with a synchronous machine; PSAT warns and skips it if it does.

Let $V_0$ be the power-flow voltage and $Q_g$ the PV generator's reactive output (system base).

**Type 1**

1. $b_0 = Q_g / V_0^2$
2. $v_{ref} = b_0 / K_r + V_0$. **This overwrites the $v_{ref}$ in column 8**, so the user's value is ignored.
3. If $b_0$ is outside $[b_{min}, b_{max}]$, PSAT warns and clamps it.

**Type 2**

1. $v_{M0} = V_0 / K_M$ (see Finding 2).
2. Solve $2\alpha - \sin 2\alpha = \beta$ for $\alpha_0$, where $\beta = \pi(2 - x_L/x_C) + \pi x_L Q_g/V_0^2$. PSAT uses
   Newton's method from the first guess $\alpha = \operatorname{sign}(\beta)\,(6|\beta|)^{1/3}/2$, with tolerance
   $10^{-8}$ and at most 20 iterations. (In Modelica this is an initial equation, and the tool solves it.)
3. $v_{ref} = v_{M0} + \dfrac{K_D}{K}\alpha_0$, again overwriting column 8.
4. If $\alpha_0$ is outside $[\alpha_{min}, \alpha_{max}]$, PSAT warns and clamps it.

Then `gcall.m` keeps the algebraic variable $v_{ref}$ fixed at the computed value: $0 = v_{ref,con} - v_{ref}$.

### Finding 2: $v_{M0} = V_0/K_M$ is not a steady state unless $K_M = 1$

From $\dot v_M = 0$ the steady state is $v_{M0} = K_M V_0$, not $V_0/K_M$. With $K_M \ne 1$, PSAT starts the
measurement state off equilibrium and the SVC moves at $t = 0^+$. Every test case uses $K_M = 1$, so this does
not affect the validation. Recommendation: in Modelica, initialize with $v_{M0} = K_M V_0$ (true steady state),
and either note the difference in the report or match PSAT with a parameter switch.

### Finding 3: two small Jacobian inconsistencies (small-signal only)

In `Fxcall.m`, the terms $\partial\dot\alpha/\partial\alpha = -K_D/T_2$ and the $-K/T_2$ part of
$\partial\dot\alpha/\partial v_M$ are not zeroed when $\alpha$ sits on a limit, while the other terms are.
This only matters if a small-signal operating point has $\alpha$ on a limit. Remember it in the eigenvalue step
(step 3) and avoid operating points at a limit.

---

## 6. Test cases available for validation

| Case | Where | SVC data | Notes |
|---|---|---|---|
| `d_009_svc_mdl.m` | `ALSETLab/psat`, `psat/tests/` | **Type 1**, bus 8, $S_n$ = 100 MVA, $V_n$ = 230 kV, $T_r$ = 10 s, $K_r$ = 100, $b \in [-1, 1]$ | WSCC 9-bus. The PSAT corrections report steps its $v_{ref}$ by +0.02 and gives reference values ($b_{cv}$ 0.12253 → 0.29113 → 0.16949) |
| `d_kundur1_svc_mdl.m` | same | Type 1 row **commented out** | Kundur two-area. Its SVC bus is a static PV source (see the gaps doc) |
| *(none)* | | **No PSAT test uses Type 2** | We build our own SMIB Type 2 case for PSAT and Modelica |

PSAT-2-Modelica's convention (`docs/unit_tests.md`) puts a shunt device on the bus "SHUNT" of its SMIB
unit-test network. OpenIPSL's matching test base class is `OpenIPSL.Tests.BaseClasses.SMIBPSAT`. Step 2 uses
both for the Type 1 and Type 2 SMIB tests.

---

## 7. Plan for the Modelica models (input to step 2)

- `SVC_Type1`: copy the structure of `FACTS.PSAT.STATCOM`. Swap the current $i_{SH}$ for $b_{SVC}$, use
  $Q = b_{SVC} v^2$, convert the limits as in `base.m`, and use the $v_{ref}$ and $b_0$ initialization above
  through `LagLimWindupGuard`.
- `SVC_Type2`: a first-order lag for $v_M$; a lead-lag $K(T_1 s + 1)/(T_2 s + K_D)$ with a non-windup limit on
  $\alpha$ (OpenIPSL has no ready-made block with $K_D$, so write these equations directly); $b_{SVC}(\alpha)$;
  and an initial equation for $\alpha_0$.
- Both models: `pfComponent` with $P_0 = 0$ and $Q_0$ from the power flow, and an input for $v_{sPOD}$.

## Things for you to check by hand

1. Re-derive the $\dot\alpha$ equation in Finding 1 from Fig. 20.2.
2. Check that $b_{SVC}(\alpha)$ equals $1/x_C - B_{TCR}(\alpha)$, using Hingorani and Gyugyi or Kundur.
3. Check the base conversions in section 1 against `base.m`.
4. Decide how to handle Finding 2: the true steady state, or the PSAT-faithful start.
