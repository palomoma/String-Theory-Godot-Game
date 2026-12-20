"""Render multi-angle verification PNGs of key Blender assets before importing to Godot."""

from __future__ import annotations

import math
from pathlib import Path
import bpy

MODELS_DIR = Path(__file__).resolve().parent.parent / "godot_project" / "assets" / "models"
RENDERS_DIR = Path(__file__).resolve().parent.parent / "docs" / "renders"
RENDERS_DIR.mkdir(parents=True, exist_ok=True)


def setup_render_stage(cam_loc: tuple[float, float, float], target: tuple[float, float, float]) -> None:
    bpy.context.scene.render.engine = "BLENDER_WORKBENCH"
    bpy.context.scene.render.resolution_x = 960
    bpy.context.scene.render.resolution_y = 540
    bpy.context.scene.display.shading.light = "STUDIO"
    bpy.context.scene.display.shading.color_type = "MATERIAL"
    if bpy.context.scene.world is None:
        bpy.context.scene.world = bpy.data.worlds.new("World")
    bpy.context.scene.world.color = (0.14, 0.16, 0.20)

    bpy.ops.object.camera_add(location=cam_loc)
    cam = bpy.context.active_object
    direction = (target[0] - cam_loc[0], target[1] - cam_loc[1], target[2] - cam_loc[2])
    from mathutils import Vector
    cam.rotation_euler = Vector(direction).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = cam


def import_glb(name: str, loc: tuple[float, float, float], rot_deg: tuple[float, float, float] = (0.0, 0.0, 0.0)) -> None:
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(MODELS_DIR / name))
    added = [o for o in bpy.data.objects if o not in before and o.parent is None]
    for obj in added:
        obj.location = loc
        obj.rotation_euler = tuple(math.radians(a) for a in rot_deg)


def render_to(filename: str) -> None:
    bpy.context.scene.render.filepath = str(RENDERS_DIR / filename)
    bpy.ops.render.render(write_still=True)


def main() -> None:
    # 1. All 6 guitars lineup (note: glTF import maps Godot +Y back to Blender +Z automatically!)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    guitars = ["guitar_lp.glb", "guitar_strat.glb", "guitar_tele.glb", "guitar_superstrat.glb", "guitar_v.glb", "guitar_acoustic.glb"]
    for i, g in enumerate(guitars):
        import_glb(g, (-1.15 + i * 0.46, 0.0, 0.0))
    setup_render_stage((0.0, -3.55, 0.62), (0.0, 0.0, 0.50))
    render_to("preview_guitars_front.png")

    # 2. Guitar stand + guitar seated fit (full stand + full guitar from 3/4 and side)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    import_glb("guitar_stand.glb", (0.0, 0.0, 0.0))
    import_glb("guitar_lp.glb", (0.0, -0.125, 0.076), (-12.0, 0.0, 0.0))
    setup_render_stage((1.15, -1.55, 0.55), (0.0, 0.0, 0.42))
    render_to("preview_stand_fit_3q.png")

    bpy.context.scene.camera.location = (1.65, 0.0, 0.36)
    from mathutils import Vector
    bpy.context.scene.camera.rotation_euler = Vector((-1.65, 0.0, -0.02)).to_track_quat("-Z", "Y").to_euler()
    render_to("preview_stand_fit_side.png")

    # 3. Store & apartment props
    bpy.ops.wm.read_factory_settings(use_empty=True)
    import_glb("tube_amp.glb", (-1.1, 0.0, 0.0))
    import_glb("pedalboard.glb", (-0.25, -0.25, 0.0))
    import_glb("guitar_case.glb", (0.45, 0.0, 0.0))
    import_glb("study_desk.glb", (1.6, 0.0, 0.0))
    setup_render_stage((0.25, -3.1, 1.35), (0.25, 0.0, 0.45))
    render_to("preview_props_3q.png")

    # 4. Character Human & Organic Vegetation (full framing + headshot)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    import_glb("character_human.glb", (0.0, 0.0, 0.0))
    setup_render_stage((1.25, -4.45, 1.05), (0.0, 0.0, 0.90))
    render_to("preview_character_3q.png")

    bpy.context.scene.camera.location = (0.45, -1.35, 1.62)
    from mathutils import Vector
    bpy.context.scene.camera.rotation_euler = Vector((-0.45, 1.35, -0.02)).to_track_quat("-Z", "Y").to_euler()
    render_to("preview_character_head.png")

    bpy.ops.wm.read_factory_settings(use_empty=True)
    import_glb("palm_tree.glb", (-2.4, 0.0, 0.0))
    import_glb("street_tree.glb", (2.4, 0.0, 0.0))
    import_glb("planter_shrub.glb", (0.0, -0.4, 0.0))
    setup_render_stage((0.0, -16.5, 4.2), (0.0, 0.0, 3.3))
    render_to("preview_vegetation.png")

    # 5. Guitar Headstock & Tuning Machines closeup
    bpy.ops.wm.read_factory_settings(use_empty=True)
    import_glb("guitar_lp.glb", (-0.14, 0.0, 0.0))
    import_glb("guitar_strat.glb", (0.16, 0.0, 0.0))
    setup_render_stage((0.0, -0.78, 0.90), (0.0, 0.0, 0.88))
    render_to("preview_headstocks.png")


if __name__ == "__main__":
    main()
