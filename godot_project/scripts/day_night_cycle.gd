class_name DayNightCycle
extends Node

## Lightweight dynamic Day & Night sky controller (WebGL2 & Forward+ compatible).
## Keeps visual atmosphere cleanly decoupled from the Python thermodynamic engine.

const PRESETS: Array[Dictionary] = [
	{"id": "dawn", "label": "Dawn", "hour": 5.75},
	{"id": "sunrise", "label": "Sunrise", "hour": 6.50},
	{"id": "morning", "label": "Morning", "hour": 9.25},
	{"id": "midday", "label": "Midday", "hour": 12.50},
	{"id": "afternoon", "label": "Afternoon", "hour": 15.50},
	{"id": "golden", "label": "Golden Hour", "hour": 17.75},
	{"id": "sunset", "label": "Sunset", "hour": 18.75},
	{"id": "blue", "label": "Blue Hour", "hour": 19.50},
	{"id": "night", "label": "Night", "hour": 22.50},
]

const SKY_SHADER := """
shader_type sky;

uniform vec3 sky_top : source_color = vec3(0.14, 0.36, 0.72);
uniform vec3 sky_horizon : source_color = vec3(0.76, 0.84, 0.94);
uniform vec3 ground_col : source_color = vec3(0.18, 0.19, 0.18);
uniform vec3 sun_dir = vec3(0.4, 0.5, -0.7);
uniform vec3 sun_color : source_color = vec3(1.0, 0.94, 0.82);
uniform float sun_intensity = 1.0;
uniform float mie_glow = 0.25;
uniform float star_alpha = 0.0;
uniform float cloud_cover = 0.52;
uniform float cloud_speed = 0.010;
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.97, 0.94);
uniform vec3 cloud_shade : source_color = vec3(0.56, 0.62, 0.78);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	mat2 rot = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	for (int i = 0; i < 5; i++) {
		v += a * vnoise(p);
		p = rot * p * 2.04 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	vec3 sdir = normalize(sun_dir);
	float up = clamp(dir.y, -1.0, 1.0);
	float horiz = pow(1.0 - max(up, 0.0), 3.2);

	vec3 col = mix(sky_top, sky_horizon, horiz);

	// Rayleigh + Mie solar horizon scattering halo
	float cos_s = max(dot(dir, sdir), 0.0);
	float halo = pow(cos_s, 7.0) * mie_glow + pow(cos_s, 48.0) * 0.45 * sun_intensity;
	col += sun_color * halo;

	// Crisp sun disk & soft moon opposite sun
	float sun_disk = smoothstep(0.9991, 0.9996, dot(dir, sdir)) * sun_intensity * 2.2;
	col += sun_color * sun_disk;

	vec3 mdir = -sdir;
	float moon_disk = smoothstep(0.9988, 0.9994, dot(dir, mdir)) * smoothstep(-0.05, 0.12, mdir.y) * star_alpha;
	col += vec3(0.86, 0.91, 1.0) * moon_disk * 1.4;

	// Starfield at Blue Hour & Night
	if (star_alpha > 0.01 && up > 0.02) {
		vec2 suv = dir.xz / (up + 0.18) * 140.0;
		float st = hash21(floor(suv));
		float bright = smoothstep(0.992, 0.9995, st);
		col += vec3(0.88, 0.93, 1.0) * bright * star_alpha * smoothstep(0.02, 0.25, up) * 1.1;
	}

	// Soft semi-transparent Fortnite-inspired domain-warped layered clouds with silver-lining rim
	if (up > 0.01 && cloud_cover > 0.01) {
		vec2 base_uv = dir.xz / (up + 0.14);
		vec2 drift = vec2(TIME * cloud_speed, TIME * cloud_speed * 0.32);
		vec2 warp = vec2(fbm(base_uv * 1.15 + drift * 0.6), fbm(base_uv * 1.15 + vec2(5.2, 1.3) + drift * 0.5));
		float n_billow = fbm(base_uv * 1.25 + warp * 0.55 + drift);
		float n_wisp = fbm(base_uv * 2.75 - drift * 0.8 + warp * 0.35);
		float density = mix(n_billow, n_wisp, 0.25);
		float thresh = 0.90 - cloud_cover;
		float mask = smoothstep(thresh - 0.10, thresh + 0.20, density);
		mask *= smoothstep(0.01, 0.13, up);
		vec2 s_off = normalize(sdir.xz + vec2(0.0001)) * 0.10;
		float n_sun = fbm((base_uv + s_off) * 1.25 + warp * 0.55 + drift);
		float light_grad = clamp((n_sun - n_billow) * 3.1 + 0.62, 0.0, 1.0);
		float silver_lining = pow(cos_s, 4.0) * (1.0 - smoothstep(0.35, 0.88, density)) * 0.72 * sun_intensity;
		vec3 ccol = mix(cloud_shade, cloud_lit, light_grad);
		ccol += sun_color * silver_lining;
		float cloud_alpha = mask * mix(0.48, 0.84, smoothstep(thresh, thresh + 0.26, density));
		col = mix(col, ccol, clamp(cloud_alpha, 0.0, 0.84));
	}

	if (up < 0.0) {
		col = mix(sky_horizon * 0.65, ground_col, smoothstep(0.0, -0.25, up));
	}
	COLOR = col;
}
"""

var hour: float = 15.25 # Pleasant SoCal afternoon by default
var paused: bool = false
var time_speed: float = 0.08 # In-game hours per real second (~5 min full day when unpaused)
var _env: Environment
var _sun: DirectionalLight3D
var _sky_mat: ShaderMaterial
var _street_lights: Array[OmniLight3D] = []


func setup(env: Environment, sun: DirectionalLight3D, street_lights: Array[OmniLight3D] = []) -> void:
	_env = env
	_sun = sun
	_street_lights = street_lights
	var shader := Shader.new()
	shader.code = SKY_SHADER
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = shader
	var sky := Sky.new()
	sky.sky_material = _sky_mat
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	apply_time(hour)


func set_preset(preset_id: String) -> void:
	for p in PRESETS:
		if str(p["id"]) == preset_id:
			hour = float(p["hour"])
			apply_time(hour)
			return


func get_phase_name() -> String:
	if hour < 5.5 or hour >= 20.5:
		return "Night"
	elif hour < 6.2:
		return "Dawn"
	elif hour < 7.5:
		return "Sunrise"
	elif hour < 11.2:
		return "Morning"
	elif hour < 14.5:
		return "Midday"
	elif hour < 17.0:
		return "Afternoon"
	elif hour < 18.3:
		return "Golden Hour"
	elif hour < 19.2:
		return "Sunset"
	return "Blue Hour"


func get_time_string() -> String:
	var h := int(floor(hour)) % 24
	var m := int(floor((hour - floor(hour)) * 60.0)) % 60
	var ampm := "AM" if h < 12 else "PM"
	var h12 := h % 12
	if h12 == 0:
		h12 = 12
	return "%d:%02d %s" % [h12, m, ampm]


func _process(delta: float) -> void:
	if paused or _env == null or _sun == null:
		return
	hour = fposmod(hour + delta * time_speed, 24.0)
	apply_time(hour)


func apply_time(h: float) -> void:
	if _env == null or _sun == null or _sky_mat == null:
		return
	hour = fposmod(h, 24.0)
	# Sun arc: rises 6:00 (0 deg), peaks 12:30 (~66 deg), sets 19:00 (0 deg)
	var sun_phase := (hour - 6.0) / 13.0 * PI
	var elev := sin(sun_phase) # -1..1 (approx)
	var az := deg_to_rad(-115.0 + (hour - 6.0) * 14.0)
	var elev_clamped := clampf(elev, -0.75, 1.0)
	var sun_dir := Vector3(cos(az) * cos(elev_clamped * 1.1), sin(elev_clamped * 1.1), sin(az) * cos(elev_clamped * 1.1)).normalized()

	var day_t := smoothstep(-0.08, 0.25, elev)
	var golden_t := smoothstep(-0.06, 0.08, elev) * (1.0 - smoothstep(0.18, 0.48, elev))
	var night_t := 1.0 - smoothstep(-0.18, 0.06, elev)

	var top_day := Color(0.16, 0.42, 0.78)
	var top_golden := Color(0.24, 0.30, 0.56)
	var top_night := Color(0.03, 0.05, 0.11)
	var hor_day := Color(0.76, 0.85, 0.95)
	var hor_golden := Color(0.95, 0.56, 0.34)
	var hor_night := Color(0.08, 0.12, 0.22)

	var sky_top := top_night.lerp(top_day, day_t).lerp(top_golden, golden_t * 0.78)
	var sky_hor := hor_night.lerp(hor_day, day_t).lerp(hor_golden, golden_t * 0.88)
	var sun_col := Color(1.0, 0.95, 0.86).lerp(Color(1.0, 0.58, 0.30), golden_t * 0.85)
	var cloud_lit := Color(0.98, 0.97, 0.95).lerp(Color(1.0, 0.68, 0.42), golden_t * 0.82).lerp(Color(0.20, 0.24, 0.34), night_t)
	var cloud_shade := Color(0.55, 0.62, 0.74).lerp(Color(0.45, 0.34, 0.40), golden_t * 0.65).lerp(Color(0.07, 0.09, 0.15), night_t)

	_sky_mat.set_shader_parameter("sky_top", sky_top)
	_sky_mat.set_shader_parameter("sky_horizon", sky_hor)
	_sky_mat.set_shader_parameter("sun_dir", sun_dir)
	_sky_mat.set_shader_parameter("sun_color", sun_col)
	_sky_mat.set_shader_parameter("sun_intensity", smoothstep(-0.08, 0.12, elev))
	_sky_mat.set_shader_parameter("mie_glow", 0.22 + golden_t * 0.55)
	_sky_mat.set_shader_parameter("star_alpha", smoothstep(-0.02, -0.22, elev))
	_sky_mat.set_shader_parameter("cloud_lit", cloud_lit)
	_sky_mat.set_shader_parameter("cloud_shade", cloud_shade)

	# Drive directional sunlight or soft moonlight cleanly
	if elev > -0.05:
		_sun.light_color = sun_col
		_sun.light_energy = lerpf(0.25, 1.15, smoothstep(-0.05, 0.35, elev))
		_sun.look_at_from_position(sun_dir * 40.0, Vector3.ZERO, Vector3.UP)
	else:
		var moon_dir := -sun_dir
		_sun.light_color = Color(0.62, 0.74, 0.98)
		_sun.light_energy = 0.28
		_sun.look_at_from_position(moon_dir * 40.0, Vector3.ZERO, Vector3.UP)

	_env.ambient_light_energy = lerpf(0.32, 0.60, day_t)
	_env.fog_light_color = sky_hor
	_env.fog_density = lerpf(0.0022, 0.0036, golden_t * 0.6 + night_t * 0.4)

	var lamp_energy := night_t * 2.6 + golden_t * 0.5
	for l in _street_lights:
		if l != null:
			l.light_energy = lamp_energy
