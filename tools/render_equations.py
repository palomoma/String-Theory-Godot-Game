"""Pre-render crisp transparent LaTeX-style equation PNGs using Matplotlib MathText.

Run with:
  .venv\\Scripts\\python.exe tools\\render_equations.py
"""

from __future__ import annotations

import json
from pathlib import Path
import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt

OUT_DIR = Path(__file__).resolve().parent.parent / "godot_project" / "assets" / "equations"
OUT_DIR.mkdir(parents=True, exist_ok=True)

EQUATIONS = [
    {
        "id": "ideal_string",
        "filename": "eq_ideal_string.png",
        "tex": r"$f = \frac{1}{2L}\sqrt{\frac{F}{\mu}}$",
        "color": "#f1f5f9",
        "fontsize": 28,
    },
    {
        "id": "ideal_string_active",
        "filename": "eq_ideal_string_active.png",
        "tex": r"$\mathbf{f} = \frac{1}{2L}\sqrt{\frac{\mathbf{F}}{\mu}}$",
        "color": "#fbbf24",
        "fontsize": 28,
    },
    {
        "id": "cents_deviation",
        "filename": "eq_cents.png",
        "tex": r"$\Delta c = 1200\,\log_2\!\left(\frac{f}{f_0}\right)$",
        "color": "#f1f5f9",
        "fontsize": 24,
    },
    {
        "id": "thermal_strain",
        "filename": "eq_thermal_strain.png",
        "tex": r"$\varepsilon_{\mathrm{th}} = \alpha\,\Delta T$",
        "color": "#f1f5f9",
        "fontsize": 24,
    },
    {
        "id": "first_law",
        "filename": "eq_first_law.png",
        "tex": r"$Q = C\,\Delta T = \Delta U$",
        "color": "#f1f5f9",
        "fontsize": 24,
    },
    {
        "id": "radiation",
        "filename": "eq_radiation.png",
        "tex": r"$\dot{Q}_{\mathrm{rad}} = \varepsilon\,\sigma\,A\left(T_{\mathrm{env}}^4 - T^4\right)$",
        "color": "#f1f5f9",
        "fontsize": 22,
    },
]


def render_equation(spec: dict) -> None:
    plt.rcParams["mathtext.fontset"] = "stix"
    fig = plt.figure(figsize=(3.8, 1.15), dpi=300)
    fig.patch.set_alpha(0.0)
    ax = fig.add_axes([0.0, 0.0, 1.0, 1.0])
    ax.axis("off")
    ax.patch.set_alpha(0.0)
    ax.text(
        0.5,
        0.5,
        spec["tex"],
        ha="center",
        va="center",
        fontsize=spec["fontsize"] + 6,
        color=spec["color"],
    )
    out_path = OUT_DIR / spec["filename"]
    fig.savefig(out_path, transparent=True, dpi=300, bbox_inches="tight", pad_inches=0.05)
    plt.close(fig)
    print(f"Rendered {out_path}")


def main() -> None:
    for eq in EQUATIONS:
        render_equation(eq)
    manifest = {eq["id"]: f"res://assets/equations/{eq['filename']}" for eq in EQUATIONS}
    (OUT_DIR / "manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")


if __name__ == "__main__":
    main()
