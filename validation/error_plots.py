"""Error plots: the difference between two simulations of the same SVC SMIB case, against time.

Usage:
    python error_plots.py psat <type 1|2> <psat _td.csv> <output .png> <label>=<modelica .csv> [<label>=<modelica .csv> ...]
    python error_plots.py pair <reference .csv> <other .csv> <output prefix> [<title>]

"psat": for each signal, the absolute error |Modelica - PSAT| of one or more Modelica results (for example
OpenModelica and Dymola) on a logarithmic axis, PSAT's 1 ms grid. The 20 ms windows around the switching
instants, which compare.py leaves out of its error table, are shaded: there the error is the one-step offset
between PSAT's fixed-step events and the Modelica tools' located events, not a model difference.

"pair": the absolute difference of two Modelica results with the same variable names (here the original
SVC_Type2 and SVC_Type2_BlockDiagram), on the reference's time grid, with a table <prefix>_errors.csv of the
largest and RMS difference of each signal.

The Modelica CSVs are the ones compare.py reads (OpenModelica outputFormat="csv", or Dymola's export).
"""
import csv
import sys

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
import numpy as np  # noqa: E402

from compare import EVENTS, GUARD, read_csv  # noqa: E402

COLORS = ["#257de0", "#f47230", "#00b894"]  # fixed order: first, second, third result
FLOOR = 1e-12  # exact zeros are drawn at this value on the log axis


def signals(svc_type):
    rows = [
        ("SHUNT voltage [pu]", "V_SHUNT", "SHUNT.v"),
        ("SVC reactive power [pu]", "Q_svc", "svc.Q"),
        ("SVC susceptance [pu]", "b_svc", "svc.b_SVC"),
    ]
    if svc_type == "1":
        rows.append(("b_SVC state [pu]", "state1", "svc.regulator.state"))
    else:
        rows.append(("Firing angle alpha [rad]", "state1", "svc.alpha"))
        rows.append(("Measured voltage vM [pu]", "state2", "svc.vM"))
    rows.append(("Machine speed [pu]", "omega", "machine.w"))
    rows.append(("Machine angle [rad]", "delta", "machine.delta"))
    return rows


def shade_events(ax):
    for e in EVENTS:
        ax.axvspan(e - GUARD, e + GUARD, color="#d0d0d0", alpha=0.6, lw=0)


def finish(fig, axes, title, note):
    axes[-1].set_xlabel("time [s]")
    fig.suptitle(title, fontsize=11)
    fig.text(0.01, 0.005, note, fontsize=7, color="#555555", ha="left", va="bottom")
    fig.tight_layout(rect=(0, 0.025, 1, 0.97))


def psat_mode(svc_type, psat_path, out_png, *results):
    ps, _ = read_csv(psat_path)
    t = ps["time"]
    runs = []
    for item in results:
        label, path = item.split("=", 1)
        mo, tname = read_csv(path)
        runs.append((label, mo, tname))
    rows = signals(svc_type)
    fig, axes = plt.subplots(len(rows), 1, figsize=(9, 1.9 * len(rows)), sharex=True)
    for ax, (label, pk, mk) in zip(axes, rows):
        shade_events(ax)
        for i, (name, mo, tname) in enumerate(runs):
            err = np.abs(np.interp(t, mo[tname], mo[mk]) - ps[pk])
            ax.semilogy(t, np.maximum(err, FLOOR), color=COLORS[i], lw=1.2 if i == 0 else 0.9,
                        ls="-" if i == 0 else "--", label=f"{name} - PSAT")
        ax.set_ylabel(label, fontsize=8)
        ax.set_ylim(1e-9, 1)
        ax.grid(alpha=0.3, which="major")
    axes[0].legend(loc="upper right", fontsize=8)
    finish(fig, axes, f"SVC type {svc_type}: absolute error against PSAT",
           "Grey bands: 20 ms around each switching instant (fault 2-2.15 s, line 6-8 s, reference step 10-14 s), "
           "where PSAT's fixed 1 ms step places the event up to one step late.")
    fig.savefig(out_png, dpi=150)
    print("wrote", out_png)


def pair_mode(ref_path, other_path, prefix, title="SVC type 2: block diagram against the original model"):
    a, ta = read_csv(ref_path)
    b, tb = read_csv(other_path)
    t = a[ta]
    rows = [r for r in signals("2")]
    out = []
    fig, axes = plt.subplots(len(rows), 1, figsize=(9, 1.9 * len(rows)), sharex=True)
    for ax, (label, _, mk) in zip(axes, rows):
        err = np.abs(np.interp(t, b[tb], b[mk]) - a[mk])
        out.append((label, mk, err.max(), np.sqrt(np.mean(err**2))))
        ax.semilogy(t, np.maximum(err, FLOOR), color=COLORS[0], lw=1.1)
        ax.set_ylabel(label, fontsize=8)
        ax.set_ylim(FLOOR / 10, 1e-4)
        ax.grid(alpha=0.3, which="major")
    finish(fig, axes, title,
           f"|SVC_Type2_BlockDiagram - SVC_Type2|, OpenModelica, tolerance 1e-6. Values at {FLOOR:g} are exact zeros.")
    fig.savefig(prefix + ".png", dpi=150)
    with open(prefix + "_errors.csv", "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["signal", "variable", "max_abs_difference", "rms_difference"])
        for label, mk, mx, rms in out:
            w.writerow([label, mk, f"{mx:.3e}", f"{rms:.3e}"])
    for label, _, mx, rms in out:
        print(f"{label:30s} max {mx:.3e}  rms {rms:.3e}")
    print("wrote", prefix + ".png")


if __name__ == "__main__":
    if sys.argv[1] == "psat":
        psat_mode(*sys.argv[2:])
    elif sys.argv[1] == "pair":
        pair_mode(*sys.argv[2:])
    else:
        sys.exit(__doc__)
