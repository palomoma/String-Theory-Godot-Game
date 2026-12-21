"""Blender 5.3 headless asset generator for String Theory: Thermal Frontiers.

Coordinate convention for ALL exported GLB assets (Blender Z-up -> Godot Y-up):
  +Z (Blender) -> +Y (Godot Up)
  -Y (Blender) -> +Z (Godot Forward, facing viewer)
  +X (Blender) -> +X (Godot Right)
  Origin (0, 0, 0) = bottom-center resting on floor (z = 0.0).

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
    bsdf = mat.node_tree.nodes.get("Principled BSDF") if mat.use_nodes else None
    if bsdf is None:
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


def add_box(
    name: str,
    size: tuple[float, float, float],
    loc: tuple[float, float, float],
    mat: bpy.types.Material,
    rot: tuple[float, float, float] = (0.0, 0.0, 0.0),
    bevel: float = 0.0,
) -> bpy.types.Object:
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


def add_cyl(
    name: str,
    radius: float,
    depth: float,
    loc: tuple[float, float, float],
    mat: bpy.types.Material,
    rot: tuple[float, float, float] = (0.0, 0.0, 0.0),
    segs: int = 18,
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cylinder_add(vertices=segs, radius=radius, depth=depth, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    assign_mat(obj, mat)
    return obj


def catmull_rom_closed(ctrl: list[tuple[float, float]], subdiv: int = 4) -> list[tuple[float, float]]:
    """Smooth closed Catmull-Rom spline in 2D (x, z)."""
    n = len(ctrl)
    pts: list[tuple[float, float]] = []
    for i in range(n):
        p0 = Vector(ctrl[(i - 1) % n])
        p1 = Vector(ctrl[i])
        p2 = Vector(ctrl[(i + 1) % n])
        p3 = Vector(ctrl[(i + 2) % n])
        for s in range(subdiv):
            t = s / subdiv
            t2 = t * t
            t3 = t2 * t
            pos = 0.5 * (
                (2.0 * p1)
                + (-p0 + p2) * t
                + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
                + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
            )
            pts.append((pos.x, pos.y))
    return pts


def build_extruded_xz(
    name: str,
    pts_xz: list[tuple[float, float]],
    thickness_y: float,
    mat: bpy.types.Material,
    y_center: float = 0.0,
    bevel: float = 0.008,
    arch_top: float = 0.0,
) -> bpy.types.Object:
    """Build a vertical silhouette in the X-Z plane, extruded along Y (front = -Y)."""
    mesh = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bm = bmesh.new()

    y_front = y_center - thickness_y * 0.5
    y_back = y_center + thickness_y * 0.5
    v_front = [bm.verts.new((x, y_front, z)) for (x, z) in pts_xz]
    v_back = [bm.verts.new((x, y_back, z)) for (x, z) in pts_xz]
    bm.faces.new(v_front)
    bm.faces.new(list(reversed(v_back)))

    n = len(pts_xz)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([v_front[i], v_back[i], v_back[j], v_front[j]])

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

    if arch_top > 0.0:
        for v in obj.data.vertices:
            if v.co.y < y_center - thickness_y * 0.25:
                r = math.hypot(v.co.x / 0.17, (v.co.z - 0.21) / 0.22)
                dome = max(0.0, 1.0 - r * r)
                v.co.y -= arch_top * dome

    for p in obj.data.polygons:
        p.use_smooth = True
    assign_mat(obj, mat)
    return obj


def add_strut(name: str, p0: tuple[float, float, float], p1: tuple[float, float, float], radius: float, mat: bpy.types.Material, segs: int = 12) -> bpy.types.Object:
    v0 = Vector(p0)
    v1 = Vector(p1)
    seg = v1 - v0
    mid = (v0 + v1) * 0.5
    quat = Vector((0.0, 0.0, 1.0)).rotation_difference(seg.normalized())
    return add_cyl(name, radius, seg.length, (mid.x, mid.y, mid.z), mat, rot=quat.to_euler(), segs=segs)


def export_glb(filename: str) -> None:
    out_path = OUT_DIR / filename
    root_name = Path(filename).stem
    bpy.ops.object.empty_add(type="PLAIN_AXES", location=(0.0, 0.0, 0.0))
    root = bpy.context.active_object
    root.name = root_name
    for obj in list(bpy.context.scene.objects):
        if obj != root and obj.parent is None:
            obj.parent = root
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(
        filepath=str(out_path),
        export_format="GLB",
        use_selection=True,
        export_apply=False,
        export_materials="EXPORT",
    )
    print(f"Exported {out_path}")


# ---------------------------------------------------------------------------
# GUITARS (standing upright: bottom = z 0.0, neck = +Z, front = -Y)
# ---------------------------------------------------------------------------

def build_electric_guitar(
    style: str,
    body_rgba: tuple[float, float, float, float],
    neck_rgba: tuple[float, float, float, float],
    fb_rgba: tuple[float, float, float, float],
    filename: str,
    pickguard_rgba: tuple[float, float, float, float] | None = None,
) -> None:
    clear_scene()
    body_mat = make_mat("BodyMat", body_rgba, roughness=0.20, metallic=0.10)
    neck_mat = make_mat("NeckMat", neck_rgba, roughness=0.45, metallic=0.0)
    fb_mat = make_mat("FretboardMat", fb_rgba, roughness=0.52, metallic=0.0)
    hw_mat = make_mat("HardwareMat", (0.86, 0.88, 0.91, 1.0), roughness=0.16, metallic=0.95)
    str_mat = make_mat("StringMat", (0.84, 0.87, 0.90, 1.0), roughness=0.18, metallic=0.92)
    black = make_mat("BlackHW", (0.07, 0.08, 0.09, 1.0), roughness=0.42, metallic=0.20)
    cream = make_mat("Cream", (0.94, 0.91, 0.84, 1.0), roughness=0.36, metallic=0.0)

    scale_len = 0.6477 if style in ("strat", "tele", "superstrat", "tod10") else 0.62865
    thickness = 0.044
    y_front = -thickness * 0.5
    bridge_z = 0.175  # bottom of body sits cleanly at z = 0.0

    if style == "lp":
        # Classic single-cutaway Gibson Les Paul: smooth rounded bass shoulder (no horn), sculpted treble horn
        ctrl = [
            (0.0, 0.002), (0.108, 0.015), (0.166, 0.084), (0.162, 0.168),
            (0.116, 0.236), (0.100, 0.292), (0.118, 0.355), (0.108, 0.402),
            (0.084, 0.412), (0.058, 0.376), (0.028, 0.390), (-0.030, 0.392),
            (-0.084, 0.382), (-0.118, 0.342), (-0.122, 0.286), (-0.104, 0.242),
            (-0.136, 0.198), (-0.166, 0.136), (-0.156, 0.064), (-0.096, 0.012),
        ]
        build_extruded_xz("Body", catmull_rom_closed(ctrl, 4), thickness, body_mat, bevel=0.008, arch_top=0.007)
        front_z_off = -0.005
    elif style == "tele":
        # Classic Fender Telecaster: smooth flat-shouldered bass bout, rounded treble horn
        ctrl = [
            (0.0, 0.002), (0.108, 0.014), (0.160, 0.080), (0.158, 0.170),
            (0.124, 0.255), (0.122, 0.342), (0.110, 0.398), (0.084, 0.408),
            (0.056, 0.374), (0.030, 0.388), (-0.030, 0.394), (-0.084, 0.394),
            (-0.118, 0.362), (-0.124, 0.296), (-0.120, 0.232), (-0.156, 0.160),
            (-0.158, 0.078), (-0.105, 0.014),
        ]
        build_extruded_xz("Body", catmull_rom_closed(ctrl, 4), thickness, body_mat, bevel=0.005)
        front_z_off = 0.0
    elif style in ("strat", "superstrat", "tod10"):
        # Sleek contoured double-cutaway Strat / Superstrat / TOD10
        horn_x = -0.122 if style == "superstrat" else (-0.116 if style == "tod10" else -0.112)
        horn_tip = 0.492 if style == "superstrat" else 0.478
        ctrl = [
            (0.0, 0.002), (0.102, 0.015), (0.158, 0.084), (0.154, 0.166),
            (0.104, 0.242), (0.096, 0.298), (0.112, 0.376), (0.102, 0.422),
            (0.078, 0.426), (0.054, 0.380), (0.030, 0.388), (-0.032, 0.388),
            (-0.058, 0.442), (-0.090, horn_tip), (horn_x, 0.464), (-0.106, 0.372),
            (-0.098, 0.278), (-0.132, 0.214), (-0.160, 0.144), (-0.152, 0.072),
            (-0.098, 0.014),
        ]
        build_extruded_xz("Body", catmull_rom_closed(ctrl, 4), thickness, body_mat, bevel=0.010 if style in ("strat", "tod10") else 0.006)
        front_z_off = 0.0
    else:  # flyingv (bottom tips sit at z = 0.0)
        bridge_z = 0.265
        pts = [
            (0.0, 0.480), (0.048, 0.468), (0.195, 0.018), (0.142, 0.000),
            (0.036, 0.210), (0.0, 0.232), (-0.036, 0.210), (-0.142, 0.000),
            (-0.195, 0.018), (-0.048, 0.468),
        ]
        build_extruded_xz("Body", pts, thickness, body_mat, bevel=0.003)
        front_z_off = 0.0

    y_surf = y_front + front_z_off

    # Flush Pickguard for Strat/Tele/LP/FlyingV (zero z-fighting, authentic silhouettes)
    if style == "strat":
        pg_ctrl = [
            (-0.044, 0.195), (-0.062, 0.245), (-0.068, 0.315), (-0.056, 0.365), (-0.042, 0.386),
            (-0.028, 0.386), (-0.028, 0.355), (0.028, 0.355), (0.028, 0.386), (0.044, 0.386),
            (0.068, 0.376), (0.078, 0.342), (0.068, 0.292), (0.084, 0.235), (0.112, 0.175),
            (0.125, 0.105), (0.116, 0.058), (0.086, 0.054), (0.056, 0.095), (0.046, 0.155),
            (0.042, 0.195), (0.000, 0.198),
        ]
        pg_mat = make_mat("Pickguard", pickguard_rgba or (0.94, 0.93, 0.89, 1.0), 0.32)
        build_extruded_xz("Pickguard", catmull_rom_closed(pg_ctrl, 3), 0.003, pg_mat, y_center=y_surf - 0.0022, bevel=0.0006)
    elif style == "tele":
        pg_ctrl = [
            (-0.040, 0.230), (0.040, 0.230), (0.065, 0.232), (0.086, 0.258), (0.086, 0.290),
            (0.078, 0.340), (0.054, 0.376), (0.028, 0.382), (0.028, 0.355), (-0.028, 0.355),
            (-0.028, 0.382), (-0.058, 0.380), (-0.092, 0.335), (-0.096, 0.265), (-0.068, 0.230),
        ]
        pg_mat = make_mat("Pickguard", pickguard_rgba or (0.94, 0.93, 0.89, 1.0), 0.32)
        build_extruded_xz("Pickguard", catmull_rom_closed(pg_ctrl, 2), 0.003, pg_mat, y_center=y_surf - 0.0022, bevel=0.0006)
    elif style == "lp":
        pg_ctrl = [
            (0.043, 0.212), (0.086, 0.204), (0.114, 0.235), (0.106, 0.295),
            (0.076, 0.346), (0.043, 0.346), (0.043, 0.300), (0.043, 0.250),
        ]
        pg_mat = make_mat("Pickguard", pickguard_rgba or (0.94, 0.91, 0.82, 1.0), 0.30)
        build_extruded_xz("Pickguard", catmull_rom_closed(pg_ctrl, 2), 0.003, pg_mat, y_center=y_surf - 0.0024, bevel=0.0006)
    elif style == "flyingv":
        pg_ctrl = [
            (-0.045, bridge_z + 0.125), (-0.068, bridge_z + 0.165), (-0.036, bridge_z + 0.205),
            (0.036, bridge_z + 0.205), (0.068, bridge_z + 0.160), (0.122, bridge_z + 0.035),
            (0.152, bridge_z - 0.075), (0.112, bridge_z - 0.098), (0.052, bridge_z + 0.015),
            (0.045, bridge_z + 0.115), (-0.045, bridge_z + 0.115),
        ]
        pg_mat = make_mat("Pickguard", pickguard_rgba or (0.95, 0.94, 0.90, 1.0), 0.30)
        build_extruded_xz("Pickguard", catmull_rom_closed(pg_ctrl, 2), 0.003, pg_mat, y_center=y_surf - 0.0022, bevel=0.0006)

    # Pickups & Control Knobs (flush on front surface)
    if style == "strat":
        for i, dz in enumerate([0.052, 0.118, 0.184]):
            add_box(f"Pickup_{i}", (0.072, 0.009, 0.018), (0.0, y_surf - 0.004, bridge_z + dz), cream, rot=(0.0, math.radians(-8.0 if i == 0 else 0.0), 0.0), bevel=0.002)
        for i in range(3):
            add_cyl(f"Knob_{i}", 0.011, 0.013, (0.076 + i * 0.013, y_surf - 0.007, bridge_z - 0.028 - i * 0.034), cream, rot=(math.radians(90.0), 0.0, 0.0))
    elif style == "tele":
        add_box("ControlPlate", (0.030, 0.003, 0.145), (0.105, y_surf - 0.001, bridge_z + 0.035), hw_mat, bevel=0.001)
        add_box("BridgePlate", (0.078, 0.004, 0.085), (0.0, y_surf - 0.002, bridge_z + 0.012), hw_mat, bevel=0.001)
        add_box("Pickup_Bridge", (0.068, 0.009, 0.018), (0.0, y_surf - 0.005, bridge_z + 0.032), black, rot=(0.0, math.radians(-10.0), 0.0))
        add_box("Pickup_Neck", (0.064, 0.009, 0.018), (0.0, y_surf - 0.005, bridge_z + 0.175), hw_mat, bevel=0.002)
        for i in range(2):
            add_cyl(f"Knob_{i}", 0.010, 0.014, (0.105, y_surf - 0.007, bridge_z - 0.010 + i * 0.045), hw_mat, rot=(math.radians(90.0), 0.0, 0.0))
    elif style == "tod10":
        # Tim Henson Signature TOD10: Dual Fishman Fluence soapbars, 5-way blade switch, 2 Gotoh knobs, NO pickguard!
        fluence_mat = make_mat("FishmanFluence", (0.12, 0.13, 0.16, 1.0), 0.24, 0.55)
        for i, dz in enumerate([0.055, 0.162]):
            add_box(f"Pickup_{i}", (0.072, 0.011, 0.036), (0.0, y_surf - 0.006, bridge_z + dz), fluence_mat, bevel=0.002)
            for r_off in (-0.008, 0.008):
                add_box(f"Blade_{i}_{r_off}", (0.064, 0.002, 0.0025), (0.0, y_surf - 0.012, bridge_z + dz + r_off), hw_mat)
        for i in range(2):
            add_cyl(f"Knob_{i}", 0.011, 0.014, (0.076 + i * 0.022, y_surf - 0.007, bridge_z - 0.025 - i * 0.038), hw_mat, rot=(math.radians(90.0), 0.0, 0.0))
        add_box("SwitchSlot", (0.004, 0.003, 0.032), (0.088, y_surf - 0.002, bridge_z - 0.088), black)
        add_box("SwitchBlade", (0.004, 0.012, 0.008), (0.088, y_surf - 0.008, bridge_z - 0.082), hw_mat, rot=(math.radians(22.0), 0.0, 0.0))
    else:
        for i, dz in enumerate([0.055, 0.158]):
            add_box(f"PickupRing_{i}", (0.086, 0.005, 0.044), (0.0, y_surf - 0.002, bridge_z + dz), black, bevel=0.001)
            add_box(f"Pickup_{i}", (0.070, 0.011, 0.036), (0.0, y_surf - 0.006, bridge_z + dz), hw_mat, bevel=0.002)
        for i in range(4):
            kx = 0.078 + (i % 2) * 0.038
            kz = bridge_z - 0.035 - (i // 2) * 0.042
            add_cyl(f"Knob_{i}", 0.012, 0.013, (kx, y_surf - 0.006, kz), black, rot=(math.radians(90.0), 0.0, 0.0))
        if style not in ("v", "flyingv"):
            add_cyl("SwitchPlate", 0.013, 0.003, (-0.088, y_surf - 0.002, bridge_z + 0.175), cream, rot=(math.radians(90.0), 0.0, 0.0))
            add_cyl("SwitchTip", 0.005, 0.016, (-0.088, y_surf - 0.010, bridge_z + 0.175), cream, rot=(math.radians(75.0), 0.0, 0.0))
        else:
            add_cyl("SwitchTip", 0.005, 0.016, (0.068, y_surf - 0.010, bridge_z - 0.032), cream, rot=(math.radians(75.0), 0.0, 0.0))

    # Pickup pole pieces (6 dots per pickup)
    for dz in ([0.052, 0.118, 0.184] if style == "strat" else [0.055, 0.158] if style != "tele" else []):
        for p in range(6):
            px_p = -0.024 + p * 0.0096
            add_cyl(f"Pole_{dz}_{p}", 0.0022, 0.004, (px_p, y_surf - 0.011, bridge_z + dz), hw_mat, rot=(math.radians(90.0), 0.0, 0.0), segs=8)

    # BridgePivot (pivots around local X on floating tremolo) + 6 Individual Saddles + Stopbar
    bpy.ops.object.empty_add(type="PLAIN_AXES", location=(0.0, y_surf - 0.005, bridge_z))
    bridge_pivot = bpy.context.active_object
    bridge_pivot.name = "BridgePivot"
    br_plate = add_box("Bridge", (0.086, 0.010, 0.020), (0.0, 0.0, 0.0), hw_mat, bevel=0.002)
    br_plate.parent = bridge_pivot
    br_plate.matrix_parent_inverse.identity()
    for i in range(6):
        sx = -0.026 + (i / 5.0) * 0.052
        sad = add_box(f"Saddle_{i}", (0.007, 0.006, 0.010), (sx, -0.004, (i % 2) * 0.0015), hw_mat, bevel=0.001)
        sad.parent = bridge_pivot
        sad.matrix_parent_inverse.identity()
    if style in ("lp", "flyingv"):
        add_box("Stopbar", (0.088, 0.010, 0.012), (0.0, y_surf - 0.005, bridge_z - 0.038), hw_mat, bevel=0.002)

    # Neck & Fretboard (nut at bridge_z + scale_len)
    nut_z = bridge_z + scale_len
    neck_start_z = bridge_z + 0.195
    neck_len = nut_z - neck_start_z
    add_box("Neck", (0.048, 0.020, neck_len), (0.0, y_surf + 0.008, neck_start_z + neck_len * 0.5), neck_mat, bevel=0.004)

    fb_start_z = bridge_z + 0.175
    fb_len = nut_z - fb_start_z
    add_box("Fretboard", (0.050, 0.006, fb_len), (0.0, y_surf - 0.005, fb_start_z + fb_len * 0.5), fb_mat, bevel=0.001)
    add_box("Nut", (0.047, 0.007, 0.006), (0.0, y_surf - 0.008, nut_z), cream, bevel=0.001)

    max_frets = 25 if style in ("superstrat", "tod10") else 23
    for n in range(1, max_frets):
        fz = bridge_z + scale_len * (1.0 - 2.0 ** (-n / 12.0))
        add_box(f"Fret_{n}", (0.049, 0.0022, 0.0018), (0.0, y_surf - 0.0088, fz), hw_mat)
    # Authentic Fretboard Inlays per Guitar Design!
    if style == "tod10":
        # Iconic Tim Henson "Tree of Death" winding abalone/pearloid vine & thorn-leaves up the ebony fretboard!
        inlay_mat = make_mat("TreeOfDeathInlay", (0.88, 0.93, 0.96, 1.0), 0.20, 0.22)
        for n in range(1, 22):
            f_prev = bridge_z + scale_len * (1.0 - 2.0 ** (-(n - 1) / 12.0))
            f_curr = bridge_z + scale_len * (1.0 - 2.0 ** (-n / 12.0))
            zc = 0.5 * (f_prev + f_curr)
            vx = math.sin(n * 0.72) * 0.0085
            add_cyl(f"TOD_Stem_{n}", 0.0014, (f_curr - f_prev) * 1.08, (vx, y_surf - 0.0082, zc), inlay_mat, rot=(0.0, 0.0, math.sin(n * 0.72) * 0.28), segs=6)
            if n in (2, 3, 5, 7, 9, 12, 15, 17, 19, 21):
                side_dir = 1.0 if n % 2 == 0 else -1.0
                add_box(f"TOD_Leaf_{n}", (0.011, 0.0014, 0.0042), (vx + side_dir * 0.007, y_surf - 0.0082, zc), inlay_mat, rot=(0.0, math.radians(side_dir * 28.0), 0.0))
            if n == 12:
                add_box("TOD_Bloom_12", (0.016, 0.0016, 0.0075), (0.0, y_surf - 0.0083, zc), inlay_mat, rot=(0.0, math.radians(18.0), 0.0))
    elif style in ("lp", "v", "flyingv"):
        inlay_mat = make_mat("TrapezoidInlay", (0.94, 0.92, 0.87, 1.0), 0.24, 0.08)
        for fret_dot in (3, 5, 7, 9, 12, 15, 17, 19, 21):
            f_prev = bridge_z + scale_len * (1.0 - 2.0 ** (-(fret_dot - 1) / 12.0))
            f_curr = bridge_z + scale_len * (1.0 - 2.0 ** (-fret_dot / 12.0))
            tw = 0.020 if fret_dot < 12 else 0.016
            th = max(0.005, (f_curr - f_prev) * 0.42)
            add_box(f"Inlay_{fret_dot}", (tw, 0.0014, th), (0.0, y_surf - 0.0082, 0.5 * (f_prev + f_curr)), inlay_mat, bevel=0.0004)
    else:
        for fret_dot in (3, 5, 7, 9, 15, 17, 19, 21):
            f_prev = bridge_z + scale_len * (1.0 - 2.0 ** (-(fret_dot - 1) / 12.0))
            f_curr = bridge_z + scale_len * (1.0 - 2.0 ** (-fret_dot / 12.0))
            add_cyl(f"Inlay_{fret_dot}", 0.0026, 0.0015, (0.0, y_surf - 0.0082, 0.5 * (f_prev + f_curr)), cream, rot=(math.radians(90.0), 0.0, 0.0), segs=10)
        for dbl in (12, 24) if style == "superstrat" else (12,):
            f_prev = bridge_z + scale_len * (1.0 - 2.0 ** (-(dbl - 1) / 12.0))
            f_curr = bridge_z + scale_len * (1.0 - 2.0 ** (-dbl / 12.0))
            zc = 0.5 * (f_prev + f_curr)
            for dx in (-0.010, 0.010):
                add_cyl(f"Inlay_{dbl}_{dx}", 0.0025, 0.0015, (dx, y_surf - 0.0082, zc), cream, rot=(math.radians(90.0), 0.0, 0.0), segs=10)

    # Accurate Distinct Headstock Shapes per Guitar Family!
    tilt = math.radians(11.0) if style in ("lp", "v", "flyingv") else math.radians(4.0)
    head_y_base = y_surf + 0.003
    if style == "lp":
        hs_ctrl = [
            (-0.024, 0.0), (0.024, 0.0), (0.041, 0.036), (0.038, 0.146),
            (0.020, 0.166), (0.0, 0.154), (-0.020, 0.166), (-0.038, 0.146), (-0.041, 0.036),
        ]
    elif style in ("v", "flyingv"):
        hs_ctrl = [
            (-0.024, 0.0), (0.024, 0.0), (0.042, 0.065), (0.028, 0.168),
            (0.0, 0.196), (-0.028, 0.168), (-0.042, 0.065),
        ]
    elif style == "tele":
        hs_ctrl = [
            (-0.022, 0.0), (0.022, 0.0), (0.020, 0.068), (0.016, 0.135),
            (0.020, 0.168), (0.004, 0.178), (-0.018, 0.164), (-0.024, 0.120),
            (-0.025, 0.042),
        ]
    elif style in ("superstrat", "tod10"):
        hs_ctrl = [
            (-0.023, 0.0), (0.023, 0.0), (0.024, 0.055), (0.018, 0.120),
            (0.012, 0.188), (-0.008, 0.175), (-0.026, 0.132), (-0.030, 0.046),
        ]
    else:
        hs_ctrl = [
            (-0.024, 0.0), (0.024, 0.0), (0.026, 0.058), (0.022, 0.120),
            (0.034, 0.162), (0.016, 0.186), (-0.018, 0.178), (-0.033, 0.142),
            (-0.032, 0.045),
        ]
    hs_pts = [(x, nut_z + z) for (x, z) in catmull_rom_closed(hs_ctrl, 3)]
    hs_obj = build_extruded_xz("Headstock", hs_pts, 0.015, body_mat, y_center=head_y_base, bevel=0.0025)
    # Tilt headstock around the nut pivot
    bpy.context.view_layer.objects.active = hs_obj
    for v in hs_obj.data.vertices:
        dz = v.co.z - nut_z
        dy = v.co.y - head_y_base
        v.co.y = head_y_base + dy * math.cos(tilt) + dz * math.sin(tilt)
        v.co.z = nut_z - dy * math.sin(tilt) + dz * math.cos(tilt)

    # 6 Tuning Machines: fixed GearHousing/Bushing + PegBtn_i pivot right on the shaft axis!
    peg_posts: list[tuple[float, float, float]] = []
    for i in range(6):
        if style in ("strat", "tele", "superstrat", "tod10"):
            side = -1.0
            pz = nut_z + 0.024 + i * 0.023
            post_x = -0.016 + i * 0.001
            edge_x = -0.029
        else:
            side = -1.0 if i < 3 else 1.0
            pz = nut_z + 0.034 + (i % 3) * 0.038
            post_x = -0.022 if i < 3 else 0.022
            edge_x = -0.036 if i < 3 else 0.036
        # Correct Z/Y along the tilted headstock plane
        dz_nut = pz - nut_z
        py_plane = head_y_base + math.sin(tilt) * dz_nut
        pz_plane = nut_z + math.cos(tilt) * dz_nut

        add_cyl(f"PegBush_{i}", 0.0062, 0.004, (post_x, py_plane - 0.007, pz_plane), hw_mat, rot=(math.radians(90.0) + tilt, 0.0, 0.0), segs=12)
        add_cyl(f"PegPost_{i}", 0.0040, 0.022, (post_x, py_plane - 0.011, pz_plane), hw_mat, rot=(math.radians(90.0) + tilt, 0.0, 0.0), segs=12)
        add_box(f"PegGearbox_{i}", (0.014, 0.010, 0.015), (post_x, py_plane + 0.007, pz_plane), hw_mat, rot=(tilt, 0.0, 0.0), bevel=0.0015)

        # Pivot Empty at the exact gear-shaft exit on the side of the gearbox: spinning X rotates strictly in place!
        bpy.ops.object.empty_add(type="PLAIN_AXES", location=(edge_x, py_plane + 0.005, pz_plane))
        peg_pivot = bpy.context.active_object
        peg_pivot.name = f"PegBtn_{i}"
        peg_pivot.rotation_euler = (-tilt, 0.0, 0.0)

        shaft_span = abs(edge_x - post_x) + 0.012
        shaft_local_x = side * (0.012 - shaft_span * 0.5)
        shaft = add_cyl(f"PegShaft_{i}", 0.0028, shaft_span, (shaft_local_x, 0.0, 0.0), hw_mat, rot=(0.0, math.radians(90.0), 0.0), segs=10)
        shaft.parent = peg_pivot
        shaft.matrix_parent_inverse.identity()
        paddle = add_box(f"PegPaddle_{i}", (0.014, 0.0055, 0.012), (side * 0.013, 0.0, 0.0), hw_mat, bevel=0.0016)
        paddle.parent = peg_pivot
        paddle.matrix_parent_inverse.identity()

        peg_posts.append((post_x, py_plane - 0.013, pz_plane))

    # 6 Strings (bridge saddle -> nut AND nut -> tuning post)
    radii = [0.00140, 0.00120, 0.00100, 0.00084, 0.00072, 0.00060]
    y_str = y_surf - 0.0122
    for i in range(6):
        t = i / 5.0
        xb = -0.026 + 0.052 * t
        xn = -0.018 + 0.036 * t
        ang = math.atan2(xn - xb, scale_len)
        add_cyl(
            f"String_{i}",
            radii[i],
            scale_len,
            ((xb + xn) * 0.5, y_str, bridge_z + scale_len * 0.5),
            str_mat,
            rot=(0.0, ang, 0.0),
            segs=8,
        )
        # Nut to peg post
        px, py, pz = peg_posts[i]
        v0 = Vector((xn, y_str, nut_z))
        v1 = Vector((px, py, pz))
        seg = v1 - v0
        mid = (v0 + v1) * 0.5
        quat = Vector((0, 0, 1)).rotation_difference(seg.normalized())
        add_cyl(f"HeadString_{i}", radii[i] * 0.9, seg.length, (mid.x, mid.y, mid.z), str_mat, rot=quat.to_euler(), segs=6)

    export_glb(filename)


def build_acoustic_guitar() -> None:
    clear_scene()
    spruce = make_mat("SpruceTop", (0.86, 0.68, 0.42, 1.0), roughness=0.28)
    mahog = make_mat("MahoganySides", (0.44, 0.21, 0.12, 1.0), roughness=0.35)
    ebony = make_mat("Ebony", (0.10, 0.10, 0.11, 1.0), roughness=0.48)
    chrome = make_mat("Chrome", (0.86, 0.88, 0.91, 1.0), roughness=0.18, metallic=0.92)
    brass = make_mat("BronzeStr", (0.80, 0.60, 0.32, 1.0), roughness=0.22, metallic=0.90)

    ctrl = [
        (0.0, 0.002), (0.125, 0.015), (0.195, 0.088), (0.190, 0.190),
        (0.132, 0.275), (0.156, 0.365), (0.140, 0.450), (0.075, 0.488),
        (0.0, 0.494), (-0.075, 0.488), (-0.140, 0.450), (-0.156, 0.365),
        (-0.132, 0.275), (-0.190, 0.190), (-0.195, 0.088), (-0.125, 0.015),
    ]
    pts = catmull_rom_closed(ctrl, 4)
    build_extruded_xz("AcousticBox", pts, 0.105, mahog, y_center=0.0, bevel=0.006)
    build_extruded_xz("SpruceTop", pts, 0.004, spruce, y_center=-0.0535, bevel=0.001)
    add_cyl("Soundhole", 0.052, 0.006, (0.0, -0.0545, 0.335), ebony, rot=(math.radians(90.0), 0.0, 0.0), segs=24)
    add_box("Bridge", (0.145, 0.010, 0.032), (0.0, -0.058, 0.165), ebony, bevel=0.002)

    scale_len = 0.645
    nut_z = 0.165 + scale_len
    add_box("Neck", (0.048, 0.020, 0.33), (0.0, -0.042, 0.49 + 0.165), mahog, bevel=0.003)
    add_box("Fretboard", (0.050, 0.006, 0.46), (0.0, -0.055, 0.35 + 0.23), ebony)
    add_box("Headstock", (0.070, 0.014, 0.16), (0.0, -0.040, nut_z + 0.078), mahog, rot=(math.radians(10.0), 0.0, 0.0), bevel=0.002)
    for i in range(6):
        t = i / 5.0
        xb = -0.027 + 0.054 * t
        xn = -0.019 + 0.038 * t
        add_cyl(f"String_{i}", 0.0012 - i * 0.0001, scale_len, ((xb + xn) * 0.5, -0.062, 0.165 + scale_len * 0.5), brass)
        px = -0.038 if i < 3 else 0.038
        pz = nut_z + 0.032 + (i % 3) * 0.038
        add_box(f"Peg_{i}", (0.015, 0.005, 0.010), (px, -0.044, pz), chrome)
    export_glb("guitar_acoustic.glb")


# ---------------------------------------------------------------------------
# STANDS, WALL MOUNTS, AMPS, PEDALS, CASES, FURNITURE, STREETSCAPE
# ---------------------------------------------------------------------------

def build_guitar_stand() -> None:
    """Upright A-frame stand: floor contact z=0.0, front=-Y, cradles at z=0.08."""
    clear_scene()
    metal = make_mat("StandMetal", (0.14, 0.15, 0.17, 1.0), roughness=0.35, metallic=0.82)
    foam = make_mat("StandFoam", (0.06, 0.06, 0.07, 1.0), roughness=0.88)

    hinge_y = 0.045
    hinge_z = 0.415
    for sx in (-1.0, 1.0):
        # Front legs from floor (sx*0.16, -0.09, 0.015) up to hinge (sx*0.065, hinge_y, hinge_z)
        add_strut(f"FrontLeg_{sx}", (sx * 0.16, -0.09, 0.015), (sx * 0.065, hinge_y, hinge_z), 0.012, metal)
        add_cyl(f"FootFront_{sx}", 0.019, 0.030, (sx * 0.16, -0.09, 0.015), foam)
        # Padded forward cradle arm + upturned tip
        add_strut(f"CradleArm_{sx}", (sx * 0.145, -0.065, 0.075), (sx * 0.125, -0.195, 0.060), 0.016, foam)
        add_strut(f"CradleTip_{sx}", (sx * 0.125, -0.195, 0.060), (sx * 0.125, -0.215, 0.115), 0.016, foam)

    # Rear leg from floor (0, 0.21, 0.015) up to hinge (0, hinge_y, hinge_z)
    add_strut("BackLeg", (0.0, 0.21, 0.015), (0.0, hinge_y, hinge_z), 0.012, metal)
    add_cyl("FootBack", 0.019, 0.030, (0.0, 0.21, 0.015), foam)
    # Crossbar & padded neck/body backrest yoke at hinge
    add_strut("HingeBar", (-0.075, hinge_y, hinge_z), (0.075, hinge_y, hinge_z), 0.014, metal)
    add_box("BackYoke", (0.15, 0.036, 0.044), (0.0, hinge_y - 0.015, hinge_z), foam, bevel=0.008)
    export_glb("guitar_stand.glb")


def build_wall_mount() -> None:
    clear_scene()
    wood = make_mat("MountWood", (0.28, 0.16, 0.10, 1.0), roughness=0.50)
    foam = make_mat("MountFoam", (0.07, 0.07, 0.08, 1.0), roughness=0.85)
    add_box("WallPlate", (0.09, 0.022, 0.12), (0.0, 0.011, 0.06), wood, bevel=0.004)
    add_cyl("Stem", 0.009, 0.11, (0.0, -0.05, 0.06), foam, rot=(math.radians(90.0), 0.0, 0.0))
    for sx in (-0.032, 0.032):
        add_cyl(f"Fork_{sx}", 0.010, 0.07, (sx, -0.105, 0.06), foam, rot=(math.radians(90.0), 0.0, 0.0))
    export_glb("wall_mount.glb")


def build_tube_amp() -> None:
    clear_scene()
    tolex = make_mat("Tolex", (0.09, 0.09, 0.10, 1.0), roughness=0.72)
    grille = make_mat("Grille", (0.25, 0.22, 0.19, 1.0), roughness=0.92)
    brass = make_mat("Brass", (0.78, 0.64, 0.30, 1.0), roughness=0.26, metallic=0.86)
    black = make_mat("Black", (0.05, 0.05, 0.06, 1.0), roughness=0.4)

    add_box("Cabinet", (0.60, 0.28, 0.50), (0.0, 0.0, 0.27), tolex, bevel=0.014)
    add_box("Grille", (0.54, 0.02, 0.35), (0.0, -0.135, 0.21), grille)
    add_box("Faceplate", (0.54, 0.015, 0.07), (0.0, -0.136, 0.45), brass)
    for i in range(6):
        add_cyl(f"Knob_{i}", 0.012, 0.016, (-0.18 + i * 0.065, -0.146, 0.45), black, rot=(math.radians(90.0), 0.0, 0.0))
    add_box("Handle", (0.18, 0.035, 0.022), (0.0, 0.0, 0.532), tolex, bevel=0.005)
    for fx in (-0.24, 0.24):
        for fy in (-0.10, 0.10):
            add_cyl(f"Foot_{fx}_{fy}", 0.018, 0.02, (fx, fy, 0.01), black)
    export_glb("tube_amp.glb")


def build_pedalboard() -> None:
    clear_scene()
    board = make_mat("Board", (0.12, 0.13, 0.15, 1.0), roughness=0.55, metallic=0.4)
    chrome = make_mat("Chrome", (0.85, 0.87, 0.90, 1.0), roughness=0.2, metallic=0.92)
    pedal_cols = [
        (0.18, 0.62, 0.32, 1.0),
        (0.84, 0.42, 0.14, 1.0),
        (0.20, 0.48, 0.82, 1.0),
        (0.68, 0.22, 0.30, 1.0),
        (0.56, 0.34, 0.74, 1.0),
    ]
    add_box("Deck", (0.68, 0.34, 0.035), (0.0, 0.0, 0.032), board, rot=(math.radians(7.0), 0.0, 0.0), bevel=0.005)
    for i, col in enumerate(pedal_cols):
        pm = make_mat(f"Pedal_{i}", col, roughness=0.35, metallic=0.2)
        px = -0.24 + i * 0.12
        add_box(f"Stomp_{i}", (0.085, 0.13, 0.042), (px, -0.02, 0.068), pm, rot=(math.radians(7.0), 0.0, 0.0), bevel=0.004)
        add_cyl(f"Switch_{i}", 0.006, 0.016, (px, -0.055, 0.092), chrome)
    export_glb("pedalboard.glb")


def build_guitar_case() -> None:
    """Hardshell guitar case standing upright/tabletop with openable hinged CaseLidPivot."""
    clear_scene()
    shell = make_mat("CaseShell", (0.14, 0.11, 0.09, 1.0), roughness=0.65)
    velvet = make_mat("CasePlush", (0.36, 0.09, 0.12, 1.0), roughness=0.92)
    latch = make_mat("Latch", (0.82, 0.72, 0.38, 1.0), roughness=0.25, metallic=0.88)

    # Bottom tray resting on floor (length along Y in Blender -> Z horizontal when laid flat,
    # keeping standing upright option AND flat tabletop orientation cleanly supported).
    # Build upright case body + openable hinged lid on -Y front:
    add_box("CaseBack", (0.42, 0.075, 1.06), (0.0, 0.0375, 0.53), shell, bevel=0.012)
    add_box("CasePlushLiner", (0.37, 0.015, 1.00), (0.0, -0.002, 0.53), velvet)
    for sx in (-0.195, 0.195):
        add_box(f"CaseSide_{sx}", (0.03, 0.08, 1.06), (sx, 0.0, 0.53), shell, bevel=0.006)
    add_box("CaseBottomWall", (0.42, 0.08, 0.03), (0.0, 0.0, 0.015), shell, bevel=0.006)
    add_box("CaseTopWall", (0.42, 0.08, 0.03), (0.0, 0.0, 1.045), shell, bevel=0.006)
    add_box("Handle", (0.03, 0.04, 0.15), (0.225, 0.0, 0.53), shell, bevel=0.006)

    # Hinged front lid pivoting along X=-0.21, Y=-0.045 (hinge at left spine, Z up)
    bpy.ops.object.empty_add(type="PLAIN_AXES", location=(-0.21, -0.045, 0.53))
    lid_pivot = bpy.context.active_object
    lid_pivot.name = "CaseLidPivot"
    lid = add_box("CaseLid", (0.42, 0.05, 1.06), (0.21, -0.025, 0.0), shell, bevel=0.012)
    lid.parent = lid_pivot
    lid.matrix_parent_inverse.identity()
    for lz in (-0.32, 0.0, 0.32):
        lt = add_box(f"Latch_{lz}", (0.018, 0.028, 0.044), (0.415, -0.01, lz), latch)
        lt.parent = lid_pivot
        lt.matrix_parent_inverse.identity()
    export_glb("guitar_case.glb")


def build_study_desk() -> None:
    clear_scene()
    wood = make_mat("DeskWood", (0.42, 0.28, 0.18, 1.0), roughness=0.52)
    steel = make_mat("DeskSteel", (0.18, 0.19, 0.22, 1.0), roughness=0.38, metallic=0.75)
    screen = make_mat("Screen", (0.06, 0.10, 0.16, 1.0), roughness=0.18, metallic=0.2)
    paper = make_mat("Paper", (0.94, 0.92, 0.86, 1.0), roughness=0.85)
    book = make_mat("Book", (0.58, 0.18, 0.16, 1.0), roughness=0.68)

    add_box("Top", (1.65, 0.80, 0.045), (0.0, 0.0, 0.74), wood, bevel=0.006)
    for lx in (-0.74, 0.74):
        for ly in (-0.33, 0.33):
            add_box(f"Leg_{lx}_{ly}", (0.045, 0.045, 0.72), (lx, ly, 0.36), steel)
    add_box("DrawerUnit", (0.42, 0.68, 0.48), (0.54, 0.0, 0.48), wood, bevel=0.005)
    add_box("MonitorStand", (0.16, 0.14, 0.14), (-0.12, 0.18, 0.83), steel)
    add_box("MonitorFrame", (0.64, 0.03, 0.38), (-0.12, 0.20, 1.06), steel, bevel=0.004)
    add_box("MonitorScreen", (0.60, 0.01, 0.34), (-0.12, 0.184, 1.06), screen)
    add_box("Keyboard", (0.38, 0.13, 0.015), (-0.12, -0.10, 0.77), steel, bevel=0.003)
    add_box("Notebook", (0.24, 0.30, 0.022), (-0.54, -0.05, 0.775), book, rot=(0.0, 0.0, math.radians(12.0)))
    add_box("Notes", (0.21, 0.27, 0.004), (0.32, -0.12, 0.766), paper, rot=(0.0, 0.0, math.radians(-8.0)))
    export_glb("study_desk.glb")


def build_bed() -> None:
    clear_scene()
    wood = make_mat("BedWood", (0.34, 0.22, 0.14, 1.0), roughness=0.58)
    mattress = make_mat("Mattress", (0.90, 0.89, 0.86, 1.0), roughness=0.85)
    blanket = make_mat("Blanket", (0.20, 0.34, 0.48, 1.0), roughness=0.88)
    pillow = make_mat("Pillow", (0.95, 0.94, 0.92, 1.0), roughness=0.90)

    add_box("Frame", (1.42, 2.04, 0.24), (0.0, 0.0, 0.22), wood, bevel=0.01)
    add_box("Headboard", (1.46, 0.07, 0.92), (0.0, 0.99, 0.46), wood, bevel=0.01)
    add_box("Mattress", (1.34, 1.94, 0.22), (0.0, -0.02, 0.44), mattress, bevel=0.025)
    add_box("Blanket", (1.38, 1.32, 0.24), (0.0, -0.34, 0.45), blanket, bevel=0.03)
    add_box("PillowL", (0.52, 0.34, 0.12), (-0.34, 0.74, 0.60), pillow, bevel=0.04)
    add_box("PillowR", (0.52, 0.34, 0.12), (0.34, 0.74, 0.60), pillow, bevel=0.04)
    export_glb("bed_frame.glb")


def build_sofa() -> None:
    clear_scene()
    fabric = make_mat("SofaFabric", (0.28, 0.34, 0.40, 1.0), roughness=0.90)
    cushion = make_mat("SofaCushion", (0.33, 0.40, 0.46, 1.0), roughness=0.90)
    wood = make_mat("SofaWood", (0.28, 0.18, 0.12, 1.0), roughness=0.55)
    add_box("Base", (1.88, 0.84, 0.26), (0.0, 0.0, 0.22), fabric, bevel=0.02)
    add_box("Back", (1.88, 0.20, 0.52), (0.0, 0.32, 0.58), fabric, bevel=0.03)
    add_box("ArmL", (0.18, 0.84, 0.44), (-0.85, 0.0, 0.42), fabric, bevel=0.025)
    add_box("ArmR", (0.18, 0.84, 0.44), (0.85, 0.0, 0.42), fabric, bevel=0.025)
    add_box("CushionL", (0.74, 0.72, 0.14), (-0.38, -0.05, 0.40), cushion, bevel=0.03)
    add_box("CushionR", (0.74, 0.72, 0.14), (0.38, -0.05, 0.40), cushion, bevel=0.03)
    for lx in (-0.80, 0.80):
        for ly in (-0.34, 0.34):
            add_cyl(f"SofaLeg_{lx}_{ly}", 0.025, 0.10, (lx, ly, 0.05), wood)
    export_glb("sofa.glb")


def build_bookshelf() -> None:
    clear_scene()
    wood = make_mat("ShelfWood", (0.36, 0.24, 0.15, 1.0), roughness=0.58)
    book_cols = [(0.68, 0.20, 0.18, 1.0), (0.20, 0.40, 0.62, 1.0), (0.22, 0.52, 0.34, 1.0), (0.78, 0.62, 0.24, 1.0)]
    add_box("Back", (1.05, 0.03, 1.85), (0.0, 0.16, 0.925), wood)
    add_box("SideL", (0.03, 0.34, 1.85), (-0.51, 0.0, 0.925), wood)
    add_box("SideR", (0.03, 0.34, 1.85), (0.51, 0.0, 0.925), wood)
    for i, sz in enumerate([0.04, 0.48, 0.92, 1.36, 1.82]):
        add_box(f"Shelf_{i}", (1.02, 0.34, 0.03), (0.0, 0.0, sz), wood)
        if i < 3:
            for b in range(7):
                bm = make_mat(f"Book_{i}_{b}", book_cols[(i + b) % len(book_cols)], 0.72)
                add_box(f"B_{i}_{b}", (0.045, 0.22, 0.28 + (b % 3) * 0.03), (-0.38 + b * 0.075, 0.02, sz + 0.16), bm)
    export_glb("bookshelf.glb")


def build_parked_car() -> None:
    clear_scene()
    paint = make_mat("CarPaint", (0.22, 0.38, 0.56, 1.0), roughness=0.22, metallic=0.65)
    glass = make_mat("CarGlass", (0.14, 0.18, 0.24, 1.0), roughness=0.10, metallic=0.30)
    tire = make_mat("Tire", (0.07, 0.07, 0.08, 1.0), roughness=0.85)
    rim = make_mat("Rim", (0.80, 0.82, 0.85, 1.0), roughness=0.22, metallic=0.90)

    add_box("LowerBody", (4.10, 1.76, 0.62), (0.0, 0.0, 0.54), paint, bevel=0.06)
    add_box("Cabin", (2.10, 1.50, 0.54), (-0.15, 0.0, 1.06), glass, bevel=0.08)
    add_box("Roof", (1.60, 1.46, 0.06), (-0.15, 0.0, 1.32), paint, bevel=0.02)
    for wx in (-1.28, 1.28):
        for wy in (-0.86, 0.86):
            add_cyl(f"Tire_{wx}_{wy}", 0.32, 0.22, (wx, wy, 0.32), tire, rot=(math.radians(90.0), 0.0, 0.0), segs=18)
            add_cyl(f"Rim_{wx}_{wy}", 0.20, 0.23, (wx, wy, 0.32), rim, rot=(math.radians(90.0), 0.0, 0.0), segs=14)
    export_glb("parked_car.glb")


def build_oscilloscope_cart() -> None:
    """Rolling scientific oscilloscope & frequency analyzer cart for Teaching Studio."""
    clear_scene()
    frame = make_mat("CartSteel", (0.20, 0.22, 0.26, 1.0), 0.38, 0.78)
    chassis = make_mat("ScopeBody", (0.84, 0.86, 0.88, 1.0), 0.45, 0.15)
    screen = make_mat("ScopeScreen", (0.04, 0.14, 0.18, 1.0), 0.15, 0.10)
    dial = make_mat("ScopeDial", (0.14, 0.16, 0.20, 1.0), 0.35, 0.30)

    add_box("ShelfBot", (0.68, 0.50, 0.03), (0.0, 0.0, 0.12), frame, bevel=0.004)
    add_box("ShelfTop", (0.68, 0.50, 0.03), (0.0, 0.0, 0.82), frame, bevel=0.004)
    for lx in (-0.31, 0.31):
        for ly in (-0.22, 0.22):
            add_cyl(f"CartPost_{lx}_{ly}", 0.018, 0.78, (lx, ly, 0.46), frame)
            add_cyl(f"Caster_{lx}_{ly}", 0.032, 0.025, (lx, ly, 0.032), dial, rot=(0.0, math.radians(90.0), 0.0))
    add_box("ScopeBox", (0.48, 0.38, 0.30), (0.0, 0.02, 0.985), chassis, bevel=0.008)
    add_box("ScopeBezel", (0.26, 0.02, 0.20), (-0.08, -0.172, 0.99), screen, bevel=0.003)
    for i in range(4):
        add_cyl(f"ScopeKnob_{i}", 0.016, 0.018, (0.14, -0.178, 0.90 + i * 0.055), dial, rot=(math.radians(90.0), 0.0, 0.0))
    export_glb("oscilloscope_cart.glb")


def build_lab_stool() -> None:
    clear_scene()
    steel = make_mat("StoolSteel", (0.20, 0.22, 0.25, 1.0), 0.35, 0.85)
    pad = make_mat("StoolPad", (0.14, 0.15, 0.17, 1.0), 0.78)
    add_cyl("Seat", 0.19, 0.065, (0.0, 0.0, 0.62), pad, segs=20)
    add_cyl("Column", 0.024, 0.46, (0.0, 0.0, 0.38), steel, segs=12)
    add_cyl("FootRing", 0.15, 0.016, (0.0, 0.0, 0.22), steel, segs=18)
    for i in range(5):
        ang = i * math.tau / 5.0
        add_strut(f"BaseLeg_{i}", (0.0, 0.0, 0.12), (math.cos(ang) * 0.25, math.sin(ang) * 0.25, 0.02), 0.015, steel)
    export_glb("lab_stool.glb")


def main() -> None:
    build_electric_guitar("lp", (0.58, 0.13, 0.11, 1.0), (0.36, 0.21, 0.14, 1.0), (0.11, 0.11, 0.13, 1.0), "guitar_lp.glb")
    build_electric_guitar("strat", (0.18, 0.44, 0.72, 1.0), (0.84, 0.71, 0.50, 1.0), (0.28, 0.16, 0.11, 1.0), "guitar_strat.glb")
    build_electric_guitar("tele", (0.86, 0.66, 0.24, 1.0), (0.85, 0.72, 0.50, 1.0), (0.85, 0.72, 0.50, 1.0), "guitar_tele.glb", pickguard_rgba=(0.09, 0.09, 0.10, 1.0))
    build_electric_guitar("superstrat", (0.12, 0.52, 0.42, 1.0), (0.58, 0.40, 0.22, 1.0), (0.10, 0.10, 0.12, 1.0), "guitar_superstrat.glb")
    build_electric_guitar("tod10", (0.78, 0.80, 0.84, 1.0), (0.62, 0.44, 0.25, 1.0), (0.08, 0.08, 0.10, 1.0), "guitar_tod10.glb")
    build_electric_guitar("v", (0.16, 0.18, 0.22, 1.0), (0.18, 0.20, 0.24, 1.0), (0.10, 0.10, 0.12, 1.0), "guitar_v.glb")
    build_acoustic_guitar()
    build_guitar_stand()
    build_wall_mount()
    build_tube_amp()
    build_pedalboard()
    build_guitar_case()
    build_study_desk()
    build_bed()
    build_sofa()
    build_bookshelf()
    build_oscilloscope_cart()
    build_lab_stool()
    build_parked_car()
    print("All Blender GLB assets exported successfully.")


if __name__ == "__main__":
    main()
