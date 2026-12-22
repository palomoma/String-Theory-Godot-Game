"""Generate cleanly formatted USC Guide PDF, 16:9 Presentation Slides PDF, and Technical Paper PDF."""
from pathlib import Path
import textwrap
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import matplotlib.image as mpimg
from matplotlib.backends.backend_pdf import PdfPages
from matplotlib.patches import FancyBboxPatch

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs"
SCRATCH = Path(r"C:\Users\andre\.gemini\antigravity\brain\f326ee68-2a2e-4014-8f85-9abeff2b03f3\scratch")

IMG_MENU = SCRATCH / "wake_bed_shots" / "01_main_menu_aerial.png"
IMG_PLAZA = SCRATCH / "natural_tex_shots" / "02_plaza_natural.png"
IMG_APT = SCRATCH / "natural_tex_shots" / "01_apartment_natural.png"
IMG_STUDIO = SCRATCH / "studio_shots" / "03_studio_gear.png"
IMG_LP = SCRATCH / "guitar_shapes_shots" / "01_lp_shape_crisp.png"
IMG_TUNER = DOCS / "renders" / "godot_tuner_ui.png"
IMG_CUSTOM = DOCS / "renders" / "godot_customizer_ui.png"
IMG_LAB = SCRATCH / "big_shots" / "04_thermal_cryo_lab.png"
IMG_GIG = SCRATCH / "gig_test" / "01_gig_playing.png"


def _place_img(fig, rect, path: Path, border_col="#333333"):
    if not path.exists():
        return
    ax_img = fig.add_axes(rect)
    ax_img.imshow(mpimg.imread(str(path)))
    ax_img.set_xticks([])
    ax_img.set_yticks([])
    for sp in ax_img.spines.values():
        sp.set_edgecolor(border_col)
        sp.set_linewidth(1.0)


# ===========================================================================
# SHARED USC ACADEMIC REPORT HELPERS (Zero margin clipping, clean seal)
# ===========================================================================
def usc_page(num: int = 0):
    fig = plt.figure(figsize=(8.5, 11.0), facecolor="white")
    ax = fig.add_axes([0, 0, 1, 1], facecolor="white")
    ax.set_xlim(0, 8.5)
    ax.set_ylim(0, 11.0)
    ax.axis("off")
    if num > 0:
        ax.text(4.25, 0.45, f"{num}", fontsize=10, fontfamily="serif", color="#222222", ha="center")
    return fig, ax


def usc_title_page(pdf: PdfPages, course: str, title: str, subtitle: str = ""):
    fig, ax = usc_page(0)
    ax.text(4.25, 9.25, course, fontsize=14, fontfamily="serif", fontweight="bold", ha="center", color="#111111")
    ax.text(4.25, 8.65, title, fontsize=13.5, fontfamily="serif", fontweight="bold", ha="center", va="top", color="#111111", linespacing=1.45)
    if subtitle:
        ax.text(4.25, 7.85, subtitle, fontsize=11, fontfamily="serif", style="italic", ha="center", color="#444444")

    # Clean concentric USC-style emblem with text properly fitted inside rings
    ring_out = plt.Circle((4.25, 5.55), 1.48, fill=False, edgecolor="#111111", linewidth=2.2)
    ring_in = plt.Circle((4.25, 5.55), 1.32, fill=False, edgecolor="#7a1518", linewidth=1.0)
    ax.add_patch(ring_out)
    ax.add_patch(ring_in)
    ax.text(4.25, 6.28, "UNIVERSITY OF\nSOUTHERN CALIFORNIA", fontsize=8.5, fontfamily="serif", fontweight="bold", ha="center", va="center", color="#111111", linespacing=1.2)
    ax.text(4.25, 5.82, "1880", fontsize=10.5, fontfamily="serif", ha="center", va="center", color="#111111")
    ax.text(4.25, 5.32, "VITERBI SCHOOL OF\nENGINEERING", fontsize=9.5, fontfamily="serif", fontweight="bold", ha="center", va="center", color="#7a1518", linespacing=1.25)
    ax.text(4.25, 4.65, "PALMAM QUI MERUIT FERAT", fontsize=7.2, fontfamily="serif", style="italic", ha="center", va="center", color="#333333")

    ax.text(4.25, 3.20, "Andrew Palomo-Marin", fontsize=12.5, fontfamily="serif", ha="center", color="#111111")
    ax.text(4.25, 2.82, "USC ID: 4737189261", fontsize=12, fontfamily="serif", ha="center", color="#111111")
    ax.text(4.25, 2.44, "Department of Aerospace & Mechanical Engineering", fontsize=11.5, fontfamily="serif", ha="center", color="#111111")
    ax.text(4.25, 2.06, "Fall 2026", fontsize=12, fontfamily="serif", ha="center", color="#111111")
    pdf.savefig(fig, facecolor="white")
    plt.close(fig)


def usc_heading(ax, y: float, text: str) -> float:
    ax.text(1.00, y, text, fontsize=11.5, fontfamily="serif", fontweight="bold", color="#111111", va="top")
    return y - 0.28


def usc_para(ax, y: float, text: str, wrap_width: int = 80, dy: float = 0.21, indent: float = 1.00) -> float:
    cy = y
    for raw_line in text.split("\n"):
        wrapped = textwrap.wrap(raw_line, width=wrap_width) if raw_line.strip() else [""]
        for line in wrapped:
            ax.text(indent, cy, line, fontsize=10.2, fontfamily="serif", color="#111111", va="top")
            cy -= dy
    return cy - 0.10


def usc_eq(ax, y: float, tex: str, num: int) -> float:
    ax.text(4.25, y, tex, fontsize=11.2, fontfamily="serif", color="#111111", ha="center", va="center")
    ax.text(7.50, y, f"({num})", fontsize=10.2, fontfamily="serif", color="#111111", ha="right", va="center")
    return y - 0.44


# ===========================================================================
# 1. PLAYER GUIDE & LEARNING OUTCOMES PDF (USC Report Style)
# ===========================================================================
def build_guide_pdf():
    out = DOCS / "String_Theory_Game_Guide_and_Learning_Outcomes.pdf"
    with PdfPages(out) as pdf:
        usc_title_page(
            pdf,
            "AME 310: Engineering Thermodynamics",
            "String Theory: Thermal Frontiers\nPlayer Guide & Learning Outcomes",
            "Interactive 3D First-Person Simulation Manual",
        )

        # Page 2: Abstract, Launching, Controls, Figure 1
        fig, ax = usc_page(2)
        y = 10.05
        y = usc_heading(ax, y, "Abstract:")
        y = usc_para(ax, y,
            "String Theory: Thermal Frontiers is a first-person 3D educational game built in Godot 4.8 "
            "and paired with a Python thermodynamic simulation engine. Students explore a USC Epstein Plaza "
            "neighborhood, customize guitars, tune strings by tension, and run thermal stability experiments."
        )
        y = usc_heading(ax, y, "1. Launching & Opening Sequence:")
        y = usc_para(ax, y,
            "Double-click Play_String_Theory.bat (Windows) or open the hosted browser URL. On the title "
            "screen, an aerial camera orbits Epstein Plaza. Selecting New Game swoops into Apartment 4B, "
            "plays a wake-up blink with introductory quotes, and opens the 3D Character Studio (Body, Hair "
            "& Beard, Outfit, Glasses, and Headphones). Gameplay starts lying in bed; press [E] or [Space] to rise."
        )
        y = usc_heading(ax, y, "2. Controls & Navigation Reference:")
        rows = [
            ("W A S D / Shift / Space", "Walk, sprint, and jump (or [Space]/[E] to get out of bed)"),
            ("Mouse", "Look around (click viewport to capture cursor; [Esc] releases)"),
            ("E  /  F", "Interact (doors, NPCs, guitars, bed) / Hold or holster guitar"),
            ("P  /  N  /  Tab", "Live Stage Gig ([A][S][D][F]) / Research Notebook / Campus Map"),
            ("G  /  M  /  H  /  Esc", "Guidance trail / Minimap / Help / Pause & Graphics settings"),
        ]
        ax.plot([1.00, 7.50], [y, y], color="#111111", linewidth=1.1)
        ax.text(1.10, y - 0.16, "Input", fontsize=9.8, fontfamily="serif", fontweight="bold", va="center")
        ax.text(3.20, y - 0.16, "Action", fontsize=9.8, fontfamily="serif", fontweight="bold", va="center")
        ax.plot([1.00, 7.50], [y - 0.32, y - 0.32], color="#111111", linewidth=0.8)
        cy = y - 0.50
        for k, v in rows:
            ax.text(1.10, cy, k, fontsize=9.3, fontfamily="serif", fontweight="bold", va="center")
            ax.text(3.20, cy, v, fontsize=9.3, fontfamily="serif", va="center")
            cy -= 0.30
        ax.plot([1.00, 7.50], [cy + 0.12, cy + 0.12], color="#111111", linewidth=1.1)

        _place_img(fig, [0.13, 0.11, 0.35, 0.18], IMG_MENU)
        _place_img(fig, [0.52, 0.11, 0.35, 0.18], IMG_STUDIO)
        ax.text(4.25, 0.85, "Figure 1. Live 3D aerial title screen (left) and 3D Character Studio (right).",
                fontsize=9.0, fontfamily="serif", style="italic", ha="center", color="#222222")
        pdf.savefig(fig, facecolor="white")
        plt.close(fig)

        # Page 3: Walkthrough, Equations & Outcomes
        fig, ax = usc_page(3)
        y = 10.05
        y = usc_heading(ax, y, "3. Step-by-Step Mission Walkthrough:")
        y = usc_para(ax, y,
            "Mission 1 (Your First Guitar): Leave Apartment 4B, follow the floor trail to Thermal Fret & "
            "Luthiery, speak with Andrew, inspect 3+ guitars, buy and customize one, carry the case home, "
            "open it, and place the guitar on your stand.\n"
            "Mission 2 (Getting in Tune): Visit Dr. Anita Penkova in Vivian Hall. Pluck each string and "
            "drag its 3D tuning peg (or bridge fine tuner if clamped) within ±3 cents (±500-cent safeguard).\n"
            "Missions 3–10 (Thermal Labs): Complete cold recovery (M3), heat chamber audit (M4), rapid "
            "convection transient (M5), stage emergency (M6), vacuum radiation (M7), string alloy A/B (M8), "
            "orbital synthesis (M9), and zero-tool thermal lock design (M10)."
        )
        y = usc_heading(ax, y, "4. Governing Equations & Learning Outcomes:")
        y = usc_eq(ax, y - 0.06, r"$f = \frac{1}{2L}\sqrt{\frac{F}{\mu}}$", 1)
        y = usc_eq(ax, y, r"$\Delta F = E\,A\,(\alpha_{\mathrm{neck}} - \alpha_{\mathrm{string}})\,\Delta T$", 2)
        y = usc_eq(ax, y, r"$m\,c_p\,\frac{dT}{dt} = \dot{Q}_{\mathrm{in}} - h\,A_s\,(T - T_\infty) - \varepsilon\,\sigma\,A_s\,(T^4 - T_{\mathrm{surr}}^4)$", 3)
        y = usc_para(ax, y - 0.06,
            "Learning Outcomes: Students distinguish mechanical string tension (Eq. 1) from thermal strain "
            "(Eq. 2), apply First Law convection/radiation balances (Eq. 3), verify Second Law entropy "
            "generation (S_gen >= 0), and evaluate neck/string CTE pairs and bridge mechanisms."
        )
        _place_img(fig, [0.13, 0.11, 0.35, 0.18], IMG_TUNER)
        _place_img(fig, [0.52, 0.11, 0.35, 0.18], IMG_LAB)
        ax.text(4.25, 0.85, "Figure 2. Mission 2 physical 3D tuner (left) and Thermal/Cryo laboratory station (right).",
                fontsize=9.0, fontfamily="serif", style="italic", ha="center", color="#222222")
        pdf.savefig(fig, facecolor="white")
        plt.close(fig)
    print(f"Generated {out}")


# ===========================================================================
# 2. 16:9 PRESENTATION SLIDES PDF (Clean, Balanced Grid, Zero Crowding)
# ===========================================================================
def _slide_base(title: str, tag: str, num: int, total: int):
    fig = plt.figure(figsize=(13.333, 7.5), facecolor="#0d1522")
    ax = fig.add_axes([0, 0, 1, 1], facecolor="#0d1522")
    ax.set_xlim(0, 13.333)
    ax.set_ylim(0, 7.5)
    ax.axis("off")
    ax.text(0.65, 6.95, tag, fontsize=10, color="#57d2ff", fontweight="bold")
    ax.text(0.65, 6.48, title, fontsize=23, color="#f4c95d", fontweight="bold")
    ax.plot([0.65, 12.68], [6.22, 6.22], color="#2a415e", linewidth=1.2)
    ax.text(0.65, 0.28, "String Theory: Thermal Frontiers  ·  USC AME 310  ·  Andrew Palomo-Marin", fontsize=9.5, color="#8fa7c2")
    ax.text(12.68, 0.28, f"{num} / {total}", fontsize=9.5, color="#8fa7c2", ha="right")
    return fig, ax


def _slide_card(ax, x, y, w, h, heading="", border="#2a415e"):
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.04,rounding_size=0.14",
                                facecolor="#142033", edgecolor=border, linewidth=1.2))
    if heading:
        ax.text(x + 0.24, y + h - 0.24, heading, fontsize=13.5, color="#f4c95d", fontweight="bold", va="top")


def build_slides_pdf():
    out = DOCS / "String_Theory_AME310_Presentation_Slides.pdf"
    total = 8
    with PdfPages(out) as pdf:
        # Slide 1
        fig, ax = _slide_base("String Theory: Thermal Frontiers", "USC AME 310  ·  ENGINEERING THERMODYNAMICS", 1, total)
        _slide_card(ax, 0.65, 1.05, 5.55, 4.85, "Project Overview", "#57d2ff")
        for i, b in enumerate([
            "• First-person 3D Godot 4.8 educational adventure",
            "• Authoritative Python SciPy/NumPy thermo engine",
            "• Modeled on USC Viterbi & Epstein Plaza",
            "• 10 progressive mechanical & thermal missions",
            "• Browser-playable WebGL + Windows launcher",
            "• Author: Andrew Palomo-Marin (Fall 2026)",
        ]):
            ax.text(0.90, 5.20 - i * 0.60, b, fontsize=12, color="#eef3fa", va="top")
        _slide_card(ax, 6.45, 1.05, 6.23, 4.85, "Live 3D Aerial Campus View", "#f4c95d")
        _place_img(fig, [0.50, 0.17, 0.44, 0.54], IMG_MENU, "#2a415e")
        pdf.savefig(fig, facecolor="#0d1522")
        plt.close(fig)

        # Slide 2
        fig, ax = _slide_base("Decoupled Simulation & Gameplay Architecture", "SOFTWARE & PHYSICS PIPELINE", 2, total)
        _slide_card(ax, 0.65, 1.05, 5.85, 4.85, "Godot 4.8 Client (Rendering & UX)", "#57d2ff")
        for i, t in enumerate([
            "• Compatibility / WebGL 2 renderer for laptops & web",
            "• Blender 5.3 guitars, pickguards & wearable gear",
            "• 512px top-art finishes & 3D Character Studio",
            "• Direct raycasted peg dragging & string plucking",
            "• Live stage concert gig ([P]) & 3D floor trail",
        ]):
            ax.text(0.90, 5.20 - i * 0.66, t, fontsize=12, color="#eef3fa", va="top")
        _slide_card(ax, 6.83, 1.05, 5.85, 4.85, "Python Engine (Authoritative Physics)", "#43e6a0")
        for i, t in enumerate([
            "• Session-isolated HTTP+JSON simulation server",
            "• Solves coupled mechanical-thermal ODEs in SI units",
            "• Cross-checked against SciPy solve_ivp (14/14 tests)",
            "• Enforces ±500-cent playable tuning safeguard",
            "• Docker + Render blueprint serves WebGL + API",
        ]):
            ax.text(7.08, 5.20 - i * 0.66, t, fontsize=12, color="#eef3fa", va="top")
        pdf.savefig(fig, facecolor="#0d1522")
        plt.close(fig)

        # Slide 3
        fig, ax = _slide_base("USC Epstein Plaza District & Guitar Showroom", "WORLD DESIGN & MISSION 1", 3, total)
        _slide_card(ax, 0.65, 1.05, 5.85, 4.85, "Epstein Plaza & Guitar Store Exterior", "#57d2ff")
        _place_img(fig, [0.065, 0.17, 0.41, 0.53], IMG_PLAZA, "#2a415e")
        _slide_card(ax, 6.83, 1.05, 5.85, 4.85, "512px Finish Inspection & Showroom", "#f4c95d")
        _place_img(fig, [0.525, 0.17, 0.41, 0.53], IMG_LP, "#2a415e")
        pdf.savefig(fig, facecolor="#0d1522")
        plt.close(fig)

        # Slide 4
        fig, ax = _slide_base("Mission 2: Mechanical String Physics & Tuning", "VIBRATING STRING FOUNDATION", 4, total)
        _slide_card(ax, 0.65, 1.05, 5.55, 4.85, "Ideal Vibrating String Model", "#57d2ff")
        ax.text(3.42, 4.70, r"$f = \frac{1}{2L}\sqrt{\frac{F}{\mu}}$", fontsize=24, color="#ffffff", ha="center", va="center")
        for i, t in enumerate([
            "• f: frequency [Hz],  L: scale length [m]",
            "• F: tension [N],  μ: linear mass density [kg/m]",
            "• Floating bridges couple all 6 string tensions",
            "• Clamped locking nuts route fine tuning to bridge",
        ]):
            ax.text(0.90, 3.85 - i * 0.55, t, fontsize=11.5, color="#eef3fa", va="top")
        _slide_card(ax, 6.45, 1.05, 6.23, 4.85, "Physical 3D Tuning Workbench", "#f4c95d")
        _place_img(fig, [0.50, 0.17, 0.44, 0.53], IMG_TUNER, "#2a415e")
        pdf.savefig(fig, facecolor="#0d1522")
        plt.close(fig)

        # Slide 5
        fig, ax = _slide_base("Why Materials Matter: Thermal Mismatch & Combos", "MISSIONS 3, 6 & 8", 5, total)
        _slide_card(ax, 0.65, 1.05, 5.65, 4.85, "Differential Thermal Strain", "#f4c95d")
        ax.text(3.48, 4.72, r"$\Delta F = E\,A\,(\alpha_{\mathrm{neck}} - \alpha_{\mathrm{string}})\,\Delta T$", fontsize=18, color="#ffffff", ha="center", va="center")
        for i, t in enumerate([
            "• Maple (4.2) + Stainless (14.5) = 10.3 ppm/K gap",
            "• Mahogany (5.0) + Nickel (11.5) = 6.5 ppm/K gap",
            "• Roasted Maple (3.1) + Ti-Core (8.6) = 5.5 ppm/K",
            "• Carbon (1.4) + Invar-36 (2.0) = 0.6 ppm/K (-94%!)",
        ]):
            ax.text(0.90, 3.90 - i * 0.56, t, fontsize=11.5, color="#eef3fa", va="top")
        _slide_card(ax, 6.55, 1.05, 6.13, 4.85, "3D Customizer Hardware Pairing", "#57d2ff")
        _place_img(fig, [0.51, 0.17, 0.43, 0.53], IMG_CUSTOM, "#2a415e")
        pdf.savefig(fig, facecolor="#0d1522")
        plt.close(fig)

        # Slide 6
        fig, ax = _slide_base("First Law Energy Balance & Second Law", "MISSIONS 4, 5 & 7", 6, total)
        _slide_card(ax, 0.65, 1.05, 6.00, 4.85, "Transient Lumped-Capacitance ODE", "#43e6a0")
        ax.text(3.65, 4.78, r"$m\,c_p\,\frac{dT}{dt} = \dot{Q}_{\mathrm{in}} - h\,A_s\,(T - T_\infty) - \varepsilon\,\sigma\,A_s\,(T^4 - T_{\mathrm{surr}}^4)$",
                fontsize=12.8, color="#ffffff", ha="center", va="center")
        ax.text(3.65, 4.00, r"$\dot{S}_{\mathrm{gen}} = \dot{S}_{\mathrm{total}} \geq 0$", fontsize=17, color="#57d2ff", ha="center", va="center")
        for i, t in enumerate([
            "• M4: Heated chamber steady-state energy audit",
            "• M5: Dual-leg convective transient peak capture",
            "• M7: Vacuum chamber radiative shutter trials",
        ]):
            ax.text(0.90, 3.25 - i * 0.56, t, fontsize=11.5, color="#eef3fa", va="top")
        _slide_card(ax, 6.90, 1.05, 5.78, 4.85, "Thermal & Cryo Laboratory", "#43e6a0")
        _place_img(fig, [0.53, 0.17, 0.41, 0.53], IMG_LAB, "#2a415e")
        pdf.savefig(fig, facecolor="#0d1522")
        plt.close(fig)

        # Slide 7
        fig, ax = _slide_base("Bridge Hardware, Stage Gigs & Upgrades", "COMPENSATION & PROGRESSION", 7, total)
        _slide_card(ax, 0.65, 1.05, 5.65, 4.85, "Bridges, Nuts & Progression", "#f4c95d")
        for i, t in enumerate([
            "• Fixed Tune-O-Matic / Hardtail: independent strings",
            "• Floyd Rose + Locking Nut: fine tuners at bridge",
            "• Evertune Bridge: Zone 2 spring cancels small drift",
            "• Live Stage Gigs ([P]) earn cash for upgrades",
            "• M9–M10: Orbital synthesis & zero-tool thermal lock",
        ]):
            ax.text(0.90, 5.20 - i * 0.64, t, fontsize=11.8, color="#eef3fa", va="top")
        _slide_card(ax, 6.55, 1.05, 6.13, 4.85, "Viterbi Acoustic Stage Gig ([P])", "#f4c95d")
        _place_img(fig, [0.51, 0.17, 0.43, 0.53], IMG_GIG, "#2a415e")
        pdf.savefig(fig, facecolor="#0d1522")
        plt.close(fig)

        # Slide 8
        fig, ax = _slide_base("Verification & USC AME 310 Outcomes", "VALIDATION & SUMMARY", 8, total)
        _slide_card(ax, 0.65, 1.05, 12.03, 4.85, "Key Outcomes & Automated Validation", "#43e6a0")
        for i, t in enumerate([
            "1. Mechanical vs. Thermal Distinction: Tension tuning (M2) separated cleanly from temperature drift (M3+).",
            "2. Material Combo Mastery: Students quantify why matched low-CTE pairs (Carbon + Invar-36) beat single swaps.",
            "3. First & Second Law Verification: Coupled convection + radiation ODEs cross-checked against SciPy solve_ivp.",
            "4. Hardware Trade-offs: Fixed vs. floating bridges, locking nuts, and Evertune constant-tension compensation.",
            "5. Verified Quality: 14/14 Python engine & web-server unit tests pass; live desktop & browser WebGL builds.",
        ]):
            ax.text(0.95, 5.15 - i * 0.72, t, fontsize=12.5, color="#eef3fa", va="top")
        pdf.savefig(fig, facecolor="#0d1522")
        plt.close(fig)
    print(f"Generated {out}")


# ===========================================================================
# 3. USC TECHNICAL PAPER PDF (Game-Focused + Material Combo Comparisons)
# ===========================================================================
def build_paper_pdf():
    out = DOCS / "String_Theory_AME310_Technical_Paper.pdf"
    with PdfPages(out) as pdf:
        usc_title_page(
            pdf,
            "AME 310: Engineering Thermodynamics",
            "How Guitar Materials & Hardware Combos Control Thermal Drift\nin String Theory: Thermal Frontiers",
        )

        # Page 2: Abstract, About the Game, Equations (1)-(3)
        fig, ax = usc_page(2)
        y = 10.05
        y = usc_heading(ax, y, "Abstract:")
        y = usc_para(ax, y,
            "String Theory: Thermal Frontiers is a first-person 3D guitar and thermodynamics game built in "
            "Godot 4.8 with a Python simulation backend. Players buy guitars in a USC Epstein Plaza store, "
            "customize their necks, strings, bridges, and nuts, and test how real builds react to freezing "
            "air, hot stage lights, and vacuum chambers. Using the game's built-in material specs, we compare "
            "how different hardware combinations reduce tuning drift: pairing a low-expansion Carbon Composite "
            "neck (1.4 ppm/K) with Invar-36 strings (2.0 ppm/K) cuts thermal mismatch by over 90% compared "
            "to standard maple and steel setups, while an Evertune bridge cancels small drifts mechanically."
        )
        y = usc_heading(ax, y, "1. Game Overview & Why Guitars Go Out of Tune:")
        y = usc_para(ax, y,
            "Players begin in Apartment 4B, walk across University Ave to Thermal Fret & Luthiery, and earn "
            "cash through live stage gigs ([P]) and lab missions to upgrade their gear. Before temperature "
            "changes are introduced, Mission 2 teaches the basic vibrating-string rule connecting pitch f, "
            "scale length L, string tension F, and linear mass density μ:"
        )
        y = usc_eq(ax, y, r"$f = \frac{1}{2L}\sqrt{\frac{F}{\mu}}$", 1)
        y = usc_para(ax, y,
            "In the thermal labs (Missions 3–10), temperature shifts ΔT cause both the guitar neck and metal "
            "strings to expand or contract at different rates (coefficients α_neck and α_string). That mismatch "
            "changes string tension ΔF and pushes the guitar sharp in the cold or flat in heat:"
        )
        y = usc_eq(ax, y, r"$\Delta F = E\,A\,(\alpha_{\mathrm{neck}} - \alpha_{\mathrm{string}})\,\Delta T$", 2)
        y = usc_para(ax, y,
            "How fast the guitar heats or cools depends on convection (airflow h) and radiation (stage lights "
            "or space vacuum ε σ) tracked by the First Law energy balance:"
        )
        y = usc_eq(ax, y, r"$m\,c_p\,\frac{dT}{dt} = \dot{Q}_{\mathrm{in}} - h\,A_s\,(T - T_\infty) - \varepsilon\,\sigma\,A_s\,(T^4 - T_{\mathrm{surr}}^4)$", 3)
        pdf.savefig(fig, facecolor="white")
        plt.close(fig)

        # Page 3: Figures 1 & 2, Table 1, Section 2
        fig, ax = usc_page(3)
        _place_img(fig, [0.12, 0.72, 0.36, 0.18], IMG_PLAZA)
        _place_img(fig, [0.52, 0.72, 0.36, 0.18], IMG_CUSTOM)
        ax.text(4.25, 7.65, "Figure 1. Epstein Plaza guitar district (left) and 3D Luthiery Customizer (right).",
                fontsize=9.2, fontfamily="serif", style="italic", ha="center", color="#111111")

        _place_img(fig, [0.12, 0.48, 0.36, 0.18], IMG_TUNER)
        _place_img(fig, [0.52, 0.48, 0.36, 0.18], IMG_LAB)
        ax.text(4.25, 5.02, "Figure 2. Mission 2 physical 3D tuner (left) and Thermal/Cryo chamber station (right).",
                fontsize=9.2, fontfamily="serif", style="italic", ha="center", color="#111111")

        ax.text(1.00, 4.55, "Table 1. Thermal mismatch |α_string - α_neck| across in-game guitar combinations",
                fontsize=10.2, fontfamily="serif", fontweight="bold", color="#111111")
        tbl = [
            ("Starter Maple + Stainless", "4.2 / 14.5", "10.3 ppm/K", "Baseline (Largest Drift)"),
            ("Starter Maple + Nickel-Steel", "4.2 / 11.5", "7.3 ppm/K", "~29% less mismatch"),
            ("Starter Mahogany + Nickel", "5.0 / 11.5", "6.5 ppm/K", "~37% less mismatch"),
            ("Roasted Maple + Titanium-Core", "3.1 / 8.6", "5.5 ppm/K", "~47% less mismatch"),
            ("Mahogany + Invar-36", "5.0 / 2.0", "3.0 ppm/K", "~71% less (reverse sign)"),
            ("Carbon Neck + Invar-36", "1.4 / 2.0", "0.6 ppm/K", "~94% less mismatch (Best)"),
        ]
        y = 4.25
        ax.plot([1.00, 7.50], [y, y], color="#111111", linewidth=1.1)
        ax.text(1.08, y - 0.15, "In-Game Build Combo", fontsize=9.3, fontfamily="serif", fontweight="bold", va="center")
        ax.text(3.45, y - 0.15, "α_neck / α_str", fontsize=9.3, fontfamily="serif", fontweight="bold", va="center")
        ax.text(4.70, y - 0.15, "Mismatch", fontsize=9.3, fontfamily="serif", fontweight="bold", va="center")
        ax.text(5.78, y - 0.15, "Relative Stability", fontsize=9.3, fontfamily="serif", fontweight="bold", va="center")
        ax.plot([1.00, 7.50], [y - 0.30, y - 0.30], color="#111111", linewidth=0.8)
        cy = y - 0.48
        for combo, alphas, gap, rel in tbl:
            ax.text(1.08, cy, combo, fontsize=9.0, fontfamily="serif", va="center")
            ax.text(3.45, cy, alphas, fontsize=9.0, fontfamily="serif", va="center")
            ax.text(4.70, cy, gap, fontsize=9.0, fontfamily="serif", va="center")
            ax.text(5.78, cy, rel, fontsize=9.0, fontfamily="serif", va="center")
            cy -= 0.30
        ax.plot([1.00, 7.50], [cy + 0.10, cy + 0.10], color="#111111", linewidth=1.1)

        y2 = cy - 0.18
        y2 = usc_heading(ax, y2, "2. Why Matched Combos Beat Single Upgrades:")
        y2 = usc_para(ax, y2,
            "Putting expensive Invar-36 strings (2.0 ppm/K) on a Mahogany neck (5.0 ppm/K) still leaves a "
            "3.0 ppm/K gap. Pairing Invar-36 with a Carbon Composite neck (1.4 ppm/K) drops the gap to "
            "0.6 ppm/K—over 12x smaller than Maple + Nickel-Steel (7.3 ppm/K)."
        )
        pdf.savefig(fig, facecolor="white")
        plt.close(fig)

        # Page 4: Bridges, Nuts, Stage Gig & Conclusion
        fig, ax = usc_page(4)
        y = 10.05
        y = usc_heading(ax, y, "3. Bridge, Nut & Tuner Combos:")
        y = usc_para(ax, y,
            "Bridge hardware also determines how a player manages thermal drift during labs and concerts:\n"
            "• Fixed Tune-O-Matic / Hardtail: Each string tunes independently, making recovery predictable.\n"
            "• Floating Tremolo / Floyd Rose: Spring-coupled strings pull against one another—retuning one "
            "drifting string shifts the rest. A Floyd Locking Nut (+$55) prevents nut-slot binding and "
            "routes tuning to bridge fine tuners.\n"
            "• Evertune Constant-Tension Bridge (+$120): Uses calibrated saddle springs (Zone 2) to keep "
            "string tension steady under small temperature shifts, making it the strongest upgrade in-game."
        )
        y = usc_heading(ax, y, "4. Conclusion:")
        y = usc_para(ax, y,
            "String Theory: Thermal Frontiers turns guitar building into a hands-on engineering trade-off. "
            "Players start with affordable instruments that drift noticeably under cold or heat, earn cash "
            "from stage gigs and lab missions, and discover firsthand why matched low-CTE pairs (Carbon + "
            "Invar-36) and constant-tension bridges (Evertune) outperform standard setups."
        )
        y = usc_heading(ax, y, "References:")
        y = usc_para(ax, y,
            "[1] USC AME 310 Project Requirements & String Theory: Thermal Frontiers Guitar Catalog.\n"
            "[2] Moran, Shapiro, Boettner, Bailey. Fundamentals of Engineering Thermodynamics."
        )
        _place_img(fig, [0.28, 0.12, 0.44, 0.22], IMG_GIG)
        ax.text(4.25, 0.90, "Figure 3. Live Viterbi Stage Gig where players earn cash to unlock Carbon, Invar-36, and Evertune upgrades.",
                fontsize=9.0, fontfamily="serif", style="italic", ha="center", color="#111111")
        pdf.savefig(fig, facecolor="white")
        plt.close(fig)
    print(f"Generated {out}")


if __name__ == "__main__":
    build_guide_pdf()
    build_slides_pdf()
    build_paper_pdf()
