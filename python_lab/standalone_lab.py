"""Standalone interactive Python thermodynamics laboratory (matplotlib widgets).

Provides interactive ambient temperature, convection h, radiation toggle,
protocol selection, and A/B string alloy comparison with conservation telemetry.
"""

from __future__ import annotations

import matplotlib.pyplot as plt
from matplotlib.widgets import Button, CheckButtons, RadioButtons, Slider

from thermo_engine import PROTOCOLS, STRINGS, run_protocol


def launch_lab() -> None:
    state = {
        "protocol": "hot",
        "alloy_a": "nickel_steel",
        "alloy_b": "invar",
        "custom_t": 45.0,
        "custom_h": 45.0,
        "radiation": False,
        "use_custom": False,
    }

    fig = plt.figure("String Theory — Standalone Thermo Lab", figsize=(11.5, 6.8))
    fig.patch.set_facecolor("#111827")

    ax_temp = fig.add_axes([0.07, 0.56, 0.62, 0.35])
    ax_drift = fig.add_axes([0.07, 0.12, 0.62, 0.35])
    ax_info = fig.add_axes([0.72, 0.10, 0.25, 0.18])
    ax_info.axis("off")

    for ax in (ax_temp, ax_drift):
        ax.set_facecolor("#0b1220")
        ax.tick_params(colors="#cbd5e1")
        for spine in ax.spines.values():
            spine.set_color("#334155")
        ax.grid(True, color="#1e293b", linewidth=0.8)

    ax_proto = fig.add_axes([0.73, 0.72, 0.24, 0.20], facecolor="#1e293b")
    rb_proto = RadioButtons(ax_proto, list(PROTOCOLS.keys()), active=1)
    for lbl in rb_proto.labels:
        lbl.set_color("#e2e8f0")
        lbl.set_fontsize(9)
    ax_proto.set_title("Protocol", color="#e2e8f0", fontsize=10)

    ax_alloy = fig.add_axes([0.73, 0.52, 0.24, 0.16], facecolor="#1e293b")
    rb_alloy = RadioButtons(ax_alloy, list(STRINGS.keys()), active=3)
    for lbl in rb_alloy.labels:
        lbl.set_color("#e2e8f0")
        lbl.set_fontsize(9)
    ax_alloy.set_title("Alloy B (vs Nickel-Steel A)", color="#e2e8f0", fontsize=10)

    ax_sl_t = fig.add_axes([0.74, 0.44, 0.21, 0.03], facecolor="#1e293b")
    sl_t = Slider(ax_sl_t, "T_env", -25.0, 65.0, valinit=45.0, valstep=1.0, color="#f97316")
    sl_t.label.set_color("#e2e8f0")
    sl_t.valtext.set_color("#e2e8f0")

    ax_sl_h = fig.add_axes([0.74, 0.39, 0.21, 0.03], facecolor="#1e293b")
    sl_h = Slider(ax_sl_h, "h", 0.0, 80.0, valinit=45.0, valstep=1.0, color="#38bdf8")
    sl_h.label.set_color("#e2e8f0")
    sl_h.valtext.set_color("#e2e8f0")

    ax_chk = fig.add_axes([0.73, 0.30, 0.24, 0.075], facecolor="#1e293b")
    chk = CheckButtons(ax_chk, ["Custom T/h mode", "Radiation (T⁴)"], [False, False])
    for lbl in chk.labels:
        lbl.set_color("#e2e8f0")
        lbl.set_fontsize(9)

    ax_btn = fig.add_axes([0.73, 0.935, 0.24, 0.045])
    btn_run = Button(ax_btn, "Re-run Simulation", color="#0ea5e9", hovercolor="#38bdf8")
    btn_run.label.set_color("#0b1220")
    btn_run.label.set_fontweight("bold")

    info_text = ax_info.text(
        0.02,
        0.95,
        "",
        va="top",
        ha="left",
        color="#e2e8f0",
        fontsize=8.5,
        family="monospace",
    )

    def current_protocol() -> dict:
        if state["use_custom"]:
            return {
                "name": "Custom step",
                "start": 20.0,
                "phases": [{"t": state["custom_t"], "h": state["custom_h"], "r": state["radiation"], "sec": 900.0}],
            }
        return PROTOCOLS[state["protocol"]]

    def redraw(_: object = None) -> None:
        proto = current_protocol()
        res_a = run_protocol({"str_mat": state["alloy_a"]}, None, proto, step=0.5, trace=True, record_interval=5.0)
        res_b = run_protocol({"str_mat": state["alloy_b"]}, None, proto, step=0.5, trace=True, record_interval=5.0)

        ta = [p["time"] for p in res_a["data"]]
        room = [p["room"] for p in res_a["data"]]
        neck_a = [p["neck"] for p in res_a["data"]]
        e4_a = [p["strings_temp"][0] for p in res_a["data"]]
        e2_a = [p["strings_temp"][5] for p in res_a["data"]]

        tb = [p["time"] for p in res_b["data"]]
        drift_a = [p["drift"] for p in res_a["data"]]
        drift_b = [p["drift"] for p in res_b["data"]]

        ax_temp.clear()
        ax_temp.set_facecolor("#0b1220")
        ax_temp.grid(True, color="#1e293b", linewidth=0.8)
        ax_temp.plot(ta, room, "--", color="#94a3b8", label="Ambient")
        ax_temp.plot(ta, neck_a, color="#f59e0b", label="Neck")
        ax_temp.plot(ta, e4_a, color="#38bdf8", label="E4 (thin)")
        ax_temp.plot(ta, e2_a, color="#a78bfa", label="E2 (thick)")
        ax_temp.set_title(f"Transient Temperature — {proto['name']}", color="#f1f5f9", fontsize=11)
        ax_temp.set_ylabel("Temperature (°C)", color="#cbd5e1")
        ax_temp.legend(loc="best", fontsize=8, facecolor="#1e293b", edgecolor="#334155", labelcolor="#e2e8f0")

        ax_drift.clear()
        ax_drift.set_facecolor("#0b1220")
        ax_drift.grid(True, color="#1e293b", linewidth=0.8)
        ax_drift.plot(ta, drift_a, color="#fb7185", label=f"A: {STRINGS[state['alloy_a']]['name']}")
        ax_drift.plot(tb, drift_b, color="#34d399", label=f"B: {STRINGS[state['alloy_b']]['name']}")
        ax_drift.set_title("Max Pitch Drift |Δf| (Cents) — A/B Comparison", color="#f1f5f9", fontsize=11)
        ax_drift.set_xlabel("Time (s)", color="#cbd5e1")
        ax_drift.set_ylabel("Drift (cents)", color="#cbd5e1")
        ax_drift.legend(loc="best", fontsize=8, facecolor="#1e293b", edgecolor="#334155", labelcolor="#e2e8f0")

        info_text.set_text(
            f"A Peak:   {res_a['peak']:6.2f} ¢\n"
            f"B Peak:   {res_b['peak']:6.2f} ¢\n"
            f"Δ Peak:   {res_b['peak'] - res_a['peak']:+6.2f} ¢\n"
            f"Q_total:  {res_a['heat']:8.1f} J\n"
            f"1st Law:  {res_a['energy_residual']:+.2e} J\n"
            f"S_gen:    {res_a['entropy']:8.4f} J/K\n"
            f"Equil.:   {res_a['equilibrated']}"
        )
        fig.canvas.draw_idle()

    def on_proto(label: str) -> None:
        state["protocol"] = label
        redraw()

    def on_alloy(label: str) -> None:
        state["alloy_b"] = label
        redraw()

    def on_slider(_: float) -> None:
        state["custom_t"] = float(sl_t.val)
        state["custom_h"] = float(sl_h.val)
        if state["use_custom"]:
            redraw()

    def on_check(label: str) -> None:
        if label == "Custom T/h mode":
            state["use_custom"] = not state["use_custom"]
        else:
            state["radiation"] = not state["radiation"]
        redraw()

    rb_proto.on_clicked(on_proto)
    rb_alloy.on_clicked(on_alloy)
    sl_t.on_changed(on_slider)
    sl_h.on_changed(on_slider)
    chk.on_clicked(on_check)
    btn_run.on_clicked(redraw)

    redraw()
    plt.show()


if __name__ == "__main__":
    launch_lab()
