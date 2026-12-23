class_name GuitarCatalog
extends RefCounted

## Unified guitar visual customization catalog & 36-instrument store inventory.
## Distinguishes cosmetic components (visual finish, pickguard, fretboard wood,
## hardware plating, pickup covers) from engineering parameters passed to Python
## (body/scale, neck CTE, bridge type, nut friction, tuners, string alloy, gauge).

const BODIES: Array[Dictionary] = [
	{"id": "lp", "name": "Les Paul Single-Cut (24.75\")", "glb": "res://assets/models/guitar_lp.glb", "scale": "24.75\" (0.629 m)", "style": "lp", "cost": 0, "freq": 196.00},
	{"id": "strat", "name": "Strat Double-Cut (25.50\")", "glb": "res://assets/models/guitar_strat.glb", "scale": "25.50\" (0.648 m)", "style": "strat", "cost": 0, "freq": 246.94},
	{"id": "tele", "name": "Telecaster Single-Cut (25.50\")", "glb": "res://assets/models/guitar_tele.glb", "scale": "25.50\" (0.648 m)", "style": "tele", "cost": 0, "freq": 220.00},
	{"id": "superstrat", "name": "Modern Superstrat (25.50\")", "glb": "res://assets/models/guitar_superstrat.glb", "scale": "25.50\" (0.648 m)", "style": "superstrat", "cost": 40, "freq": 293.66},
	{"id": "tod10", "name": "Tim Henson AZ Signature (25.50\")", "glb": "res://assets/models/guitar_tod10.glb", "scale": "25.50\" (0.648 m)", "style": "tod10", "cost": 160, "freq": 293.66},
	{"id": "flyingv", "name": "Arrowhead Flying V (24.75\")", "glb": "res://assets/models/guitar_v.glb", "scale": "24.75\" (0.629 m)", "style": "flyingv", "cost": 60, "freq": 329.63},
]

const FINISHES: Array[Dictionary] = [
	{"id": "cherry_sunburst", "name": "Heritage Cherry Sunburst", "color": Color(0.68, 0.16, 0.10), "edge": Color(0.16, 0.04, 0.03), "tex": "flame", "rough": 0.12, "metal": 0.08, "cost": 0},
	{"id": "lake_placid", "name": "Lake Placid Blue Metallic", "color": Color(0.16, 0.42, 0.72), "tex": "flake", "rough": 0.14, "metal": 0.62, "cost": 0},
	{"id": "butterscotch", "name": "Butterscotch Blonde", "color": Color(0.86, 0.66, 0.24), "edge": Color(0.68, 0.46, 0.14), "tex": "grain", "rough": 0.18, "metal": 0.04, "cost": 0},
	{"id": "olympic_white", "name": "Olympic White", "color": Color(0.92, 0.90, 0.84), "rough": 0.16, "metal": 0.04, "cost": 0},
	{"id": "classic_silver", "name": "Classic Metallic Silver (TOD10)", "color": Color(0.78, 0.80, 0.84), "tex": "flake", "rough": 0.12, "metal": 0.78, "cost": 55},
	{"id": "black_quilt", "name": "Black Quilted Burst", "color": Color(0.24, 0.26, 0.30), "edge": Color(0.05, 0.06, 0.08), "tex": "burl", "rough": 0.12, "metal": 0.18, "cost": 0},
	{"id": "emerald_burst", "name": "Emerald Flame Burst", "color": Color(0.12, 0.56, 0.42), "edge": Color(0.04, 0.14, 0.10), "tex": "flame", "rough": 0.13, "metal": 0.20, "cost": 0},
	{"id": "nebula_violet", "name": "Cosmic Violet Quilt", "color": Color(0.46, 0.24, 0.70), "edge": Color(0.10, 0.04, 0.18), "tex": "burl", "rough": 0.13, "metal": 0.28, "cost": 40},
	{"id": "goldtop", "name": "Vintage Goldtop", "color": Color(0.82, 0.65, 0.28), "tex": "flake", "rough": 0.16, "metal": 0.72, "cost": 40},
	{"id": "crimson_velvet", "name": "Crimson Metallic", "color": Color(0.58, 0.09, 0.16), "tex": "flake", "rough": 0.13, "metal": 0.62, "cost": 35},
	{"id": "surf_green", "name": "SoCal Surf Green", "color": Color(0.48, 0.80, 0.70), "rough": 0.16, "metal": 0.06, "cost": 25},
	{"id": "obsidian", "name": "Obsidian Mirror Satin", "color": Color(0.06, 0.07, 0.09), "rough": 0.12, "metal": 0.35, "cost": 45},
	{"id": "natural_spruce", "name": "Natural Sitka Spruce", "color": Color(0.86, 0.68, 0.42), "edge": Color(0.70, 0.50, 0.26), "tex": "grain", "rough": 0.22, "metal": 0.0, "cost": 0},
	{"id": "cerulean_burl", "name": "Cerulean Black Burst (Poplar Burl)", "color": Color(0.11, 0.48, 0.66), "edge": Color(0.05, 0.07, 0.11), "tex": "burl", "rough": 0.14, "metal": 0.26, "cost": 55},
	{"id": "charcoal_burl", "name": "Charcoal Black Burst (Poplar Burl)", "color": Color(0.46, 0.48, 0.52), "edge": Color(0.06, 0.07, 0.09), "tex": "burl", "rough": 0.15, "metal": 0.24, "cost": 50},
	{"id": "tiger_eye", "name": "Amber Tiger Eye Flame", "color": Color(0.86, 0.54, 0.16), "edge": Color(0.20, 0.08, 0.04), "tex": "flame", "rough": 0.14, "metal": 0.22, "cost": 50},
	{"id": "sapphire_fade", "name": "Sapphire Nebula Burst", "color": Color(0.16, 0.34, 0.84), "edge": Color(0.05, 0.07, 0.18), "tex": "burl", "rough": 0.14, "metal": 0.32, "cost": 55},
	{"id": "dragon_emerald", "name": "Dragon Emerald Burl", "color": Color(0.10, 0.58, 0.42), "edge": Color(0.04, 0.10, 0.08), "tex": "burl", "rough": 0.15, "metal": 0.25, "cost": 55},
	{"id": "sunset_rose", "name": "USC Cardinal Flame Burst", "color": Color(0.76, 0.18, 0.18), "edge": Color(0.22, 0.05, 0.06), "tex": "flame", "rough": 0.15, "metal": 0.20, "cost": 45},
	{"id": "arctic_pearl", "name": "Arctic Frost Pearl", "color": Color(0.86, 0.92, 0.96), "edge": Color(0.56, 0.68, 0.78), "tex": "flame", "rough": 0.12, "metal": 0.42, "cost": 45},
	{"id": "dark_matter", "name": "BO3 Dark Matter (Animated Mastery)", "color": Color(0.56, 0.14, 0.92), "edge": Color(0.05, 0.02, 0.12), "shader": "dark_matter", "rough": 0.10, "metal": 0.55, "cost": 180},
	{"id": "orion_cosmic", "name": "Orion Cosmic (Animated Mastery)", "color": Color(0.24, 0.46, 0.98), "edge": Color(0.04, 0.03, 0.14), "shader": "orion_cosmic", "rough": 0.10, "metal": 0.60, "cost": 165},
	{"id": "damascus_wave", "name": "Damascus Wave (Animated Mastery)", "color": Color(0.10, 0.58, 0.96), "edge": Color(0.88, 0.16, 0.34), "shader": "damascus_wave", "rough": 0.12, "metal": 0.78, "cost": 150},
	{"id": "crimson_aether", "name": "Dark Aether Crimson (Animated Mastery)", "color": Color(0.92, 0.12, 0.24), "edge": Color(0.08, 0.02, 0.04), "shader": "crimson_aether", "rough": 0.12, "metal": 0.52, "cost": 170},
	{"id": "solar_gold", "name": "Solar Diamond Gold (Animated Mastery)", "color": Color(1.00, 0.78, 0.18), "edge": Color(0.32, 0.16, 0.02), "shader": "solar_gold", "rough": 0.08, "metal": 0.94, "cost": 195},
]

const PICKGUARDS: Array[Dictionary] = [
	{"id": "cream", "name": "Vintage Cream", "color": Color(0.94, 0.92, 0.86), "visible": true, "cost": 0},
	{"id": "black_pg", "name": "Matte Black 3-Ply", "color": Color(0.09, 0.09, 0.11), "visible": true, "cost": 0},
	{"id": "tortoise", "name": "Red Tortoiseshell", "color": Color(0.42, 0.14, 0.10), "visible": true, "cost": 15},
	{"id": "mint", "name": "Mint Green Aged", "color": Color(0.80, 0.90, 0.83), "visible": true, "cost": 15},
	{"id": "pearl", "name": "White Pearloid", "color": Color(0.96, 0.96, 0.98), "visible": true, "cost": 25},
	{"id": "none_pg", "name": "No Pickguard (Exposed Top)", "color": Color(0.1, 0.1, 0.1), "visible": false, "cost": 0},
]

const FRETBOARDS: Array[Dictionary] = [
	{"id": "ebony", "name": "Jet Black Ebony", "color": Color(0.10, 0.10, 0.12), "cost": 0},
	{"id": "rosewood", "name": "Indian Rosewood", "color": Color(0.28, 0.16, 0.11), "cost": 0},
	{"id": "maple_fb", "name": "Satin Hard Maple", "color": Color(0.84, 0.71, 0.49), "cost": 0},
]

const HARDWARE: Array[Dictionary] = [
	{"id": "chrome", "name": "Polished Chrome", "color": Color(0.86, 0.88, 0.91), "rough": 0.16, "metal": 0.95, "cost": 0},
	{"id": "gold", "name": "Brushed Gold", "color": Color(0.89, 0.72, 0.34), "rough": 0.22, "metal": 0.92, "cost": 35},
	{"id": "black", "name": "Cosmo Black", "color": Color(0.20, 0.22, 0.26), "rough": 0.28, "metal": 0.80, "cost": 25},
]

const PICKUPS: Array[Dictionary] = [
	{"id": "hh_covered", "name": "Covered PAF Humbuckers (HH)", "cost": 0},
	{"id": "hh_active", "name": "Open-Coil Active Humbuckers (HH)", "cost": 25},
	{"id": "sss", "name": "Triple Alnico Single-Coil (SSS)", "cost": 0},
	{"id": "hss", "name": "Bridge Humbucker + 2 Singles (HSS)", "cost": 20},
]

const NECKS: Array[Dictionary] = [
	{"id": "mahogany", "name": "Mahogany (5.0 ppm/K)", "color": Color(0.36, 0.21, 0.14), "alpha": 5.0, "cost": 0},
	{"id": "maple", "name": "Hard Rock Maple (4.2 ppm/K)", "color": Color(0.84, 0.71, 0.50), "alpha": 4.2, "cost": 0},
	{"id": "roasted", "name": "Roasted Maple (3.1 ppm/K)", "color": Color(0.58, 0.40, 0.22), "alpha": 3.1, "cost": 45},
	{"id": "carbon", "name": "Carbon Composite (1.4 ppm/K)", "color": Color(0.16, 0.18, 0.22), "alpha": 1.4, "cost": 90},
]

const BRIDGES: Array[Dictionary] = [
	{"id": "tom", "name": "Fixed Tune-O-Matic + Stopbar", "floating": false, "cost": 0},
	{"id": "hardtail", "name": "Fixed String-Through Hardtail", "floating": false, "cost": 20},
	{"id": "trem", "name": "Floating 2-Point Tremolo", "floating": true, "cost": 0},
	{"id": "floyd", "name": "Floating Floyd Rose + Fine Tuners", "floating": true, "cost": 65},
	{"id": "evertune", "name": "Evertune Constant-Tension Bridge", "floating": false, "cost": 120},
]

const NUTS: Array[Dictionary] = [
	{"id": "open_nut", "name": "Open Slotted Nut", "cost": 0},
	{"id": "roller_nut", "name": "LSR Roller Nut (-75% friction)", "cost": 30},
	{"id": "locking_nut", "name": "Floyd Locking Nut Clamp", "cost": 55},
]

const TUNERS: Array[Dictionary] = [
	{"id": "standard_tuners", "name": "Standard 14:1 Die-Cast", "cost": 0},
	{"id": "locking_tuners", "name": "Precision 18:1 Locking", "cost": 40},
]

const STRINGS: Array[Dictionary] = [
	{"id": "nickel_steel", "name": "Nickel-Plated Steel (11.5 ppm/K)", "color": Color(0.84, 0.87, 0.90), "cost": 0},
	{"id": "stainless", "name": "Stainless Steel (14.5 ppm/K)", "color": Color(0.92, 0.94, 0.96), "cost": 0},
	{"id": "titanium", "name": "Titanium-Core Alloy (8.6 ppm/K)", "color": Color(0.70, 0.74, 0.78), "cost": 50},
	{"id": "invar", "name": "Invar-36 Aerospace (2.0 ppm/K)", "color": Color(0.56, 0.60, 0.66), "cost": 95},
]

const GAUGES: Array[Dictionary] = [
	{"id": "9-42", "name": "Super Light (.009 - .042)", "cost": 0},
	{"id": "10-46", "name": "Regular Light (.010 - .046)", "cost": 0},
	{"id": "11-52", "name": "Heavy Bottom (.011 - .052)", "cost": 0},
]


static func find_item(arr: Array[Dictionary], id: String) -> Dictionary:
	for row in arr:
		if str(row.get("id", "")) == id:
			return row
	return arr[0] if not arr.is_empty() else {}


static var _finish_materials: Dictionary = {}
static var _finish_textures: Dictionary = {}
static var _mastery_shaders: Dictionary = {}


static func _get_mastery_material(fin: Dictionary) -> ShaderMaterial:
	var kind := str(fin.get("shader", ""))
	if kind.is_empty():
		return null
	var fid := str(fin.get("id", kind))
	if _mastery_shaders.has(fid):
		return _mastery_shaders[fid] as ShaderMaterial

	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 color_a : source_color = vec3(0.55, 0.12, 0.95);
uniform vec3 color_b : source_color = vec3(0.06, 0.02, 0.14);
uniform vec3 color_accent : source_color = vec3(0.95, 0.22, 0.85);
uniform int mode = 0;
uniform float metal_val = 0.58;
uniform float rough_val = 0.10;
varying vec3 obj_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float wave_noise(vec2 p, float t) {
	float v = 0.0;
	v += sin(p.x * 2.1 + t * 0.9 + sin(p.y * 1.7 - t * 0.6) * 1.6);
	v += cos(p.y * 2.6 - t * 0.7 + sin(p.x * 1.9 + t * 0.5) * 1.4);
	v += sin((p.x + p.y) * 3.1 + t * 1.1) * 0.6;
	return v * 0.2 + 0.5;
}

void vertex() {
	obj_pos = VERTEX;
}

void fragment() {
	float t = TIME;
	vec2 p = obj_pos.xy * 7.5 + obj_pos.yz * 2.4;
	vec3 col = color_b;
	vec3 glow = vec3(0.0);

	if (mode == 0) {
		// BO3 Dark Matter: swirling cosmic violet/magenta nebula + bright plasma veins + starfield
		float n1 = wave_noise(p, t * 0.85);
		float n2 = wave_noise(p * 1.9 + vec2(3.7, -2.1), -t * 1.05);
		float swirl = clamp(n1 * 0.62 + n2 * 0.48, 0.0, 1.0);
		float vein = smoothstep(0.66, 0.90, swirl);
		float star_cell = hash21(floor(p * 18.0 + vec2(0.0, floor(t * 0.4))));
		vec2 star_uv = fract(p * 18.0 + vec2(0.0, floor(t * 0.4))) - 0.5;
		float star = smoothstep(0.96, 0.998, star_cell) * smoothstep(0.28, 0.04, length(star_uv));
		float pulse = 0.78 + 0.22 * sin(t * 2.4 + n1 * 4.0);
		col = mix(color_b, color_a, smoothstep(0.18, 0.82, swirl));
		col = mix(col, color_accent, vein * 0.85);
		glow = col * (0.65 + vein * 1.35) * pulse + vec3(0.75, 0.92, 1.0) * star * 2.2;
	} else if (mode == 1) {
		// Orion Cosmic: deep indigo nebula with flowing cyan/magenta/gold rivers & twinkling stars
		float n1 = wave_noise(p * 1.1, t * 0.6);
		float n2 = wave_noise(p * 2.2 - vec2(1.4, 2.8), -t * 0.75);
		vec3 neb = mix(vec3(0.06, 0.25, 0.95), vec3(0.86, 0.16, 0.82), smoothstep(0.25, 0.75, n1));
		neb = mix(neb, vec3(0.12, 0.92, 0.96), smoothstep(0.62, 0.92, n2) * 0.75);
		float star_cell = hash21(floor(p * 20.0));
		vec2 star_uv = fract(p * 20.0) - 0.5;
		float star = smoothstep(0.955, 0.998, star_cell) * smoothstep(0.28, 0.04, length(star_uv));
		col = mix(color_b, neb, smoothstep(0.22, 0.85, n1 * 0.7 + n2 * 0.35));
		glow = col * 0.9 + vec3(1.0, 0.96, 0.85) * star * (1.5 + 0.9 * sin(t * 4.0 + p.x * 5.0));
	} else if (mode == 2) {
		// Damascus Wave: flowing electric blue/crimson/teal topographic steel ripples
		float n = wave_noise(p * 1.35, t * 0.45);
		float bands = sin(n * 22.0 + t * 1.2) * 0.5 + 0.5;
		float thin = smoothstep(0.74, 0.95, bands);
		col = mix(vec3(0.05, 0.12, 0.28), color_a, smoothstep(0.15, 0.85, bands));
		col = mix(col, color_b, thin * 0.78);
		glow = col * (0.28 + thin * 0.55);
	} else if (mode == 3) {
		// Dark Aether Crimson: obsidian crystal with pulsing ruby/amber energy cracks
		float n1 = wave_noise(p * 1.5, t * 0.7);
		float n2 = wave_noise(p * 2.7, -t * 0.9);
		float crack = smoothstep(0.62, 0.88, abs(n1 - n2) * 2.1);
		float pulse = 0.72 + 0.28 * sin(t * 3.1 + n1 * 3.0);
		col = mix(color_b, color_a, crack);
		col = mix(col, vec3(1.0, 0.52, 0.12), smoothstep(0.78, 0.98, crack) * 0.75);
		glow = col * (0.45 + crack * 1.45) * pulse;
	} else {
		// Solar Diamond Gold: gleaming molten gold diamond facets with moving sheen
		vec2 dp = p * 7.0;
		vec2 cell = floor(dp);
		vec2 fuv = fract(dp) - 0.5;
		float rnd = hash21(cell);
		float facet_edge = smoothstep(0.48, 0.34, max(abs(fuv.x), abs(fuv.y)));
		float glint = smoothstep(0.42, 0.98, sin(t * 2.8 + rnd * 12.0 + p.x * 1.8) * 0.5 + 0.5);
		col = mix(color_b, color_a, (0.45 + 0.55 * rnd) * (0.82 + 0.18 * facet_edge));
		col = mix(col, vec3(1.0, 0.96, 0.75), glint * 0.65 * facet_edge);
		glow = col * (0.35 + glint * 0.85);
	}

	float fresnel = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
	ALBEDO = col;
	METALLIC = metal_val;
	ROUGHNESS = rough_val;
	EMISSION = glow + color_accent * fresnel * 0.55;
}
"""
	var smat := ShaderMaterial.new()
	smat.shader = sh
	var mode_idx := 0
	match kind:
		"dark_matter":
			mode_idx = 0
			smat.set_shader_parameter("color_a", Color(0.56, 0.12, 0.94))
			smat.set_shader_parameter("color_b", Color(0.04, 0.015, 0.10))
			smat.set_shader_parameter("color_accent", Color(0.96, 0.24, 0.88))
		"orion_cosmic":
			mode_idx = 1
			smat.set_shader_parameter("color_a", Color(0.22, 0.48, 0.98))
			smat.set_shader_parameter("color_b", Color(0.03, 0.02, 0.12))
			smat.set_shader_parameter("color_accent", Color(0.20, 0.92, 1.00))
		"damascus_wave":
			mode_idx = 2
			smat.set_shader_parameter("color_a", Color(0.10, 0.62, 0.98))
			smat.set_shader_parameter("color_b", Color(0.90, 0.14, 0.34))
			smat.set_shader_parameter("color_accent", Color(0.20, 0.90, 0.96))
		"crimson_aether":
			mode_idx = 3
			smat.set_shader_parameter("color_a", Color(0.92, 0.10, 0.22))
			smat.set_shader_parameter("color_b", Color(0.07, 0.02, 0.04))
			smat.set_shader_parameter("color_accent", Color(1.00, 0.36, 0.16))
		"solar_gold":
			mode_idx = 4
			smat.set_shader_parameter("color_a", Color(1.00, 0.78, 0.18))
			smat.set_shader_parameter("color_b", Color(0.32, 0.16, 0.02))
			smat.set_shader_parameter("color_accent", Color(1.00, 0.94, 0.62))
	smat.set_shader_parameter("mode", mode_idx)
	smat.set_shader_parameter("metal_val", float(fin.get("metal", 0.58)))
	smat.set_shader_parameter("rough_val", float(fin.get("rough", 0.10)))
	_mastery_shaders[fid] = smat
	return smat


static func _get_finish_texture(fin: Dictionary) -> Texture2D:
	var kind := str(fin.get("tex", ""))
	if kind.is_empty():
		return null
	var fid := str(fin.get("id", "default"))
	if _finish_textures.has(fid):
		return _finish_textures[fid] as Texture2D

	var sz := 512
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c_mid: Color = fin["color"]
	var c_edge: Color = fin.get("edge", c_mid.darkened(0.65))
	var seed_off := float(fid.hash() & 255) * 0.13
	for y in range(sz):
		var v := float(y) / float(sz - 1)
		for x in range(sz):
			var u := float(x) / float(sz - 1)
			# Soft teardrop radial burst mask (rich vivid center -> dark burst rim)
			var dx := (u - 0.5) * 2.1
			var dy := (v - 0.5) * 1.9
			var burst := clampf(sqrt(dx * dx + dy * dy), 0.0, 1.0)
			burst = smoothstep(0.22, 0.95, burst)
			var grain := 0.0
			if kind == "burl":
				var w1 := sin(u * 26.0 + sin(v * 16.0 + seed_off) * 2.6)
				var w2 := cos(v * 34.0 + sin(u * 21.0 - seed_off) * 2.2)
				var w3 := sin((u + v) * 44.0 + w1 * 1.8)
				var ring := sin((w1 * 0.5 + w2 * 0.5) * 5.0)
				grain = clampf(0.50 + 0.34 * (w1 * 0.45 + w2 * 0.35 + w3 * 0.20) + 0.20 * ring, 0.0, 1.0)
			elif kind == "grain":
				# Crisp quartersawn spruce / ash wood grain lines + subtle medullary rays
				var plank := sin(u * 120.0 + sin(v * 9.0 + seed_off) * 1.4) * 0.40
				var fine := sin(u * 260.0 + v * 16.0) * 0.16
				var cross_ray := sin(v * 90.0 + u * 8.0) * 0.06
				grain = clampf(0.52 + plank + fine + cross_ray, 0.0, 1.0)
				burst *= 0.30
			elif kind == "flake":
				# Subtle automotive metallic lacquer micro-flake (smooth satin-gloss reflection)
				var gx := floorf(u * 280.0)
				var gy := floorf(v * 280.0)
				var hval := fmod(sin(gx * 12.9898 + gy * 78.233 + seed_off) * 43758.5453, 1.0)
				var glint := smoothstep(0.78, 0.99, absf(hval))
				grain = clampf(0.76 + absf(hval) * 0.14 + glint * 0.12, 0.0, 1.0)
				burst *= 0.12
			else:
				# Crisp bookmatched flame maple stripes with fine vertical grain
				var wave := sin(v * 68.0 + sin(u * 8.0 + seed_off) * 1.6)
				var sharp_flame := signf(wave) * pow(absf(wave), 0.72)
				var fine_v := sin(u * 140.0 + seed_off) * 0.14
				grain = clampf(0.50 + 0.42 * sharp_flame + fine_v, 0.0, 1.0)
			var fig_col := c_mid.darkened(0.34 * (1.0 - grain)).lightened(0.24 * grain)
			var final_col := fig_col.lerp(c_edge, burst * 0.88)
			img.set_pixel(x, y, final_col)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_finish_textures[fid] = tex
	return tex


static func apply_visual_spec(root: Node3D, spec: Dictionary) -> void:
	if root == null:
		return
	var visual: Dictionary = spec.get("visual", {})
	var gear: Dictionary = spec.get("gear", {})
	var fin := find_item(FINISHES, str(visual.get("finish", "cherry_sunburst")))
	var pg := find_item(PICKGUARDS, str(visual.get("pickguard", "cream")))
	var fb := find_item(FRETBOARDS, str(visual.get("fretboard", "rosewood")))
	var hw := find_item(HARDWARE, str(visual.get("hardware", "chrome")))
	var pk_id := str(visual.get("pickups", "hh_covered"))
	var neck := find_item(NECKS, str(gear.get("neck", "mahogany")))
	var str_mat := find_item(STRINGS, str(gear.get("str_mat", "nickel_steel")))
	var is_floyd := str(gear.get("bridge", "tom")) == "floyd"
	var bridge_id := str(gear.get("bridge", "tom"))
	var nut_id := str(gear.get("nut", "open_nut"))
	var show_clamp := nut_id == "locking_nut" and bool(gear.get("nut_locked", true))

	# Toggle modular Bridge assemblies (falls back cleanly on single-bridge GLBs)
	for br_pair in [
		["trem", "BridgeAssembly_Trem"],
		["floyd", "BridgeAssembly_Floyd"],
		["hardtail", "BridgeAssembly_Hardtail"],
		["tom", "BridgeAssembly_TOM"],
		["evertune", "BridgeAssembly_Evertune"],
	]:
		var bn := root.find_child(str(br_pair[1]), true, false) as Node3D
		if bn != null:
			bn.visible = (str(br_pair[0]) == bridge_id)

	# Toggle modular Nut assemblies
	for nt_pair in [
		["open_nut", "NutAssembly_Open"],
		["roller_nut", "NutAssembly_Roller"],
		["locking_nut", "NutAssembly_Locking"],
	]:
		var nn := root.find_child(str(nt_pair[1]), true, false) as Node3D
		if nn != null:
			nn.visible = (str(nt_pair[0]) == nut_id)

	# Toggle modular Pickup configurations
	for pk_pair in [
		["sss", "Pickups_SSS"],
		["hss", "Pickups_HSS"],
		["hh_covered", "Pickups_HH_Covered"],
		["hh_active", "Pickups_HH_Active"],
	]:
		var pn := root.find_child(str(pk_pair[1]), true, false) as Node3D
		if pn != null:
			pn.visible = (str(pk_pair[0]) == pk_id)

	var clamp_node := root.find_child("NutClamps", true, false) as Node3D
	if clamp_node != null:
		clamp_node.visible = show_clamp
	for i in range(6):
		var fp := root.find_child("FinePivot_%d" % i, true, false) as Node3D
		if fp != null:
			fp.visible = is_floyd

	_recurse_apply(root, fin, pg, fb, hw, pk_id, neck, str_mat)


static func _load_wood_map(kind: String, map_name: String) -> Texture2D:
	return PBRMaterials._load_tex(kind, map_name)


static func _recurse_apply(
	node: Node,
	fin: Dictionary,
	pg: Dictionary,
	fb: Dictionary,
	hw: Dictionary,
	pk_id: String,
	neck: Dictionary,
	str_item: Dictionary
) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				var base := (mi.material_override if mi.material_override != null else mi.mesh.surface_get_material(s)) as StandardMaterial3D
				if base == null:
					continue
				var mname := base.resource_name
				var color := base.albedo_color
				var roughness := base.roughness
				var metallic := base.metallic
				var wood_kind := ""
				var extra_id := ""
				if mname.begins_with("BodyMat") or mname.begins_with("SpruceTop"):
					if fin.has("shader"):
						var mmat := _get_mastery_material(fin)
						if mmat != null:
							mi.set_surface_override_material(s, mmat)
							continue
					if mname == "BodyMatBack" and str(fin.get("tex", "")) in ["flame", "burl"]:
						# Dark natural mahogany/walnut back on burst finishes
						color = fin.get("edge", Color(0.18, 0.08, 0.05))
						wood_kind = "tonewood_mahogany"
						roughness = 0.22
						metallic = 0.04
					else:
						color = fin["color"]
						roughness = float(fin["rough"])
						metallic = float(fin["metal"])
						if str(fin.get("tex", "")) == "flame":
							wood_kind = "tonewood_flame"
						elif str(fin.get("tex", "")) in ["grain", "burl"]:
							wood_kind = "tonewood_spruce" if mname.begins_with("SpruceTop") else "tonewood_maple"
					extra_id = str(fin.get("id", "")) + "_" + mname
				elif mname.begins_with("NeckMat"):
					color = neck["color"]
					extra_id = str(neck.get("id", ""))
					if str(neck.get("id", "")) == "mahogany":
						wood_kind = "tonewood_mahogany"
						roughness = 0.34
					elif str(neck.get("id", "")) in ["maple", "roasted"]:
						wood_kind = "tonewood_maple"
						roughness = 0.32
					elif str(neck.get("id", "")) == "carbon":
						roughness = 0.24
						metallic = 0.28
				elif mname.begins_with("FretboardMat") or mname.begins_with("Ebony"):
					color = fb["color"]
					extra_id = str(fb.get("id", ""))
					if str(fb.get("id", "")) == "rosewood":
						wood_kind = "tonewood_rosewood"
						roughness = 0.44
					elif str(fb.get("id", "")) == "maple_fb":
						wood_kind = "tonewood_maple"
						roughness = 0.28
					else:
						wood_kind = "tonewood_rosewood"
						roughness = 0.36
				elif mname.begins_with("Pickguard"):
					mi.visible = bool(pg.get("visible", true))
					color = pg["color"]
				elif mname.begins_with("HardwareMat") or mname.begins_with("Chrome"):
					if mi.name.begins_with("Pickup"):
						if pk_id == "hh_active":
							color = Color(0.08, 0.09, 0.11)
							metallic = 0.25
							roughness = 0.40
						elif pk_id in ["sss", "hss"] and not mi.name.ends_with("_0"):
							color = Color(0.93, 0.91, 0.85)
							metallic = 0.05
							roughness = 0.32
						else:
							color = hw["color"]
							roughness = float(hw["rough"])
							metallic = float(hw["metal"])
					else:
						color = hw["color"]
						roughness = float(hw["rough"])
						metallic = float(hw["metal"])
				elif mname.begins_with("Cream") and mi.name.begins_with("Pickup"):
					if pk_id == "hh_active":
						color = Color(0.08, 0.09, 0.11)
					elif pk_id == "hh_covered":
						color = hw["color"]
						metallic = float(hw["metal"])
						roughness = float(hw["rough"])
					else:
						color = Color(0.94, 0.92, 0.86)
				elif mname.begins_with("StringMat") or mname.begins_with("BronzeStr"):
					color = str_item["color"]
				if color == base.albedo_color and roughness == base.roughness and metallic == base.metallic and wood_kind.is_empty():
					mi.set_surface_override_material(s, null)
					continue
				var key := [base.get_instance_id(), color, roughness, metallic, extra_id, wood_kind]
				if not _finish_materials.has(key):
					var finish := base.duplicate() as StandardMaterial3D
					var is_top := (mname == "BodyMat" or mname.begins_with("SpruceTop"))
					finish.albedo_color = Color.WHITE if (is_top and fin.has("tex")) else color
					if is_top:
						var ftex := _get_finish_texture(fin)
						if ftex != null:
							finish.albedo_texture = ftex
							finish.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
							finish.clearcoat_enabled = true
							finish.clearcoat = 0.68
							finish.clearcoat_roughness = 0.12
						elif float(fin.get("metal", 0.0)) < 0.45:
							finish.clearcoat_enabled = true
							finish.clearcoat = 0.52
							finish.clearcoat_roughness = 0.14
					if not wood_kind.is_empty():
						if not is_top and str(neck.get("id", "")) != "carbon":
							var alb := _load_wood_map(wood_kind, "albedo")
							if alb != null and not mname.begins_with("BodyMat"):
								finish.albedo_texture = alb
								finish.albedo_color = color if (mname.begins_with("FretboardMat") and str(fb.get("id", "")) == "ebony") else color.lightened(0.18)
						var nrm := _load_wood_map(wood_kind, "normal")
						if nrm != null:
							finish.normal_enabled = true
							finish.normal_texture = nrm
							finish.normal_scale = 0.32 if is_top else 0.48
						var rgh := _load_wood_map(wood_kind, "roughness")
						if rgh != null and not is_top:
							finish.roughness_texture = rgh
							finish.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
					finish.roughness = roughness
					finish.metallic = metallic
					_finish_materials[key] = finish
				mi.set_surface_override_material(s, _finish_materials[key])
	for c in node.get_children():
		_recurse_apply(c, fin, pg, fb, hw, pk_id, neck, str_item)


static func build_shop_catalog() -> Array[Dictionary]:
	## 36 distinct guitars across 6 base GLBs with finish, pickguard, hardware,
	## pickup, fretboard, bridge, neck, string alloy, gauge, and price variations.
	var configs: Array = [
		# Row 1: North Electric Hero Wall (12 guitars) — starter models <= $500, upgraded > $500!
		["lp_sunburst", "Les Paul Student Burst (Starter)", "lp", "cherry_sunburst", "cream", "rosewood", "chrome", "hh_covered", "mahogany", "tom", "open_nut", "standard_tuners", "nickel_steel", "10-46", 390, 196.00],
		["lp_goldtop", "Les Paul '57 Goldtop", "lp", "goldtop", "cream", "rosewood", "gold", "hh_covered", "mahogany", "tom", "roller_nut", "locking_tuners", "nickel_steel", "10-46", 620, 196.00],
		["lp_quilt", "Les Paul Black Quilt Evertune", "lp", "black_quilt", "black_pg", "ebony", "black", "hh_active", "roasted", "evertune", "locking_nut", "locking_tuners", "titanium", "10-46", 880, 196.00],
		["lp_crimson", "Les Paul Crimson Studio", "lp", "crimson_velvet", "black_pg", "ebony", "gold", "hh_covered", "mahogany", "hardtail", "roller_nut", "locking_tuners", "nickel_steel", "10-46", 590, 196.00],
		["strat_classic", "SoCal Student Strat (Starter)", "strat", "lake_placid", "cream", "rosewood", "chrome", "sss", "maple", "trem", "open_nut", "standard_tuners", "nickel_steel", "9-42", 320, 246.94],
		["strat_olympic", "Olympic White '62 Strat", "strat", "olympic_white", "tortoise", "rosewood", "chrome", "sss", "maple", "trem", "roller_nut", "locking_tuners", "nickel_steel", "10-46", 560, 246.94],
		["strat_surf", "Venice Surf Green Strat", "strat", "surf_green", "mint", "maple_fb", "chrome", "sss", "roasted", "trem", "roller_nut", "locking_tuners", "nickel_steel", "9-42", 595, 246.94],
		["strat_hss", "Pacifica HSS Pro Strat", "strat", "obsidian", "pearl", "ebony", "black", "hss", "roasted", "floyd", "locking_nut", "locking_tuners", "titanium", "9-42", 790, 246.94],
		["tele_butterscotch", "Butterscotch '52 Tele (Starter)", "tele", "butterscotch", "black_pg", "maple_fb", "chrome", "sss", "maple", "hardtail", "open_nut", "standard_tuners", "nickel_steel", "10-46", 350, 220.00],
		["tele_crimson", "Trojan Crimson Telecaster", "tele", "crimson_velvet", "pearl", "rosewood", "gold", "hss", "roasted", "hardtail", "roller_nut", "locking_tuners", "nickel_steel", "10-46", 615, 220.00],
		["tele_white", "Arctic Studio Evertune Tele", "tele", "olympic_white", "black_pg", "ebony", "black", "sss", "roasted", "evertune", "roller_nut", "locking_tuners", "stainless", "10-46", 740, 220.00],
		["tele_gold", "Del Mar Goldtop Tele", "tele", "goldtop", "tortoise", "rosewood", "gold", "hh_covered", "roasted", "hardtail", "roller_nut", "locking_tuners", "titanium", "11-52", 690, 220.00],
		# Row 2: West Metal, Superstrat & Offset Gallery (8 guitars)
		["ss_emerald", "Emerald Studio Evertune", "superstrat", "emerald_burst", "black_pg", "ebony", "black", "hh_active", "roasted", "evertune", "roller_nut", "locking_tuners", "stainless", "9-42", 785, 293.66],
		["ss_violet", "Cosmic Violet Shredder", "superstrat", "nebula_violet", "black_pg", "ebony", "chrome", "hh_active", "carbon", "floyd", "locking_nut", "locking_tuners", "titanium", "9-42", 920, 293.66],
		["ss_obsidian", "Midnight Floyd Superstrat", "superstrat", "obsidian", "black_pg", "maple_fb", "black", "hss", "roasted", "floyd", "locking_nut", "locking_tuners", "titanium", "9-42", 830, 293.66],
		["ss_blue", "Laguna Starter Superstrat (Starter)", "superstrat", "lake_placid", "pearl", "ebony", "chrome", "hss", "maple", "trem", "open_nut", "standard_tuners", "nickel_steel", "10-46", 475, 293.66],
		["v_carbon", "Aero Carbon Evertune V", "flyingv", "obsidian", "black_pg", "ebony", "black", "hh_active", "carbon", "evertune", "roller_nut", "locking_tuners", "titanium", "10-46", 960, 329.63],
		["v_cherry", "Heritage Cherry Flying V", "flyingv", "cherry_sunburst", "cream", "rosewood", "gold", "hh_covered", "mahogany", "tom", "roller_nut", "locking_tuners", "nickel_steel", "10-46", 610, 329.63],
		["v_white", "Arena Olympic White V", "flyingv", "olympic_white", "black_pg", "ebony", "gold", "hh_active", "roasted", "tom", "roller_nut", "locking_tuners", "stainless", "10-46", 685, 329.63],
		["v_violet", "Nebula Aerospace V", "flyingv", "nebula_violet", "black_pg", "ebony", "chrome", "hh_active", "carbon", "hardtail", "locking_nut", "locking_tuners", "invar", "10-46", 990, 329.63],
		# Row 3: Center Double-Sided Showroom Floor Racks (8 guitars)
		["rack_strat_s", "Campus Pro Strat", "strat", "cherry_sunburst", "cream", "maple_fb", "chrome", "sss", "maple", "trem", "roller_nut", "locking_tuners", "nickel_steel", "9-42", 525, 246.94],
		["rack_tele_s", "Figueroa Street Tele", "tele", "surf_green", "cream", "maple_fb", "chrome", "sss", "roasted", "hardtail", "roller_nut", "locking_tuners", "nickel_steel", "10-46", 545, 220.00],
		["rack_lp_s", "Trojan Standard LP", "lp", "emerald_burst", "cream", "rosewood", "chrome", "hh_covered", "mahogany", "tom", "roller_nut", "locking_tuners", "nickel_steel", "10-46", 580, 196.00],
		["rack_ss_s", "SoCal Lab Superstrat", "superstrat", "cherry_sunburst", "black_pg", "ebony", "chrome", "hh_covered", "roasted", "hardtail", "roller_nut", "locking_tuners", "stainless", "9-42", 610, 293.66],
		["rack_lp_gold", "Exposition Goldtop Evertune", "lp", "goldtop", "black_pg", "ebony", "black", "hh_active", "carbon", "evertune", "roller_nut", "locking_tuners", "titanium", "10-46", 940, 196.00],
		["rack_strat_t", "Newport Titanium Strat", "strat", "black_quilt", "tortoise", "rosewood", "gold", "hss", "roasted", "trem", "roller_nut", "locking_tuners", "titanium", "10-46", 760, 246.94],
		["rack_tele_i", "AME-310 Invar Tele", "tele", "lake_placid", "pearl", "ebony", "chrome", "sss", "carbon", "hardtail", "locking_nut", "locking_tuners", "invar", "10-46", 980, 220.00],
		["rack_v_e", "Emerald Stage V", "flyingv", "emerald_burst", "black_pg", "ebony", "gold", "hh_covered", "roasted", "tom", "roller_nut", "locking_tuners", "stainless", "11-52", 665, 329.63],
		# Row 4: East Acoustic Gallery (8 acoustics)
		["ac_spruce", "Trojan Sitka Dreadnought (Starter)", "acoustic", "natural_spruce", "tortoise", "rosewood", "chrome", "sss", "mahogany", "tom", "open_nut", "standard_tuners", "nickel_steel", "11-52", 295, 146.83],
		["ac_sunburst", "Vintage Sunburst Dreadnought", "acoustic", "cherry_sunburst", "tortoise", "ebony", "gold", "sss", "mahogany", "tom", "roller_nut", "locking_tuners", "nickel_steel", "11-52", 540, 146.83],
		["ac_black", "Stage Black Dreadnought", "acoustic", "obsidian", "black_pg", "ebony", "chrome", "sss", "roasted", "tom", "roller_nut", "locking_tuners", "stainless", "10-46", 595, 146.83],
		["ac_white", "Coastal Olympic Acoustic", "acoustic", "olympic_white", "tortoise", "rosewood", "gold", "sss", "roasted", "tom", "roller_nut", "locking_tuners", "nickel_steel", "10-46", 560, 146.83],
		["ac_crimson", "USC Cardinal Acoustic", "acoustic", "crimson_velvet", "cream", "ebony", "gold", "sss", "roasted", "tom", "roller_nut", "locking_tuners", "titanium", "11-52", 640, 146.83],
		["ac_emerald", "Emerald Reserve Acoustic", "acoustic", "emerald_burst", "cream", "ebony", "gold", "sss", "roasted", "tom", "roller_nut", "locking_tuners", "titanium", "10-46", 720, 146.83],
		["ac_blue", "Pacific Blue Stage Acoustic", "acoustic", "lake_placid", "pearl", "maple_fb", "chrome", "sss", "maple", "tom", "roller_nut", "locking_tuners", "nickel_steel", "10-46", 535, 146.83],
		["ac_carbon", "Cryo Carbon Acoustic", "acoustic", "black_quilt", "black_pg", "ebony", "black", "sss", "carbon", "hardtail", "roller_nut", "locking_tuners", "invar", "10-46", 980, 146.83],
		# Row 5: Upstairs 2nd-Floor Boutique & Shred Gallery (10 exotic burl/flame models incl. Ibanez RG1070PBZ!)
		["rg_cerulean", "RG1070PBZ Cerulean Burl", "superstrat", "cerulean_burl", "black_pg", "ebony", "black", "hss", "roasted", "floyd", "locking_nut", "locking_tuners", "titanium", "9-42", 895, 293.66],
		["rg_charcoal", "RG1070PBZ Charcoal Burst", "superstrat", "charcoal_burl", "black_pg", "ebony", "black", "hh_active", "roasted", "floyd", "locking_nut", "locking_tuners", "stainless", "9-42", 860, 293.66],
		["rg_tiger", "RG Premium Tiger Eye", "superstrat", "tiger_eye", "black_pg", "rosewood", "gold", "hh_active", "roasted", "floyd", "locking_nut", "locking_tuners", "nickel_steel", "9-42", 825, 293.66],
		["rg_sapphire", "Viterbi Sapphire Shredder", "superstrat", "sapphire_fade", "black_pg", "ebony", "chrome", "hh_active", "carbon", "floyd", "locking_nut", "locking_tuners", "invar", "9-42", 1090, 293.66],
		["rg_dragon", "Dragon Emerald Floyd Pro", "superstrat", "dragon_emerald", "black_pg", "ebony", "black", "hss", "carbon", "floyd", "locking_nut", "locking_tuners", "titanium", "10-46", 1020, 293.66],
		["lp_tiger", "Custom LP Tiger Eye Flame", "lp", "tiger_eye", "cream", "rosewood", "gold", "hh_covered", "mahogany", "tom", "roller_nut", "locking_tuners", "nickel_steel", "10-46", 745, 196.00],
		["lp_sapphire", "Blue Nebula LP Evertune", "lp", "sapphire_fade", "black_pg", "ebony", "chrome", "hh_active", "carbon", "evertune", "roller_nut", "locking_tuners", "titanium", "10-46", 980, 196.00],
		["strat_frost", "Arctic Frost Pro Strat", "strat", "arctic_pearl", "pearl", "maple_fb", "chrome", "hss", "roasted", "trem", "roller_nut", "locking_tuners", "stainless", "9-42", 790, 246.94],
		["tele_sunset", "USC Cardinal Flame Tele", "tele", "sunset_rose", "black_pg", "ebony", "gold", "hss", "roasted", "hardtail", "roller_nut", "locking_tuners", "titanium", "10-46", 810, 220.00],
		["v_burl", "Cerulean Burl Aerospace V", "flyingv", "cerulean_burl", "black_pg", "ebony", "black", "hh_active", "carbon", "floyd", "locking_nut", "locking_tuners", "invar", "10-46", 1120, 329.63],
		# Row 6: Mastery Camo & Signature Vault (Tim Henson TOD10, BO3 Dark Matter, Orion, Damascus, Crimson Aether, Solar Diamond)
		["tod10_henson", "Tim Henson Signature TOD10", "tod10", "classic_silver", "black_pg", "ebony", "chrome", "hh_active", "roasted", "trem", "roller_nut", "locking_tuners", "stainless", "9-42", 1290, 293.66],
		["dm_rg1070", "RG1070PBZ Dark Matter", "superstrat", "dark_matter", "black_pg", "ebony", "black", "hh_active", "carbon", "floyd", "locking_nut", "locking_tuners", "invar", "9-42", 1450, 293.66],
		["orion_v", "Orion Cosmic Flying V", "flyingv", "orion_cosmic", "black_pg", "ebony", "chrome", "hh_active", "carbon", "floyd", "locking_nut", "locking_tuners", "invar", "9-42", 1390, 329.63],
		["damascus_strat", "Damascus Wave Pro Strat", "strat", "damascus_wave", "black_pg", "ebony", "black", "hss", "roasted", "trem", "roller_nut", "locking_tuners", "titanium", "9-42", 1180, 246.94],
		["aether_lp", "Crimson Aether LP Evertune", "lp", "crimson_aether", "black_pg", "ebony", "gold", "hh_active", "carbon", "evertune", "roller_nut", "locking_tuners", "titanium", "10-46", 1340, 196.00],
		["solar_tele", "Solar Diamond Evertune Tele", "tele", "solar_gold", "black_pg", "maple_fb", "gold", "hss", "carbon", "evertune", "roller_nut", "locking_tuners", "invar", "10-46", 1420, 220.00],
	]

	var out: Array[Dictionary] = []
	for c in configs:
		var style_id := str(c[2])
		var is_ac := (style_id == "acoustic")
		var py_body := "lp" if is_ac else ("flyingv" if style_id == "flyingv" else style_id)
		var glb := "res://assets/models/guitar_acoustic.glb" if is_ac else (
			"res://assets/models/guitar_v.glb" if style_id == "flyingv" else (
				"res://assets/models/guitar_tod10.glb" if style_id == "tod10" else "res://assets/models/guitar_%s.glb" % style_id
			)
		)
		var fin := find_item(FINISHES, str(c[3]))
		var pg := find_item(PICKGUARDS, str(c[4]))
		var fb := find_item(FRETBOARDS, str(c[5]))
		var hw := find_item(HARDWARE, str(c[6]))
		var pk := find_item(PICKUPS, str(c[7]))
		var nk := find_item(NECKS, str(c[8]))
		var br := find_item(BRIDGES, str(c[9]))
		var nt := find_item(NUTS, str(c[10]))
		var tn := find_item(TUNERS, str(c[11]))
		var st := find_item(STRINGS, str(c[12]))
		var gg := find_item(GAUGES, str(c[13]))
		var scale_txt := "25.40\" (0.645 m)" if is_ac else ("24.75\" (0.629 m)" if style_id in ["lp", "flyingv"] else "25.50\" (0.648 m)")

		out.append({
			"id": str(c[0]),
			"name": str(c[1]),
			"style": style_id,
			"glb": glb,
			"price": int(c[14]),
			"freq": float(c[15]),
			"scale": scale_txt,
			"neck": str(nk["name"]),
			"bridge": str(br["name"]),
			"strings": "%s · %s" % [str(st["name"]), str(gg["id"])],
			"notes": "Finish: %s | Fretboard: %s | Pickguard: %s | Hardware: %s | Pickups: %s" % [
				str(fin["name"]), str(fb["name"]), str(pg["name"]), str(hw["name"]), str(pk["name"])
			],
			"visual": {
				"finish": str(c[3]),
				"pickguard": str(c[4]),
				"fretboard": str(c[5]),
				"hardware": str(c[6]),
				"pickups": str(c[7]),
			},
			"gear": {
				"body": py_body,
				"neck": str(c[8]),
				"bridge": str(c[9]),
				"nut": str(c[10]),
				"tuners": str(c[11]),
				"str_mat": str(c[12]),
				"gauge": str(c[13]),
			},
		})
	return out
