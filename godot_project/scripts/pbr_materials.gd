class_name PBRMaterials
extends RefCounted

## Reusable Physically Based Rendering (PBR) Material Library.
## Loads 1K Poly Haven CC0 texture sets (albedo, normal, roughness, AO) and caches
## shared StandardMaterial3D resources to minimize GPU state changes and memory.

const PBR_ROOT := "res://assets/textures/pbr/"

static var _tex_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}


static func _load_tex(kind: String, map_name: String) -> Texture2D:
	var cache_key := "%s/%s" % [kind, map_name]
	if _tex_cache.has(cache_key):
		return _tex_cache[cache_key] as Texture2D
	for ext in ["jpg", "png"]:
		var path := "%s%s/%s.%s" % [PBR_ROOT, kind, map_name, ext]
		if ResourceLoader.exists(path):
			var tex := load(path) as Texture2D
			if tex != null:
				_tex_cache[cache_key] = tex
				return tex
	return null


static func get_material(
	kind: String,
	tint: Color = Color.WHITE,
	uv_scale: float = 0.5,
	world_triplanar: bool = true,
	rough_mult: float = 1.0,
	metallic: float = 0.0,
	normal_scale: float = 0.85
) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f|%.2f|%.2f|%d|%.2f|%.2f" % [
		kind, tint.r, tint.g, tint.b, uv_scale, int(world_triplanar), rough_mult, metallic
	]
	if _mat_cache.has(key):
		return _mat_cache[key] as StandardMaterial3D

	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.metallic = metallic
	m.roughness = rough_mult
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var alb := _load_tex(kind, "albedo")
	if alb != null:
		m.albedo_texture = alb

	var nrm := _load_tex(kind, "normal")
	if nrm != null:
		m.normal_enabled = true
		m.normal_texture = nrm
		m.normal_scale = normal_scale

	var rgh := _load_tex(kind, "roughness")
	if rgh != null:
		m.roughness_texture = rgh
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED

	var ao := _load_tex(kind, "ao")
	if ao != null:
		m.ao_enabled = true
		m.ao_texture = ao
		m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.ao_light_affect = 0.55

	m.uv1_triplanar = true
	m.uv1_world_triplanar = world_triplanar
	m.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)

	_mat_cache[key] = m
	return m


static func get_preset(name: String) -> StandardMaterial3D:
	match name:
		"asphalt":
			return get_material("asphalt", Color(0.86, 0.86, 0.88), 0.35, true, 1.0, 0.0, 0.75)
		"concrete":
			return get_material("concrete", Color(0.94, 0.93, 0.90), 0.42, true, 1.0, 0.0, 0.65)
		"brick":
			return get_material("brick", Color(0.96, 0.92, 0.90), 0.45, true, 1.0, 0.0, 0.90)
		"stucco_ext":
			return get_material("stucco", Color(1.06, 1.01, 0.93), 0.45, true, 0.95, 0.0, 0.38)
		"wall_int":
			return get_material("stucco", Color(1.24, 1.22, 1.18), 0.72, true, 0.92, 0.0, 0.14)
		"hardwood":
			return get_material("hardwood", Color(0.96, 0.92, 0.88), 0.58, true, 0.78, 0.0, 0.55)
		"tile":
			return get_material("tile", Color(0.92, 0.92, 0.92), 0.52, true, 0.85, 0.0, 0.60)
		"carpet":
			return get_material("fabric", Color(0.28, 0.30, 0.36), 1.60, true, 1.0, 0.0, 0.35)
		"leather":
			return get_material("leather", Color(0.85, 0.80, 0.76), 1.10, false, 0.85, 0.0, 0.55)
		"guitar_wood":
			return get_material("guitar_wood", Color(0.92, 0.82, 0.72), 1.15, false, 0.62, 0.0, 0.50)
		"tonewood_walnut":
			return get_material("tonewood_walnut", Color(0.88, 0.80, 0.74), 1.25, false, 0.42, 0.0, 0.45)
		"bark":
			return get_material("bark", Color(0.92, 0.90, 0.88), 0.90, false, 0.98, 0.0, 0.95)
		"bark_shade":
			return get_material("bark_shade", Color(0.92, 0.90, 0.88), 0.85, false, 0.96, 0.0, 0.92)
		"painted_wall":
			return get_material("painted_wall", Color(1.04, 1.02, 0.99), 0.52, true, 0.88, 0.0, 0.28)
		"soil":
			return get_material("soil", Color(0.88, 0.84, 0.80), 0.55, true, 0.98, 0.0, 0.90)
		"leaves":
			return get_material("leaves", Color(0.85, 0.94, 0.82), 0.70, true, 0.86, 0.0, 0.72)
		"aluminum":
			var al := get_material("metal_steel", Color(0.84, 0.86, 0.89), 1.20, true, 0.34, 0.90, 0.24)
			al.anisotropy_enabled = true
			al.anisotropy = 0.55
			return al
		"chrome":
			var ch := StandardMaterial3D.new()
			ch.albedo_color = Color(0.91, 0.93, 0.95)
			ch.metallic = 0.98
			ch.roughness = 0.09
			ch.clearcoat_enabled = true
			ch.clearcoat = 0.45
			ch.clearcoat_roughness = 0.06
			return ch
		"nickel":
			var nk := StandardMaterial3D.new()
			nk.albedo_color = Color(0.88, 0.86, 0.81)
			nk.metallic = 0.94
			nk.roughness = 0.16
			return nk
		"plastic":
			var pl := StandardMaterial3D.new()
			pl.albedo_color = Color(0.14, 0.15, 0.17)
			pl.metallic = 0.02
			pl.roughness = 0.34
			return pl
		"rubber":
			var rb := StandardMaterial3D.new()
			rb.albedo_color = Color(0.06, 0.06, 0.07)
			rb.metallic = 0.0
			rb.roughness = 0.92
			return rb
		"steel":
			return get_material("metal_steel", Color(0.86, 0.88, 0.90), 0.85, true, 0.42, 0.88, 0.45)
		"grass":
			return get_material("grass", Color(0.82, 0.92, 0.78), 0.32, true, 1.0, 0.0, 0.70)
		"glass":
			var gm := StandardMaterial3D.new()
			gm.albedo_color = Color(0.55, 0.74, 0.86, 0.32)
			gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			gm.roughness = 0.08
			gm.metallic = 0.15
			return gm
	return get_material("stucco", Color.WHITE, 0.5, true)
