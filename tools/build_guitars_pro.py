"""Professional Blender 5.3 guitar & hardware builder for String Theory: Thermal Frontiers.

Generates anatomically accurate, contoured, multi-part rigged GLB instruments
matching real-world luthier scale lengths, equal-tempered fret geometry, curved
fretboards, ergonomic body carves, modular hardware assemblies, and zero-drift
mechanical tuning-peg pivots.

Coordinate convention (Blender Z-up -> Godot glTF Y-up):
  +Z (Blender) -> +Y (Godot Up, toward headstock)
  -Y (Blender) -> +Z (Godot Front, facing player/viewer)
  +X (Blender) -> +X (Godot Right, treble/control side)
  Origin (0, 0, 0) = bottom-center strap-pin edge of body.

Run:
  "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background --python tools/build_guitars_pro.py -- --strat-only
"""

from __future__ import annotations

import math
import sys
from pathlib import Path
import bpy
import bmesh
from mathutils import Euler, Matrix, Vector
from mathutils.geometry import delaunay_2d_cdt

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "godot_project" / "assets" / "models"
OUT_DIR.mkdir(parents=True, exist_ok=True)


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(
    name: str,
    rgba: tuple[float, float, float, float],
    roughness: float = 0.45,
    metallic: float = 0.0,
) -> bpy.types.Material:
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


def set_smooth(obj: bpy.types.Object) -> None:
    for p in obj.data.polygons:
        p.use_smooth = True


def catmull_rom_closed(ctrl: list[tuple[float, float]], subdiv: int = 8) -> list[tuple[float, float]]:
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


def ensure_empty(name: str, loc: tuple[float, float, float], rot: tuple[float, float, float] = (0.0, 0.0, 0.0), parent: bpy.types.Object | None = None) -> bpy.types.Object:
    emp = bpy.data.objects.new(name, None)
    emp.empty_display_type = "PLAIN_AXES"
    emp.empty_display_size = 0.025
    bpy.context.collection.objects.link(emp)
    if parent is not None:
        emp.parent = parent
    emp.location = loc
    emp.rotation_euler = rot
    return emp


def parent_keep_local(child: bpy.types.Object, parent: bpy.types.Object) -> None:
    child.parent = parent
    child.matrix_parent_inverse.identity()


def add_box(
    name: str,
    size: tuple[float, float, float],
    loc: tuple[float, float, float],
    mat: bpy.types.Material,
    rot: tuple[float, float, float] = (0.0, 0.0, 0.0),
    bevel: float = 0.0,
    bevel_segs: int = 2,
    parent: bpy.types.Object | None = None,
) -> bpy.types.Object:
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    if bevel > 0.0:
        bmesh.ops.bevel(
            bm,
            geom=list(bm.edges),
            offset=bevel,
            segments=bevel_segs,
            profile=0.5,
            affect="EDGES",
            clamp_overlap=True,
        )
    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = loc
    obj.rotation_euler = rot
    set_smooth(obj)
    assign_mat(obj, mat)
    try:
        wn = obj.modifiers.new("WN", "WEIGHTED_NORMAL")
        wn.keep_sharp = False
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier="WN")
    except Exception:
        pass
    if parent is not None:
        parent_keep_local(obj, parent)
    return obj


def add_cyl(
    name: str,
    radius: float,
    depth: float,
    loc: tuple[float, float, float],
    mat: bpy.types.Material,
    rot: tuple[float, float, float] = (0.0, 0.0, 0.0),
    segs: int = 16,
    bevel_caps: float = 0.0,
    parent: bpy.types.Object | None = None,
    r_top: float | None = None,
) -> bpy.types.Object:
    bm = bmesh.new()
    bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=segs,
        radius1=radius,
        radius2=radius if r_top is None else r_top,
        depth=depth,
    )
    if bevel_caps > 0.0:
        cap_edges = [e for e in bm.edges if len(e.link_faces) == 2 and abs(e.link_faces[0].normal.dot(e.link_faces[1].normal)) < 0.35]
        if cap_edges:
            bmesh.ops.bevel(
                bm,
                geom=cap_edges,
                offset=bevel_caps,
                segments=2,
                profile=0.5,
                affect="EDGES",
                clamp_overlap=True,
            )
    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = loc
    obj.rotation_euler = rot
    set_smooth(obj)
    assign_mat(obj, mat)
    try:
        wn = obj.modifiers.new("WN", "WEIGHTED_NORMAL")
        wn.keep_sharp = False
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier="WN")
    except Exception:
        pass
    if parent is not None:
        parent_keep_local(obj, parent)
    return obj


def add_segment(
    name: str,
    p0: tuple[float, float, float],
    p1: tuple[float, float, float],
    radius: float,
    mat: bpy.types.Material,
    segs: int = 10,
    parent: bpy.types.Object | None = None,
) -> bpy.types.Object:
    v0 = Vector(p0)
    v1 = Vector(p1)
    seg = v1 - v0
    mid = 0.5 * (v0 + v1)
    quat = Vector((0.0, 0.0, 1.0)).rotation_difference(seg.normalized())
    return add_cyl(name, radius, seg.length, (mid.x, mid.y, mid.z), mat, rot=quat.to_euler(), segs=segs, parent=parent)


def _compute_inward_scale_points(pts: list[tuple[float, float]], inset: float) -> list[tuple[float, float]]:
    """Compute smooth normal-inset 2D curve without pinching sharp corners."""
    n = len(pts)
    out: list[tuple[float, float]] = []
    # Determine polygon area sign (ensure CCW in X-Z so outward normal is right-hand)
    area = 0.0
    for i in range(n):
        x0, z0 = pts[i]
        x1, z1 = pts[(i + 1) % n]
        area += x0 * z1 - x1 * z0
    sign = 1.0 if area >= 0.0 else -1.0

    for i in range(n):
        pm = Vector(pts[(i - 1) % n])
        pc = Vector(pts[i])
        pp = Vector(pts[(i + 1) % n])
        e0 = (pc - pm)
        e1 = (pp - pc)
        if e0.length > 1e-6:
            e0.normalize()
        if e1.length > 1e-6:
            e1.normalize()
        n0 = Vector((e0.y * sign, -e0.x * sign))
        n1 = Vector((e1.y * sign, -e1.x * sign))
        avg_n = n0 + n1
        if avg_n.length < 1e-5:
            avg_n = n0
        else:
            avg_n.normalize()
        # Prevent excessive miter spikes in concave cutaways
        cos_h = max(0.45, n0.dot(avg_n))
        step = min(inset * 1.45, inset / cos_h)
        p_in = pc - avg_n * step
        out.append((p_in.x, p_in.y))
    return out


def build_contoured_body(
    name: str,
    pts_xz: list[tuple[float, float]],
    thickness: float,
    front_mat: bpy.types.Material,
    back_mat: bpy.types.Material | None = None,
    edge_radius: float = 0.0065,
    forearm_cut: bool = False,
    tummy_cut: bool = False,
    arch_dome: float = 0.0,
) -> bpy.types.Object:
    """Build a multi-ring rounded-edge electric guitar body with clean UVs & comfort cuts."""
    n = len(pts_xz)
    half_t = thickness * 0.5
    # 5 profile rings from back (+Y) to front (-Y): smooth vintage edge roundover
    profile = [
        (0.0, +half_t),
        (edge_radius * 0.45, +half_t - edge_radius * 0.14),
        (edge_radius, +half_t - edge_radius),
        (edge_radius, -half_t + edge_radius),
        (edge_radius * 0.45, -half_t + edge_radius * 0.14),
        (0.0, -half_t),
    ]
    # Note: inset=edge_radius means outermost silhouette is at middle rings! Wait:
    # Outermost X/Z width sits along the equator (indices 2 & 3 -> inset=0), and caps inset inward!
    ring_specs = [
        (edge_radius, +half_t),
        (edge_radius * 0.35, +half_t - edge_radius * 0.25),
        (0.0, +half_t - edge_radius),
        (0.0, -half_t + edge_radius),
        (edge_radius * 0.35, -half_t + edge_radius * 0.25),
        (edge_radius, -half_t),
    ]

    bm = bmesh.new()
    rings: list[list[bmesh.types.BMVert]] = []
    for inset, y_off in ring_specs:
        r_pts = pts_xz if inset <= 1e-6 else _compute_inward_scale_points(pts_xz, inset)
        ring = [bm.verts.new((px, y_off, pz)) for (px, pz) in r_pts]
        rings.append(ring)

    # Loft side roundovers
    for ri in range(len(rings) - 1):
        r0 = rings[ri]
        r1 = rings[ri + 1]
        for i in range(n):
            j = (i + 1) % n
            f = bm.faces.new((r0[i], r0[j], r1[j], r1[i]))
            if back_mat is not None and ri < 2:
                f.material_index = 1

    # Cap back (+Y) & front (-Y) using constrained Delaunay triangulation (CDT) over an interior
    # lattice so non-convex horns/cutaways never fold and carves/arches deform smoothly everywhere.
    poly2d = [(v.co.x, v.co.z) for v in rings[-1]]
    xs_b = [p[0] for p in poly2d]
    zs_b = [p[1] for p in poly2d]
    min_xb, max_xb = min(xs_b), max(xs_b)
    min_zb, max_zb = min(zs_b), max(zs_b)

    def _in_poly_2d(px: float, pz: float) -> bool:
        inside = False
        m_p = len(poly2d)
        j_p = m_p - 1
        for i_p in range(m_p):
            xi, zi = poly2d[i_p]
            xj, zj = poly2d[j_p]
            if ((zi > pz) != (zj > pz)) and (px < (xj - xi) * (pz - zi) / ((zj - zi) + 1e-12) + xi):
                inside = not inside
            j_p = i_p
        return inside

    def _min_edge_dist(px: float, pz: float) -> float:
        best_d2 = 1e9
        m_p = len(poly2d)
        for i_p in range(m_p):
            x0, z0 = poly2d[i_p]
            x1, z1 = poly2d[(i_p + 1) % m_p]
            dx, dz = x1 - x0, z1 - z0
            l2 = dx * dx + dz * dz
            t = 0.0 if l2 < 1e-12 else max(0.0, min(1.0, ((px - x0) * dx + (pz - z0) * dz) / l2))
            qx, qz = x0 + t * dx, z0 + t * dz
            d2 = (px - qx) ** 2 + (pz - qz) ** 2
            if d2 < best_d2:
                best_d2 = d2
        return math.sqrt(best_d2)

    step = 0.021
    interior_2d: list[tuple[float, float]] = []
    row_i = 0
    gz = min_zb + step * 0.7
    while gz <= max_zb - step * 0.7:
        x_off = (step * 0.5) if (row_i % 2 == 1) else 0.0
        gx = min_xb + step * 0.7 + x_off
        while gx <= max_xb - step * 0.7:
            if _in_poly_2d(gx, gz) and _min_edge_dist(gx, gz) >= 0.0115:
                interior_2d.append((gx, gz))
            gx += step
        gz += step * 0.88
        row_i += 1

    # Compute CDT on unit boundary inset matching rings[0] / rings[-1]
    for cap_idx, y_cap, base_ring, is_back in [
        (0, +half_t, rings[0], True),
        (1, -half_t, rings[-1], False),
    ]:
        b2d = [Vector((v.co.x, v.co.z)) for v in base_ring]
        all_pts = b2d + [Vector(p) for p in interior_2d if _min_edge_dist(p[0], p[1]) >= edge_radius + 0.008]
        b_edges = [(i, (i + 1) % n) for i in range(n)]
        cdt_verts, _cdt_edges, cdt_faces, orig_v, _orig_e, _orig_f = delaunay_2d_cdt(all_pts, b_edges, [], 3, 1e-5)

        bm_map: dict[int, bmesh.types.BMVert] = {}
        for vi, pt2 in enumerate(cdt_verts):
            ov = orig_v[vi] if vi < len(orig_v) else []
            if ov and ov[0] < n:
                bm_map[vi] = base_ring[ov[0]]
            else:
                bm_map[vi] = bm.verts.new((pt2.x, y_cap, pt2.y))

        for tri in cdt_faces:
            if len(tri) < 3:
                continue
            vs = [bm_map[idx] for idx in tri]
            if len(set(vs)) < 3:
                continue
            # Orient triangle normal to +Y (back) or -Y (front)
            v0, v1, v2 = vs[0].co, vs[1].co, vs[2].co
            cross_y = (v1 - v0).cross(v2 - v0).y
            if (is_back and cross_y < 0.0) or ((not is_back) and cross_y > 0.0):
                vs = [vs[0], vs[2], vs[1]]
            try:
                fc = bm.faces.new(vs)
                if is_back and back_mat is not None:
                    fc.material_index = 1
            except ValueError:
                pass

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    # Apply anatomical right-handed Strat comfort carves:
    # - Front forearm bevel on bass lower bout (x < -0.02, z in 0.04..0.24, y < 0)
    # - Back tummy/ribcage cut on bass upper waist/bout (x < 0.04, z in 0.14..0.38, y > 0)
    for v in bm.verts:
        x, y, z = v.co.x, v.co.y, v.co.z
        if forearm_cut and y < -0.004 and x < -0.035 and z < 0.235:
            tx = min(1.0, max(0.0, (-0.035 - x) / 0.120))
            tz = math.sin(min(1.0, max(0.0, (z - 0.025) / 0.210)) * math.pi)
            carve = (tx ** 1.35) * (0.35 + 0.65 * tz) * 0.0115
            v.co.y = min(half_t - 0.006, y + carve)
        if tummy_cut and y > 0.004 and x < 0.045 and 0.135 < z < 0.395:
            tz = math.sin(((z - 0.135) / 0.260) * math.pi)
            tx = min(1.0, max(0.0, (0.045 - x) / 0.145))
            carve = (tx ** 1.15) * (tz ** 0.9) * 0.0145
            v.co.y = max(-half_t + 0.008, y - carve)
        if arch_dome > 0.0 and y < -half_t * 0.3:
            r = math.hypot(x / 0.165, (z - 0.20) / 0.22)
            dome = max(0.0, 1.0 - r * r)
            v.co.y -= arch_dome * (dome ** 1.25)

    # Smooth interior cap vertices AFTER carves so comfort transitions & domes flow like glass without creases
    if forearm_cut or tummy_cut or arch_dome > 0.0:
        interior_cap_verts = [
            v for v in bm.verts
            if all(abs(f.normal.y) > 0.55 for f in v.link_faces)
        ]
        for _pass in range(4):
            for v in interior_cap_verts:
                nbrs = [e.other_vert(v).co.y for e in v.link_edges]
                if nbrs:
                    v.co.y = 0.42 * v.co.y + 0.58 * (sum(nbrs) / len(nbrs))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    # Clean planar UVs mapped directly to body footprint so wood grain runs along +Z
    xs = [v.co.x for v in bm.verts]
    zs = [v.co.z for v in bm.verts]
    min_x, max_x = min(xs), max(xs)
    min_z, max_z = min(zs), max(zs)
    span_x = max(0.01, max_x - min_x)
    span_z = max(0.01, max_z - min_z)
    uv_layer = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        for loop in f.loops:
            vx = loop.vert.co.x
            vz = loop.vert.co.z
            vy = loop.vert.co.y
            # Map front/back directly to teardrop UV; rim wraps smoothly around edge
            if abs(f.normal.y) > 0.45:
                u = (vx - min_x) / span_x
                v_uv = (vz - min_z) / span_z
            else:
                u = (vx - min_x) / span_x
                v_uv = (vz - min_z) / span_z + vy * 0.35
            loop[uv_layer].uv = (u, v_uv)

    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    set_smooth(obj)
    obj.data.materials.append(front_mat)
    if back_mat is not None:
        obj.data.materials.append(back_mat)
    return obj


def build_extruded_xz(
    name: str,
    pts_xz: list[tuple[float, float]],
    thickness_y: float,
    mat: bpy.types.Material,
    y_center: float = 0.0,
    bevel: float = 0.001,
    parent: bpy.types.Object | None = None,
) -> bpy.types.Object:
    mesh = bpy.data.meshes.new(name + "_Mesh")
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
        bm.faces.new((v_front[i], v_back[i], v_back[j], v_front[j]))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    uv_layer = bm.loops.layers.uv.new("UVMap")
    xs = [p[0] for p in pts_xz]
    zs = [p[1] for p in pts_xz]
    mx, sx = min(xs), max(0.01, max(xs) - min(xs))
    mz, sz = min(zs), max(0.01, max(zs) - min(zs))
    for f in bm.faces:
        for loop in f.loops:
            loop[uv_layer].uv = ((loop.vert.co.x - mx) / sx, (loop.vert.co.z - mz) / sz)
    bm.to_mesh(mesh)
    bm.free()

    if bevel > 0.0:
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        mod = obj.modifiers.new(name="Bevel", type="BEVEL")
        mod.width = bevel
        mod.segments = 2
        mod.limit_method = "ANGLE"
        bpy.ops.object.modifier_apply(modifier=mod.name)
        obj.select_set(False)

    set_smooth(obj)
    assign_mat(obj, mat)
    try:
        wn = obj.modifiers.new("WN", "WEIGHTED_NORMAL")
        wn.keep_sharp = False
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier="WN")
    except Exception:
        pass
    if parent is not None:
        parent_keep_local(obj, parent)
    return obj


def build_c_profile_neck(
    name: str,
    z_heel: float,
    z_nut: float,
    y_plane: float,
    w_nut: float,
    w_heel: float,
    neck_mat: bpy.types.Material,
    skunk_mat: bpy.types.Material | None = None,
) -> bpy.types.Object:
    """Build a realistic tapered C-profile sculpted guitar neck from pocket heel to nut."""
    bm = bmesh.new()
    stations = 14
    arc_segs = 11  # across rounded C-back from bass (-X) to treble (+X)
    rings: list[list[bmesh.types.BMVert]] = []

    for s in range(stations + 1):
        u = s / stations  # 0 at heel (z_heel), 1 at nut (z_nut)
        z = z_heel + u * (z_nut - z_heel)
        hw = 0.5 * (w_heel + u * (w_nut - w_heel))
        # Neck depth behind fretboard plane: thicker at body heel joint, tapering smoothly C-shape toward nut
        depth = 0.0175 * (1.0 - 0.14 * u) if z > z_heel + 0.055 else 0.0185
        if z <= z_heel + 0.052:
            # Heel tongue flares cleanly into pocket block
            depth = 0.0195

        ring: list[bmesh.types.BMVert] = []
        # Flat front lip edge from +hw to -hw at y_plane, then rounded C-arc on back (+Y)
        ring.append(bm.verts.new((-hw, y_plane, z)))
        for k in range(1, arc_segs):
            t = k / arc_segs  # 0 -> 1 across -X to +X
            theta = math.pi * t
            px = -math.cos(theta) * hw
            py = y_plane + math.sin(theta) * depth
            ring.append(bm.verts.new((px, py, z)))
        ring.append(bm.verts.new((+hw, y_plane, z)))
        rings.append(ring)

    m = len(rings[0])
    for s in range(stations):
        r0 = rings[s]
        r1 = rings[s + 1]
        for k in range(m):
            nk = (k + 1) % m
            bm.faces.new((r0[k], r0[nk], r1[nk], r1[k]))

    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    uv_layer = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        for loop in f.loops:
            loop[uv_layer].uv = (
                (loop.vert.co.x / w_heel) + 0.5,
                (loop.vert.co.z - z_heel) / max(0.05, z_nut - z_heel),
            )

    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    set_smooth(obj)
    assign_mat(obj, neck_mat)

    if skunk_mat is not None:
        # Subtle walnut skunk-stripe running down centerline of neck back
        mid_z = 0.5 * (z_heel + 0.06 + z_nut - 0.01)
        sk_len = (z_nut - 0.01) - (z_heel + 0.06)
        add_box("SkunkStripe", (0.0042, 0.0022, sk_len), (0.0, y_plane + 0.0155, mid_z), skunk_mat, bevel=0.0005, parent=obj)

    return obj


def build_cambered_fretboard(
    name: str,
    z_start: float,
    z_nut: float,
    y_bottom: float,
    edge_thick: float,
    w_nut: float,
    w_end: float,
    fb_radius: float,
    fb_mat: bpy.types.Material,
) -> tuple[bpy.types.Object, float]:
    """Build a tapered fretboard with authentic cylindrical top radius curve.

    Returns (fretboard_obj, y_crown_center).
    """
    bm = bmesh.new()
    stations = 16
    x_divs = 8
    rings: list[list[bmesh.types.BMVert]] = []

    for s in range(stations + 1):
        u = s / stations
        z = z_start + u * (z_nut - z_start)
        hw = 0.5 * (w_end + u * (w_nut - w_end))
        ring: list[bmesh.types.BMVert] = []
        # Bottom edge left -> right
        ring.append(bm.verts.new((-hw, y_bottom, z)))
        ring.append(bm.verts.new((+hw, y_bottom, z)))
        # Top cambered arc right -> left
        for k in range(x_divs + 1):
            t = 1.0 - (k / x_divs)
            px = -hw + t * (2.0 * hw)
            sag = fb_radius - math.sqrt(max(1e-6, fb_radius * fb_radius - px * px))
            sag_edge = fb_radius - math.sqrt(max(1e-6, fb_radius * fb_radius - hw * hw))
            py = (y_bottom - edge_thick) - (sag_edge - sag)
            ring.append(bm.verts.new((px, py, z)))
        rings.append(ring)

    m = len(rings[0])
    for s in range(stations):
        r0 = rings[s]
        r1 = rings[s + 1]
        for k in range(m):
            nk = (k + 1) % m
            bm.faces.new((r0[k], r0[nk], r1[nk], r1[k]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    uv_layer = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        for loop in f.loops:
            loop[uv_layer].uv = (
                (loop.vert.co.x / w_end) + 0.5,
                (loop.vert.co.z - z_start) / max(0.05, z_nut - z_start),
            )

    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    set_smooth(obj)
    assign_mat(obj, fb_mat)

    hw_mid = 0.25 * (w_nut + w_end)
    crown_mid = fb_radius - math.sqrt(max(1e-6, fb_radius * fb_radius - hw_mid * hw_mid))
    y_crown = (y_bottom - edge_thick) - crown_mid
    return obj, y_crown


def fb_surface_y(x: float, z: float, z_start: float, z_nut: float, y_bottom: float, edge_thick: float, w_nut: float, w_end: float, fb_radius: float) -> float:
    u = max(0.0, min(1.0, (z - z_start) / max(0.001, z_nut - z_start)))
    hw = 0.5 * (w_end + u * (w_nut - w_end))
    sag = fb_radius - math.sqrt(max(1e-6, fb_radius * fb_radius - x * x))
    sag_edge = fb_radius - math.sqrt(max(1e-6, fb_radius * fb_radius - hw * hw))
    return (y_bottom - edge_thick) - (sag_edge - sag)


def add_curved_fret(
    name: str,
    z_fret: float,
    width: float,
    y_surf_fn,
    fret_mat: bpy.types.Material,
) -> bpy.types.Object:
    """Create a realistic arched fretwire crown sitting flush on the curved fretboard."""
    bm = bmesh.new()
    hw = width * 0.49
    segs = 6
    h = 0.00125
    fw = 0.0019
    rings: list[list[bmesh.types.BMVert]] = []
    for k in range(segs + 1):
        px = -hw + (k / segs) * (2.0 * hw)
        ys = y_surf_fn(px, z_fret)
        # Crown cross-section (base on fretboard, rounded wire peak)
        rings.append([
            bm.verts.new((px, ys + 0.0002, z_fret - fw * 0.5)),
            bm.verts.new((px, ys - h * 0.65, z_fret - fw * 0.35)),
            bm.verts.new((px, ys - h, z_fret)),
            bm.verts.new((px, ys - h * 0.65, z_fret + fw * 0.35)),
            bm.verts.new((px, ys + 0.0002, z_fret + fw * 0.5)),
        ])
    for k in range(segs):
        r0, r1 = rings[k], rings[k + 1]
        for j in range(4):
            bm.faces.new((r0[j], r1[j], r1[j + 1], r0[j + 1]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    set_smooth(obj)
    assign_mat(obj, fret_mat)
    return obj


def _build_modular_bridges(
    bridge_pivot: bpy.types.Object,
    x_saddles: list[float],
    y_saddle_top: float,
    hw_mat: bpy.types.Material,
    black_mat: bpy.types.Material,
    plastic_mat: bpy.types.Material,
    default_kind: str = "trem",
) -> None:
    """Attach interchangeable mechanical bridge assemblies cleanly inside BridgePivot.

    BridgePivot local origin sits at (0, y_surf_surface, bridge_z).
    """
    dy_top = y_saddle_top

    # 1. Floating 2-Point Synchronized Tremolo (Strat / TOD10)
    asm_trem = ensure_empty("BridgeAssembly_Trem", (0.0, 0.0, 0.0), parent=bridge_pivot)
    add_box("Bridge", (0.084, 0.0038, 0.040), (0.0, 0.0018, -0.004), hw_mat, bevel=0.0012, parent=asm_trem)
    for px in (-0.028, 0.028):
        add_cyl(f"TremPost_{px:.3f}", 0.0032, 0.006, (px, 0.001, 0.015), hw_mat, rot=(math.radians(90), 0, 0), segs=12, parent=asm_trem)
    for i, sx in enumerate(x_saddles):
        z_int = -0.002 - (i % 3) * 0.0016 - (0.0025 if i < 2 else 0.0)
        add_box(f"TremSaddle_{i}", (0.0094, 0.0052, 0.016), (sx, dy_top + 0.0028, z_int), hw_mat, bevel=0.0010, parent=asm_trem)
        add_cyl(f"TremIntonScrew_{i}", 0.0014, 0.006, (sx, dy_top + 0.0028, z_int - 0.014), hw_mat, segs=8, parent=asm_trem)
    # Bent Chrome Tremolo Arm + white tip
    add_cyl("TremCollar", 0.0036, 0.005, (0.036, -0.001, 0.002), hw_mat, rot=(math.radians(90), 0, 0), segs=12, parent=asm_trem)
    add_segment("TremArm_Lower", (0.036, -0.003, 0.002), (0.048, -0.028, -0.020), 0.0023, hw_mat, parent=asm_trem)
    add_segment("TremArm_Upper", (0.048, -0.028, -0.020), (0.056, -0.026, -0.105), 0.0023, hw_mat, parent=asm_trem)
    add_cyl("TremArmTip", 0.0042, 0.024, (0.057, -0.0255, -0.114), plastic_mat, rot=(math.radians(-4), math.radians(5), 0), bevel_caps=0.0015, segs=12, parent=asm_trem)

    # 2. Floating Floyd Rose Double-Locking Tremolo + Rotating FinePivot_0..5
    asm_floyd = ensure_empty("BridgeAssembly_Floyd", (0.0, 0.0, 0.0), parent=bridge_pivot)
    add_box("FloydPlate", (0.092, 0.0042, 0.054), (0.0, 0.0018, -0.014), black_mat, bevel=0.0012, parent=asm_floyd)
    add_box("FloydTailHousing", (0.074, 0.0080, 0.020), (0.0, -0.0015, -0.034), black_mat, bevel=0.0015, parent=asm_floyd)
    for i, sx in enumerate(x_saddles):
        add_box(f"FloydSaddle_{i}", (0.0092, 0.0055, 0.018), (sx, dy_top + 0.0026, -0.002), hw_mat, bevel=0.0009, parent=asm_floyd)
        add_box(f"FloydLockScrew_{i}", (0.0045, 0.0045, 0.020), (sx, dy_top + 0.0020, -0.019), black_mat, bevel=0.0005, parent=asm_floyd)
        # Mechanical rotating FinePivot_i thumbscrew (Godot rotates around local BACK = Z)
        fp = ensure_empty(f"FinePivot_{i}", (sx, -0.0068, -0.034), parent=asm_floyd)
        add_cyl(f"FineThumb_{i}", 0.0046, 0.0055, (0.0, 0.0, 0.0), hw_mat, rot=(math.radians(90), 0, 0), bevel_caps=0.0008, segs=14, parent=fp)
        add_box(f"FineSlot_{i}", (0.0060, 0.0015, 0.0016), (0.0, -0.0028, 0.0), black_mat, parent=fp)
    add_segment("FloydArm_A", (0.039, -0.003, 0.001), (0.050, -0.028, -0.022), 0.0024, black_mat, parent=asm_floyd)
    add_segment("FloydArm_B", (0.050, -0.028, -0.022), (0.058, -0.025, -0.105), 0.0024, black_mat, parent=asm_floyd)

    # 3. Fixed 6-Saddle Hardtail
    asm_hard = ensure_empty("BridgeAssembly_Hardtail", (0.0, 0.0, 0.0), parent=bridge_pivot)
    add_box("HardtailPlate", (0.078, 0.0042, 0.038), (0.0, 0.0018, -0.006), hw_mat, bevel=0.0012, parent=asm_hard)
    for i, sx in enumerate(x_saddles):
        add_box(f"HardSaddle_{i}", (0.0094, 0.0055, 0.015), (sx, dy_top + 0.0026, -0.002 - (i % 2) * 0.0018), hw_mat, bevel=0.0010, parent=asm_hard)

    # 4. Tune-O-Matic + Stopbar Tailpiece
    asm_tom = ensure_empty("BridgeAssembly_TOM", (0.0, 0.0, 0.0), parent=bridge_pivot)
    add_box("TOMBody", (0.084, 0.0072, 0.013), (0.0, dy_top + 0.0042, 0.0), hw_mat, bevel=0.0015, parent=asm_tom)
    add_box("Stopbar", (0.086, 0.0085, 0.013), (0.0, dy_top + 0.0045, -0.042), hw_mat, bevel=0.0022, parent=asm_tom)
    for px in (-0.036, 0.036):
        add_cyl(f"TOMPost_{px:.3f}", 0.0042, 0.006, (px, 0.001, 0.0), hw_mat, rot=(math.radians(90), 0, 0), segs=12, parent=asm_tom)
        add_cyl(f"StopPost_{px:.3f}", 0.0052, 0.006, (px, 0.001, -0.042), hw_mat, rot=(math.radians(90), 0, 0), segs=12, parent=asm_tom)
    for i, sx in enumerate(x_saddles):
        add_box(f"TOMSaddle_{i}", (0.0052, 0.0036, 0.0075), (sx, dy_top + 0.0015, 0.0), hw_mat, bevel=0.0006, parent=asm_tom)

    # 5. Evertune Constant-Tension Spring Bridge
    asm_ever = ensure_empty("BridgeAssembly_Evertune", (0.0, 0.0, 0.0), parent=bridge_pivot)
    add_box("EvertuneChassis", (0.088, 0.0046, 0.056), (0.0, 0.0016, -0.015), black_mat, bevel=0.0015, parent=asm_ever)
    for i, sx in enumerate(x_saddles):
        add_box(f"EverChannel_{i}", (0.0085, 0.0060, 0.044), (sx, dy_top + 0.0028, -0.014), hw_mat, bevel=0.0008, parent=asm_ever)
        add_cyl(f"EverKeySlot_{i}", 0.0022, 0.003, (sx, -0.0028, -0.022), black_mat, rot=(math.radians(90), 0, 0), segs=10, parent=asm_ever)

    # Export all BridgeAssembly_* visible in Blender so glTF selection preserves parent hierarchy;
    # GuitarCatalog.apply_visual_spec() toggles .visible cleanly per guitar spec in Godot!
    for nm, asm in [
        ("trem", asm_trem),
        ("floyd", asm_floyd),
        ("hardtail", asm_hard),
        ("tom", asm_tom),
        ("evertune", asm_ever),
    ]:
        asm.hide_viewport = False
        asm.hide_render = False


def _build_modular_nuts(
    nut_z: float,
    y_fb_edge: float,
    w_nut: float,
    bone_mat: bpy.types.Material,
    hw_mat: bpy.types.Material,
    black_mat: bpy.types.Material,
    default_kind: str = "open_nut",
) -> None:
    """Attach interchangeable Slotted Bone Nut, LSR Roller Nut, and Floyd Locking Nut + NutClamps."""
    nut_root = ensure_empty("NutRoot", (0.0, y_fb_edge - 0.001, nut_z))

    # 1. Open Slotted Bone Nut
    asm_open = ensure_empty("NutAssembly_Open", (0.0, 0.0, 0.0), parent=nut_root)
    add_box("Nut", (w_nut + 0.0006, 0.0046, 0.0042), (0.0, -0.0014, 0.0), bone_mat, bevel=0.0008, parent=asm_open)

    # 2. LSR Roller Nut (brushed metal trough + 6 twin ball bearings)
    asm_roller = ensure_empty("NutAssembly_Roller", (0.0, 0.0, 0.0), parent=nut_root)
    add_box("RollerNutBase", (w_nut + 0.001, 0.0048, 0.0072), (0.0, -0.0016, 0.0015), hw_mat, bevel=0.0007, parent=asm_roller)
    for i in range(6):
        rx = -0.0175 + i * 0.0070
        for side_r in (-0.0014, 0.0014):
            add_cyl(f"RollerBall_{i}_{side_r:.4f}", 0.0013, 0.0022, (rx + side_r, -0.0038, 0.0), hw_mat, rot=(math.radians(90), 0, 0), segs=8, parent=asm_roller)

    # 3. Floyd Rose Locking Nut + Removable NutClamps
    asm_lock = ensure_empty("NutAssembly_Locking", (0.0, 0.0, 0.0), parent=nut_root)
    add_box("LockNutShelf", (w_nut + 0.001, 0.0046, 0.0145), (0.0, -0.0014, 0.0045), black_mat, bevel=0.0008, parent=asm_lock)
    clamps = ensure_empty("NutClamps", (0.0, 0.0, 0.0), parent=asm_lock)
    for ci, cx in enumerate((-0.014, 0.0, 0.014)):
        add_box(f"NutClampPad_{ci}", (0.0124, 0.0028, 0.0110), (cx, -0.0046, 0.0045), black_mat, bevel=0.0006, parent=clamps)
        add_cyl(f"NutClampBolt_{ci}", 0.0020, 0.0024, (cx, -0.0062, 0.0045), hw_mat, rot=(math.radians(90), 0, 0), segs=10, parent=clamps)

    for nm, asm in [("open_nut", asm_open), ("roller_nut", asm_roller), ("locking_nut", asm_lock)]:
        asm.hide_viewport = False
        asm.hide_render = False


def _build_modular_strat_pickups(
    y_pg_top: float,
    bridge_z: float,
    cream_mat: bpy.types.Material,
    hw_mat: bpy.types.Material,
    black_mat: bpy.types.Material,
    default_pk: str = "sss",
) -> None:
    """Build flush SSS, HSS, and HH pickup sets mounted directly on the Strat pickguard plane."""
    # Single coil pickups share exact staggered Strat geometry
    def _single(parent_obj: bpy.types.Object, idx: int, dz: float, mat_cov: bpy.types.Material, slant_deg: float = 0.0) -> None:
        pz = bridge_z + dz
        ang = math.radians(slant_deg)
        pgrp = ensure_empty(f"PickupGroup_{idx}", (0.0, y_pg_top - 0.0032, pz), rot=(0.0, ang, 0.0), parent=parent_obj)
        add_box(f"Pickup_{idx}", (0.070, 0.0072, 0.0175), (0.0, 0.0, 0.0), mat_cov, bevel=0.0022, parent=pgrp)
        # Mounting ears + height screws on pickguard left/right
        for sx in (-0.039, 0.039):
            add_cyl(f"PKMount_{idx}_{sx:.3f}", 0.0015, 0.0018, (sx, 0.0022, 0.0), hw_mat, rot=(math.radians(90), 0, 0), segs=8, parent=pgrp)
        for pi in range(6):
            px = -0.025 + pi * 0.010
            # Vintage staggered Alnico pole heights
            pole_h = 0.0030 if pi in (2, 3) else 0.0022
            add_cyl(f"Pole_{idx}_{pi}", 0.0023, pole_h, (px, -0.0038, 0.0), hw_mat, rot=(math.radians(90), 0, 0), segs=12, parent=pgrp)

    def _humbucker(parent_obj: bpy.types.Object, idx: int, dz: float, covered: bool) -> None:
        pz = bridge_z + dz
        pgrp = ensure_empty(f"PickupGroup_{idx}", (0.0, y_pg_top - 0.0042, pz), parent=parent_obj)
        add_box(f"PickupRing_{idx}", (0.084, 0.0036, 0.043), (0.0, 0.0024, 0.0), black_mat, bevel=0.0010, parent=pgrp)
        if covered:
            add_box(f"Pickup_{idx}", (0.070, 0.0092, 0.035), (0.0, -0.0012, 0.0), hw_mat, bevel=0.0022, parent=pgrp)
            for pi in range(6):
                px = -0.025 + pi * 0.010
                add_cyl(f"Pole_{idx}_{pi}", 0.0018, 0.0020, (px, -0.0056, -0.008), hw_mat, rot=(math.radians(90), 0, 0), segs=10, parent=pgrp)
        else:
            add_box(f"Pickup_{idx}", (0.070, 0.0088, 0.035), (0.0, -0.0010, 0.0), black_mat, bevel=0.0016, parent=pgrp)
            for bz in (-0.0085, 0.0085):
                for pi in range(6):
                    px = -0.025 + pi * 0.010
                    add_cyl(f"Pole_{idx}_{bz:.3f}_{pi}", 0.0019, 0.0022, (px, -0.0052, bz), hw_mat, rot=(math.radians(90), 0, 0), segs=10, parent=pgrp)

    asm_sss = ensure_empty("Pickups_SSS", (0.0, 0.0, 0.0))
    _single(asm_sss, 0, 0.048, cream_mat, slant_deg=-9.5)
    _single(asm_sss, 1, 0.114, cream_mat, slant_deg=0.0)
    _single(asm_sss, 2, 0.180, cream_mat, slant_deg=0.0)

    asm_hss = ensure_empty("Pickups_HSS", (0.0, 0.0, 0.0))
    _humbucker(asm_hss, 0, 0.048, covered=False)
    _single(asm_hss, 1, 0.118, cream_mat, slant_deg=0.0)
    _single(asm_hss, 2, 0.180, cream_mat, slant_deg=0.0)

    asm_hh_cov = ensure_empty("Pickups_HH_Covered", (0.0, 0.0, 0.0))
    _humbucker(asm_hh_cov, 0, 0.052, covered=True)
    _humbucker(asm_hh_cov, 2, 0.168, covered=True)

    asm_hh_act = ensure_empty("Pickups_HH_Active", (0.0, 0.0, 0.0))
    _humbucker(asm_hh_act, 0, 0.052, covered=False)
    _humbucker(asm_hh_act, 2, 0.168, covered=False)

    for nm, asm in [
        ("sss", asm_sss),
        ("hss", asm_hss),
        ("hh_covered", asm_hh_cov),
        ("hh_active", asm_hh_act),
    ]:
        asm.hide_viewport = False
        asm.hide_render = False


def add_standardized_markers(
    scale_len: float,
    bridge_z: float,
    y_front: float,
    strap_front_pos: tuple[float, float, float],
    strap_back_pos: tuple[float, float, float],
) -> None:
    """Create standardized Marker3D attachment anchors on every guitar rig."""
    z_fret5 = bridge_z + scale_len * (2.0 ** (-5.0 / 12.0))
    # Left fretting hand sits behind neck around fret 5, palm facing neck back (+Y -> -Z Godot)
    ensure_empty("Attach_LeftHand", (-0.012, y_front + 0.022, z_fret5))
    # Right picking hand hovers cleanly over the bridge/middle pickup strings
    ensure_empty("Attach_RightHand", (0.018, y_front - 0.036, bridge_z + 0.068))
    ensure_empty("Attach_StrapFront", strap_front_pos)
    ensure_empty("Attach_StrapBack", strap_back_pos)
    ensure_empty("Attach_PlayOrigin", (0.0, y_front + 0.022, bridge_z + 0.095))
    ensure_empty("Attach_CarryOrigin", (0.0, y_front + 0.015, bridge_z + 0.18))
    ensure_empty("Attach_InspectOrigin", (0.0, 0.0, 0.50 * (bridge_z + scale_len + 0.14)))
    ensure_empty("Attach_StandContact", (0.0, 0.0, 0.0))
    ensure_empty("Attach_BenchContact", (0.0, 0.022, 0.44))
    ensure_empty("Attach_CaseContact", (0.0, 0.0, 0.0))


def _load_cc0_strat_body(front_mat: bpy.types.Material, back_mat: bpy.types.Material) -> bpy.types.Object | None:
    """Load & calibrate sculpted CC0 S-style body from hh_guitar_stand_cc0.blend."""
    blend_p = ROOT / "tools" / "vendor" / "blenderkit_cc0" / "hh_guitar_stand_cc0.blend"
    if not blend_p.is_file():
        return None
    with bpy.data.libraries.load(str(blend_p), link=False) as (data_from, data_to):
        if "Body" not in data_from.objects:
            return None
        data_to.objects = ["Body"]
    body = data_to.objects[0]
    bpy.context.collection.objects.link(body)
    body.name = "Body"
    body.parent = None
    body.location = (0.0, 0.0, 0.0)
    body.rotation_mode = "XYZ"
    body.rotation_euler = (math.radians(90.0), 0.0, 0.0)
    body.scale = (1.0, 1.0, 1.0)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # Light clean decimation preserving sculptural forearm/tummy cuts (~10.5K smooth tris)
    if len(body.data.polygons) > 12000:
        mod = body.modifiers.new("Dec", "DECIMATE")
        mod.ratio = 10500.0 / float(len(body.data.polygons))
        bpy.ops.object.modifier_apply(modifier="Dec")

    xs = [v.co.x for v in body.data.vertices]
    ys = [v.co.y for v in body.data.vertices]
    zs = [v.co.z for v in body.data.vertices]
    min_x, max_x = min(xs), max(xs)
    min_y, max_y = min(ys), max(ys)
    min_z, max_z = min(zs), max(zs)
    sx = 0.324 / max(0.01, max_x - min_x)
    sy = 0.0445 / max(0.005, max_y - min_y)
    sz = 0.456 / max(0.01, max_z - min_z)
    cx_b = 0.5 * (min_x + max_x)
    cy_b = 0.5 * (min_y + max_y)
    # Transform vertices so bottom is z=0, neck pocket centered at x=0 (+0.0047 bias), front/back at +-0.02225
    bm = bmesh.new()
    bm.from_mesh(body.data)
    for v in bm.verts:
        nx = (v.co.x - cx_b) * sx + 0.0047
        ny = (v.co.y - cy_b) * sy
        nz = (v.co.z - min_z) * sz
        v.co = Vector((nx, ny, nz))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    # Clean planar UVs mapped to body footprint so bursts & wood grain align along +Z
    xs2 = [v.co.x for v in bm.verts]
    zs2 = [v.co.z for v in bm.verts]
    mnx, mxx = min(xs2), max(xs2)
    mnz, mxz = min(zs2), max(zs2)
    uv_layer = bm.loops.layers.uv.verify()
    for f in bm.faces:
        f.material_index = 1 if f.normal.y > 0.35 else 0
        for loop in f.loops:
            u = (loop.vert.co.x - mnx) / max(0.01, mxx - mnx)
            v_uv = (loop.vert.co.z - mnz) / max(0.01, mxz - mnz)
            if abs(f.normal.y) <= 0.45:
                v_uv += loop.vert.co.y * 0.35
            loop[uv_layer].uv = (u, v_uv)

    bm.to_mesh(body.data)
    bm.free()
    body.data.materials.clear()
    body.data.materials.append(front_mat)
    body.data.materials.append(back_mat)
    set_smooth(body)
    try:
        wn = body.modifiers.new("WN", "WEIGHTED_NORMAL")
        wn.keep_sharp = False
        bpy.ops.object.modifier_apply(modifier="WN")
    except Exception:
        pass
    return body


def _load_cc0_mayones_body(front_mat: bpy.types.Material, back_mat: bpy.types.Material) -> bpy.types.Object | None:
    """Load & calibrate sculpted CC0 Superstrat body from mayones_superstrat_cc0.blend (7K polys)."""
    blend_p = ROOT / "tools" / "vendor" / "blenderkit_cc0" / "mayones_superstrat_cc0.blend"
    if not blend_p.is_file():
        return None
    with bpy.data.libraries.load(str(blend_p), link=False) as (data_from, data_to):
        if "Mayones Body" not in data_from.objects:
            return None
        data_to.objects = ["Mayones Body"]
    body = data_to.objects[0]
    bpy.context.collection.objects.link(body)
    body.name = "Body"
    body.parent = None
    body.location = (0.0, 0.0, 0.0)
    body.rotation_mode = "XYZ"
    body.rotation_euler = (math.radians(90.0), 0.0, 0.0)
    body.scale = (1.0, 1.0, 1.0)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    xs = [v.co.x for v in body.data.vertices]
    ys = [v.co.y for v in body.data.vertices]
    zs = [v.co.z for v in body.data.vertices]
    min_x, max_x = min(xs), max(xs)
    min_y, max_y = min(ys), max(ys)
    min_z, max_z = min(zs), max(zs)
    sx = 0.320 / max(0.01, max_x - min_x)
    sy = 0.0415 / max(0.005, max_y - min_y)
    sz = 0.476 / max(0.01, max_z - min_z)
    cx_b = 0.5 * (min_x + max_x)
    cy_b = 0.5 * (min_y + max_y)
    bm = bmesh.new()
    bm.from_mesh(body.data)
    for v in bm.verts:
        v.co = Vector(((v.co.x - cx_b) * sx, (v.co.y - cy_b) * sy, (v.co.z - min_z) * sz))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    xs2 = [v.co.x for v in bm.verts]
    zs2 = [v.co.z for v in bm.verts]
    mnx, mxx = min(xs2), max(xs2)
    mnz, mxz = min(zs2), max(zs2)
    uv_layer = bm.loops.layers.uv.verify()
    for f in bm.faces:
        f.material_index = 1 if f.normal.y > 0.35 else 0
        for loop in f.loops:
            u = (loop.vert.co.x - mnx) / max(0.01, mxx - mnx)
            v_uv = (loop.vert.co.z - mnz) / max(0.01, mxz - mnz)
            if abs(f.normal.y) <= 0.45:
                v_uv += loop.vert.co.y * 0.35
            loop[uv_layer].uv = (u, v_uv)
    bm.to_mesh(body.data)
    bm.free()
    body.data.materials.clear()
    body.data.materials.append(front_mat)
    body.data.materials.append(back_mat)
    set_smooth(body)
    return body


def add_curved_headstock_scoop(
    name: str,
    nut_z: float,
    y_fb_top: float,
    y_hs_front: float,
    w_nut: float,
    neck_mat: bpy.types.Material,
) -> bpy.types.Object:
    """Build the iconic smooth Fender curved scoop ramp dropping from nut down to headstock face."""
    bm = bmesh.new()
    steps_z = 12
    segs_x = 12
    z0 = nut_z + 0.001
    z1 = nut_z + 0.025
    y_back = y_fb_top + 0.0215
    rings: list[list[bmesh.types.BMVert]] = []
    for sz in range(steps_z + 1):
        u = sz / steps_z
        z = z0 + u * (z1 - z0)
        # Smooth S-curve fillet drop on front, gentle convex taper on rear
        t_drop = u * u * (3.0 - 2.0 * u)
        y_top = y_fb_top + 0.001 + t_drop * ((y_hs_front + 0.0002) - (y_fb_top + 0.001))
        y_bot = y_back - t_drop * (y_back - (y_hs_front + 0.0150))
        hw = 0.5 * (w_nut + u * 0.0028)
        ring: list[bmesh.types.BMVert] = []
        # Top flat across width
        for kx in range(segs_x + 1):
            px = -hw + (kx / segs_x) * (2.0 * hw)
            ring.append(bm.verts.new((px, y_top, z)))
        # Curved back C-arc
        for kx in range(segs_x - 1, 0, -1):
            ang = (kx / segs_x) * math.pi
            px = math.cos(ang) * hw
            py = y_top + math.sin(ang) * (y_bot - y_top)
            ring.append(bm.verts.new((px, py, z)))
        rings.append(ring)

    m = len(rings[0])
    for sz in range(steps_z):
        r0, r1 = rings[sz], rings[sz + 1]
        for k in range(m):
            nk = (k + 1) % m
            bm.faces.new((r0[k], r0[nk], r1[nk], r1[k]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    uv_layer = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        for lp in f.loops:
            lp[uv_layer].uv = (lp.vert.co.x / w_nut + 0.5, (lp.vert.co.z - z0) / 0.024)
    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    set_smooth(obj)
    assign_mat(obj, neck_mat)
    return obj


def add_sculpted_tuner_button(
    name: str,
    loc: tuple[float, float, float],
    mat: bpy.types.Material,
    parent: bpy.types.Object | None = None,
    style: str = "oval",
) -> bpy.types.Object:
    """Create a realistic organic Schaller oval or Gibson keystone/tulip tuning button."""
    bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=10, radius=1.0, location=(0, 0, 0))
    obj = bpy.context.active_object
    obj.name = name
    for v in obj.data.vertices:
        pinch = 1.0 - 0.18 * max(0.0, 1.0 - (v.co.y ** 2 + v.co.z ** 2))
        if style == "keystone":
            # Gibson Kluson keystone tulip flare wider at outer tip (x sign) & notched shoulder
            t_out = max(-1.0, min(1.0, abs(v.co.x)))
            flare = 0.72 + 0.38 * max(0.0, 1.0 - abs(v.co.z) * 0.65)
            v.co.x *= 0.0024 * pinch
            v.co.y *= 0.0066 * flare
            v.co.z *= 0.0092
        else:
            v.co.x *= 0.0026 * pinch
            v.co.y *= 0.0062
            v.co.z *= 0.0086
    obj.data.update()
    set_smooth(obj)
    assign_mat(obj, mat)
    if parent is not None:
        obj.parent = parent
    obj.location = loc
    return obj


def add_fluted_strat_knob(
    name: str,
    loc: tuple[float, float, float],
    mat: bpy.types.Material,
) -> bpy.types.Object:
    """Build a realistic fluted Fender Stratocaster Volume/Tone knob with flared skirt."""
    bm = bmesh.new()
    flutes = 18
    n_pts = flutes * 2
    # Rings from body contact up to chamfered crown: flared skirt -> vertical fluted grip -> top chamfer
    ring_defs = [
        (0.0, 0.0124),
        (-0.0018, 0.0124),
        (-0.0030, 0.0096),
        (-0.0108, 0.0090),
        (-0.0118, 0.0076),
    ]
    rings = []
    for ri, (ry, rr) in enumerate(ring_defs):
        ring = []
        for k in range(n_pts):
            ang = 2.0 * math.pi * k / n_pts
            # Ribbed grip flutes on upper barrel (rings 2 & 3)
            rad = rr * (0.94 if (2 <= ri <= 3 and k % 2 == 1) else 1.0)
            ring.append(bm.verts.new((rad * math.cos(ang), ry, rad * math.sin(ang))))
        rings.append(ring)
    for ri in range(len(rings) - 1):
        r0, r1 = rings[ri], rings[ri + 1]
        for k in range(n_pts):
            nk = (k + 1) % n_pts
            bm.faces.new((r0[k], r0[nk], r1[nk], r1[k]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = loc
    set_smooth(obj)
    assign_mat(obj, mat)
    return obj


def build_reference_stratocaster() -> None:
    """Build the gold-standard Fender Stratocaster 25.5" reference instrument."""
    clear_scene()
    body_mat = make_mat("BodyMat", (0.16, 0.42, 0.72, 1.0), roughness=0.14, metallic=0.35)
    body_back_mat = make_mat("BodyMatBack", (0.16, 0.42, 0.72, 1.0), roughness=0.14, metallic=0.35)
    neck_mat = make_mat("NeckMat", (0.83, 0.67, 0.43, 1.0), roughness=0.34, metallic=0.0)
    skunk_mat = make_mat("WalnutPlug", (0.28, 0.15, 0.09, 1.0), roughness=0.45, metallic=0.0)
    fb_mat = make_mat("FretboardMat", (0.22, 0.13, 0.09, 1.0), roughness=0.44, metallic=0.0)
    hw_mat = make_mat("HardwareMat", (0.88, 0.90, 0.93, 1.0), roughness=0.12, metallic=0.96)
    black_mat = make_mat("BlackHW", (0.08, 0.09, 0.11, 1.0), roughness=0.36, metallic=0.42)
    str_mat = make_mat("StringMat", (0.88, 0.90, 0.94, 1.0), roughness=0.16, metallic=0.95)
    pg_mat = make_mat("Pickguard", (0.95, 0.94, 0.89, 1.0), roughness=0.28, metallic=0.0)
    cream_mat = make_mat("Cream", (0.95, 0.93, 0.86, 1.0), roughness=0.30, metallic=0.0)
    bone_mat = make_mat("BoneNut", (0.94, 0.91, 0.83, 1.0), roughness=0.34, metallic=0.0)
    pearl_mat = make_mat("PearlInlay", (0.93, 0.95, 0.97, 1.0), roughness=0.18, metallic=0.08)

    scale_len = 0.6477  # exact 25.5"
    thickness = 0.0445
    y_front = -thickness * 0.5  # -0.02225
    y_back = +thickness * 0.5   # +0.02225
    bridge_z = 0.174
    nut_z = bridge_z + scale_len  # 0.8217
    z_heel = 0.362

    # 1. Sculpted CC0 Stratocaster Body calibrated to Fender proportions (fallback CDT if needed)
    body_obj = _load_cc0_strat_body(body_mat, body_back_mat)
    if body_obj is None:
        ctrl = [
            (0.0, 0.000), (0.095, 0.014), (0.154, 0.078), (0.158, 0.162),
            (0.114, 0.236), (0.096, 0.296), (0.106, 0.362), (0.096, 0.402),
            (0.076, 0.406), (0.056, 0.372), (0.030, 0.378), (-0.030, 0.378),
            (-0.056, 0.422), (-0.088, 0.454), (-0.108, 0.442), (-0.102, 0.366),
            (-0.100, 0.278), (-0.138, 0.208), (-0.160, 0.134), (-0.148, 0.062),
            (-0.094, 0.012),
        ]
        build_contoured_body("Body", catmull_rom_closed(ctrl, 8), thickness, body_mat, back_mat=body_back_mat, edge_radius=0.0075, forearm_cut=True, tummy_cut=True)

    # Rear Tremolo Spring Cover + 4-bolt Chrome Neck Plate + 6 cover screws
    add_box("TremCavityCover", (0.084, 0.0022, 0.132), (0.0, y_back + 0.0008, 0.138), pg_mat, bevel=0.0008)
    np_z = z_heel - 0.012
    add_box("NeckPlate", (0.044, 0.0024, 0.052), (0.0, y_back + 0.0010, np_z), hw_mat, bevel=0.0010)
    for nx in (-0.015, 0.015):
        for nz in (np_z - 0.016, np_z + 0.016):
            add_cyl(f"NeckBolt_{nx:.3f}_{nz:.3f}", 0.0020, 0.0016, (nx, y_back + 0.0023, nz), hw_mat, rot=(math.radians(90), 0, 0), segs=10)

    # Strap Buttons anchored directly to exact upper bass horn tip vertex & bottom strap pin
    horn_verts = [v.co for v in body_obj.data.vertices if v.co.x < -0.07 and v.co.z > 0.42] if body_obj else []
    if horn_verts:
        hv = max(horn_verts, key=lambda p: p.z)
        strap_top_pos = (hv.x + 0.002, 0.0, hv.z - 0.002)
    else:
        strap_top_pos = (-0.118, 0.0, 0.448)
    add_cyl("StrapBtn_Upper", 0.0068, 0.011, strap_top_pos, hw_mat, rot=(math.radians(-18), 0, math.radians(10)), bevel_caps=0.0018, segs=16)
    add_cyl("StrapBtn_Lower", 0.0068, 0.011, (0.0, 0.0, -0.004), hw_mat, bevel_caps=0.0018, segs=16)

    # 2. 3-Ply Beveled Stratocaster Pickguard + 11 Countersunk Screws + Recessed Boat Jack + Controls
    pg_thick = 0.0024
    y_pg_top = y_front - pg_thick + 0.0008  # sit snug on front body plane (-0.0211)
    pg_ctrl = [
        (-0.044, 0.194), (-0.056, 0.246), (-0.056, 0.308), (-0.036, 0.352),
        (-0.025, 0.362), (-0.024, 0.346), (0.024, 0.346), (0.026, 0.358),
        (0.038, 0.342), (0.048, 0.310), (0.052, 0.272), (0.076, 0.222),
        (0.104, 0.162), (0.112, 0.100), (0.098, 0.056), (0.068, 0.056),
        (0.048, 0.098), (0.045, 0.162), (0.043, 0.192), (0.000, 0.194),
    ]
    pg_pts = catmull_rom_closed(pg_ctrl, 6)
    build_extruded_xz("Pickguard_Core", pg_pts, 0.0010, black_mat, y_center=y_front + 0.0004, bevel=0.0003)
    build_extruded_xz("Pickguard", pg_pts, 0.0018, pg_mat, y_center=y_pg_top + 0.0009, bevel=0.0007)
    for si, (sx, sz) in enumerate([
        (-0.048, 0.212), (-0.051, 0.285), (-0.034, 0.344),
        (0.034, 0.338), (0.045, 0.282), (0.074, 0.212),
        (0.102, 0.125), (0.078, 0.066), (0.054, 0.102), (0.022, 0.198), (-0.022, 0.198),
    ]):
        add_cyl(f"PGScrew_{si}", 0.0014, 0.0012, (sx, y_pg_top - 0.0003, sz), hw_mat, rot=(math.radians(90), 0, 0), segs=10)

    # Recessed Boat Output Jack + Barrel Nut (clearly outside pickguard on treble lower bout)
    add_box("JackPlate", (0.021, 0.0042, 0.050), (0.118, y_front + 0.0004, 0.074), hw_mat, rot=(0.0, math.radians(-30), 0.0), bevel=0.0022)
    add_cyl("JackBarrel", 0.0062, 0.008, (0.118, y_front - 0.0004, 0.074), black_mat, rot=(math.radians(90), math.radians(-30), 0), segs=14)
    add_cyl("JackNut", 0.0068, 0.003, (0.118, y_front - 0.0024, 0.074), hw_mat, rot=(math.radians(90), math.radians(-30), 0), segs=6)

    # 5-way Blade Selector + 3 Fluted Skirted Fender Knobs (zero overlap, true Strat layout)
    add_box("SwitchSlot", (0.0035, 0.0022, 0.032), (0.092, y_pg_top - 0.0006, 0.116), black_mat, rot=(0.0, math.radians(16), 0.0))
    add_box("SwitchBlade", (0.0022, 0.011, 0.0025), (0.092, y_pg_top - 0.0055, 0.121), hw_mat)
    add_cyl("SwitchTip", 0.0042, 0.012, (0.093, y_pg_top - 0.011, 0.123), cream_mat, rot=(math.radians(74), 0, 0), bevel_caps=0.0012, segs=12)
    for ki, (kx, kz) in enumerate([(0.054, 0.140), (0.066, 0.104), (0.078, 0.070)]):
        add_fluted_strat_knob(f"Knob_{ki}", (kx, y_pg_top, kz), cream_mat)

    # 3. Modular Pickups mounted cleanly on Pickguard top
    _build_modular_strat_pickups(y_pg_top, bridge_z, cream_mat, hw_mat, black_mat, default_pk="sss")

    # 4. Sculpted C-Profile Neck, Cambered 9.5" Rosewood Fretboard, Equal-Tempered Frets & Pearl Inlays
    w_nut = 0.0428
    w_heel = 0.0560
    fb_edge_t = 0.0052
    fb_radius = 0.2413  # 9.5" Fender vintage radius in meters
    build_c_profile_neck("Neck", z_heel, nut_z, y_front, w_nut, w_heel, neck_mat, skunk_mat=skunk_mat)
    _, y_crown = build_cambered_fretboard("Fretboard", z_heel - 0.008, nut_z, y_front, fb_edge_t, w_nut, w_heel, fb_radius, fb_mat)

    def y_surf_fn(x: float, z: float) -> float:
        return fb_surface_y(x, z, z_heel - 0.008, nut_z, y_front, fb_edge_t, w_nut, w_heel, fb_radius)

    for n in range(1, 23):
        fz = bridge_z + scale_len * (2.0 ** (-n / 12.0))
        u = (fz - (z_heel - 0.008)) / max(0.001, nut_z - (z_heel - 0.008))
        fw = w_heel + u * (w_nut - w_heel)
        add_curved_fret(f"Fret_{n}", fz, fw, y_surf_fn, hw_mat)
        if n in (3, 5, 7, 9, 15, 17, 19, 21):
            fz_prev = bridge_z + scale_len * (2.0 ** (-(n - 1) / 12.0))
            iz = 0.5 * (fz + fz_prev)
            add_cyl(f"Inlay_{n}", 0.0028, 0.0008, (0.0, y_surf_fn(0.0, iz) - 0.0001, iz), pearl_mat, rot=(math.radians(90), 0, 0), segs=16)
            # Tiny bass-side fretboard dot marker
            sx_edge = -(w_heel + ((iz - (z_heel - 0.008)) / max(0.001, nut_z - (z_heel - 0.008))) * (w_nut - w_heel)) * 0.5
            add_cyl(f"SideDot_{n}", 0.0009, 0.0008, (sx_edge, y_front - fb_edge_t * 0.5, iz), pearl_mat, rot=(0, math.radians(90), 0), segs=8)
        elif n == 12:
            fz_prev = bridge_z + scale_len * (2.0 ** (-11 / 12.0))
            iz = 0.5 * (fz + fz_prev)
            for ox in (-0.011, 0.011):
                add_cyl(f"Inlay12_{ox:.3f}", 0.0027, 0.0008, (ox, y_surf_fn(ox, iz) - 0.0001, iz), pearl_mat, rot=(math.radians(90), 0, 0), segs=16)

    # 5. Modular Nut Assemblies at nut_z
    _build_modular_nuts(nut_z, y_front - fb_edge_t, w_nut, bone_mat, hw_mat, black_mat, default_kind="open_nut")

    # 6. Authentic Fender Curved Scoop Ramp + Iconic 6-in-Line Scroll Headstock + Walnut Plug + 2 Gull-Wing String Trees
    y_hs_front = y_front + 0.0072
    add_curved_headstock_scoop("HeadstockScoop", nut_z, y_front - fb_edge_t, y_hs_front, w_nut, neck_mat)
    hs_ctrl = [
        (-0.0214, nut_z + 0.016), (0.0214, nut_z + 0.016), (0.0215, nut_z + 0.044),
        (0.0135, nut_z + 0.088), (0.0155, nut_z + 0.122), (0.0295, nut_z + 0.148),
        (0.0210, nut_z + 0.178), (-0.0030, nut_z + 0.184), (-0.0245, nut_z + 0.168),
        (-0.0325, nut_z + 0.128), (-0.0295, nut_z + 0.058), (-0.0228, nut_z + 0.028),
    ]
    hs_obj = build_extruded_xz("Headstock", catmull_rom_closed(hs_ctrl, 6), 0.0150, neck_mat, y_center=y_hs_front + 0.0075, bevel=0.0022)
    add_cyl("TrussPlug", 0.0040, 0.0036, (0.0, y_hs_front - 0.0005, nut_z + 0.014), skunk_mat, rot=(math.radians(82), 0, 0), segs=14)
    # Gull-Wing Butterfly String Trees (G/D + B/e)
    for tx, tz in ((0.0085, nut_z + 0.072), (-0.004, nut_z + 0.116)):
        add_cyl(f"StringTreePost_{tx:.3f}", 0.0014, 0.0052, (tx, y_hs_front - 0.0026, tz), hw_mat, rot=(math.radians(90), 0, 0), segs=10)
        add_box(f"StringTreeWingL_{tx:.3f}", (0.0054, 0.0011, 0.0044), (tx - 0.0026, y_hs_front - 0.0052, tz), hw_mat, rot=(0, 0, math.radians(-14)), bevel=0.0004)
        add_box(f"StringTreeWingR_{tx:.3f}", (0.0054, 0.0011, 0.0044), (tx + 0.0026, y_hs_front - 0.0052, tz), hw_mat, rot=(0, 0, math.radians(14)), bevel=0.0004)
        add_cyl(f"StringTreeScrew_{tx:.3f}", 0.0016, 0.0010, (tx, y_hs_front - 0.0056, tz), hw_mat, rot=(math.radians(90), 0, 0), segs=10)

    # 7. Modular Bridges inside BridgePivot
    bridge_pivot = ensure_empty("BridgePivot", (0.0, y_pg_top, bridge_z))
    x_saddles = [-0.026 + (i / 5.0) * 0.052 for i in range(6)]
    x_nuts = [-0.0175 + (i / 5.0) * 0.0350 for i in range(6)]
    _build_modular_bridges(bridge_pivot, x_saddles, -0.0052, hw_mat, black_mat, cream_mat, default_kind="trem")

    # 8. Sculpted 6-in-Line Tuning Machines (hex bushing, rounded die-cast housing + screw tab, ergonomic oval button)
    peg_wrap_pts: list[tuple[float, float, float]] = []
    for i in range(6):
        post_x = -0.0195 - i * 0.0005
        post_z = nut_z + 0.036 + i * 0.0228
        add_cyl(f"TunerWasher_{i}", 0.0056, 0.0010, (post_x, y_hs_front - 0.0005, post_z), hw_mat, rot=(math.radians(90), 0, 0), segs=16)
        add_cyl(f"TunerBushing_{i}", 0.0044, 0.0024, (post_x, y_hs_front - 0.0016, post_z), hw_mat, rot=(math.radians(90), 0, 0), segs=6)
        post_obj = add_cyl(f"PegPost_{i}", 0.0028, 0.014, (post_x, y_hs_front - 0.0056, post_z), hw_mat, rot=(math.radians(90), 0, 0), bevel_caps=0.0006, segs=14)
        add_cyl(f"PostWrap_{i}", 0.0033, 0.0032, (0.0, 0.0, -0.0017), str_mat, segs=12, parent=post_obj)
        add_cyl(f"TunerGearbox_{i}", 0.0068, 0.0105, (post_x - 0.001, y_hs_front + 0.0185, post_z), hw_mat, rot=(math.radians(90), 0, 0), bevel_caps=0.0016, segs=16)
        add_box(f"TunerScrewTab_{i}", (0.004, 0.0028, 0.005), (post_x + 0.0045, y_hs_front + 0.0165, post_z - 0.0055), hw_mat, rot=(0, math.radians(-35), 0), bevel=0.0006)

        shaft_exit_x = post_x - 0.0072
        shaft_y = y_hs_front + 0.0188
        peg_piv = ensure_empty(f"PegBtn_{i}", (shaft_exit_x, shaft_y, post_z))
        add_cyl(f"PegCollar_{i}", 0.0028, 0.0028, (-0.0014, 0.0, 0.0), hw_mat, rot=(0.0, math.radians(90), 0.0), bevel_caps=0.0005, segs=12, parent=peg_piv)
        add_cyl(f"PegShaft_{i}", 0.0017, 0.013, (-0.0068, 0.0, 0.0), hw_mat, rot=(0.0, math.radians(90), 0.0), segs=12, parent=peg_piv)
        add_sculpted_tuner_button(f"PegPaddle_{i}", (-0.0155, 0.0, 0.0), hw_mat, parent=peg_piv)
        peg_wrap_pts.append((post_x + 0.0026, y_hs_front - 0.0072, post_z))

    # 9. Six Graduated Strings + StringSaddle_i / StringNut_i Markers
    radii = [0.00118, 0.00102, 0.00088, 0.00074, 0.00062, 0.00052]
    for i in range(6):
        xb = x_saddles[i]
        xn = x_nuts[i]
        yb = y_pg_top - 0.0076 - (0.0008 if 1 <= i <= 4 else 0.0)
        yn = y_surf_fn(xn, nut_z) - 0.0018
        ensure_empty(f"StringSaddle_{i}", (xb, yb, bridge_z))
        ensure_empty(f"StringNut_{i}", (xn, yn, nut_z))
        add_segment(f"String_{i}", (xb, yb, bridge_z), (xn, yn, nut_z), radii[i], str_mat, segs=8)
        px, py, pz = peg_wrap_pts[i]
        add_segment(f"HeadString_{i}", (xn, yn, nut_z), (px, py, pz), radii[i] * 0.88, str_mat, segs=6)

    # 10. Standardized Interaction Markers
    add_standardized_markers(
        scale_len=scale_len,
        bridge_z=bridge_z,
        y_front=y_front,
        strap_front_pos=strap_top_pos,
        strap_back_pos=(0.0, 0.0, -0.004),
    )

    export_glb("guitar_strat.glb")


def _build_tilted_headstock_and_tuners(
    hs_ctrl: list[tuple[float, float]],
    nut_z: float,
    y_hs_front: float,
    tilt_deg: float,
    style_3x3: bool,
    neck_mat: bpy.types.Material,
    hw_mat: bpy.types.Material,
    str_mat: bpy.types.Material,
    btn_mat: bpy.types.Material | None = None,
    x_nuts: list[float] | None = None,
    y_nut_str: float = -0.029,
    btn_style: str = "oval",
    y_fb_top: float | None = None,
) -> list[tuple[float, float, float]]:
    """Build either 6-in-line or 3+3 angled/scooped headstock with sculpted zero-drift PegBtn_0..5 pivots."""
    tilt = math.radians(tilt_deg)
    bmat = btn_mat or hw_mat
    flat_fender = abs(tilt_deg) < 1.0
    if flat_fender:
        y_top_ref = y_fb_top if y_fb_top is not None else (y_hs_front - 0.0124)
        add_curved_headstock_scoop("HeadstockScoop", nut_z, y_top_ref, y_hs_front, 0.0428, neck_mat)
        # Ensure flat headstock curve begins cleanly at nut_z + 0.016 into the scoop fillet
        adj_ctrl = [(x, max(0.016, dz)) for (x, dz) in hs_ctrl]
        hs_pts = [(x, nut_z + dz) for (x, dz) in catmull_rom_closed(adj_ctrl, 6)]
    else:
        hs_pts = [(x, nut_z + dz) for (x, dz) in catmull_rom_closed(hs_ctrl, 5)]
        # Smooth neck-to-headstock scarf volute collar behind nut
        add_cyl("HeadstockVolute", 0.011, 0.036, (0.0, y_hs_front + 0.012, nut_z + 0.005), neck_mat, rot=(0.0, math.radians(90), 0.0), bevel_caps=0.004, segs=14)
    hs_obj = build_extruded_xz("Headstock", hs_pts, 0.0150, neck_mat, y_center=y_hs_front + 0.0075, bevel=0.0020)
    if not flat_fender:
        for v in hs_obj.data.vertices:
            dz = v.co.z - nut_z
            dy = v.co.y - y_hs_front
            v.co.y = y_hs_front + dy * math.cos(tilt) + dz * math.sin(tilt)
            v.co.z = nut_z - dy * math.sin(tilt) + dz * math.cos(tilt)
        hs_obj.data.update()

    peg_wrap_pts: list[tuple[float, float, float]] = []
    for i in range(6):
        if style_3x3:
            side = -1.0 if i < 3 else 1.0
            slot_i = i if i < 3 else (5 - i)
            dz = 0.036 + slot_i * 0.038
            post_x = side * (0.0205 + slot_i * 0.0005)
            gear_edge_x = side * 0.0285
            tang_in = -side * 0.0026
        else:
            side = -1.0
            dz = 0.035 + i * 0.0226
            post_x = -0.0195 - i * 0.0004
            gear_edge_x = post_x - 0.0072
            tang_in = 0.0026

        py_plane = y_hs_front + math.sin(tilt) * dz
        pz_plane = nut_z + math.cos(tilt) * dz
        ny = math.cos(tilt)
        nz = -math.sin(tilt)

        add_cyl(
            f"TunerWasher_{i}", 0.0054, 0.0010,
            (post_x, py_plane - ny * 0.0005, pz_plane - nz * 0.0005),
            hw_mat, rot=(math.radians(90) + tilt, 0, 0), segs=14,
        )
        add_cyl(
            f"TunerBushing_{i}", 0.0043, 0.0023,
            (post_x, py_plane - ny * 0.0015, pz_plane - nz * 0.0015),
            hw_mat, rot=(math.radians(90) + tilt, 0, 0), segs=6,
        )
        post_obj = add_cyl(
            f"PegPost_{i}", 0.0027, 0.014,
            (post_x, py_plane - ny * 0.0055, pz_plane - nz * 0.0055),
            hw_mat, rot=(math.radians(90) + tilt, 0, 0), bevel_caps=0.0006, segs=12,
        )
        add_cyl(f"PostWrap_{i}", 0.0032, 0.0030, (0.0, 0.0, -0.0017), str_mat, segs=10, parent=post_obj)
        add_cyl(
            f"TunerGearbox_{i}", 0.0066, 0.0102,
            (post_x + side * 0.0012, py_plane + ny * 0.0185, pz_plane + nz * 0.0185),
            hw_mat, rot=(math.radians(90) + tilt, 0, 0), bevel_caps=0.0015, segs=14,
        )

        # PegBtn_i pivot at shaft exit; local +X is perpendicular outward along shaft so Vector3.RIGHT spins cleanly in place!
        peg_piv = ensure_empty(f"PegBtn_{i}", (gear_edge_x, py_plane + ny * 0.0188, pz_plane + nz * 0.0188), rot=(tilt, 0, 0))
        add_cyl(f"PegCollar_{i}", 0.0027, 0.0026, (side * 0.0014, 0.0, 0.0), hw_mat, rot=(0.0, math.radians(90), 0.0), bevel_caps=0.0005, segs=10, parent=peg_piv)
        add_cyl(f"PegShaft_{i}", 0.0017, 0.013, (side * 0.0066, 0.0, 0.0), hw_mat, rot=(0.0, math.radians(90), 0.0), segs=10, parent=peg_piv)
        add_sculpted_tuner_button(f"PegPaddle_{i}", (side * 0.0152, 0.0, 0.0), bmat, parent=peg_piv, style=btn_style)
        peg_wrap_pts.append((post_x + tang_in, py_plane - ny * 0.0072, pz_plane - nz * 0.0072))

    return peg_wrap_pts


def _build_frets_and_dots(
    bridge_z: float,
    scale_len: float,
    z_heel: float,
    nut_z: float,
    w_nut: float,
    w_heel: float,
    y_surf_fn,
    num_frets: int,
    hw_mat: bpy.types.Material,
    inlay_mat: bpy.types.Material,
    inlay_style: str = "dots",
) -> None:
    z0_fb = z_heel - 0.008
    for n in range(1, num_frets + 1):
        fz = bridge_z + scale_len * (2.0 ** (-n / 12.0))
        u = (fz - z0_fb) / max(0.001, nut_z - z0_fb)
        fw = w_heel + u * (w_nut - w_heel)
        add_curved_fret(f"Fret_{n}", fz, fw, y_surf_fn, hw_mat)

    if inlay_style == "tod":
        for n in range(1, min(22, num_frets)):
            f_prev = bridge_z + scale_len * (2.0 ** (-(n - 1) / 12.0))
            f_curr = bridge_z + scale_len * (2.0 ** (-n / 12.0))
            zc = 0.5 * (f_prev + f_curr)
            vx0 = math.sin((n - 1) * 0.68) * 0.0052
            vx1 = math.sin(n * 0.68) * 0.0052
            ys0 = y_surf_fn(vx0, f_prev) + 0.0001
            ys1 = y_surf_fn(vx1, f_curr) + 0.0001
            add_segment(f"TOD_Stem_{n}", (vx0, ys0, f_prev), (vx1, ys1, f_curr), 0.00052, inlay_mat, segs=6)
            if n in (2, 3, 5, 7, 9, 12, 15, 17, 19, 21):
                sdir = 1.0 if n % 2 == 0 else -1.0
                lx = vx1 + sdir * 0.0040
                add_box(f"TOD_Leaf_{n}", (0.0052, 0.0005, 0.0020), (lx, y_surf_fn(lx, zc) + 0.00005, zc), inlay_mat, rot=(0, math.radians(sdir * 24.0), 0), bevel=0.0002)
            if n == 12:
                add_box("TOD_Bloom_12", (0.0085, 0.0005, 0.0038), (0.0, y_surf_fn(0.0, zc) + 0.00005, zc), inlay_mat, rot=(0, math.radians(14.0), 0), bevel=0.0002)
    elif inlay_style == "trapezoid":
        for n in (3, 5, 7, 9, 12, 15, 17, 19, 21):
            if n > num_frets:
                continue
            f_prev = bridge_z + scale_len * (2.0 ** (-(n - 1) / 12.0))
            f_curr = bridge_z + scale_len * (2.0 ** (-n / 12.0))
            zc = 0.5 * (f_prev + f_curr)
            tw = 0.022 if n < 12 else 0.017
            th = max(0.0045, (f_prev - f_curr) * 0.42)
            add_box(f"Inlay_{n}", (tw, 0.0008, th), (0.0, y_surf_fn(0.0, zc) - 0.0001, zc), inlay_mat, bevel=0.0003)
    else:
        for n in (3, 5, 7, 9, 15, 17, 19, 21):
            if n > num_frets:
                continue
            f_prev = bridge_z + scale_len * (2.0 ** (-(n - 1) / 12.0))
            f_curr = bridge_z + scale_len * (2.0 ** (-n / 12.0))
            iz = 0.5 * (f_prev + f_curr)
            add_cyl(f"Inlay_{n}", 0.0027, 0.0008, (0.0, y_surf_fn(0.0, iz) - 0.0001, iz), inlay_mat, rot=(math.radians(90), 0, 0), segs=14)
        for dbl in ((12, 24) if num_frets >= 24 else (12,)):
            f_prev = bridge_z + scale_len * (2.0 ** (-(dbl - 1) / 12.0))
            f_curr = bridge_z + scale_len * (2.0 ** (-dbl / 12.0))
            iz = 0.5 * (f_prev + f_curr)
            for ox in (-0.011, 0.011):
                add_cyl(f"Inlay{dbl}_{ox:.3f}", 0.0025, 0.0008, (ox, y_surf_fn(ox, iz) - 0.0001, iz), inlay_mat, rot=(math.radians(90), 0, 0), segs=14)


def _emit_strings_and_markers(
    scale_len: float,
    bridge_z: float,
    nut_z: float,
    y_front: float,
    y_bridge_str: float,
    x_saddles: list[float],
    x_nuts: list[float],
    y_surf_fn,
    peg_wrap_pts: list[tuple[float, float, float]],
    str_mat: bpy.types.Material,
    strap_front: tuple[float, float, float],
    strap_back: tuple[float, float, float],
) -> None:
    radii = [0.00118, 0.00102, 0.00088, 0.00074, 0.00062, 0.00052]
    for i in range(6):
        xb = x_saddles[i]
        xn = x_nuts[i]
        yb = y_bridge_str - (0.0008 if 1 <= i <= 4 else 0.0)
        yn = y_surf_fn(xn, nut_z) - 0.0018
        ensure_empty(f"StringSaddle_{i}", (xb, yb, bridge_z))
        ensure_empty(f"StringNut_{i}", (xn, yn, nut_z))
        add_segment(f"String_{i}", (xb, yb, bridge_z), (xn, yn, nut_z), radii[i], str_mat, segs=8)
        px, py, pz = peg_wrap_pts[i]
        add_segment(f"HeadString_{i}", (xn, yn, nut_z), (px, py, pz), radii[i] * 0.88, str_mat, segs=6)
    add_standardized_markers(scale_len, bridge_z, y_front, strap_front, strap_back)


def build_telecaster() -> None:
    """Build authentic 25.5" slab-body Fender Telecaster with Ashtray bridge, Control Plate & slim headstock."""
    clear_scene()
    body_mat = make_mat("BodyMat", (0.86, 0.66, 0.24, 1.0), roughness=0.18, metallic=0.04)
    body_back = make_mat("BodyMatBack", (0.84, 0.63, 0.22, 1.0), roughness=0.18, metallic=0.04)
    neck_mat = make_mat("NeckMat", (0.84, 0.68, 0.44, 1.0), roughness=0.35)
    skunk_mat = make_mat("WalnutPlug", (0.28, 0.15, 0.09, 1.0), roughness=0.45)
    fb_mat = make_mat("FretboardMat", (0.84, 0.68, 0.44, 1.0), roughness=0.34)
    hw_mat = make_mat("HardwareMat", (0.88, 0.90, 0.93, 1.0), roughness=0.14, metallic=0.96)
    black_mat = make_mat("BlackHW", (0.08, 0.09, 0.11, 1.0), roughness=0.36, metallic=0.42)
    str_mat = make_mat("StringMat", (0.88, 0.90, 0.94, 1.0), roughness=0.16, metallic=0.95)
    pg_mat = make_mat("Pickguard", (0.09, 0.09, 0.11, 1.0), roughness=0.32)
    bone_mat = make_mat("BoneNut", (0.94, 0.91, 0.83, 1.0), roughness=0.34)
    inlay_mat = make_mat("BlackInlay", (0.12, 0.12, 0.14, 1.0), roughness=0.35)

    scale_len = 0.6477
    thickness = 0.0445
    y_front = -thickness * 0.5
    y_back = +thickness * 0.5
    bridge_z = 0.168
    nut_z = bridge_z + scale_len
    z_heel = 0.348

    ctrl = [
        (0.0, 0.000), (0.098, 0.012), (0.156, 0.076), (0.158, 0.165),
        (0.122, 0.250), (0.120, 0.340), (0.106, 0.394), (0.080, 0.402),
        (0.056, 0.372), (0.028, 0.382), (-0.028, 0.382), (-0.084, 0.384),
        (-0.116, 0.346), (-0.122, 0.278), (-0.124, 0.215), (-0.158, 0.146),
        (-0.156, 0.070), (-0.098, 0.012),
    ]
    build_contoured_body("Body", catmull_rom_closed(ctrl, 8), thickness, body_mat, back_mat=body_back, edge_radius=0.0045)

    # Rear 4-bolt NeckPlate & Strap Buttons
    add_box("NeckPlate", (0.046, 0.0024, 0.054), (0.0, y_back + 0.0008, z_heel - 0.006), hw_mat, bevel=0.0010)
    add_cyl("StrapBtn_Upper", 0.0065, 0.011, (-0.114, 0.0, 0.342), hw_mat, rot=(math.radians(-42), 0, math.radians(15)), bevel_caps=0.0015, segs=14)
    add_cyl("StrapBtn_Lower", 0.0065, 0.011, (0.0, 0.0, -0.004), hw_mat, bevel_caps=0.0015, segs=14)

    # Classic Teardrop Tele Pickguard (flat lower line clearing slanted bridge pickup cleanly)
    pg_thick = 0.0022
    y_pg = y_front - pg_thick
    pg_ctrl = [
        (-0.048, 0.228), (0.052, 0.228), (0.072, 0.244), (0.076, 0.292),
        (0.068, 0.344), (0.048, 0.376), (0.030, 0.378), (0.028, 0.360),
        (-0.028, 0.360), (-0.030, 0.378), (-0.064, 0.376), (-0.094, 0.332),
        (-0.094, 0.268), (-0.072, 0.232),
    ]
    build_extruded_xz("Pickguard", catmull_rom_closed(pg_ctrl, 6), pg_thick, pg_mat, y_center=y_front - pg_thick * 0.5, bevel=0.0006)

    # Tele Chrome Control Plate + 2 Knurled Dome Knobs + 3-way Switch + Ashtray Bridge Surround
    add_box("ControlPlate", (0.031, 0.0028, 0.152), (0.098, y_front - 0.0014, bridge_z + 0.015), hw_mat, bevel=0.0012)
    for ki, kz in enumerate((bridge_z - 0.032, bridge_z + 0.018)):
        add_cyl(f"Knob_{ki}", 0.0092, 0.0135, (0.098, y_front - 0.0090, kz), hw_mat, rot=(math.radians(90), 0, 0), bevel_caps=0.0012, segs=24)
    add_box("SwitchSlot", (0.0032, 0.002, 0.028), (0.098, y_front - 0.0028, bridge_z + 0.064), black_mat)
    add_cyl("SwitchTip", 0.0046, 0.013, (0.098, y_front - 0.0095, bridge_z + 0.068), black_mat, rot=(math.radians(78), 0, 0), bevel_caps=0.0015, segs=12)
    # Recessed Side Cup Jack
    add_cyl("JackCup", 0.011, 0.012, (0.152, 0.0, 0.088), hw_mat, rot=(0, math.radians(90), 0), bevel_caps=0.0015, segs=16)

    # Modular Pickups & Bridges & Nuts
    _build_modular_strat_pickups(y_pg, bridge_z, hw_mat, hw_mat, black_mat, default_pk="sss")
    bridge_pivot = ensure_empty("BridgePivot", (0.0, y_front - 0.0020, bridge_z))
    x_saddles = [-0.026 + (i / 5.0) * 0.052 for i in range(6)]
    x_nuts = [-0.0175 + (i / 5.0) * 0.0350 for i in range(6)]
    _build_modular_bridges(bridge_pivot, x_saddles, -0.0050, hw_mat, black_mat, hw_mat, default_kind="hardtail")

    w_nut, w_heel, fb_edge_t, fb_rad = 0.0428, 0.0560, 0.0052, 0.2413
    build_c_profile_neck("Neck", z_heel, nut_z, y_front, w_nut, w_heel, neck_mat, skunk_mat=skunk_mat)
    build_cambered_fretboard("Fretboard", z_heel - 0.008, nut_z, y_front, fb_edge_t, w_nut, w_heel, fb_rad, fb_mat)
    y_surf_fn = lambda x, z: fb_surface_y(x, z, z_heel - 0.008, nut_z, y_front, fb_edge_t, w_nut, w_heel, fb_rad)
    _build_frets_and_dots(bridge_z, scale_len, z_heel, nut_z, w_nut, w_heel, y_surf_fn, 22, hw_mat, inlay_mat, "dots")
    _build_modular_nuts(nut_z, y_front - fb_edge_t, w_nut, bone_mat, hw_mat, black_mat, "open_nut")

    y_hs = y_front + 0.0072
    hs_ctrl = [
        (-0.0214, 0.016), (0.0214, 0.016), (0.0205, 0.056), (0.0150, 0.125),
        (0.0200, 0.158), (0.0080, 0.175), (-0.0160, 0.162), (-0.0250, 0.118),
        (-0.0255, 0.044), (-0.0230, 0.024),
    ]
    peg_wrap_pts = _build_tilted_headstock_and_tuners(hs_ctrl, nut_z, y_hs, 0.0, False, neck_mat, hw_mat, str_mat, y_fb_top=y_front - fb_edge_t)
    # Gull-wing B/e String Retainer Tree
    add_cyl("StringTreePost", 0.0014, 0.0052, (-0.004, y_hs - 0.0026, nut_z + 0.116), hw_mat, rot=(math.radians(90), 0, 0), segs=10)
    add_box("StringTreeWingL", (0.0054, 0.0011, 0.0044), (-0.0066, y_hs - 0.0052, nut_z + 0.116), hw_mat, rot=(0, 0, math.radians(-14)), bevel=0.0004)
    add_box("StringTreeWingR", (0.0054, 0.0011, 0.0044), (-0.0014, y_hs - 0.0052, nut_z + 0.116), hw_mat, rot=(0, 0, math.radians(14)), bevel=0.0004)
    _emit_strings_and_markers(scale_len, bridge_z, nut_z, y_front, y_front - 0.0092, x_saddles, x_nuts, y_surf_fn, peg_wrap_pts, str_mat, (-0.114, 0.0, 0.342), (0.0, 0.0, -0.004))
    export_glb("guitar_tele.glb")


def build_les_paul() -> None:
    """Build carved-top 24.75" Gibson Les Paul single-cut w/ binding, trapezoid inlays, 13-deg 3+3 headstock & TOM bridge."""
    clear_scene()
    body_mat = make_mat("BodyMat", (0.56, 0.11, 0.05, 1.0), roughness=0.12, metallic=0.08)
    body_back = make_mat("BodyMatBack", (0.34, 0.15, 0.09, 1.0), roughness=0.22)
    neck_mat = make_mat("NeckMat", (0.36, 0.21, 0.14, 1.0), roughness=0.38)
    fb_mat = make_mat("FretboardMat", (0.20, 0.11, 0.07, 1.0), roughness=0.44)
    hw_mat = make_mat("HardwareMat", (0.88, 0.90, 0.93, 1.0), roughness=0.14, metallic=0.96)
    black_mat = make_mat("BlackHW", (0.08, 0.09, 0.11, 1.0), roughness=0.36, metallic=0.42)
    str_mat = make_mat("StringMat", (0.88, 0.90, 0.94, 1.0), roughness=0.16, metallic=0.95)
    cream_mat = make_mat("Cream", (0.94, 0.91, 0.82, 1.0), roughness=0.28)
    pg_mat = make_mat("Pickguard", (0.94, 0.91, 0.82, 1.0), roughness=0.28)
    bone_mat = make_mat("BoneNut", (0.94, 0.91, 0.83, 1.0), roughness=0.34)
    pearl_mat = make_mat("PearlInlay", (0.94, 0.93, 0.88, 1.0), roughness=0.20, metallic=0.08)
    knob_mat = make_mat("GoldTopHat", (0.76, 0.56, 0.22, 1.0), roughness=0.18, metallic=0.35)

    scale_len = 0.62865
    thickness = 0.048
    y_front = -thickness * 0.5
    y_back = +thickness * 0.5
    bridge_z = 0.156
    nut_z = bridge_z + scale_len  # 0.78465
    z_heel = 0.332
    y_arch_top = y_front - 0.0085  # dome height over pickups & bridge

    ctrl = [
        (0.0, 0.000), (0.106, 0.015), (0.165, 0.084), (0.162, 0.168),
        (0.116, 0.236), (0.100, 0.292), (0.118, 0.354), (0.106, 0.398),
        (0.082, 0.408), (0.056, 0.372), (0.028, 0.386), (-0.028, 0.386),
        (-0.082, 0.376), (-0.116, 0.336), (-0.120, 0.280), (-0.102, 0.238),
        (-0.136, 0.194), (-0.165, 0.132), (-0.155, 0.062), (-0.098, 0.012),
    ]
    build_contoured_body("Body", catmull_rom_closed(ctrl, 8), thickness, body_mat, back_mat=body_back, edge_radius=0.0055, arch_dome=0.0095)

    # Rear Control Cavities + Strap Buttons
    add_cyl("ToggleCoverBack", 0.026, 0.002, (-0.085, y_back + 0.0008, bridge_z + 0.185), black_mat, rot=(math.radians(90), 0, 0), segs=18)
    add_box("ControlCoverBack", (0.082, 0.002, 0.106), (0.088, y_back + 0.0008, bridge_z - 0.048), black_mat, bevel=0.002)
    add_cyl("StrapBtn_Upper", 0.0065, 0.011, (-0.116, 0.0, 0.334), hw_mat, rot=(math.radians(-42), 0, math.radians(15)), bevel_caps=0.0015, segs=14)
    add_cyl("StrapBtn_Lower", 0.0065, 0.011, (0.0, 0.0, -0.004), hw_mat, bevel_caps=0.0015, segs=14)

    # Classic Raised Cream Les Paul Pickguard hugging humbucker rings cleanly
    pg_ctrl = [
        (0.044, bridge_z + 0.042), (0.082, bridge_z + 0.036), (0.104, bridge_z + 0.068),
        (0.098, bridge_z + 0.132), (0.068, bridge_z + 0.172), (0.044, bridge_z + 0.172),
    ]
    build_extruded_xz("Pickguard", catmull_rom_closed(pg_ctrl, 4), 0.0022, pg_mat, y_center=y_arch_top - 0.0022, bevel=0.0005)

    def _lp_dome_y(qx: float, qz: float) -> float:
        r = math.hypot(qx / 0.165, (qz - 0.20) / 0.22)
        dome = max(0.0, 1.0 - r * r)
        return y_front - 0.0095 * (dome ** 1.25)

    # Poker-Chip Toggle Switch + 4 Top-Hat Knobs seated flush on sloped carved top
    y_tog = _lp_dome_y(-0.084, bridge_z + 0.185)
    add_cyl("PokerChip", 0.0145, 0.0018, (-0.084, y_tog - 0.0006, bridge_z + 0.185), cream_mat, rot=(math.radians(90), 0, 0), segs=22)
    add_cyl("ToggleRing", 0.0062, 0.004, (-0.084, y_tog - 0.0026, bridge_z + 0.185), hw_mat, rot=(math.radians(90), 0, 0), segs=14)
    add_cyl("SwitchTip", 0.0050, 0.014, (-0.084, y_tog - 0.0080, bridge_z + 0.185), cream_mat, rot=(math.radians(74), 0, 0), bevel_caps=0.0018, segs=12)
    for kx, kz in ((0.062, bridge_z - 0.022), (0.104, bridge_z - 0.036), (0.062, bridge_z - 0.072), (0.104, bridge_z - 0.086)):
        ky = _lp_dome_y(kx, kz)
        add_cyl(f"KnobHat_{kx:.3f}_{kz:.3f}", 0.0120, 0.0028, (kx, ky - 0.0010, kz), knob_mat, rot=(math.radians(90), 0, 0), segs=22)
        add_cyl(f"Knob_{kx:.3f}_{kz:.3f}", 0.0092, 0.0110, (kx, ky - 0.0062, kz), knob_mat, rot=(math.radians(90), 0, 0), bevel_caps=0.0012, segs=22, r_top=0.0082)

    _build_modular_strat_pickups(y_arch_top, bridge_z, cream_mat, hw_mat, black_mat, default_pk="hh_covered")
    bridge_pivot = ensure_empty("BridgePivot", (0.0, y_arch_top, bridge_z))
    x_saddles = [-0.026 + (i / 5.0) * 0.052 for i in range(6)]
    x_nuts = [-0.0175 + (i / 5.0) * 0.0350 for i in range(6)]
    _build_modular_bridges(bridge_pivot, x_saddles, -0.0052, hw_mat, black_mat, cream_mat, default_kind="tom")

    w_nut, w_heel, fb_edge_t, fb_rad = 0.0430, 0.0565, 0.0055, 0.3048  # 12" Gibson radius
    build_c_profile_neck("Neck", z_heel, nut_z, y_arch_top + 0.0015, w_nut, w_heel, neck_mat)
    build_cambered_fretboard("Fretboard", z_heel - 0.008, nut_z, y_arch_top + 0.0015, fb_edge_t, w_nut, w_heel, fb_rad, fb_mat)
    y_surf_fn = lambda x, z: fb_surface_y(x, z, z_heel - 0.008, nut_z, y_arch_top + 0.0015, fb_edge_t, w_nut, w_heel, fb_rad)
    _build_frets_and_dots(bridge_z, scale_len, z_heel, nut_z, w_nut, w_heel, y_surf_fn, 22, hw_mat, pearl_mat, "trapezoid")
    _build_modular_nuts(nut_z, y_arch_top - fb_edge_t + 0.0015, w_nut, bone_mat, hw_mat, black_mat, "open_nut")

    hs_ctrl = [
        (-0.022, 0.0), (0.022, 0.0), (0.040, 0.036), (0.038, 0.148),
        (0.020, 0.168), (0.0, 0.155), (-0.020, 0.168), (-0.038, 0.148), (-0.040, 0.036),
    ]
    peg_wrap_pts = _build_tilted_headstock_and_tuners(hs_ctrl, nut_z, y_arch_top + 0.003, 13.0, True, neck_mat, hw_mat, str_mat, btn_mat=cream_mat, btn_style="keystone")
    _emit_strings_and_markers(scale_len, bridge_z, nut_z, y_front, y_arch_top - 0.0088, x_saddles, x_nuts, y_surf_fn, peg_wrap_pts, str_mat, (-0.116, 0.0, 0.334), (0.0, 0.0, -0.004))
    export_glb("guitar_lp.glb")


def build_superstrat(is_tod10: bool = False) -> None:
    """Build sleek sculpted 24-fret Ibanez RG Superstrat (or Tim Henson AZ TOD10 signature)."""
    clear_scene()
    if is_tod10:
        body_mat = make_mat("BodyMat", (0.78, 0.80, 0.84, 1.0), roughness=0.12, metallic=0.78)
        body_back = make_mat("BodyMatBack", (0.75, 0.77, 0.81, 1.0), roughness=0.14, metallic=0.74)
        neck_mat = make_mat("NeckMat", (0.62, 0.44, 0.25, 1.0), roughness=0.32)
        fb_mat = make_mat("FretboardMat", (0.09, 0.09, 0.11, 1.0), roughness=0.40)
        default_bridge = "trem"
        default_nut = "open_nut"
        default_pk = "hh_covered"
        inlay_style = "tod"
        out_name = "guitar_tod10.glb"
    else:
        body_mat = make_mat("BodyMat", (0.12, 0.56, 0.42, 1.0), roughness=0.13, metallic=0.22)
        body_back = make_mat("BodyMatBack", (0.08, 0.24, 0.18, 1.0), roughness=0.20)
        neck_mat = make_mat("NeckMat", (0.60, 0.42, 0.24, 1.0), roughness=0.32)
        fb_mat = make_mat("FretboardMat", (0.10, 0.10, 0.12, 1.0), roughness=0.40)
        default_bridge = "floyd"
        default_nut = "locking_nut"
        default_pk = "hh_active"
        inlay_style = "dots"
        out_name = "guitar_superstrat.glb"

    hw_mat = make_mat("HardwareMat", (0.86, 0.88, 0.91, 1.0), roughness=0.14, metallic=0.95)
    black_mat = make_mat("BlackHW", (0.08, 0.09, 0.11, 1.0), roughness=0.34, metallic=0.48)
    str_mat = make_mat("StringMat", (0.88, 0.90, 0.94, 1.0), roughness=0.16, metallic=0.95)
    cream_mat = make_mat("Cream", (0.94, 0.92, 0.86, 1.0), roughness=0.30)
    bone_mat = make_mat("BoneNut", (0.94, 0.91, 0.83, 1.0), roughness=0.34)
    pearl_mat = make_mat("PearlInlay", (0.90, 0.95, 0.98, 1.0), roughness=0.16, metallic=0.18)

    scale_len = 0.6477
    thickness = 0.0415
    y_front = -thickness * 0.5
    bridge_z = 0.165
    nut_z = bridge_z + scale_len
    z_heel = 0.325

    horn_tip = 0.466 if is_tod10 else 0.482
    ctrl = [
        (0.0, 0.000), (0.096, 0.012), (0.154, 0.076), (0.156, 0.162),
        (0.110, 0.232), (0.096, 0.292), (0.118, 0.368), (0.112, 0.422),
        (0.088, 0.424), (0.060, 0.368), (0.030, 0.368), (-0.030, 0.368),
        (-0.060, 0.432), (-0.094, horn_tip), (-0.116, 0.450), (-0.102, 0.360),
        (-0.096, 0.272), (-0.136, 0.204), (-0.158, 0.132), (-0.146, 0.060),
        (-0.094, 0.012),
    ]
    build_contoured_body("Body", catmull_rom_closed(ctrl, 8), thickness, body_mat, back_mat=body_back, edge_radius=0.0052, forearm_cut=True, tummy_cut=True)
    strap_top = (-0.100, 0.0, horn_tip)
    add_cyl("StrapBtn_Upper", 0.0065, 0.011, strap_top, hw_mat, rot=(math.radians(-18), 0, 0), bevel_caps=0.0015, segs=14)
    add_cyl("StrapBtn_Lower", 0.0065, 0.011, (0.0, 0.0, -0.004), hw_mat, bevel_caps=0.0015, segs=14)

    # Controls (2 knurled knobs + 5-way blade)
    for ki in range(2):
        add_cyl(f"Knob_{ki}", 0.0094, 0.013, (0.078 + ki * 0.022, y_front - 0.0065, bridge_z - 0.025 - ki * 0.036), hw_mat, rot=(math.radians(90), 0, 0), bevel_caps=0.0015, segs=22)
    add_box("SwitchSlot", (0.0035, 0.0022, 0.030), (0.090, y_front - 0.0012, bridge_z - 0.088), black_mat)
    add_box("SwitchTip", (0.006, 0.012, 0.008), (0.090, y_front - 0.007, bridge_z - 0.084), black_mat, bevel=0.0015)

    _build_modular_strat_pickups(y_front, bridge_z, cream_mat, hw_mat, black_mat, default_pk=default_pk)
    bridge_pivot = ensure_empty("BridgePivot", (0.0, y_front, bridge_z))
    x_saddles = [-0.026 + (i / 5.0) * 0.052 for i in range(6)]
    x_nuts = [-0.0175 + (i / 5.0) * 0.0350 for i in range(6)]
    _build_modular_bridges(bridge_pivot, x_saddles, -0.0052, hw_mat, black_mat, cream_mat, default_kind=default_bridge)

    w_nut, w_heel, fb_edge_t, fb_rad = 0.0430, 0.0575, 0.0050, 0.3556  # 14" shredder radius
    build_c_profile_neck("Neck", z_heel, nut_z, y_front, w_nut, w_heel, neck_mat)
    build_cambered_fretboard("Fretboard", z_heel - 0.008, nut_z, y_front, fb_edge_t, w_nut, w_heel, fb_rad, fb_mat)
    y_surf_fn = lambda x, z: fb_surface_y(x, z, z_heel - 0.008, nut_z, y_front, fb_edge_t, w_nut, w_heel, fb_rad)
    _build_frets_and_dots(bridge_z, scale_len, z_heel, nut_z, w_nut, w_heel, y_surf_fn, 24, hw_mat, pearl_mat, inlay_style)
    _build_modular_nuts(nut_z, y_front - fb_edge_t, w_nut, bone_mat, hw_mat, black_mat, default_nut)

    hs_ctrl = [
        (-0.022, 0.0), (0.022, 0.0), (0.023, 0.048), (0.017, 0.118),
        (0.010, 0.186), (-0.008, 0.172), (-0.026, 0.130), (-0.030, 0.044),
    ]
    peg_wrap_pts = _build_tilted_headstock_and_tuners(hs_ctrl, nut_z, y_front + 0.003, 9.0, False, neck_mat, hw_mat if is_tod10 else black_mat, str_mat)
    _emit_strings_and_markers(scale_len, bridge_z, nut_z, y_front, y_front - 0.0088, x_saddles, x_nuts, y_surf_fn, peg_wrap_pts, str_mat, (-0.100, 0.0, horn_tip), (0.0, 0.0, -0.004))
    export_glb(out_name)


def build_flying_v() -> None:
    """Build crisp beveled 24.75" Flying V with V pickguard, TOM bridge & 3+3 chevron headstock."""
    clear_scene()
    body_mat = make_mat("BodyMat", (0.16, 0.18, 0.22, 1.0), roughness=0.14, metallic=0.30)
    body_back = make_mat("BodyMatBack", (0.12, 0.14, 0.18, 1.0), roughness=0.18, metallic=0.24)
    neck_mat = make_mat("NeckMat", (0.20, 0.22, 0.25, 1.0), roughness=0.32)
    fb_mat = make_mat("FretboardMat", (0.10, 0.10, 0.12, 1.0), roughness=0.40)
    hw_mat = make_mat("HardwareMat", (0.86, 0.88, 0.91, 1.0), roughness=0.14, metallic=0.95)
    black_mat = make_mat("BlackHW", (0.08, 0.09, 0.11, 1.0), roughness=0.36, metallic=0.42)
    str_mat = make_mat("StringMat", (0.88, 0.90, 0.94, 1.0), roughness=0.16, metallic=0.95)
    pg_mat = make_mat("Pickguard", (0.94, 0.93, 0.89, 1.0), roughness=0.28)
    bone_mat = make_mat("BoneNut", (0.94, 0.91, 0.83, 1.0), roughness=0.34)
    pearl_mat = make_mat("PearlInlay", (0.94, 0.94, 0.90, 1.0), roughness=0.20, metallic=0.10)

    scale_len = 0.62865
    thickness = 0.040
    y_front = -thickness * 0.5
    bridge_z = 0.262
    nut_z = bridge_z + scale_len  # 0.89065
    z_heel = 0.422

    v_pts = [
        (0.0, 0.478), (0.046, 0.466), (0.194, 0.016), (0.146, 0.000),
        (0.038, 0.214), (0.0, 0.236), (-0.038, 0.214), (-0.146, 0.000), (-0.194, 0.016), (-0.046, 0.466),
    ]
    build_contoured_body("Body", v_pts, thickness, body_mat, back_mat=body_back, edge_radius=0.0038)
    add_cyl("StrapBtn_Upper", 0.0065, 0.011, (0.0, y_front + thickness + 0.004, z_heel), hw_mat, rot=(math.radians(90), 0, 0), bevel_caps=0.0015, segs=14)
    add_cyl("StrapBtn_Lower", 0.0065, 0.011, (-0.155, 0.0, 0.012), hw_mat, bevel_caps=0.0015, segs=14)

    pg_pts = [
        (-0.034, bridge_z + 0.122), (-0.038, bridge_z + 0.156), (-0.022, bridge_z + 0.194),
        (0.022, bridge_z + 0.194), (0.044, bridge_z + 0.146), (0.114, bridge_z + 0.030),
        (0.144, bridge_z - 0.078), (0.108, bridge_z - 0.094), (0.048, bridge_z + 0.018),
        (0.040, bridge_z + 0.110), (-0.034, bridge_z + 0.110),
    ]
    build_extruded_xz("Pickguard", pg_pts, 0.0024, pg_mat, y_center=y_front - 0.0012, bevel=0.0006)
    for kx, kz in ((0.088, bridge_z + 0.015), (0.106, bridge_z - 0.032), (0.124, bridge_z - 0.074)):
        add_cyl(f"Knob_{kx:.3f}", 0.0105, 0.012, (kx, y_front - 0.007, kz), black_mat, rot=(math.radians(90), 0, 0), bevel_caps=0.0012, segs=22)
    add_cyl("SwitchTip", 0.005, 0.014, (0.068, y_front - 0.009, bridge_z - 0.032), pg_mat, rot=(math.radians(74), 0, 0), bevel_caps=0.0015, segs=12)

    _build_modular_strat_pickups(y_front - 0.0024, bridge_z, pg_mat, hw_mat, black_mat, default_pk="hh_active")
    bridge_pivot = ensure_empty("BridgePivot", (0.0, y_front, bridge_z))
    x_saddles = [-0.026 + (i / 5.0) * 0.052 for i in range(6)]
    x_nuts = [-0.0175 + (i / 5.0) * 0.0350 for i in range(6)]
    _build_modular_bridges(bridge_pivot, x_saddles, -0.0052, hw_mat, black_mat, pg_mat, default_kind="tom")

    w_nut, w_heel, fb_edge_t, fb_rad = 0.0430, 0.0565, 0.0052, 0.3048
    build_c_profile_neck("Neck", z_heel, nut_z, y_front, w_nut, w_heel, neck_mat)
    build_cambered_fretboard("Fretboard", z_heel - 0.008, nut_z, y_front, fb_edge_t, w_nut, w_heel, fb_rad, fb_mat)
    y_surf_fn = lambda x, z: fb_surface_y(x, z, z_heel - 0.008, nut_z, y_front, fb_edge_t, w_nut, w_heel, fb_rad)
    _build_frets_and_dots(bridge_z, scale_len, z_heel, nut_z, w_nut, w_heel, y_surf_fn, 22, hw_mat, pearl_mat, "trapezoid")
    _build_modular_nuts(nut_z, y_front - fb_edge_t, w_nut, bone_mat, hw_mat, black_mat, "open_nut")

    hs_ctrl = [(-0.022, 0.0), (0.022, 0.0), (0.033, 0.032), (0.029, 0.136), (0.012, 0.178), (0.0, 0.186), (-0.012, 0.178), (-0.029, 0.136), (-0.033, 0.032)]
    peg_wrap_pts = _build_tilted_headstock_and_tuners(hs_ctrl, nut_z, y_front + 0.003, 13.0, True, neck_mat, hw_mat, str_mat)
    _emit_strings_and_markers(scale_len, bridge_z, nut_z, y_front, y_front - 0.0088, x_saddles, x_nuts, y_surf_fn, peg_wrap_pts, str_mat, (0.0, 0.02, z_heel), (-0.155, 0.0, 0.012))
    export_glb("guitar_v.glb")


def build_acoustic() -> None:
    """Build hollow Sitka spruce / mahogany 25.4" Dreadnought w/ rosette, recessed soundhole, saddle & bridge pins."""
    clear_scene()
    spruce = make_mat("SpruceTop", (0.82, 0.62, 0.36, 1.0), roughness=0.26)
    mahog = make_mat("MahoganySides", (0.44, 0.21, 0.12, 1.0), roughness=0.34)
    neck_mat = make_mat("NeckMat", (0.44, 0.21, 0.12, 1.0), roughness=0.36)
    fb_mat = make_mat("FretboardMat", (0.16, 0.11, 0.09, 1.0), roughness=0.44)
    hw_mat = make_mat("Chrome", (0.86, 0.88, 0.91, 1.0), roughness=0.16, metallic=0.92)
    str_mat = make_mat("BronzeStr", (0.82, 0.62, 0.32, 1.0), roughness=0.22, metallic=0.90)
    pg_mat = make_mat("Pickguard", (0.36, 0.12, 0.08, 1.0), roughness=0.24)
    dark_cav = make_mat("SoundholeCavity", (0.03, 0.02, 0.02, 1.0), roughness=0.95)
    bone_mat = make_mat("BoneNut", (0.95, 0.93, 0.86, 1.0), roughness=0.32)
    pearl_mat = make_mat("PearlInlay", (0.93, 0.94, 0.90, 1.0), roughness=0.20)
    rosette_mat = make_mat("RosetteRing", (0.68, 0.44, 0.22, 1.0), roughness=0.30)

    scale_len = 0.64516  # 25.4"
    depth = 0.104
    y_top = -depth * 0.5  # -0.052
    bridge_z = 0.162
    nut_z = bridge_z + scale_len  # 0.80716
    z_heel = bridge_z + scale_len * (2.0 ** (-14.0 / 12.0))  # exact 14th-fret body join (~0.449)!

    ctrl = [
        (0.0, 0.000), (0.126, 0.014), (0.194, 0.086), (0.190, 0.188),
        (0.132, 0.272), (0.156, 0.364), (0.138, 0.448), (0.074, 0.486),
        (0.0, 0.492), (-0.074, 0.486), (-0.138, 0.448), (-0.156, 0.364),
        (-0.132, 0.272), (-0.190, 0.188), (-0.194, 0.086), (-0.126, 0.014),
    ]
    pts = catmull_rom_closed(ctrl, 8)
    build_contoured_body("AcousticBox", pts, depth, mahog, back_mat=mahog, edge_radius=0.0040)
    build_extruded_xz("SpruceTop", pts, 0.0036, spruce, y_center=y_top - 0.0018, bevel=0.0008)
    y_surf_top = y_top - 0.0036

    # Recessed Soundhole + True Proud Annulus Rosette + Teardrop Tortoise Pickguard (clear of 19th-fret tongue)
    sh_z = 0.326
    add_cyl("Soundhole", 0.048, 0.005, (0.0, y_surf_top + 0.0010, sh_z), dark_cav, rot=(math.radians(90), 0, 0), segs=36)
    bm_r = bmesh.new()
    segs_r = 40
    r_in, r_out = 0.0495, 0.0585
    y_ros = y_surf_top - 0.0012
    verts_in_f = [bm_r.verts.new((r_in * math.cos(2 * math.pi * k / segs_r), y_ros, sh_z + r_in * math.sin(2 * math.pi * k / segs_r))) for k in range(segs_r)]
    verts_out_f = [bm_r.verts.new((r_out * math.cos(2 * math.pi * k / segs_r), y_ros, sh_z + r_out * math.sin(2 * math.pi * k / segs_r))) for k in range(segs_r)]
    for k in range(segs_r):
        nk = (k + 1) % segs_r
        bm_r.faces.new((verts_in_f[k], verts_out_f[k], verts_out_f[nk], verts_in_f[nk]))
    bmesh.ops.recalc_face_normals(bm_r, faces=bm_r.faces)
    m_r = bpy.data.meshes.new("RosetteRing_Mesh")
    bm_r.to_mesh(m_r)
    bm_r.free()
    o_r = bpy.data.objects.new("RosetteRing", m_r)
    bpy.context.collection.objects.link(o_r)
    assign_mat(o_r, rosette_mat)

    pg_ctrl = [
        (0.052, 0.322), (0.056, 0.360), (0.036, 0.388), (0.068, 0.368),
        (0.106, 0.318), (0.114, 0.264), (0.092, 0.230), (0.064, 0.248), (0.054, 0.290),
    ]
    build_extruded_xz("Pickguard", catmull_rom_closed(pg_ctrl, 4), 0.0014, pg_mat, y_center=y_surf_top - 0.0008, bevel=0.0003)

    # Sculpted Belly Bridge + Compensated Bone Saddle + 6 Bridge Pins
    bridge_pivot = ensure_empty("BridgePivot", (0.0, y_surf_top, bridge_z))
    add_box("Bridge", (0.148, 0.0075, 0.032), (0.0, -0.0038, -0.004), fb_mat, bevel=0.0022, parent=bridge_pivot)
    add_box("AcousticSaddle", (0.072, 0.0045, 0.0032), (0.0, -0.0085, 0.001), bone_mat, rot=(0, math.radians(-3.2), 0), bevel=0.0005, parent=bridge_pivot)
    x_saddles = [-0.027 + (i / 5.0) * 0.054 for i in range(6)]
    x_nuts = [-0.018 + (i / 5.0) * 0.036 for i in range(6)]
    for i, sx in enumerate(x_saddles):
        add_cyl(f"BridgePin_{i}", 0.0026, 0.0036, (sx, -0.0085, -0.011), bone_mat, rot=(math.radians(90), 0, 0), bevel_caps=0.0010, segs=10, parent=bridge_pivot)

    add_cyl("StrapBtn_Lower", 0.0065, 0.011, (0.0, 0.0, -0.004), hw_mat, bevel_caps=0.0015, segs=14)

    w_nut, w_heel, fb_edge_t, fb_rad = 0.0445, 0.0565, 0.0055, 0.4064  # 16" acoustic radius
    z_fb_end = z_heel - 0.046  # stops cleanly tangent to soundhole rosette (~0.403m)!
    build_c_profile_neck("Neck", z_heel + 0.012, nut_z, y_surf_top + 0.0015, w_nut, w_heel, neck_mat)
    build_cambered_fretboard("Fretboard", z_fb_end, nut_z, y_surf_top + 0.0015, fb_edge_t, w_nut, w_heel, fb_rad, fb_mat)
    y_surf_fn = lambda x, z: fb_surface_y(x, z, z_fb_end, nut_z, y_surf_top + 0.0015, fb_edge_t, w_nut, w_heel, fb_rad)
    _build_frets_and_dots(bridge_z, scale_len, z_fb_end + 0.008, nut_z, w_nut, w_heel, y_surf_fn, 19, hw_mat, pearl_mat, "dots")
    _build_modular_nuts(nut_z, y_surf_top - fb_edge_t + 0.0015, w_nut, bone_mat, hw_mat, fb_mat, "open_nut")

    hs_ctrl = [(-0.022, 0.0), (0.022, 0.0), (0.036, 0.038), (0.034, 0.155), (0.0, 0.162), (-0.034, 0.155), (-0.036, 0.038)]
    peg_wrap_pts = _build_tilted_headstock_and_tuners(hs_ctrl, nut_z, y_surf_top + 0.003, 13.0, True, neck_mat, hw_mat, str_mat, btn_mat=bone_mat)
    _emit_strings_and_markers(scale_len, bridge_z, nut_z, y_surf_top, y_surf_top - 0.0110, x_saddles, x_nuts, y_surf_fn, peg_wrap_pts, str_mat, (0.0, 0.015, z_heel), (0.0, 0.0, -0.004))
    export_glb("guitar_acoustic.glb")


def build_refined_wall_mount() -> None:
    """Build padded steel/hardwood wall hanger with deep 13.5 cm yoke clear for both electrics & acoustics."""
    clear_scene()
    wood = make_mat("MountWood", (0.28, 0.16, 0.10, 1.0), roughness=0.45)
    metal = make_mat("StandMetal", (0.14, 0.15, 0.17, 1.0), roughness=0.35, metallic=0.84)
    foam = make_mat("MountFoam", (0.07, 0.07, 0.08, 1.0), roughness=0.88)
    add_box("WallPlate", (0.095, 0.022, 0.125), (0.0, 0.011, 0.06), wood, bevel=0.005)
    add_cyl("StemPlate", 0.014, 0.008, (0.0, -0.004, 0.06), metal, rot=(math.radians(90), 0, 0), segs=16)
    add_segment("Stem", (0.0, 0.0, 0.06), (0.0, -0.125, 0.06), 0.008, foam, segs=12)
    for sx in (-0.027, 0.027):
        add_segment(f"Fork_{sx}", (sx * 0.62, -0.125, 0.06), (sx, -0.172, 0.068), 0.008, foam, segs=12)
        add_cyl(f"ForkCap_{sx}", 0.010, 0.009, (sx, -0.175, 0.072), foam, rot=(math.radians(70), 0, 0), bevel_caps=0.003, segs=12)
    export_glb("wall_mount.glb")


def build_refined_guitar_stand() -> None:
    """Build a crisp padded tubular A-frame stand contoured precisely around guitar body depth."""
    clear_scene()
    metal = make_mat("StandMetal", (0.14, 0.15, 0.17, 1.0), roughness=0.35, metallic=0.84)
    foam = make_mat("StandFoam", (0.06, 0.06, 0.07, 1.0), roughness=0.88)
    rubber = make_mat("StandRubber", (0.04, 0.04, 0.04, 1.0), roughness=0.92)

    hinge_y = 0.004
    hinge_z = 0.382
    for sx in (-1.0, 1.0):
        # Rubber non-slip floor foot + tubular front A-leg
        add_cyl(f"FootFront_{sx}", 0.017, 0.026, (sx * 0.155, -0.105, 0.013), rubber, bevel_caps=0.003, segs=16)
        add_segment(f"FrontLeg_{sx}", (sx * 0.155, -0.105, 0.015), (sx * 0.062, hinge_y, hinge_z), 0.011, metal, segs=14)
        # Forward foam cradle arms embracing the lower body bout flush at (-0.032..-0.148)
        add_segment(f"CradleArm_{sx}", (sx * 0.138, -0.028, 0.062), (sx * 0.118, -0.150, 0.042), 0.015, foam, segs=14)
        add_segment(f"CradleTip_{sx}", (sx * 0.118, -0.150, 0.042), (sx * 0.118, -0.164, 0.096), 0.015, foam, segs=14)
        add_cyl(f"CradleCap_{sx}", 0.015, 0.012, (sx * 0.118, -0.164, 0.100), rubber, bevel_caps=0.004, segs=14)

    add_cyl("FootBack", 0.017, 0.026, (0.0, 0.215, 0.013), rubber, bevel_caps=0.003, segs=16)
    add_segment("BackLeg", (0.0, 0.215, 0.015), (0.0, hinge_y + 0.015, hinge_z), 0.011, metal, segs=14)
    add_segment("HingeBar", (-0.072, hinge_y, hinge_z), (0.072, hinge_y, hinge_z), 0.013, metal, segs=14)
    add_box("BackYoke", (0.145, 0.028, 0.042), (0.0, hinge_y - 0.018, hinge_z), foam, bevel=0.007)
    export_glb("guitar_stand.glb")


def build_refined_guitar_case() -> None:
    """Build a hardshell electric/acoustic guitar case with contoured crimson velvet neck cradle."""
    clear_scene()
    shell = make_mat("CaseShell", (0.13, 0.11, 0.10, 1.0), roughness=0.62)
    velvet = make_mat("CasePlush", (0.38, 0.08, 0.11, 1.0), roughness=0.92)
    latch = make_mat("Latch", (0.86, 0.74, 0.36, 1.0), roughness=0.22, metallic=0.90)
    leather = make_mat("LeatherTrim", (0.18, 0.12, 0.09, 1.0), roughness=0.58)

    add_box("CaseBack", (0.42, 0.072, 1.07), (0.0, 0.036, 0.535), shell, bevel=0.012)
    add_box("CasePlushLiner", (0.37, 0.016, 1.01), (0.0, -0.002, 0.535), velvet, bevel=0.003)
    # Plush neck support pillow + accessory compartment divider inside case
    add_box("NeckPillow", (0.12, 0.042, 0.12), (0.0, -0.018, 0.58), velvet, bevel=0.006)
    for sx in (-0.195, 0.195):
        add_box(f"CaseSide_{sx}", (0.030, 0.080, 1.07), (sx, 0.0, 0.535), shell, bevel=0.006)
    add_box("CaseBottomWall", (0.42, 0.080, 0.030), (0.0, 0.0, 0.015), shell, bevel=0.006)
    add_box("CaseTopWall", (0.42, 0.080, 0.030), (0.0, 0.0, 1.055), shell, bevel=0.006)
    add_box("Handle", (0.028, 0.042, 0.155), (0.224, 0.0, 0.535), leather, bevel=0.008)

    lid_pivot = ensure_empty("CaseLidPivot", (-0.21, -0.042, 0.535))
    add_box("CaseLid", (0.42, 0.046, 1.07), (0.21, -0.023, 0.0), shell, bevel=0.012, parent=lid_pivot)
    for lz in (-0.33, 0.0, 0.33):
        add_box(f"Latch_{lz}", (0.018, 0.028, 0.044), (0.415, -0.008, lz), latch, bevel=0.003, parent=lid_pivot)
    export_glb("guitar_case.glb")


def export_glb(filename: str) -> None:
    out_path = OUT_DIR / filename
    root_name = Path(filename).stem
    root = ensure_empty(root_name, (0.0, 0.0, 0.0))
    for obj in list(bpy.context.scene.objects):
        if obj != root and obj.parent is None:
            parent_keep_local(obj, root)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(
        filepath=str(out_path),
        export_format="GLB",
        use_selection=True,
        export_apply=False,
        export_materials="EXPORT",
    )
    tris = sum(len(o.data.polygons) for o in bpy.data.objects if o.type == "MESH")
    print(f"Exported {out_path.name} (tris={tris})")


if __name__ == "__main__":
    strat_only = "--strat-only" in sys.argv
    build_reference_stratocaster()
    build_refined_guitar_stand()
    build_refined_guitar_case()
    build_refined_wall_mount()
    if not strat_only:
        build_telecaster()
        build_les_paul()
        build_superstrat(is_tod10=False)
        build_superstrat(is_tod10=True)
        build_flying_v()
        build_acoustic()
    print("Guitar Pro Blender build complete (strat_only=%s)." % strat_only)
