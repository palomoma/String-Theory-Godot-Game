"""Generate USC-formatted Guide PDF, 16:9 Presentation Slides PDF, and Technical Paper PDF."""
from pathlib import Path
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


def _place_img(fig, rect, path: Path, border_col="#222222"):
    if not path.exists():
        return
    ax_img = fig.add_axes(rect)
    ax_img.imshow(mpimg.imread(str(path)))
    ax_img.set_xticks([])
    ax_img.set_yticks([])
    for sp in ax_img.spines.values():
        sp.set_edgecolor(border_col)
        sp.set_linewidth(0.9)


# ===========================================================================
# SHARED USC ACADEMIC REPORT HELPERS (White paper, Times/Serif, numbered eqs)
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
    ax.text(4.25, 9.20, course, fontsize=14, fontfamily="serif", fontweight="bold", ha="center", color="#111111")
    ax.text(4.25, 8.65, title, fontsize=14, fontfamily="serif", fontweight="bold", ha="center", color="#111111")
    if subtitle:
        ax.text(4.25, 8.20, subtitle, fontsize=11.5, fontfamily="serif", style="italic", ha="center", color="#333333")

    # Clean USC-style academic emblem graphic
    ring_out = plt.Circle((4.25, 5.75), 1.45, fill=False, edgecolor="#111111", linewidth=2.2)
    ring_in = plt.Circle((4.25, 5.75), 1.15, fill=False, edgecolor="#111111", linewidth=1.2)
    ax.add_patch(ring_out)
    ax.add_patch(ring_in)
    ax.text(4.25, 6.72, "UNIVERSITY OF SOUTHERN CALIFORNIA", fontsize=8.5, fontfamily="serif", fontweight="bold", ha="center", color="#111111")
    ax.text(4.25, 6.32, "1880", fontsize=11, fontfamily="serif", ha="center", color="#111111")
    ax.text(4.25, 5.65, "VITERBI\nSCHOOL OF ENGINEERING", fontsize=10.5, fontfamily="serif", fontweight="bold", ha="center", va="center", color="#7a1518")
    ax.text(4.25, 4.78, "PALMAM QUI MERUIT FERAT", fontsize=8.0, fontfamily="serif", style="italic", ha="center", color="#111111")

    ax.text(4.25, 3.35, "Andrew Palomo-Marin", fontsize=12.5, fontfamily="serif", ha="center", color="#111111")
    ax.text(4.25, 2.95, "USC ID: 4737189261", fontsize=12, fontfamily="serif", ha="center", color="#111111")
    ax.text(4.25, 2.55, "Department of Aerospace & Mechanical Engineering", fontsize=11.5, fontfamily="serif", ha="center", color="#111111")
    ax.text(4.25, 2.15, "Fall 2026", fontsize=12, fontfamily="serif", ha="center", color="#111111")
    pdf.savefig(fig, facecolor="white")
    plt.close(fig)


def usc_heading(ax, y: float, text: str) -> float:
    ax.text(0.95, y, text, fontsize=12, fontfamily="serif", fontweight="bold", color="#111111", va="top")
    return y - 0.30


def usc_para(ax, y: float, text: str, dy: float = 0.21, indent: float = 0.95) -> float:
    cy = y
    for line in text.split("\n"):
        ax.text(indent, cy, line, fontsize=10.5, fontfamily="serif", color="#111111", va="top")
        cy -= dy
    return cy - 0.08


def usc_eq(ax, y: float, tex: str, num: int) -> float:
    ax.text(4.25, y, tex, fontsize=11.5, fontfamily="serif", color="#111111", ha="center", va="center")
    ax.text(7.55, y, f"({num})", fontsize=10.5, fontfamily="serif", color="#111111", ha="right", va="center")
    return y - 0.42


# ===========================================================================
# 1. REFORMATTED PLAYER GUIDE & LEARNING OUTCOMES (USC Academic Format)
# ===========================================================================
def build_guide_pdf():
    out = DOCS / "String_Theory_Game_Guide_and_Learning_Outcomes.pdf"
    with PdfPages(out) as pdf:
        usc_title_page(
            pdf,
            "AME 310: Engineering Thermodynamics",
            "String Theory: Thermal Frontiers — Player Guide & Learning Outcomes",
            "Interactive 3D First-Person Simulation Manual",
        )

        # Page 2: Abstract, Launch & Opening Flow, Controls
        fig, ax = usc_page(2)
        y = 10.05
        y = usc_heading(ax, y, "Abstract:")
        y = usc_para(ax, y,
            "String Theory: Thermal Frontiers is a first-person 3D educational adventure built in Godot 4.8\n"
            "and coupled to an authoritative Python thermodynamic simulation engine. Students explore a\n"
            "Southern California university district modeled on USC Epstein Plaza, purchase and customize\n"
            "physical guitars, tune strings via mechanical tension, and perform controlled thermal experiments."
        )
        y = usc_heading(ax, y, "1. Launching & Opening Sequence:")
        y = usc_para(ax, y,
            "Double-click Play_String_Theory.bat (Windows) or open the hosted browser deployment link.\n"
            "The title screen orbits an aerial 3D view of Epstein Plaza. Selecting New Game transitions into\n"
            "an aerial descent toward Apartment 4B, a regaining-consciousness sequence with introductory quotes,\n"
            "and the 3D Character Studio (Body, Hair & Beard, Outfit, Glasses, and Headphones). After creating\n"
            "a student profile, gameplay begins lying in bed looking at the ceiling; press [E] or [Space] to rise."
        )
        y = usc_heading(ax, y, "2. Controls & Navigation Reference:")
        rows = [
            ("W A S D / Shift / Space", "Walk, sprint, and jump (or [Space]/[E] to get out of bed)"),
            ("Mouse", "First-person look (click viewport to capture cursor; [Esc] releases)"),
            ("E  /  F", "Contextual interact (doors, NPCs, guitars, bed) / Hold or holster guitar"),
            ("P  /  N  /  Tab", "Viterbi Acoustic Stage Gig ([A][S][D][F]) / Research Notebook / Campus Map"),
            ("G  /  M  /  H  /  Esc", "Guidance floor trail / Minimap / Help overlay / Pause & Graphics menu"),
        ]
        # Clean academic table
        ax.plot([0.95, 7.55], [y, y], color="#111111", linewidth=1.1)
        ax.text(1.05, y - 0.16, "Input", fontsize=10, fontfamily="serif", fontweight="bold", va="center")
        ax.text(3.15, y - 0.16, "Action", fontsize=10, fontfamily="serif", fontweight="bold", va="center")
        ax.plot([0.95, 7.55], [y - 0.32, y - 0.32], color="#111111", linewidth=0.8)
        cy = y - 0.50
        for k, v in rows:
            ax.text(1.05, cy, k, fontsize=9.5, fontfamily="serif", fontweight="bold", va="center")
            ax.text(3.15, cy, v, fontsize=9.5, fontfamily="serif", va="center")
            cy -= 0.30
        ax.plot([0.95, 7.55], [cy + 0.12, cy + 0.12], color="#111111", linewidth=1.1)

        _place_img(fig, [0.14, 0.10, 0.34, 0.18], IMG_MENU)
        _place_img(fig, [0.52, 0.10, 0.34, 0.18], IMG_STUDIO)
        ax.text(4.25, 0.85, "Figure 1. Live 3D aerial title screen (left) and 3D Character Studio with customizable gear (right).",
                fontsize=9.0, fontfamily="serif", style="italic", ha="center", color="#222222")
        pdf.savefig(fig, facecolor="white")
        plt.close(fig)

        # Page 3: Walkthrough, Equations & Learning Outcomes
        fig, ax = usc_page(3)
        y = 10.05
        y = usc_heading(ax, y, "3. Step-by-Step Mission Walkthrough:")
        y = usc_para(ax, y,
            "Mission 1 (Your First Guitar): Leave Apartment 4B, follow the guidance trail to Thermal Fret &\n"
            "Luthiery, speak with Andrew, inspect at least three guitars, purchase and customize an instrument,\n"
            "carry the case home, open it, and place the guitar on the stand.\n"
            "Mission 2 (Getting in Tune): Bring your guitar to Dr. Anita Penkova in Vivian Hall. Pluck each\n"
            "string and drag its 3D tuning peg (or bridge fine tuner if clamped) within ±3 cents (±500-cent limit).\n"
            "Missions 3–10 (Thermal Laboratories): Conduct cold recovery (M3), First Law heat audits (M4),\n"
            "rapid convection transients (M5), concert spotlight emergencies (M6), vacuum radiation tests (M7),\n"
            "string alloy A/B trials (M8), orbital synthesis (M9), and zero-tool thermal lock design (M10)."
        )
        y = usc_heading(ax, y, "4. Governing Equations & Course Learning Outcomes:")
        y = usc_eq(ax, y - 0.08, r"$f = \frac{1}{2L}\sqrt{\frac{F}{\mu}}$", 1)
        y = usc_eq(ax, y - 0.02, r"$\Delta F = E\,A\,(\alpha_{\mathrm{neck}} - \alpha_{\mathrm{string}})\,\Delta T$", 2)
        y = usc_eq(ax, y - 0.02, r"$m\,c_p\,\frac{dT}{dt} = \dot{Q}_{\mathrm{in}} - h\,A_s\,(T - T_\infty) - \varepsilon\,\sigma\,A_s\,(T^4 - T_{\mathrm{surr}}^4)$", 3)
        y = usc_para(ax, y - 0.06,
            "Upon completing the campaign, students demonstrate mastery of: (a) separating mechanical string\n"
            "physics (Eq. 1) from temperature-driven strain (Eq. 2); (b) applying First Law energy balances\n"
            "with convection and radiation (Eq. 3); (c) verifying Second Law entropy generation (S_gen >= 0);\n"
            "and (d) evaluating CTE, floating-bridge coupling, and passive thermal-compensation trade-offs."
        )
        _place_img(fig, [0.14, 0.11, 0.34, 0.18], IMG_TUNER)
        _place_img(fig, [0.52, 0.11, 0.34, 0.18], IMG_LAB)
        ax.text(4.25, 0.85, "Figure 2. Mission 2 physical 3D tuner (left) and Thermal / Cryogenic laboratory station (right).",
                fontsize=9.0, fontfamily="serif", style="italic", ha="center", color="#222222")
        pdf.savefig(fig, facecolor="white")
        plt.close(fig)
    print(f"Generated {out}")


# ===========================================================================
# 2. 16:9 PRESENTATION SLIDES PDF (with real screenshots & equations)
# ===========================================================================
def _slide_base(title: str, tag: str, num: int, total: int):
    fig = plt.figure(figsize=(13.333, 7.5), facecolor="#0d1522")
    ax = fig.add_axes([0, 0, 1, 1], facecolor="#0d1522")
    ax.set_xlim(0, 13.333)
    ax.set_ylim(0, 7.5)
    ax.axis("off")
    ax.text(0.65, 6.95, tag, fontsize=10, color="#57d2ff", fontweight="bold")
    ax.text(0.65, 6.48, title, fontsize=24, color="#f4c95d", fontweight="bold")
    ax.plot([0.65, 12.68], [6.22, 6.22], color="#2a415e", linewidth=1.2)
    ax.text(0.65, 0.28, "String Theory: Thermal Frontiers  ·  USC AME 310  ·  Andrew Palomo-Marin", fontsize=9.5, color="#8fa7c2")
    ax.text(12.68, 0.28, f"{num} / {total}", fontsize=9.5, color="#8fa7c2", ha="right")
    return fig, ax


def _slide_card(ax, x, y, w, h, heading="", border="#2a415e"):
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.04,rounding_size=0.14",
                                facecolor="#142033", edgecolor=border, linewidth=1.2))
    if heading:
        ax.text(x + 0.22, y + h - 0.25, heading, fontsize=13.5, color="#f4c95d", fontweight="bold", va="top")


def build_slides_pdf():
    out = DOCS / "String_Theory_AME310_Presentation_Slides.pdf"
    total = 8
    with PdfPages(out) as pdf:
        # Slide 1: Title Slide
        fig, ax = _slide_base("String Theory: Thermal Frontiers", "USC AME 310  ·  ENGINEERING THERMODYNAMICS", 1, total)
        _slide_card(ax, 0.65, 1.15, 5.4, 4.75, "Project Overview", "#57d2ff")
        bullets = [
            "• First-person 3D Godot 4.8 educational adventure",
            "• Authoritative Python SciPy/NumPy thermo engine",
            "• Modeled on USC Viterbi & Epstein Plaza",
            "• 10 progressive mechanical & thermal missions",
            "• Browser-playable WebGL + desktop launcher",
            "",
            "Author: Andrew Palomo-Marin (USC ID: 4737189261)",
            "Term: Fall 2026",
        ]
        cy = 5.30
        for b in bullets:
            ax.text(0.88, cy, b, fontsize=12, color="#eef3fa", va="top")
            cy -= 0.44
        _place_img(fig, [0.49, 0.16, 0.46, 0.62], IMG_MENU, "#57d2ff")
        pdf.savefig(fig, facecolor="#0d1522")
        plt.close(fig)

        # Slide 2: System Architecture
        fig, ax = _slide_base("Decoupled Simulation & Gameplay Architecture", "SOFTWARE & PHYSICS PIPELINE", 2, total)
        _slide_card(ax, 0.65, 1.15, 5.8, 4.75, "Godot 4.8 Client (Rendering & UX)", "#57d2ff")
        for i, t in enumerate([
            "• Compatibility / WebGL 2 renderer for laptops & browsers",
            "• Blender 5.3 procedural guitars, pickguards & accessories",
            "• 512px top-art finishes & 3D Character Studio",
            "• Direct raycasted peg dragging, string plucking & probes",
            "• Live stage concert gig ([P]) & 3D floor guidance trail",
        ]):
            ax.text(0.88, 5.25 - i * 0.56, t, fontsize=12, color="#eef3fa", va="top")
        _slide_card(ax, 6.85, 1.15, 5.8, 4.75, "Python Engine (Authoritative Physics)", "#43e6a0")
        for i, t in enumerate([
            "• Stateless/session-isolated HTTP+JSON simulation server",
            "• Solves coupled mechanical-thermal ODEs in SI units",
            "• Cross-checked against SciPy solve_ivp (14/14 tests)",
            "• Enforces ±500-cent playable tuning safeguard",
            "• Docker + Render blueprint serves WebGL + API together",
        ]):
            ax.text(7.08, 5.25 - i * 0.56, t, fontsize=12, color="#eef3fa", va="top")
        pdf.savefig(fig, facecolor="#0d1522")
        plt.close(fig)

        # Slide 3: Campus & Guitar Store
        fig, ax = _slide_base("USC Epstein Plaza District & Guitar Showroom", "WORLD DESIGN & MISSION 1", 3, total)
        _place_img(fig, [0.05, 0.22, 0.43, 0.54], IMG_PLAZA, "#57d2ff")
        _place_img(fig, [0.52, 0.22, 0.43, 0.54], IMG_LP, "#f4c95d")
        ax.text(3.4, 1.15, "Epstein Plaza, Guitar Store & Campus Labs", fontsize=12, color="#eef3fa", ha="center")
        ax.text(9.9, 1.15, "512px Finish Inspection & 30+ Showroom Guitars", fontsize=12, color="#eef3fa", ha="center")
        pdf.savefig(fig, facecolor="#0d1522")
        plt.close(fig)

        # Slide 4: Guitar Physics & Mission 2
        fig, ax = _slide_base("Mission 2: Mechanical String Physics & Tuning", "VIBRATING STRING FOUNDATION", 4, total)
        _slide_card(ax, 0.65, 1.15, 5.6, 4.75, "Ideal Vibrating String Model", "#57d2ff")
        ax.text(3.45, 4.65, r"$f = \frac{1}{2L}\sqrt{\frac{F}{\mu}}$", fontsize=24, color="#ffffff", ha="center", va="center")
        for i, t in enumerate([
            "• f: fundamental frequency [Hz]",
            "• L: vibrating scale length [m] (0.629–0.648 m)",
            "• F: string tension [N]",
            "• μ: linear mass density [kg/m]",
            "• Floating bridges couple all 6 string tensions",
            "• Clamped locking nuts route fine adjustments to bridge",
        ]):
            ax.text(0.88, 3.85 - i * 0.42, t, fontsize=11.5, color="#eef3fa", va="top")
        _place_img(fig, [0.50, 0.18, 0.45, 0.58], IMG_TUNER, "#f4c95d")
        pdf.savefig(fig, facecolor="#0d1522")
        plt.close(fig)

        # Slide 5: Thermal Drift & Expansion
        fig, ax = _slide_base("Thermomechanical Coupling & Tension Drift", "MISSIONS 3, 6 & 8", 5, total)
        _slide_card(ax, 0.65, 1.15, 5.7, 4.75, "Differential Thermal Strain", "#f4c95d")
        ax.text(3.50, 4.65, r"$\Delta F = E\,A\,(\alpha_{\mathrm{neck}} - \alpha_{\mathrm{string}})\,\Delta T$", fontsize=19, color="#ffffff", ha="center", va="center")
        for i, t in enumerate([
            "• Temperature shift ΔT alters string & neck lengths",
            "• Steel strings (α ≈ 11.5 ppm/K) vs Carbon neck (1.4 ppm/K)",
            "• Cooling (-20°C): tension rises -> pitch goes sharp",
            "• Heating (+45°C): tension drops -> pitch goes flat",
            "• Mission 8 isolates alloy CTE while holding geometry fixed",
        ]):
            ax.text(0.88, 3.85 - i * 0.46, t, fontsize=11.5, color="#eef3fa", va="top")
        _place_img(fig, [0.50, 0.18, 0.45, 0.58], IMG_CUSTOM, "#57d2ff")
        pdf.savefig(fig, facecolor="#0d1522")
        plt.close(fig)

        # Slide 6: First & Second Law Heat Transfer
        fig, ax = _slide_base("First Law Energy Balance & Second Law", "MISSIONS 4, 5 & 7", 6, total)
        _slide_card(ax, 0.65, 1.15, 6.1, 4.75, "Transient Lumped-Capacitance ODE", "#43e6a0")
        ax.text(3.70, 4.75, r"$m\,c_p\,\frac{dT}{dt} = \dot{Q}_{\mathrm{in}} - h\,A_s\,(T - T_\infty) - \varepsilon\,\sigma\,A_s\,(T^4 - T_{\mathrm{surr}}^4)$",
                fontsize=14.5, color="#ffffff", ha="center", va="center")
        ax.text(3.70, 3.95, r"$\dot{S}_{\mathrm{gen}} = \dot{S}_{\mathrm{total}} \geq 0$", fontsize=18, color="#57d2ff", ha="center", va="center")
        for i, t in enumerate([
            "• Mission 4: Heated chamber steady-state energy audit",
            "• Mission 5: Dual-leg convective transient peak capture",
            "• Mission 7: Vacuum chamber radiative shutter trials",
            "• Entropy generation verified non-negative at every step",
        ]):
            ax.text(0.88, 3.25 - i * 0.46, t, fontsize=11.5, color="#eef3fa", va="top")
        _place_img(fig, [0.53, 0.18, 0.42, 0.58], IMG_LAB, "#43e6a0")
        pdf.savefig(fig, facecolor="#0d1522")
        plt.close(fig)

        # Slide 7: Engineering Solutions & Stage Gig
        fig, ax = _slide_base("Engineering Design & Progression (M9–M10)", "COMPENSATION & PERFORMANCE", 7, total)
        _slide_card(ax, 0.65, 1.15, 5.6, 4.75, "Thermal Stability Hardware", "#f4c95d")
        for i, t in enumerate([
            "• Low-CTE Invar / Titanium-core string alloys",
            "• Carbon-composite necks for minimal thermal expansion",
            "• Evertune constant-tension spring saddle system",
            "• Mission 9: 4-leg orbital thermal-mechanical synthesis",
            "• Mission 10: Zero-tool passive thermal lock capstone",
            "• Live Viterbi Stage Gig ([P]) funds gear upgrades",
        ]):
            ax.text(0.88, 5.20 - i * 0.54, t, fontsize=12, color="#eef3fa", va="top")
        _place_img(fig, [0.50, 0.18, 0.45, 0.58], IMG_GIG, "#f4c95d")
        pdf.savefig(fig, facecolor="#0d1522")
        plt.close(fig)

        # Slide 8: Verification & Outcomes
        fig, ax = _slide_base("Verification & USC AME 310 Outcomes", "VALIDATION & SUMMARY", 8, total)
        _slide_card(ax, 0.65, 1.15, 12.0, 4.75, "Key Outcomes & Automated Validation", "#43e6a0")
        for i, t in enumerate([
            "1. Mechanical vs. Thermodynamic Distinction: Students experience tension tuning (M2) before thermal drift (M3+).",
            "2. First Law & Transient Analysis: Coupled convection + Stefan-Boltzmann radiation modeled and verified via SciPy.",
            "3. Second Law & Equilibrium: Entropy generation tracked across heating, cooling, and vacuum shutter protocols.",
            "4. Design Trade-offs: Controlled A/B comparison of alloys, bridge mechanisms, and passive thermal locks.",
            "5. Verified Quality: 14/14 Python engine & web-server unit tests pass; live Godot 4.8 & browser WebGL support.",
        ]):
            ax.text(0.95, 5.15 - i * 0.72, t, fontsize=13, color="#eef3fa", va="top")
        pdf.savefig(fig, facecolor="#0d1522")
        plt.close(fig)
    print(f"Generated {out}")


# ===========================================================================
# 3. USC TECHNICAL PAPER PDF (Exact Lab Report Format + Images + Formulas)
# ===========================================================================
def build_paper_pdf():
    out = DOCS / "String_Theory_AME310_Technical_Paper.pdf"
    with PdfPages(out) as pdf:
        usc_title_page(
            pdf,
            "AME 310: Engineering Thermodynamics",
            "How Guitar Materials & Hardware Combos Control Thermal Drift\nin String Theory: Thermal Frontiers",
        )

        # Page 2: Abstract, About the Game, Why Materials Matter
        fig, ax = usc_page(2)
        y = 10.05
        y = usc_heading(ax, y, "Abstract:")
        y = usc_para(ax, y,
            "String Theory: Thermal Frontiers is a first-person 3D guitar and thermodynamics game built in\n"
            "Godot 4.8 with a Python simulation backend. Players buy guitars in a USC Epstein Plaza store,\n"
            "customize their necks, strings, bridges, and nuts, and test how real builds react to freezing\n"
            "air, hot stage lights, and vacuum chambers. Using the game's built-in material specs, we compare\n"
            "how different hardware combinations reduce tuning drift: pairing a low-expansion Carbon Composite\n"
            "neck (1.4 ppm/K) with Invar-36 strings (2.0 ppm/K) cuts thermal mismatch by over 90% compared\n"
            "to standard maple and steel setups, while an Evertune bridge cancels small drifts mechanically."
        )
        y = usc_heading(ax, y, "1. Game Overview & Why Guitars Go Out of Tune:")
        y = usc_para(ax, y,
            "In the game, you start as an engineering student in Apartment 4B, walk across University Ave\n"
            "to Thermal Fret & Luthiery, and earn money through live stage gigs ([P]) and lab missions to\n"
            "upgrade your gear. Before temperature changes are introduced, Mission 2 teaches the basic\n"
            "vibrating-string rule connecting pitch f, scale length L, string tension F, and string mass μ:"
        )
        y = usc_eq(ax, y, r"$f = \frac{1}{2L}\sqrt{\frac{F}{\mu}}$", 1)
        y = usc_para(ax, y,
            "Once you enter the thermal labs (Missions 3–10), temperature shifts ΔT cause both the guitar\n"
            "neck and the metal strings to expand or contract. Because the neck and strings are made of\n"
            "different materials, they shrink or stretch at different rates (coefficients α_neck and α_string).\n"
            "That mismatch changes the string tension ΔF and pushes the guitar sharp in the cold or flat in heat:"
        )
        y = usc_eq(ax, y, r"$\Delta F = E\,A\,(\alpha_{\mathrm{neck}} - \alpha_{\text{string}})\,\Delta T$", 2)
        y = usc_para(ax, y,
            "Meanwhile, how fast the guitar heats up or cools down depends on convection (air flow h) and\n"
            "radiation (stage lights or space vacuum ε σ) as tracked by the First Law energy balance:"
        )
        y = usc_eq(ax, y, r"$m\,c_p\,\frac{dT}{dt} = \dot{Q}_{\mathrm{in}} - h\,A_s\,(T - T_\infty) - \varepsilon\,\sigma\,A_s\,(T^4 - T_{\mathrm{surr}}^4)$", 3)
        pdf.savefig(fig, facecolor="white")
        plt.close(fig)

        # Page 3: Game Screenshots & Material Combo Comparison Table 1
        fig, ax = usc_page(3)
        _place_img(fig, [0.12, 0.71, 0.36, 0.19], IMG_PLAZA)
        _place_img(fig, [0.52, 0.71, 0.36, 0.19], IMG_CUSTOM)
        ax.text(4.25, 7.55, "Figure 1. Epstein Plaza guitar district (left) and 3D Luthiery Customizer where parts are swapped (right).",
                fontsize=9.2, fontfamily="serif", style="italic", ha="center", color="#111111")

        _place_img(fig, [0.12, 0.46, 0.36, 0.19], IMG_TUNER)
        _place_img(fig, [0.52, 0.46, 0.36, 0.19], IMG_LAB)
        ax.text(4.25, 4.82, "Figure 2. Mission 2 physical 3D tuning workbench (left) and Thermal/Cryo chamber testing (right).",
                fontsize=9.2, fontfamily="serif", style="italic", ha="center", color="#111111")

        ax.text(0.95, 4.35, "Table 1. Thermal mismatch |α_string - α_neck| across in-game guitar combinations",
                fontsize=10.5, fontfamily="serif", fontweight="bold", color="#111111")
        tbl = [
            ("Starter Maple + Stainless", "4.2 / 14.5", "10.3 ppm/K", "Baseline (Largest Drift)"),
            ("Starter Maple + Nickel-Steel", "4.2 / 11.5", "7.3 ppm/K", "~29% less mismatch"),
            ("Starter Mahogany + Nickel", "5.0 / 11.5", "6.5 ppm/K", "~37% less mismatch"),
            ("Roasted Maple + Titanium-Core", "3.1 / 8.6", "5.5 ppm/K", "~47% less mismatch"),
            ("Mahogany + Invar-36", "5.0 / 2.0", "3.0 ppm/K", "~71% less (reverse sign)"),
            ("Carbon Neck + Invar-36", "1.4 / 2.0", "0.6 ppm/K", "~94% less mismatch (Best)"),
        ]
        y = 4.05
        ax.plot([0.95, 7.55], [y, y], color="#111111", linewidth=1.1)
        ax.text(1.05, y - 0.15, "In-Game Build Combo", fontsize=9.5, fontfamily="serif", fontweight="bold", va="center")
        ax.text(3.45, y - 0.15, "α_neck / α_str", fontsize=9.5, fontfamily="serif", fontweight="bold", va="center")
        ax.text(4.75, y - 0.15, "Mismatch", fontsize=9.5, fontfamily="serif", fontweight="bold", va="center")
        ax.text(5.85, y - 0.15, "Relative Stability", fontsize=9.5, fontfamily="serif", fontweight="bold", va="center")
        ax.plot([0.95, 7.55], [y - 0.30, y - 0.30], color="#111111", linewidth=0.8)
        cy = y - 0.50
        for combo, alphas, gap, rel in tbl:
            ax.text(1.05, cy, combo, fontsize=9.2, fontfamily="serif", va="center")
            ax.text(3.45, cy, alphas, fontsize=9.2, fontfamily="serif", va="center")
            ax.text(4.75, cy, gap, fontsize=9.2, fontfamily="serif", va="center")
            ax.text(5.85, cy, rel, fontsize=9.2, fontfamily="serif", va="center")
            cy -= 0.32
        ax.plot([0.95, 7.55], [cy + 0.12, cy + 0.12], color="#111111", linewidth=1.1)

        y2 = cy - 0.15
        y2 = usc_heading(ax, y2, "2. How Hardware Combos Work Together:")
        y2 = usc_para(ax, y2,
            "• Matched Pairs Beat Single Upgrades: Putting expensive Invar-36 strings (2.0 ppm/K) on a\n"
            "  Mahogany neck (5.0 ppm/K) still leaves a 3.0 ppm/K gap. Pairing Invar-36 with Carbon Composite\n"
            "  (1.4 ppm/K) drops the gap to 0.6 ppm/K—over 12x smaller than Maple + Nickel-Steel (7.3 ppm/K)."
        )
        pdf.savefig(fig, facecolor="white")
        plt.close(fig)

        # Page 4: Bridges, Nuts, Stage Gig & Conclusion
        fig, ax = usc_page(4)
        y = 10.05
        y = usc_heading(ax, y, "3. Bridge, Nut & Tuner Combos:")
        y = usc_para(ax, y,
            "In addition to wood and string alloys, bridge hardware dramatically changes how a player handles\n"
            "thermal drift during missions and concerts:\n"
            "• Fixed Tune-O-Matic / Hardtail: Each string is independent, making retuning fast and predictable.\n"
            "• Floating Tremolo / Floyd Rose: Strings pull against springs together—tightening one string pulls\n"
            "  others flat. A Floyd Locking Nut (+$55) prevents nut-slot binding and moves tuning to fine tuners.\n"
            "• Evertune Constant-Tension Bridge (+$120): Uses calibrated saddle springs (Zone 2) to keep string\n"
            "  tension constant even as temperature shifts, making it the strongest mechanical upgrade in the game."
        )
        y = usc_heading(ax, y, "4. Conclusion:")
        y = usc_para(ax, y,
            "String Theory: Thermal Frontiers turns guitar building into a hands-on engineering trade-off.\n"
            "Players start with affordable starter guitars that drift noticeably under cold or heat, earn cash\n"
            "through live stage gigs and lab missions, and discover firsthand why low-CTE neck/string pairs\n"
            "(Carbon + Invar-36) and constant-tension bridges (Evertune) outperform standard setups."
        )
        y = usc_heading(ax, y, "References:")
        y = usc_para(ax, y,
            "[1] USC AME 310 Project Requirements & String Theory: Thermal Frontiers Guitar Catalog.\n"
            "[2] Moran, Shapiro, Boettner, Bailey. Fundamentals of Engineering Thermodynamics."
        )
        _place_img(fig, [0.28, 0.11, 0.44, 0.23], IMG_GIG)
        ax.text(4.25, 0.85, "Figure 3. Live Viterbi Stage Gig where players earn cash to unlock Carbon, Invar-36, and Evertune upgrades.",
                fontsize=9.0, fontfamily="serif", style="italic", ha="center", color="#111111")
        pdf.savefig(fig, facecolor="white")
        plt.close(fig)
    print(f"Generated {out}")
    print(f"Generated {out}")


if __name__ == "__main__":
    build_guide_pdf()
    build_slides_pdf()
    build_paper_pdf()
