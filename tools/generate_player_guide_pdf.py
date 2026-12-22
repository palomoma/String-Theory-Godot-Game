"""Generate a clean, multi-page PDF Player Guide & USC AME 310 Learning Outcomes document."""
from pathlib import Path
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.backends.backend_pdf import PdfPages
from matplotlib.patches import FancyBboxPatch

OUT_PDF = Path(__file__).resolve().parent.parent / "docs" / "String_Theory_Game_Guide_and_Learning_Outcomes.pdf"

BG = "#0c131d"
CARD = "#131e2e"
BORDER = "#2a415e"
GOLD = "#f4c95d"
CYAN = "#57d2ff"
EMERALD = "#43e6a0"
TEXT = "#eef3fa"
MUTED = "#9db4ce"


def new_page(title: str, subtitle: str, page_num: int, total_pages: int):
    fig = plt.figure(figsize=(8.5, 11.0), facecolor=BG)
    ax = fig.add_axes([0, 0, 1, 1], facecolor=BG)
    ax.set_xlim(0, 8.5)
    ax.set_ylim(0, 11.0)
    ax.axis("off")

    # Header bar
    ax.text(0.55, 10.42, "STRING THEORY: THERMAL FRONTIERS  ·  USC AME 310", fontsize=8.5, color=CYAN, fontweight="bold")
    ax.text(0.55, 10.10, title, fontsize=20, color=GOLD, fontweight="bold")
    ax.text(0.55, 9.83, subtitle, fontsize=10, color=MUTED)
    ax.plot([0.55, 7.95], [9.68, 9.68], color=BORDER, linewidth=1.2)

    # Footer
    ax.text(0.55, 0.35, "String Theory: Thermal Frontiers  |  Player Guide & Learning Outcomes", fontsize=8, color=MUTED)
    ax.text(7.95, 0.35, f"Page {page_num} of {total_pages}", fontsize=8, color=MUTED, ha="right")
    return fig, ax


def draw_card(ax, x: float, y: float, w: float, h: float, heading: str = "", accent: str = BORDER):
    patch = FancyBboxPatch(
        (x, y), w, h,
        boxstyle="round,pad=0.04,rounding_size=0.12",
        facecolor=CARD, edgecolor=accent, linewidth=1.1,
    )
    ax.add_patch(patch)
    if heading:
        ax.text(x + 0.18, y + h - 0.28, heading, fontsize=11.5, color=GOLD, fontweight="bold", va="top")


def add_lines(ax, x: float, y: float, lines: list[str], fontsize: float = 9.2, color: str = TEXT, dy: float = 0.23):
    cy = y
    for line in lines:
        ax.text(x, cy, line, fontsize=fontsize, color=color, va="top")
        cy -= dy
    return cy


def build_pdf():
    OUT_PDF.parent.mkdir(parents=True, exist_ok=True)
    total = 4
    with PdfPages(OUT_PDF) as pdf:
        # ---------------- PAGE 1: Launch, Opening & Controls ----------------
        fig, ax = new_page(
            "Player Guide & Quick Start",
            "How to launch, customize yourself, explore Epstein Plaza, and control the game",
            1, total,
        )

        draw_card(ax, 0.55, 7.55, 7.40, 1.92, "1. Launching the Game", CYAN)
        add_lines(ax, 0.73, 7.55 + 1.48, [
            "• Single-Click Launch: Double-click Play_String_Theory.bat in the project folder.",
            "  It automatically starts the Python thermodynamic simulation server, launches Godot 4.8,",
            "  and shuts down the server cleanly when you exit the game.",
            "• Modes on the Title Screen (hovering over the live 3D aerial view of the campus):",
            "  – New Game: Full story opening (aerial zoom -> wake-up quotes -> Character Studio -> bed).",
            "  – Continue / Sandbox Mode: Resume your career or unlock $999,999 & all labs to test freely.",
            "  – Virtual Lab / Classic Lab: Standalone Python thermo lab or original HTML reference.",
        ], fontsize=9.0, dy=0.22)

        draw_card(ax, 0.55, 5.20, 7.40, 2.15, "2. Opening Sequence & Character Studio")
        add_lines(ax, 0.73, 5.20 + 1.72, [
            "• Waking Up: Pressing New Game swoops the camera from the sky into Apartment 4B,",
            "  fades through a regaining-consciousness blink + mysterious physics quotes, and opens",
            "  the 3D Character Studio.",
            "• Create Yourself: Customize Name, Body Silhouette (Casual/Blazer), Height & Build,",
            "  Skin & Eye Color, 6 Blender Hairstyles, Facial Hair, Glasses, Beanie/Cap/Headphones.",
            "• Starting in Bed: You wake up lying in bed looking at the ceiling. Look around with the",
            "  mouse, press [E] or [Space] to get up, or press [E] on your bed anytime to lie back down.",
        ], fontsize=9.0, dy=0.22)

        draw_card(ax, 0.55, 0.85, 7.40, 4.15, "3. Controls Reference", EMERALD)
        controls = [
            ("W A S D", "Walk / Strafe around Apartment 4B, University Ave & Epstein Plaza"),
            ("Shift", "Sprint across campus"),
            ("Space", "Jump (also Get Up when lying in bed)"),
            ("Mouse", "Look around (Click window to capture cursor; Esc releases)"),
            ("E", "Contextual Interact (Doors, NPCs, Guitars, Bed, Lab Cradles)"),
            ("F", "Hold / Holster your owned guitar in first-person view"),
            ("P", "Open Viterbi Acoustic Stage (Guitar Hero-style Concert Gig: A S D F)"),
            ("N", "Open Research Notebook (equations, variables & lab log)"),
            ("G  /  M", "Toggle 3D Floor Guidance Trail [G] or Minimap [M]"),
            ("Tab  /  H  /  Esc", "Full Neighborhood Map [Tab], Help [H], Pause & Graphics [Esc]"),
        ]
        cy = 0.85 + 3.68
        for key, desc in controls:
            ax.text(0.75, cy, key, fontsize=9.3, color=CYAN, fontweight="bold", va="top")
            ax.text(2.35, cy, desc, fontsize=9.1, color=TEXT, va="top")
            cy -= 0.34

        pdf.savefig(fig, facecolor=BG)
        plt.close(fig)

        # ---------------- PAGE 2: Missions 1-2 & Stage Gigs ----------------
        fig, ax = new_page(
            "Step-by-Step Gameplay Walkthrough",
            "From buying your first guitar to physical tuning and earning cash on stage",
            2, total,
        )

        draw_card(ax, 0.55, 6.25, 7.40, 3.20, "Mission 1: Your First Guitar (Apartment 4B -> Guitar Store)", GOLD)
        add_lines(ax, 0.73, 6.25 + 2.75, [
            "1. Get out of bed ([E] or [Space]) and leave Apartment 4B through the front door.",
            "2. Follow the glowing floor guidance trail across University Ave to Thermal Fret & Luthiery.",
            "3. Talk to Andrew at the counter, then browse the two-story showroom (30+ guitars).",
            "4. Inspect at least 3 guitars ([E]) to compare Scale Length, Neck Material, Bridge Type,",
            "   and String Alloy. Pluck strings in 3D or preview open notes.",
            "5. Purchase an affordable starter guitar (~320–450 USD) and optionally customize its finish,",
            "   pickguard, hardware, neck, bridge, and strings on the 3D Workbench.",
            "6. Pick up the guitar case at checkout, carry it home to Apartment 4B, open the case,",
            "   lift your guitar, and place it onto your home stand to complete Mission 1.",
        ], fontsize=9.0, dy=0.27)

        draw_card(ax, 0.55, 3.15, 7.40, 2.90, "Mission 2: Getting in Tune (Vivian Hall Teaching Studio)", CYAN)
        add_lines(ax, 0.73, 3.15 + 2.45, [
            "1. Pick up your guitar ([E] or [F]) and head to Vivian Hall on Epstein Plaza.",
            "2. Meet Dr. Anita Penkova and place your guitar into the Teaching Studio cradle.",
            "3. Pluck the highlighted string directly with your mouse to measure its frequency (Hz)",
            "   and tension (N) from the authoritative Python physics engine.",
            "4. Click and drag the matching 3D tuning peg (or bridge fine tuner if using a clamped",
            "   Floyd Rose locking nut) until pitch deviation is within ±3 cents.",
            "5. Tune all 6 strings (protected by a ±500-cent safeguard) and review the debrief.",
        ], fontsize=9.0, dy=0.27)

        draw_card(ax, 0.55, 0.85, 7.40, 2.10, "Live Stage Gigs & Gear Progression", EMERALD)
        add_lines(ax, 0.73, 0.85 + 1.66, [
            "• Press [P] (or visit the stage mic stand) to perform in the Viterbi Acoustic Stage.",
            "• Hit incoming notes on the 4-lane highway with [A] [S] [D] [F] (or 1-4) to build",
            "  streaks, hype the crowd, and earn cash payouts (120–340+ USD per song).",
            "• Spend earnings on Evertune constant-tension bridges, Floyd Rose systems, titanium/Invar",
            "  strings, Tim Henson's TOD10, and Mastery Camo guitars (Dark Matter, Orion, Damascus).",
        ], fontsize=9.0, dy=0.26)

        pdf.savefig(fig, facecolor=BG)
        plt.close(fig)

        # ---------------- PAGE 3: Thermal Engineering Campaign M3-M10 ----------------
        fig, ax = new_page(
            "Thermodynamics Campaign (Missions 3–10)",
            "Campus laboratory stations across the USC Viterbi-inspired Epstein Plaza district",
            3, total,
        )

        draw_card(ax, 0.55, 1.05, 7.40, 8.40, "Laboratory & Engineering Missions", GOLD)
        missions = [
            ("M3 · Frozen Guitar Recovery", "Olin / Thermal Lab",
             "Measure cold-soaked neck & string drift; recover tuning safely without snapping."),
            ("M4 · Heat Chamber Energy Audit", "Thermal Lab",
             "Apply First Law energy balances in a heated chamber; retune under elevated T."),
            ("M5 · Rapid Thermal Transient", "Thermal Lab",
             "Track fast convection transients across two thermal legs and record peak drift."),
            ("M6 · Live Concert Emergency", "Performance Venue",
             "Retune under stage spotlight heating before an encore deadline expires."),
            ("M7 · Radiation in a Vacuum", "Aerospace Research",
             "Test Stefan-Boltzmann radiative heat transfer with vacuum chamber shutters."),
            ("M8 · String Alloy A/B Test", "Materials Science",
             "Compare nickel-plated steel vs. low-CTE alloys while holding guitar geometry constant."),
            ("M9 · Passive Stability & Orbital Synthesis", "Aerospace Research",
             "Evaluate candidate thermal-mechanical setups across four matched orbital legs."),
            ("M10 · Zero-Tool Thermal Lock Design", "Materials Science",
             "Capstone: engineer a passive, tool-free locking/compensation system for stability."),
        ]
        cy = 1.05 + 7.90
        for mtitle, loc, desc in missions:
            ax.text(0.76, cy, mtitle, fontsize=10.2, color=CYAN, fontweight="bold", va="top")
            ax.text(7.75, cy, loc, fontsize=9.0, color=EMERALD, fontweight="bold", va="top", ha="right")
            ax.text(0.90, cy - 0.24, desc, fontsize=8.9, color=TEXT, va="top")
            ax.plot([0.76, 7.75], [cy - 0.56, cy - 0.56], color="#1e3046", linewidth=0.8)
            cy -= 0.94

        pdf.savefig(fig, facecolor=BG)
        plt.close(fig)

        # ---------------- PAGE 4: Equations & USC AME 310 Learning Outcomes ----------------
        fig, ax = new_page(
            "Physics Models & Learning Outcomes",
            "Core equations solved by the Python thermo engine and USC AME 310 educational goals",
            4, total,
        )

        draw_card(ax, 0.55, 5.20, 7.40, 4.25, "Governing Physical & Thermodynamic Equations", CYAN)
        eqs = [
            ("1. Ideal Vibrating String (Mechanical Foundation — Mission 2):",
             r"$f = \frac{1}{2L}\sqrt{\frac{F}{\mu}}$",
             "f: frequency [Hz],  L: vibrating length [m],  F: tension [N],  μ: linear mass density [kg/m]"),
            ("2. Differential Thermal Expansion & Tension Shift (Missions 3, 6, 8):",
             r"$\Delta F = E\,A\,(\alpha_{\mathrm{neck}} - \alpha_{\mathrm{string}})\,\Delta T$",
             "E: Young's modulus [Pa],  A: cross-sectional area [m²],  α: CTE [K⁻¹],  ΔT: temp change [K]"),
            ("3. First Law Lumped-Capacitance Energy Balance (Missions 4, 5, 7):",
             r"$m\,c_p\,\frac{dT}{dt} = \dot{Q}_{\mathrm{in}} - h\,A_s\,(T - T_\infty) - \varepsilon\,\sigma\,A_s\,(T^4 - T_{\mathrm{surr}}^4)$",
             "Convection (h) + Stefan-Boltzmann radiation (ε σ) governing transient temperature T(t)"),
            ("4. Second Law & Irreversibility (All Thermal Protocols):",
             r"$\dot{S}_{\mathrm{gen}} = \dot{S}_{\mathrm{total}} \geq 0$",
             "Heat flows spontaneously from hot to cold; entropy generation vanishes only at equilibrium."),
        ]
        cy = 5.20 + 3.80
        for label, tex, note in eqs:
            ax.text(0.75, cy, label, fontsize=9.2, color=GOLD, fontweight="bold", va="top")
            ax.text(1.05, cy - 0.34, tex, fontsize=11.5, color=TEXT, va="center")
            ax.text(0.75, cy - 0.62, note, fontsize=8.3, color=MUTED, va="top")
            cy -= 0.94

        draw_card(ax, 0.55, 0.85, 7.40, 4.10, "USC AME 310 Learning Outcomes", EMERALD)
        add_lines(ax, 0.73, 0.85 + 3.64, [
            "By completing the campaign, students demonstrate the ability to:",
            "1. Distinguish mechanical tuning relationships (tension, scale length, linear density) from",
            "   thermodynamic state changes caused by temperature excursions.",
            "2. Apply the First Law of Thermodynamics to transient heating and cooling systems with",
            "   coupled convective and radiative heat transfer.",
            "3. Analyze thermal equilibrium and Second Law entropy generation across multi-leg cycles.",
            "4. Quantify how material properties—specifically coefficient of thermal expansion (CTE),",
            "   specific heat, and emissivity—govern real-world structural and acoustic drift.",
            "5. Evaluate engineering trade-offs (low-CTE alloys, floating bridges, constant-tension",
            "   mechanisms, and passive thermal locks) using controlled A/B experiments.",
        ], fontsize=9.1, dy=0.31)

        pdf.savefig(fig, facecolor=BG)
        plt.close(fig)

    print(f"Generated {OUT_PDF}")


if __name__ == "__main__":
    build_pdf()
