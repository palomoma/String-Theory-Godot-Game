"""Blender 5.3 headless asset generator for String Theory: Thermal Frontiers.

Run with:
  "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background --python tools/generate_assets.py
"""

from __future__ import annotations

import math
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector

OUT_DIR = Path(__file__).resolve().parent.parent / "godot_project" / "assets" / "models"
OUT_DIR.mkdir(parents=True, exist_ok=True)


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name: str, rgba: tuple[float, float, float, float], roughness: float = 0.5, metallic: float = 0.0) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
    return mat


def assign_mat(obj: bpy.types.Object, mat: bpy.types.Material) -> None:
    if obj.data.materials:
        obj.data.materials[0] = mat
    else:
        obj.data.materials.append(mat)


def add_box(name: str, size: tuple[float, float, float], loc: tuple[float, float, float], mat: bpy.types.Material, rot=(0.0, 0.0, 0.0), bevel: float = 0.0) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(scale=True)
    if bevel > 0.0:
        mod = obj.modifiers.new(name="Bevel", type="BEVEL")
        mod.width = bevel
        mod.segments = 2
        bpy.ops.object.modifier_apply(modifier=mod.name)
    assign_mat(obj, mat)
    return obj


def add_cyl(name: str, radius: float, depth: float, loc: tuple[float, float, float], mat: bpy.types.Material, rot=(0.0, 0.0, 0.0), segs: int = 16) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cylinder_add(vertices=segs, radius=radius, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    assign_mat(obj, mat)
    return obj


def build_polygon_body(name: str, points_2d: list[tuple[float, float]], thickness: float, mat: bpy.types.Material, bevel: float = 0.008) -> bpy.types.Object:
    mesh = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bm = bmesh.new()
    verts_bot = [bm.verts.new((x, y, -thickness * 0.5)) for (x, y) in points_2d]
    verts_top = [bm.verts.new((x, y, thickness * 0.5)) for (x, y) in points_2d]
    bm.faces.new(list(reversed(verts_bot)))
    bm.faces.new(verts_top)
    n = len(points_2d)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([verts_bot[i], verts_bot[j], verts_top[j], verts_top[i]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()

    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    if bevel > 0.0:
        mod = obj.modifiers.new(name="Bevel", type="BEVEL")
        mod.width = bevel
        mod.segments = 3
        bpy.ops.object.modifier_apply(modifier=mod.name)
    assign_mat(obj, mat)
    return obj


def export_glb(filename: str) -> None:
    out_path = OUT_DIR / filename
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(
        filepath=str(out_path),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_materials="EXPORT",
    )
    print(f"Exported {out_path}")


def build_guitar(style: str, body_rgba: tuple[float, float, float, float], neck_rgba: tuple[float, float, float, float], fb_rgba: tuple[float, float, float, float], filename: str) -> None:
    clear_scene()
    body_mat = make_mat("BodyMat", body_rgba, roughness=0.22, metallic=0.08)
    neck_mat = make_mat("NeckMat", neck_rgba, roughness=0.45, metallic=0.0)
    fb_mat = make_mat("FretboardMat", fb_rgba, roughness=0.55, metallic=0.0)
    chrome = make_mat("Chrome", (0.85, 0.87, 0.90, 1.0), roughness=0.18, metallic=0.95)
    black = make_mat("BlackHW", (0.08, 0.09, 0.10, 1.0), roughness=0.42, metallic=0.2)
    nut_mat = make_mat("Nut", (0.94, 0.92, 0.84, 1.0), roughness=0.35, metallic=0.0)

    scale_len = 0.6477 if style == "strat" else 0.62865
    thickness = 0.044

    # Accurate 2D body contours (bridge at y=0, neck along +Y)
    if style == "lp":
        pts = [
            (0.0, -0.175), (0.095, -0.165), (0.155, -0.105), (0.168, -0.025),
            (0.138, 0.055), (0.102, 0.105), (0.122, 0.175), (0.115, 0.225),
            (0.082, 0.242), (0.056, 0.205), (0.032, 0.215), (0.0, 0.215),
            (-0.035, 0.215), (-0.085, 0.248), (-0.128, 0.215), (-0.135, 0.155),
            (-0.102, 0.098), (-0.140, 0.045), (-0.168, -0.030), (-0.152, -0.110),
            (-0.092, -0.166),
        ]
        build_polygon_body("Body", pts, thickness, body_mat, bevel=0.009)
    elif style == "strat":
        pts = [
            (0.0, -0.170), (0.095, -0.160), (0.152, -0.100), (0.162, -0.020),
            (0.125, 0.060), (0.095, 0.110), (0.112, 0.175), (0.108, 0.248),
            (0.084, 0.258), (0.058, 0.205), (0.030, 0.212), (-0.032, 0.212),
            (-0.062, 0.258), (-0.102, 0.292), (-0.126, 0.275), (-0.114, 0.205),
            (-0.096, 0.110), (-0.130, 0.050), (-0.162, -0.025), (-0.150, -0.105),
            (-0.092, -0.162),
        ]
        build_polygon_body("Body", pts, thickness, body_mat, bevel=0.011)
        # Pickguard
        pg_pts = [
            (0.055, -0.015), (0.088, 0.065), (0.070, 0.175), (0.042, 0.210),
            (-0.034, 0.210), (-0.075, 0.155), (-0.068, 0.045), (-0.045, -0.015),
        ]
        pg = build_polygon_body("Pickguard", pg_pts, 0.004, make_mat("Pickguard", (0.94, 0.93, 0.89, 1.0), 0.35), bevel=0.001)
        pg.location.z = thickness * 0.5 + 0.002
    else:  # flyingv
        pts = [
            (0.0, 0.215), (0.042, 0.205), (0.185, -0.255), (0.135, -0.275),
            (0.030, -0.055), (0.0, -0.045), (-0.030, -0.055), (-0.135, -0.275),
            (-0.185, -0.255), (-0.042, 0.205),
        ]
        build_polygon_body("Body", pts, thickness, body_mat, bevel=0.006)

    # Pickups & knobs
    if style == "strat":
        for i, py in enumerate([0.055, 0.125, 0.195]):
            add_box(f"Pickup_{i}", (0.072, 0.018, 0.014), (0.0, py, thickness * 0.5 + 0.008), black, bevel=0.002)
        for i in range(3):
            add_cyl(f"Knob_{i}", 0.011, 0.015, (0.078 + i * 0.012, -0.045 - i * 0.036, thickness * 0.5 + 0.009), nut_mat)
    else:
        for i, py in enumerate([0.055, 0.165]):
            add_box(f"Pickup_{i}", (0.072, 0.036, 0.016), (0.0, py, thickness * 0.5 + 0.008), chrome, bevel=0.002)
        for i in range(4):
            kx = 0.082 + (i % 2) * 0.036
            ky = -0.065 - (i // 2) * 0.040
            add_cyl(f"Knob_{i}", 0.012, 0.016, (kx, ky, thickness * 0.5 + 0.008), black)

    # Bridge & tailpiece
    add_box("Bridge", (0.082, 0.016, 0.014), (0.0, 0.0, thickness * 0.5 + 0.007), chrome, bevel=0.002)
    add_box("Stopbar", (0.086, 0.012, 0.010), (0.0, -0.038, thickness * 0.5 + 0.005), chrome, bevel=0.002)

    # Neck & Fretboard
    neck_len = scale_len - 0.205
    add_box("Neck", (0.048, neck_len, 0.020), (0.0, 0.205 + neck_len * 0.5, 0.010), neck_mat, bevel=0.003)
    fb_len = scale_len - 0.175
    add_box("Fretboard", (0.050, fb_len, 0.006), (0.0, 0.175 + fb_len * 0.5, 0.023), fb_mat, bevel=0.001)
    add_box("Nut", (0.046, 0.005, 0.007), (0.0, scale_len, 0.027), nut_mat)

    for n in range(1, 23):
        fy = scale_len * (2.0 ** (-n / 12.0))
        add_box(f"Fret_{n}", (0.049, 0.0018, 0.0022), (0.0, fy, 0.0268), chrome)

    # Headstock
    tilt = math.radians(-11.0)
    head_y = scale_len + 0.075
    add_box("Headstock", (0.068, 0.160, 0.015), (0.0, head_y, 0.006), body_mat, rot=(tilt, 0.0, 0.0), bevel=0.003)

    for i in range(6):
        if style == "strat":
            px, py = -0.036, scale_len + 0.025 + i * 0.022
        else:
            px = -0.036 if i < 3 else 0.036
            py = scale_len + 0.032 + (i % 3) * 0.036
        add_cyl(f"PegPost_{i}", 0.0045, 0.022, (px * 0.65, py, 0.012), chrome, rot=(tilt, 0.0, 0.0))
        add_box(f"PegBtn_{i}", (0.017, 0.010, 0.005), (px, py, 0.004), chrome, rot=(tilt, 0.0, 0.0))

    # 6 graduated strings
    radii = [0.00135, 0.00115, 0.00095, 0.00080, 0.00068, 0.00058]
    for i in range(6):
        t = i / 5.0
        xb = -0.026 + 0.052 * t
        xn = -0.018 + 0.036 * t
        ang = math.atan2(xb - xn, scale_len)
        add_cyl(
            f"String_{i}",
            radii[i],
            scale_len,
            ((xb + xn) * 0.5, scale_len * 0.5, 0.031),
            chrome,
            rot=(math.radians(90.0), 0.0, ang),
            segs=8,
        )

    # Rotate so guitar stands upright along +Y in Godot (Y-up)
    export_glb(filename)


def build_tube_amp() -> None:
    clear_scene()
    tolex = make_mat("Tolex", (0.10, 0.10, 0.11, 1.0), roughness=0.72)
    grille = make_mat("Grille", (0.24, 0.22, 0.20, 1.0), roughness=0.92)
    brass = make_mat("BrassPanel", (0.76, 0.62, 0.30, 1.0), roughness=0.28, metallic=0.85)
    black = make_mat("KnobBlack", (0.06, 0.06, 0.07, 1.0), roughness=0.4)

    add_box("Cabinet", (0.58, 0.28, 0.52), (0.0, 0.0, 0.27), tolex, bevel=0.015)
    add_box("Grille", (0.52, 0.03, 0.36), (0.0, 0.132, 0.22), grille)
    add_box("Faceplate", (0.52, 0.02, 0.07), (0.0, 0.134, 0.46), brass)
    for i in range(6):
        add_cyl(f"AmpKnob_{i}", 0.012, 0.018, (-0.18 + i * 0.065, 0.146, 0.46), black, rot=(math.radians(90.0), 0.0, 0.0))
    add_box("Handle", (0.18, 0.035, 0.025), (0.0, 0.0, 0.545), tolex, bevel=0.005)
    export_glb("tube_amp.glb")


def build_guitar_stand() -> None:
    clear_scene()
    metal = make_mat("StandMetal", (0.14, 0.15, 0.17, 1.0), roughness=0.35, metallic=0.8)
    foam = make_mat("StandFoam", (0.08, 0.08, 0.09, 1.0), roughness=0.88)
    add_cyl("LegL", 0.012, 0.42, (-0.14, 0.0, 0.18), metal, rot=(math.radians(22.0), 0.0, 0.0))
    add_cyl("LegR", 0.012, 0.42, (0.14, 0.0, 0.18), metal, rot=(math.radians(22.0), 0.0, 0.0))
    add_cyl("BackSupport", 0.012, 0.44, (0.0, -0.10, 0.20), metal, rot=(math.radians(-24.0), 0.0, 0.0))
    add_box("CradleL", (0.03, 0.16, 0.03), (-0.14, 0.09, 0.08), foam, bevel=0.005)
    add_box("CradleR", (0.03, 0.16, 0.03), (0.14, 0.09, 0.08), foam, bevel=0.005)
    export_glb("guitar_stand.glb")


def build_study_desk() -> None:
    clear_scene()
    wood = make_mat("DeskWood", (0.42, 0.29, 0.18, 1.0), roughness=0.52)
    steel = make_mat("DeskSteel", (0.18, 0.19, 0.22, 1.0), roughness=0.38, metallic=0.75)
    screen = make_mat("Screen", (0.06, 0.09, 0.14, 1.0), roughness=0.18, metallic=0.2)

    add_box("Top", (1.60, 0.78, 0.045), (0.0, 0.0, 0.74), wood, bevel=0.006)
    for lx in (-0.72, 0.72):
        for ly in (-0.32, 0.32):
            add_box(f"Leg_{lx}_{ly}", (0.045, 0.045, 0.72), (lx, ly, 0.36), steel)
    add_box("DrawerUnit", (0.42, 0.68, 0.48), (0.52, 0.0, 0.48), wood, bevel=0.005)
    add_box("MonitorStand", (0.16, 0.14, 0.14), (-0.10, -0.18, 0.83), steel)
    add_box("MonitorFrame", (0.64, 0.03, 0.38), (-0.10, -0.20, 1.06), steel, bevel=0.004)
    add_box("MonitorScreen", (0.60, 0.01, 0.34), (-0.10, -0.184, 1.06), screen)
    add_box("Keyboard", (0.38, 0.13, 0.015), (-0.10, 0.10, 0.77), steel, bevel=0.003)
    export_glb("study_desk.glb")


def build_bed() -> None:
    clear_scene()
    wood = make_mat("BedWood", (0.34, 0.22, 0.14, 1.0), roughness=0.58)
    mattress = make_mat("Mattress", (0.90, 0.89, 0.86, 1.0), roughness=0.85)
    blanket = make_mat("Blanket", (0.20, 0.34, 0.48, 1.0), roughness=0.88)
    pillow = make_mat("Pillow", (0.95, 0.94, 0.92, 1.0), roughness=0.90)

    add_box("Frame", (1.42, 2.04, 0.24), (0.0, 0.0, 0.22), wood, bevel=0.01)
    add_box("Headboard", (1.46, 0.07, 0.92), (0.0, -0.99, 0.46), wood, bevel=0.01)
    add_box("Mattress", (1.34, 1.94, 0.22), (0.0, 0.02, 0.44), mattress, bevel=0.025)
    add_box("Blanket", (1.38, 1.32, 0.24), (0.0, 0.34, 0.45), blanket, bevel=0.03)
    add_box("PillowL", (0.52, 0.34, 0.12), (-0.34, -0.74, 0.60), pillow, bevel=0.04)
    add_box("PillowR", (0.52, 0.34, 0.12), (0.34, -0.74, 0.60), pillow, bevel=0.04)
    export_glb("bed_frame.glb")


def build_sofa() -> None:
    clear_scene()
    fabric = make_mat("SofaFabric", (0.28, 0.33, 0.38, 1.0), roughness=0.90)
    wood = make_mat("SofaWood", (0.28, 0.18, 0.12, 1.0), roughness=0.55)
    add_box("Base", (1.88, 0.84, 0.26), (0.0, 0.0, 0.22), fabric, bevel=0.02)
    add_box("Back", (1.88, 0.20, 0.52), (0.0, -0.32, 0.58), fabric, bevel=0.03)
    add_box("ArmL", (0.18, 0.84, 0.44), (-0.85, 0.0, 0.42), fabric, bevel=0.025)
    add_box("ArmR", (0.18, 0.84, 0.44), (0.85, 0.0, 0.42), fabric, bevel=0.025)
    add_box("CushionL", (0.74, 0.72, 0.14), (-0.38, 0.05, 0.40), fabric, bevel=0.03)
    add_box("CushionR", (0.74, 0.72, 0.14), (0.38, 0.05, 0.40), fabric, bevel=0.03)
    for lx in (-0.80, 0.80):
        for ly in (-0.34, 0.34):
            add_cyl(f"SofaLeg_{lx}_{ly}", 0.025, 0.10, (lx, ly, 0.05), wood)
    export_glb("sofa.glb")


def build_palm_tree() -> None:
    clear_scene()
    bark = make_mat("PalmBark", (0.42, 0.34, 0.26, 1.0), roughness=0.92)
    frond = make_mat("PalmFrond", (0.20, 0.46, 0.22, 1.0), roughness=0.72)

    segs = 8
    h_step = 0.65
    for i in range(segs):
        r_bot = 0.22 - i * 0.014
        x_off = math.sin(i * 0.22) * 0.18
        add_cyl(f"Trunk_{i}", r_bot, h_step + 0.05, (x_off, 0.0, i * h_step + h_step * 0.5), bark, rot=(0.0, math.radians(math.cos(i * 0.22) * 4.0), 0.0), segs=10)

    top_x = math.sin((segs - 1) * 0.22) * 0.18
    top_z = segs * h_step
    for f in range(9):
        ang = f * (2.0 * math.pi / 9.0)
        droop = math.radians(24.0 + (f % 2) * 10.0)
        fx = top_x + math.cos(ang) * 0.95
        fy = math.sin(ang) * 0.95
        add_box(f"Frond_{f}", (1.95, 0.36, 0.04), (fx, fy, top_z - 0.12), frond, rot=(0.0, droop, ang), bevel=0.01)
    export_glb("palm_tree.glb")


def main() -> None:
    build_guitar("lp", (0.58, 0.13, 0.11, 1.0), (0.36, 0.21, 0.14, 1.0), (0.11, 0.11, 0.13, 1.0), "guitar_lp.glb")
    build_guitar("strat", (0.18, 0.44, 0.72, 1.0), (0.84, 0.71, 0.50, 1.0), (0.28, 0.16, 0.11, 1.0), "guitar_strat.glb")
    build_guitar("v", (0.84, 0.68, 0.28, 1.0), (0.16, 0.18, 0.21, 1.0), (0.11, 0.11, 0.13, 1.0), "guitar_v.glb")
    build_tube_amp()
    build_guitar_stand()
    build_study_desk()
    build_bed()
    build_sofa()
    build_palm_tree()
    print("All Blender GLB assets exported successfully.")


if __name__ == "__main__":
    main()
