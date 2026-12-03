"""Eigenvalues: PSAT against a Modelica linearization, and the root locus of the PSAT parameter sweep.

Usage:
    python compare_eigs.py table <psat _eig.csv> <modelica A matrix .csv> <output .csv>
    python compare_eigs.py sweep <psat sweep_eigs.csv> <output prefix>

The Modelica A matrix is a plain comma-separated matrix (rows of numbers), e.g. written from
OpenModelica's linearize() or Dymola's linearizeModel(). "table" pairs each PSAT eigenvalue with the
nearest Modelica one and writes both with their difference, damping ratio and frequency. "sweep" plots
how the regulator's gain and time constant move the eigenvalues (one figure per swept parameter).
"""
import csv
import sys

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
import numpy as np  # noqa: E402


def damping(e):
    return -e.real / abs(e) if abs(e) > 0 else 1.0


def table(psat_csv, a_csv, out_csv):
    ps = np.array([complex(float(r["re"]), float(r["im"])) for r in csv.DictReader(open(psat_csv))])
    rows_a = []
    for line in open(a_csv):
        cells = [c.strip().strip('"') for c in line.strip().split(",")]
        try:
            rows_a.append([float(c) for c in cells])
        except ValueError:
            continue
    A = np.array(rows_a, dtype=float)
    mo = list(np.linalg.eigvals(A))
    rows = []
    for e in sorted(ps, key=lambda z: (z.real, -z.imag)):
        k = int(np.argmin([abs(e - m) for m in mo]))
        m = mo.pop(k)
        rows.append((e, m))
    with open(out_csv, "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["psat_re", "psat_im", "modelica_re", "modelica_im", "abs_diff", "damping_ratio", "freq_hz"])
        for e, m in rows:
            w.writerow([f"{e.real:.6f}", f"{e.imag:.6f}", f"{m.real:.6f}", f"{m.imag:.6f}",
                        f"{abs(e - m):.2e}", f"{damping(e):.4f}", f"{abs(e.imag) / (2 * np.pi):.4f}"])
    for e, m in rows:
        print(f"PSAT {e.real:10.4f}{e.imag:+9.4f}j   Modelica {m.real:10.4f}{m.imag:+9.4f}j   |diff| {abs(e - m):.1e}")


def sweep(sweep_csv, prefix):
    data = {}
    for r in csv.DictReader(open(sweep_csv)):
        key = (r["case"], r["parameter"])
        data.setdefault(key, []).append((float(r["value"]), complex(float(r["re"]), float(r["im"]))))
    keys = list(data)
    fig, axes = plt.subplots(2, 2, figsize=(12, 8))
    for ax, key in zip(axes.flat, keys):
        vals = sorted({v for v, _ in data[key]})
        cmap = plt.get_cmap("viridis")
        for i, v in enumerate(vals):
            es = [e for vv, e in data[key] if vv == v]
            ax.scatter([e.real for e in es], [e.imag for e in es], color=cmap(i / max(1, len(vals) - 1)),
                       s=22, label=f"{key[1]} = {v:g}")
        ax.axvline(0, color="0.6", lw=0.8)
        ax.set_xscale("symlog", linthresh=1)
        ax.set_xlabel("real part [1/s]")
        ax.set_ylabel("imaginary part [rad/s]")
        ax.set_title(f"{'Type 1' if key[0].startswith('svc1') else 'Type 2'}: sweep of {key[1]}", fontsize=10)
        ax.grid(alpha=0.3)
        ax.legend(fontsize=7, loc="center left", bbox_to_anchor=(1.01, 0.5))
    fig.tight_layout()
    fig.savefig(prefix + ".png", dpi=130)


if __name__ == "__main__":
    if sys.argv[1] == "table":
        table(*sys.argv[2:5])
    else:
        sweep(*sys.argv[2:4])
