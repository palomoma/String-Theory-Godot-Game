import bpy
import bmesh
import math
import os
from mathutils import Vector

OUT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "godot_project", "assets", "models"))
os.makedirs(OUT_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, rgba, rough=0.65, metal=0.05):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = rgba
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metal
    return mat


def smooth_obj(obj):
    for poly in obj.data.polygons:
        poly.use_smooth = True


def add_ellipsoid(name, loc, scale, mat, subdiv=3, rot=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = loc
    obj.scale = scale
    obj.rotation_euler = rot
    obj.data.materials.append(mat)
    smooth_obj(obj)
    return obj


def export_glb(filename):
    path = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        use_selection=False,
        export_apply=True,
        export_yup=True,
    )
    print(f"Exported {path}")


# All coordinates are in Blender Z-up relative to Head bone (0, -0.044, 1.587):
# Face front is -Y (~ -0.125), Back is +Y (~ +0.115), Crown top is +Z (~ +0.21), Chin is -Z (~ -0.075), Ears at X = +-0.105


def add_hair_strand(name, points, radii, mat, bevel_res=5):
    """Build a tapered smooth hair lock mesh along 3D polyline points (no blob spheres)."""
    curve_data = bpy.data.curves.new(name + "_Crv", type="CURVE")
    curve_data.dimensions = "3D"
    curve_data.resolution_u = 8
    curve_data.bevel_depth = 1.0
    curve_data.bevel_resolution = bevel_res
    curve_data.fill_mode = "FULL"
    spline = curve_data.splines.new("NURBS")
    spline.points.add(len(points) - 1)
    for idx, (pt, r) in enumerate(zip(points, radii)):
        spline.points[idx].co = (pt[0], pt[1], pt[2], 1.0)
        spline.points[idx].radius = r
    spline.use_endpoint_u = True
    obj = bpy.data.objects.new(name, curve_data)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.convert(target="MESH")
    mesh_obj = bpy.context.view_layer.objects.active
    smooth_obj(mesh_obj)
    return mesh_obj


def build_hair_quiff():
    clear_scene()
    m = make_mat("Mat_Hair", (0.18, 0.13, 0.10, 1.0), 0.56)
    add_ellipsoid("Cap", (0.0, 0.012, 0.165), (0.112, 0.122, 0.102), m, 3)
    # Sculpted swept locks arching up and back from the hairline
    for i in range(7):
        t = (i - 3) / 3.0
        x = t * 0.068
        pts = [
            (x * 0.90, -0.078, 0.195),
            (x * 0.95, -0.095, 0.242 - abs(t) * 0.018),
            (x * 0.85, -0.025, 0.268 - abs(t) * 0.022),
            (x * 0.80, 0.068, 0.238 - abs(t) * 0.025),
            (x * 0.78, 0.115, 0.165 - abs(t) * 0.012),
        ]
        add_hair_strand(f"QuiffLock_{i}", pts, [0.024, 0.028, 0.026, 0.020, 0.010], m)
    for side in (-1.0, 1.0):
        add_hair_strand(
            f"SideLock_{'L' if side < 0 else 'R'}",
            [(side * 0.090, -0.032, 0.198), (side * 0.106, 0.012, 0.168), (side * 0.104, 0.048, 0.118)],
            [0.022, 0.024, 0.014],
            m,
        )
    export_glb("char_hair_quiff.glb")


def build_hair_curly():
    clear_scene()
    m = make_mat("Mat_Hair", (0.16, 0.11, 0.08, 1.0), 0.62)
    # Tightly fitted scalp base covering the crown cleanly (no bald patch!)
    add_ellipsoid("Core", (0.0, 0.014, 0.172), (0.118, 0.128, 0.108), m, 3)
    # Sculpted helical ringlet locks radiating from crown across fringe, sides, and nape
    num_locks = 26
    for i in range(num_locks):
        row = 0 if i < 10 else (1 if i < 19 else 2)
        if row == 0:
            ang = math.radians(-165.0 + (i / 9.0) * 330.0)
            z_start = 0.260
            drop = 0.102
            r_base = 0.028
            amp = 0.018
            turns = 2.0
        elif row == 1:
            ang = math.radians(-170.0 + ((i - 10) / 8.0) * 340.0)
            z_start = 0.228
            drop = 0.122
            r_base = 0.072
            amp = 0.020
            turns = 2.4
        else:
            ang = math.radians(-155.0 + ((i - 19) / 6.0) * 310.0)
            z_start = 0.188
            drop = 0.128
            r_base = 0.098
            amp = 0.018
            turns = 2.2
        is_front = math.cos(ang) > 0.45
        if math.cos(ang) > 0.82 and row >= 1:
            continue
        if is_front and row >= 1:
            drop *= 0.56
        pts = []
        radii = []
        steps = 11
        for s in range(steps):
            u = s / float(steps - 1)
            phase = u * turns * math.tau + i * 0.9
            radial = r_base + u * (0.042 if not is_front else 0.026) + math.sin(phase) * amp
            tang = math.cos(phase) * (amp * 0.72)
            fx = math.sin(ang)
            fy = -math.cos(ang)
            tx = math.cos(ang)
            ty = math.sin(ang)
            px = fx * radial + tx * tang
            py = 0.014 + fy * radial + ty * tang
            pz = z_start - u * drop
            pts.append((px, py, pz))
            radii.append(0.0175 * (1.0 - 0.56 * (u ** 1.4)))
        add_hair_strand(f"Ringlet_{i}", pts, radii, m, bevel_res=4)
    export_glb("char_hair_curly.glb")


def build_hair_long():
    clear_scene()
    m = make_mat("Mat_Hair", (0.24, 0.14, 0.09, 1.0), 0.50)
    add_ellipsoid("Crown", (0.0, 0.014, 0.172), (0.118, 0.126, 0.106), m, 3)
    for i in range(17):
        ang = math.radians(-165.0 + (i / 16.0) * 330.0)
        if math.cos(ang) > 0.72:
            continue
        fx = math.sin(ang)
        fy = -math.cos(ang)
        is_side = abs(fx) > 0.55 and fy < 0.25
        drop = 0.295 if is_side else 0.350
        pts = []
        radii = []
        for s in range(9):
            u = s / 8.0
            wave = math.sin(u * math.tau * 1.4 + i * 0.6) * 0.018
            radial = 0.055 + 0.068 * math.sin(min(1.0, u * 1.4) * math.pi * 0.5) + wave
            px = fx * radial + fy * wave * 0.35
            py = 0.016 + fy * radial - fx * wave * 0.35
            pz = 0.252 - u * drop
            pts.append((px, py, pz))
            radii.append(0.023 * (1.0 - 0.50 * (u ** 1.3)))
        add_hair_strand(f"WaveLock_{i}", pts, radii, m, bevel_res=4)
    export_glb("char_hair_long.glb")


def build_hair_ponytail():
    clear_scene()
    m = make_mat("Mat_Hair", (0.18, 0.13, 0.10, 1.0), 0.52)
    band = make_mat("Mat_Accent", (0.12, 0.12, 0.14, 1.0), 0.45)
    add_ellipsoid("SleekCap", (0.0, 0.012, 0.168), (0.114, 0.124, 0.102), m, 3)
    add_ellipsoid("Band", (0.0, 0.128, 0.142), (0.028, 0.018, 0.028), band, 2, rot=(math.radians(22), 0, 0))
    for i in range(7):
        t = (i - 3) / 3.0
        pts = []
        radii = []
        for s in range(8):
            u = s / 7.0
            wave = math.sin(u * math.pi * 1.6 + i * 0.4) * 0.012
            pts.append((t * (0.012 + u * 0.028) + wave, 0.132 + 0.045 * math.sin(u * math.pi * 0.65) + u * 0.012, 0.142 - u * 0.215))
            radii.append(0.018 * (1.0 - 0.62 * (u ** 1.3)))
        add_hair_strand(f"TailLock_{i}", pts, radii, m, bevel_res=4)
    export_glb("char_hair_ponytail.glb")


def build_beard_short():
    clear_scene()
    m = make_mat("Mat_Hair", (0.16, 0.11, 0.08, 1.0), 0.78)
    # Mustache & continuous sculpted jawline/chin beard aligned to face (+0.075m up from Head bone)
    add_ellipsoid("Stache", (0.0, -0.108, 0.068), (0.042, 0.016, 0.010), m, 2)
    add_ellipsoid("ChinBeard", (0.0, -0.082, 0.025), (0.058, 0.046, 0.042), m, 3)
    add_ellipsoid("JawL", (-0.064, -0.044, 0.048), (0.024, 0.056, 0.028), m, 2, rot=(0, 0, math.radians(-26)))
    add_ellipsoid("JawR", (0.064, -0.044, 0.048), (0.024, 0.056, 0.028), m, 2, rot=(0, 0, math.radians(26)))
    export_glb("char_beard_short.glb")


def build_beard_goatee():
    clear_scene()
    m = make_mat("Mat_Hair", (0.16, 0.11, 0.08, 1.0), 0.78)
    add_ellipsoid("Stache", (0.0, -0.108, 0.068), (0.040, 0.015, 0.009), m, 2)
    add_ellipsoid("Goatee", (0.0, -0.092, 0.026), (0.036, 0.030, 0.036), m, 3)
    export_glb("char_beard_goatee.glb")


def build_hat_beanie():
    clear_scene()
    m = make_mat("Mat_Jacket", (0.20, 0.34, 0.54, 1.0), 0.85)
    cuff = make_mat("Mat_Accessory", (0.14, 0.24, 0.40, 1.0), 0.88)
    add_ellipsoid("BeanieDome", (0.0, 0.016, 0.145), (0.118, 0.128, 0.112), m, 3)
    # Rolled brim cuff
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=32, radius1=0.122, radius2=0.120, depth=0.048)
    mesh = bpy.data.meshes.new("Cuff")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new("Cuff", mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = (0.0, 0.014, 0.116)
    obj.scale = (1.0, 1.08, 1.0)
    obj.rotation_euler = (math.radians(-8), 0, 0)
    obj.data.materials.append(cuff)
    smooth_obj(obj)
    export_glb("char_hat_beanie.glb")


def build_hat_cap():
    clear_scene()
    m = make_mat("Mat_Jacket", (0.18, 0.20, 0.24, 1.0), 0.65)
    brim_mat = make_mat("Mat_Accessory", (0.12, 0.13, 0.16, 1.0), 0.55)
    add_ellipsoid("CapCrown", (0.0, 0.014, 0.140), (0.116, 0.126, 0.092), m, 3)
    add_ellipsoid("TopButton", (0.0, 0.014, 0.232), (0.012, 0.012, 0.008), brim_mat, 2)
    # Curved visor brim facing -Y (front)
    add_ellipsoid("Visor", (0.0, -0.118, 0.118), (0.098, 0.095, 0.012), brim_mat, 3, rot=(math.radians(8), 0, 0))
    export_glb("char_hat_cap.glb")


def build_headphones():
    clear_scene()
    band = make_mat("Mat_Shoes", (0.12, 0.13, 0.16, 1.0), 0.42, 0.35)
    pad = make_mat("Mat_Accessory", (0.22, 0.24, 0.28, 1.0), 0.72, 0.05)
    accent = make_mat("Mat_Jacket", (0.20, 0.62, 0.88, 1.0), 0.30, 0.65)
    # Headband arch over crown
    for i in range(13):
        ang = math.radians(-82 + i * (164.0 / 12.0))
        x = math.sin(ang) * 0.124
        z = 0.088 + math.cos(ang) * 0.135
        add_ellipsoid(f"Band_{i}", (x, 0.010, z), (0.018, 0.022, 0.014), band, 2, rot=(0, ang, 0))
    # Left & Right earcups
    for side, sx in [("L", -0.122), ("R", 0.122)]:
        add_ellipsoid(f"CupPad_{side}", (sx, 0.005, 0.048), (0.022, 0.046, 0.052), pad, 3)
        add_ellipsoid(f"CupShell_{side}", (sx * 1.12, 0.005, 0.048), (0.016, 0.040, 0.046), band, 3)
        add_ellipsoid(f"CupRing_{side}", (sx * 1.20, 0.005, 0.048), (0.006, 0.028, 0.032), accent, 2)
    export_glb("char_headphones.glb")


def build_glasses():
    clear_scene()
    frame = make_mat("Mat_Shoes", (0.10, 0.10, 0.12, 1.0), 0.25, 0.45)
    lens = make_mat("Mat_Accessory", (0.65, 0.85, 0.96, 1.0), 0.08, 0.10)
    # Eye line is around y = -0.118, z = +0.118, inter-pupillary x = +-0.036
    for sx in (-0.036, 0.036):
        add_ellipsoid("Rim_" + ("L" if sx < 0 else "R"), (sx, -0.118, 0.118), (0.026, 0.005, 0.019), frame, 2)
        add_ellipsoid("Lens_" + ("L" if sx < 0 else "R"), (sx, -0.119, 0.118), (0.022, 0.003, 0.015), lens, 2)
    # Nose bridge & temple arms back to ears
    add_ellipsoid("Bridge", (0.0, -0.120, 0.121), (0.014, 0.004, 0.004), frame, 2)
    for sx in (-0.062, 0.062):
        add_ellipsoid("Arm_" + ("L" if sx < 0 else "R"), (sx * 1.15, -0.052, 0.120), (0.004, 0.072, 0.004), frame, 2)
    export_glb("char_glasses.glb")


if __name__ == "__main__":
    build_hair_quiff()
    build_hair_curly()
    build_hair_long()
    build_hair_ponytail()
    build_beard_short()
    build_beard_goatee()
    build_hat_beanie()
    build_hat_cap()
    build_headphones()
    build_glasses()
    print("All character accessory GLBs exported.")
