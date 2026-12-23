# String Theory: Thermal Frontiers — Step-by-Step Player Guide

## Quick Controls & Launch
- **Desktop Launch:** Double-click `Play_String_Theory.bat` (starts the Python thermodynamics engine automatically, launches Godot 4, and cleans up on exit).
- **Web Browser Play:** Open `https://string-theory-thermal-frontiers.onrender.com` (no install needed).
- **Movement:** `WASD` to move, `Shift` to sprint, `Space` to jump, Mouse to look (`Esc` pauses/releases mouse).
- **Interact:** `E` on glowing doors, NPCs, guitars, benches, wardrobe, and lab cradles.
- **Shortcuts:** `G` toggles navigation guidance, `N` opens the Research Notebook, `Tab` opens the full campus map, `H` opens Help, `Esc` opens the Pause menu (Settings, Time of Day, **Guitar Free Play Studio**, Sandbox Mode, Return to Apartment).

## Campus Locations & NPCs
- **Apartment 4B (Start):** Bed, study desk (telemetry preview), luthiery workbench, **Wardrobe & FREE AME 310 Lab Coat** closet, bathroom door, guitar case spot, amp, and upright stand.
- **Thermal Fret & Luthiery (M1):** Andrew (Master Luthier), 2-story guitar showroom, Custom 3D Luthiery Bench, and checkout counter.
- **Vivian Hall Teaching Studio (M2):** Dr. Anita Penkova and the tuning cradle.
- **Research Offices on Bloom Walk (Rooms 101 & 102):** Glass-front suite south of Epstein Plaza. **Katrina Tang** is in **Room 101** (Cryo Specialist); **Stephanie Escoto-Lara** is in **Room 102** (Thermal & Orbital).
- **Olin Hall (M3 to M5):** Cryo & Thermal chamber cradles.
- **Viterbi Acoustic Stage (M6 & Rhythm Gig):** Live stage lighting heat test and rhythm mini-game (`A`/`S`/`D`/`F` or `1`–`4`) to earn extra fictional credits.
- **Aerospace Wing (M7 & M9):** East through the USC Viterbi arch on Downey Way for vacuum radiation and orbital stability.
- **Ronald Tutor Hall (M8 & M10):** Materials Lab for string alloy A/B testing and passive thermal lock design.

## Career Mode vs. Sandbox Mode
- **Career Mode:** Start with `$500`, play through Missions 1 to 10, earn credits via rhythm gigs, unlock outfits, and save automatically.
- **Sandbox Mode:** Available from the Main Menu or Pause Menu (`Sandbox Mode`). Unlocks `$999,999`, all guitars, and all lab stations without overwriting your real career save.

---

## Step-by-Step Mission Walkthroughs (M1 to M10)

### Mission 1: Your First Guitar (Thermal Fret & Luthiery)
- **What you do:**
  1. Walk out of Apartment 4B (`E` on the front door) and follow the marker across the street to **Thermal Fret & Luthiery**.
  2. Talk to **Andrew** (`E`) to start browsing.
  3. Inspect at least **3 guitars** (`E`) to compare finishes, scale lengths, bridges, and pickups, or use the **Custom 3D Luthiery Bench** to build your own.
  4. Buy your guitar, **pick up the hardshell case** on Andrew's checkout counter (`E`), carry it back to Apartment 4B, set it down beside the stand (`E`), open the lid (`E`), lift the guitar out (`E`), and place it on the stand (`E`).
- **Tips & Tricks:** Beginner guitars are under `$500`. Check whether a guitar has a **Fixed** bridge (easier isolated tuning) or a **Floyd Rose** (great stability, requires fine tuners when clamped).
- **Learning Outcome:** Distinguish real guitar geometry and hardware (`scale length`, `string alloy`, `bridge`, `locking nut`, `tuners`) from purely cosmetic choices.

### Mission 2: Getting in Tune (Vivian Hall Teaching Studio)
- **What you do:**
  1. Pick up your guitar from the Apartment 4B stand (`E`) and carry it to **Vivian Hall** to speak with **Dr. Anita Penkova** (`E`).
  2. Place your guitar on the tuning cradle (`E`) and read the **Pre-Mission Briefing** card, then click **Start Mission**.
  3. The camera opens directly on **Headstock Close-Up**. Answer the **Prediction Check** (increasing tension `F` raises pitch `f`).
  4. Click the highlighted string (or press `Space`) to pluck it. Spin its outward 3D tuning peg, drag the **CW / CCW rotary dial**, or click `-10¢ / -1¢ / +1¢ / +10¢` until all 6 strings are within **`±3.0 cents`**.
- **Tips & Tricks:** On a floating bridge (Tremolo / Floyd Rose), tuning one string pulls the others slightly; do a quick second pass after all 6 are close.
- **Learning Outcome:** Apply the ideal vibrating string law $f = \frac{1}{2L}\sqrt{\frac{F}{\mu}}$ and connect string tension to pitch error in cents.

### Mission 3: Frozen Guitar Recovery (Olin Hall)
- **What you do:**
  1. Read the Pre-Mission Briefing, click **Start Mission**, and pluck a chilled baseline note.
  2. Begin the warm-up recovery exposure and use **Read neck probe** (`E` or button) alongside plucking `E4` and `E2`.
  3. Track which component warms faster and answer the review question.
- **Tips & Tricks:** Thin high `E4` warms up dramatically faster than the thick wooden neck, causing asymmetric pitch drift during recovery.
- **Learning Outcome:** Understand thermal contraction ($\Delta L/L_0 = \alpha \Delta T$) and thermal mass mismatch between strings and wood.

### Mission 4: Heat Chamber Energy Audit (Olin Hall)
- **What you do:**
  1. Pluck a baseline note, expose your guitar inside the warm chamber, and observe the energy readout ($Q = \Delta U$).
  2. Record drift after heating and retune cleanly.
- **Tips & Tricks:** If your guitar has a **locking nut**, use the **Bridge Close-Up** fine tuners or click **Release locking nut** before spinning headstock pegs.
- **Learning Outcome:** Apply the First Law of Thermodynamics for a closed system with zero shaft work ($Q = \Delta U$).

### Mission 5: Rapid Thermal Transient (Olin Hall)
- **What you do:**
  1. Pluck the glowing `E4` string to record your cold baseline.
  2. Click **Send guitar through the airflow cycle** to apply a cold-to-fan-blast transient and return to still room air.
  3. Compare the **peak transient drift** against the **final settled drift**.
- **Tips & Tricks:** Watch the temperature chart: the string curve spikes sharply while the neck curve barely moves.
- **Learning Outcome:** Distinguish transient convective overshoot ($h A \Delta T$) from steady-state equilibrium.

### Mission 6: Live Concert Emergency (Viterbi Acoustic Stage)
- **What you do:**
  1. Pluck a sound-check note under the stage lights.
  2. Watch radiative and convective lighting heat pull your guitar off pitch, then retune within tolerance before the encore timer runs out.
- **Tips & Tricks:** Keep an eye on whether heating pushes your strings sharp or flat so you spin the rotary dial the right direction immediately.
- **Learning Outcome:** Manage real-time thermal drift under operational deadlines using physical intuition.

### Mission 7: Radiation in a Vacuum (Aerospace Wing)
- **What you do:**
  1. Run matched open-shutter and closed-shutter trials inside the vacuum chamber where convection is turned off.
  2. Compare the temperature curves, energy readouts, and pitch error between trials.
- **Tips & Tricks:** Remember radiation scales with **absolute temperature in Kelvin** ($T^4$), not Celsius.
- **Learning Outcome:** Isolate radiative heat transfer ($Q_{\text{rad}} = \varepsilon \sigma A (T^4 - T_{\text{env}}^4)$) from air convection.

### Mission 8: String Alloy A/B Test (Ronald Tutor Hall)
- **What you do:**
  1. Run the matched **Nickel-Plated Steel** reference trial first.
  2. Select and fit the **Invar-36** core string set without changing your neck or bridge.
  3. Run the identical thermal trial and compare peak pitch error side-by-side.
- **Tips & Tricks:** Holding every other variable constant is what makes this a valid engineering A/B test.
- **Learning Outcome:** Compare coefficients of thermal expansion (CTE: Nickel-steel vs. Invar-36) to choose thermally stable materials.

### Mission 9: Passive Stability & Orbital Synthesis (Aerospace Wing)
- **What you do:**
  1. Select candidate hardware builds across all four matched hot and cold orbital legs.
  2. Inspect the bridge response and verify stability across the full cycle.
- **Tips & Tricks:** Floating bridges share tension across all six strings, cutting peak thermal drift dramatically compared with fixed Tune-O-Matic setups.
- **Learning Outcome:** Perform system-level thermal trade-off analysis across strings, neck, and bridge.

### Mission 10: Zero-Tool Thermal Lock Design (Ronald Tutor Hall)
- **What you do:**
  1. Select passive compensation hardware (e.g., preloaded spring / EverTune-style, compliant flexure, or bimetal lever).
  2. Tune the compliance/gain slider and run the full hot/cold cycle without manual retuning.
- **Tips & Tricks:** Too little compensation leaves drift; too much swings the pitch error past zero in the opposite direction.
- **Learning Outcome:** Apply passive mechanical compensation to cancel thermal strain without tools.

---

## Extra Features: Free Play, Wardrobe & Time of Day
- **Guitar Free Play Studio (`Esc` → `Guitar Free Play Studio`):** Pick from 18 chords (`Major`, `Minor`, `7th`, `Maj7`, `Min7`, `Sus2/4`, `Power`), inspect live fret diagrams, choose `Downstroke`/`Upstroke`, pluck individual strings (`E2` to `E4`), switch between Clean / Acoustic / Overdrive / High-Gain **Karplus-Strong physical modeling**, toggle the Metronome, and loop custom chord progressions.
- **Interactive Wardrobe (`Apartment 4B`):** Walk up to the **Wardrobe & Lab Coat** closet (`E`) to customize hair (curly ringlets, S-waves, quiff, ponytail), eyes, skin tone, outfits (unlockable with fictional gig cash), and equip the **FREE AME 310 Lab Coat** (updates your first-person arm sleeves too!).
- **Dynamic Day & Night Cycle (`Esc` → `Settings & Time of Day`):** Switch between `Dawn`, `Sunrise`, `Morning`, `Midday`, `Afternoon`, `Golden Hour`, `Sunset`, `Blue Hour`, and `Night` with wispy moving clouds and automatic streetlights.

## Key Results Summary (from 320 Python Simulations)
- **Top #1 Build (Lowest Avg Peak Drift):** `invar` + `maple` + `floyd` (`4.08 ¢` avg, `7.59 ¢` worst in vacuum).
- **Best Worst-Case (Vacuum):** `invar` + `carbon` + `floyd` (`6.77 ¢` worst in vacuum, `4.50 ¢` avg).
- **Worst Build:** `stainless` + `carbon` + `tom` (`288.99 ¢` avg, `482.66 ¢` worst in vacuum).
- **Full Data:** See `guitar_combo_rankings.csv`, `thermal_scenarios_summary.csv`, and `classic_lab_materials.csv` inside `Paper_Slides_Bundle.zip`.
