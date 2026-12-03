"""Compare the PSAT reference with a Modelica simulation of the same SVC SMIB case.

Usage:
    python compare.py <psat _td.csv> <modelica result .csv> <type 1|2> <output prefix>

The Modelica result is a CSV with a "time" column and the variables SHUNT.v, svc.Q, svc.b_SVC,
machine.w, machine.delta and, for type 1, svc.regulator.state or, for type 2, svc.alpha and svc.vM
(OpenModelica's outputFormat="csv", or Dymola's result exported to CSV).

Writes <prefix>.png (the trajectories, PSAT against Modelica) and <prefix>_errors.csv (largest and RMS
absolute difference of each signal). Samples within 20 ms of a switching instant (fault on/off, line
opening/reclosing, reference step on/off) are left out of the errors: PSAT integrates with a fixed
1 ms step and places its events on that grid, the Modelica tools locate them exactly, so the two
differ there by the timing of the event, not by the model.
"""
import csv
import sys

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
import numpy as np  # noqa: E402

EVENTS = [2.0, 2.15, 6.0, 8.0, 10.0, 14.0]
GUARD = 0.02


def read_csv(path):
    with open(path, newline="") as f:
        rows = list(csv.reader(f))
    head = [h.strip().strip('"') for h in rows[0]]
    data = np.array([[float(x) for x in r] for r in rows[1:] if r], dtype=float)
    cols = {h: data[:, i] for i, h in enumerate(head)}
    t = cols[head[0]]
    keep = np.concatenate(([True], np.diff(t) > 0))
    return {k: v[keep] for k, v in cols.items()}, head[0]


def main(psat_path, mo_path, svc_type, prefix):
    ps, _ = read_csv(psat_path)
    mo, tname = read_csv(mo_path)
    pairs = [
        ("SHUNT voltage [pu]", "V_SHUNT", "SHUNT.v"),
        ("SVC reactive power [pu]", "Q_svc", "svc.Q"),
        ("SVC susceptance [pu]", "b_svc", "svc.b_SVC"),
    ]
    if svc_type == "1":
        pairs.append(("b_SVC state [pu]", "state1", "svc.regulator.state"))
    else:
        pairs.append(("Firing angle alpha [rad]", "state1", "svc.alpha"))
        pairs.append(("Measured voltage vM [pu]", "state2", "svc.vM"))
    pairs.append(("Machine speed [pu]", "omega", "machine.w"))
    pairs.append(("Machine angle [rad]", "delta", "machine.delta"))

    t = ps["time"]
    mask = np.ones_like(t, dtype=bool)
    for e in EVENTS:
        mask &= np.abs(t - e) > GUARD

    rows = []
    fig, axes = plt.subplots(len(pairs), 1, figsize=(9, 2.1 * len(pairs)), sharex=True)
    for ax, (label, pk, mk) in zip(axes, pairs):
        y_mo = np.interp(t, mo[tname], mo[mk])
        err = np.abs(ps[pk] - y_mo)[mask]
        rows.append((label, pk, mk, err.max(), np.sqrt(np.mean(err**2))))
        ax.plot(t, ps[pk], color="#1f5fbf", lw=1.6, label="PSAT")
        ax.plot(mo[tname], mo[mk], color="#d9532c", lw=1.0, ls="--", label="Modelica")
        ax.set_ylabel(label, fontsize=8)
        ax.grid(alpha=0.3)
    axes[0].legend(loc="lower right", fontsize=8)
    axes[-1].set_xlabel("time [s]")
    fig.suptitle(f"SVC type {svc_type}: PSAT against Modelica", fontsize=11)
    fig.tight_layout()
    fig.savefig(prefix + ".png", dpi=130)

    with open(prefix + "_errors.csv", "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["signal", "psat", "modelica", "max_abs_error", "rms_error"])
        for label, pk, mk, mx, rms in rows:
            w.writerow([label, pk, mk, f"{mx:.3e}", f"{rms:.3e}"])
    for label, _, _, mx, rms in rows:
        print(f"{label:30s} max {mx:.3e}  rms {rms:.3e}")


if __name__ == "__main__":
    main(*sys.argv[1:5])
