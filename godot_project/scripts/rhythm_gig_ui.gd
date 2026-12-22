class_name RhythmGigUI
extends Control

signal closed

const LANE_KEYS: Array[int] = [KEY_A, KEY_S, KEY_D, KEY_F]
const LANE_ALT_KEYS: Array[int] = [KEY_1, KEY_2, KEY_3, KEY_4]
const LANE_LABELS: Array[String] = ["A", "S", "D", "F"]
const LANE_COLORS: Array[Color] = [
	Color("#36f0a2"), # Green
	Color("#ff4d79"), # Red/Magenta
	Color("#ffd15c"), # Yellow/Gold
	Color("#45d6ff"), # Cyan
]

const SONGS: Array[Dictionary] = [
	{
		"id": "warmup",
		"title": "Trojan Warm-Up",
		"diff": "CHILL",
		"bpm": 105.0,
		"duration": 38.0,
		"max_payout": 120,
		"accent": Color("#3ee6a0"),
		"notes": [196.00, 220.00, 246.94, 293.66],
		"pattern": [0, 1, 2, 1, 0, 2, 3, 2, 1, 0, 2, 3, 0, 1, 3, 2],
	},
	{
		"id": "plaza",
		"title": "Epstein Plaza Shred",
		"diff": "MEDIUM",
		"bpm": 128.0,
		"duration": 44.0,
		"max_payout": 220,
		"accent": Color("#4fd8ff"),
		"notes": [146.83, 196.00, 246.94, 329.63],
		"pattern": [0, 2, 1, 3, 0, 1, 2, 3, 2, 0, 3, 1, 0, 3, 2, 1, 1, 2, 3, 2, 0, 1, 3, 0],
	},
	{
		"id": "darkmatter",
		"title": "Dark Matter Encore",
		"diff": "HARD",
		"bpm": 152.0,
		"duration": 48.0,
		"max_payout": 340,
		"accent": Color("#c85cff"),
		"notes": [164.81, 220.00, 261.63, 392.00],
		"pattern": [0, 3, 1, 2, 3, 0, 2, 1, 0, 1, 2, 3, 3, 2, 1, 0, 0, 2, 0, 3, 1, 3, 2, 3, 0, 1, 3, 2],
	},
]

const HIT_WINDOW_PERFECT := 0.085
const HIT_WINDOW_GOOD := 0.165
const NOTE_TRAVEL_SEC := 1.45

var _stage_vp: SubViewport
var _stage_root: Node3D
var _performer: Node3D
var _guitar_pivot: Node3D
var _spot_l: SpotLight3D
var _spot_r: SpotLight3D
var _spot_c: SpotLight3D
var _crowd: Array[Node3D] = []
var _stage_time: float = 0.0
var _beat_pulse: float = 0.0
var _strum_kick: float = 0.0

var _highway: Control
var _select_panel: PanelContainer
var _hud_top: PanelContainer
var _results_panel: PanelContainer

var _score_lbl: Label
var _combo_lbl: Label
var _mult_lbl: Label
var _cash_lbl: Label
var _rock_bar: ProgressBar
var _song_bar: ProgressBar
var _select_stats: Label
var _results_title: Label
var _results_body: Label

var _mode: String = "select" # select | playing | results
var _active_song: Dictionary = SONGS[0]
var _chart: Array[Dictionary] = [] # {time: float, lane: int, hit: bool, missed: bool, freq: float}
var _song_time: float = 0.0
var _song_len: float = 40.0
var _last_beat: int = -1
var _score: int = 0
var _combo: int = 0
var _max_combo: int = 0
var _hits: int = 0
var _perfects: int = 0
var _misses: int = 0
var _rock_meter: float = 0.65
var _lane_glow: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _lane_press: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _feedback_text: String = ""
var _feedback_color: Color = Color.WHITE
var _feedback_timer: float = 0.0
var _payout_earned: int = 0
var _preview_dark_matter: bool = false


func _ready() -> void:
	anchor_left = 0.0
	anchor_top = 0.0
	anchor_right = 1.0
	anchor_bottom = 1.0
	theme = AcademyTheme.shared_theme()
	mouse_filter = Control.MOUSE_FILTER_STOP

	_build_3d_stage()
	_build_highway()
	_build_hud_top()
	_build_select_panel()
	_build_results_panel()
	visible = false


func open_stage() -> void:
	visible = true
	if _stage_vp != null:
		_stage_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_rebuild_performer()
	_show_select()


func close_stage() -> void:
	_mode = "select"
	visible = false
	if _stage_vp != null:
		_stage_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	closed.emit()


func _build_3d_stage() -> void:
	var vp_ctrl := SubViewportContainer.new()
	vp_ctrl.anchor_left = 0.0
	vp_ctrl.anchor_top = 0.0
	vp_ctrl.anchor_right = 1.0
	vp_ctrl.anchor_bottom = 1.0
	vp_ctrl.stretch = true
	vp_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vp_ctrl)

	_stage_vp = SubViewport.new()
	_stage_vp.size = Vector2i(1280, 720)
	_stage_vp.own_world_3d = true
	_stage_vp.msaa_3d = Viewport.MSAA_DISABLED
	_stage_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp_ctrl.add_child(_stage_vp)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.035, 0.028, 0.075)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.38, 0.34, 0.56)
	env.ambient_light_energy = 1.25
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	_stage_vp.add_child(we)

	_stage_root = Node3D.new()
	_stage_vp.add_child(_stage_root)

	var cam := Camera3D.new()
	cam.fov = 52.0
	_stage_vp.add_child(cam)
	cam.position = Vector3(0.0, 1.85, 4.95)
	cam.look_at(Vector3(0.0, 1.25, -0.4), Vector3.UP)

	# Concert stage floor
	_stage_box(Vector3(14.0, 0.36, 7.0), Vector3(0.0, -0.18, -0.6), Color(0.14, 0.11, 0.16), 0.32, 0.25)
	# Glowing stage edge neon strip
	_stage_box(Vector3(13.6, 0.06, 0.08), Vector3(0.0, 0.02, 2.86), Color(0.32, 0.86, 1.0), 0.2, 0.0, Color(0.30, 0.85, 1.0), 2.5)
	# Backdrop wall & pulsing vertical LED bars
	_stage_box(Vector3(15.0, 7.0, 0.3), Vector3(0.0, 3.3, -4.1), Color(0.05, 0.04, 0.10), 0.8, 0.1)
	for i in range(-4, 5):
		var col := Color(0.66, 0.20, 0.98) if i % 2 == 0 else Color(0.22, 0.82, 1.0)
		_stage_box(Vector3(0.14, 5.2, 0.08), Vector3(float(i) * 1.45, 2.8, -3.88), col, 0.2, 0.0, col, 1.6)
	# Dual Marshall-style speaker stacks flanking stage
	for sx in [-3.3, 3.3]:
		_stage_box(Vector3(1.5, 2.5, 1.0), Vector3(sx, 1.25, -2.5), Color(0.09, 0.09, 0.11), 0.72, 0.18)
		_stage_box(Vector3(1.26, 0.82, 0.08), Vector3(sx, 1.98, -1.98), Color(0.16, 0.14, 0.18), 0.85, 0.1)
		_stage_box(Vector3(1.26, 0.95, 0.08), Vector3(sx, 0.82, -1.98), Color(0.16, 0.14, 0.18), 0.85, 0.1)
		_stage_box(Vector3(1.18, 0.08, 0.10), Vector3(sx, 2.48, -1.98), Color(0.95, 0.78, 0.28), 0.25, 0.8, Color(0.95, 0.74, 0.24), 0.9)

	# Overhead lighting truss
	_stage_box(Vector3(10.5, 0.14, 0.14), Vector3(0.0, 4.35, -1.2), Color(0.24, 0.26, 0.30), 0.35, 0.85)

	# Concert spotlights (animated in _process!)
	_spot_l = _make_spot(Vector3(-3.8, 4.2, 1.8), Color(0.92, 0.28, 0.98), 10.5)
	_spot_r = _make_spot(Vector3(3.8, 4.2, 1.8), Color(0.22, 0.88, 1.0), 10.5)
	_spot_c = _make_spot(Vector3(-1.85, 4.4, 2.8), Color(1.0, 0.94, 0.84), 10.0)
	_spot_c.look_at(Vector3(-1.85, 1.15, -0.55), Vector3.UP)

	# Stylized cheering crowd silhouettes in front of stage
	_crowd.clear()
	for ci in range(14):
		var cnode := Node3D.new()
		var cx := -4.6 + float(ci) * 0.71 + sin(float(ci) * 2.1) * 0.12
		var cz := 3.55 + (0.28 if ci % 2 == 0 else 0.0)
		cnode.position = Vector3(cx, -0.52, cz)
		var body := MeshInstance3D.new()
		var bm := CapsuleMesh.new()
		bm.radius = 0.21
		bm.height = 0.95
		body.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.06, 0.05, 0.10)
		mat.roughness = 0.9
		body.material_override = mat
		cnode.add_child(body)
		var head := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 0.16
		head.mesh = hm
		head.position = Vector3(0, 0.62, 0)
		head.material_override = mat
		cnode.add_child(head)
		_stage_root.add_child(cnode)
		_crowd.append(cnode)


func _stage_box(sz: Vector3, pos: Vector3, col: Color, rough: float, metal: float, emit: Color = Color.BLACK, emit_e: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	mi.material_override = m
	mi.position = pos
	_stage_root.add_child(mi)
	return mi


func _make_spot(pos: Vector3, col: Color, energy: float) -> SpotLight3D:
	var sp := SpotLight3D.new()
	sp.position = pos
	sp.light_color = col
	sp.light_energy = energy
	sp.spot_range = 14.0
	sp.spot_angle = 36.0
	_stage_root.add_child(sp)
	sp.look_at(Vector3(0.0, 1.15, -0.35), Vector3.UP)
	return sp


func _rebuild_performer() -> void:
	if _performer != null:
		_performer.queue_free()
		_performer = null
	_guitar_pivot = null

	_performer = Node3D.new()
	_performer.position = Vector3(-1.85, 0.0, -0.55)
	_stage_root.add_child(_performer)

	# Player character model wrapped in StylizedCharacter so skin tones match across head, arms, hands & legs!
	var style_name := GameState.player_model_style
	var char_path := "res://assets/models/%s.glb" % style_name
	if not ResourceLoader.exists(char_path):
		char_path = "res://assets/models/character_male_casual.glb"
	var pchar := StylizedCharacter.new()
	pchar.rotation_degrees = Vector3(0.0, 12.0, 0.0)
	_performer.add_child(pchar)
	pchar.setup(
		GameState.skin_color,
		GameState.hair_color,
		GameState.jacket_color,
		GameState.shirt_color,
		GameState.pants_color,
		GameState.shoes_color,
		null,
		char_path,
		GameState.player_glasses
	)
	pchar.apply_custom_profile(
		GameState.hair_style,
		GameState.facial_hair,
		GameState.headwear,
		GameState.player_glasses,
		GameState.skin_color,
		GameState.hair_color,
		GameState.jacket_color,
		GameState.shirt_color,
		GameState.pants_color,
		GameState.shoes_color,
		GameState.eye_color,
		GameState.player_height,
		GameState.player_build
	)

	# Guitar strapped across the performer!
	var spec := GameState.purchased_guitar.duplicate(true)
	if spec.is_empty() or _preview_dark_matter:
		for g in GuitarCatalog.build_shop_catalog():
			if str(g.get("id", "")) == "dm_rg1070":
				spec = g
				break
	_guitar_pivot = Node3D.new()
	# Natural playing position snug across the torso, neck angled comfortably upward toward fretting hand
	_guitar_pivot.position = Vector3(-0.04, 1.01, 0.21)
	_guitar_pivot.rotation_degrees = Vector3(-10.0, 10.0, -64.0)
	_performer.add_child(_guitar_pivot)

	# Visible 3D padded leather guitar strap arching naturally over the left shoulder
	var strap_mat := StandardMaterial3D.new()
	strap_mat.albedo_color = Color(0.11, 0.08, 0.07)
	strap_mat.roughness = 0.78
	var strap_front := MeshInstance3D.new()
	var sfm := BoxMesh.new()
	sfm.size = Vector3(0.055, 0.62, 0.018)
	strap_front.mesh = sfm
	strap_front.material_override = strap_mat
	strap_front.position = Vector3(-0.08, 1.24, 0.14)
	strap_front.rotation_degrees = Vector3(-18.0, 8.0, -18.0)
	_performer.add_child(strap_front)
	var strap_top := MeshInstance3D.new()
	var stm := BoxMesh.new()
	stm.size = Vector3(0.062, 0.022, 0.26)
	strap_top.mesh = stm
	strap_top.material_override = strap_mat
	strap_top.position = Vector3(-0.14, 1.49, 0.0)
	strap_top.rotation_degrees = Vector3(8.0, 12.0, 0.0)
	_performer.add_child(strap_top)
	var strap_back := MeshInstance3D.new()
	var sbm := BoxMesh.new()
	sbm.size = Vector3(0.055, 0.64, 0.018)
	strap_back.mesh = sbm
	strap_back.material_override = strap_mat
	strap_back.position = Vector3(-0.05, 1.20, -0.14)
	strap_back.rotation_degrees = Vector3(14.0, 10.0, 22.0)
	_performer.add_child(strap_back)

	var gpath := str(spec.get("glb", "res://assets/models/guitar_superstrat.glb"))
	var gp := load(gpath) as PackedScene
	if gp != null:
		var ginst := gp.instantiate() as Node3D
		if ginst != null:
			ginst.scale = Vector3.ONE * 1.18
			GuitarCatalog.apply_visual_spec(ginst, spec)
			_guitar_pivot.add_child(ginst)


func _build_highway() -> void:
	_highway = Control.new()
	_highway.anchor_left = 0.0
	_highway.anchor_top = 0.0
	_highway.anchor_right = 1.0
	_highway.anchor_bottom = 1.0
	_highway.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_highway.draw.connect(_draw_highway)
	add_child(_highway)


func _build_hud_top() -> void:
	_hud_top = PanelContainer.new()
	_hud_top.anchor_left = 0.0
	_hud_top.anchor_right = 1.0
	_hud_top.offset_left = 20
	_hud_top.offset_right = -20
	_hud_top.offset_top = 16
	_hud_top.offset_bottom = 84
	_hud_top.add_theme_stylebox_override("panel", AcademyTheme.glass_panel(Color(0.035, 0.048, 0.095, 0.88), AcademyTheme.CYAN, 3, 14, 18, 10, 0.55, 18))
	_hud_top.visible = false
	add_child(_hud_top)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_hud_top.add_child(row)

	_score_lbl = _hud_stat(row, "SCORE  0", AcademyTheme.TEXT, 20)
	_combo_lbl = _hud_stat(row, "STREAK  0", AcademyTheme.GOLD, 18)
	_mult_lbl = _hud_stat(row, "1x", AcademyTheme.CYAN, 22)
	_cash_lbl = _hud_stat(row, "PAYOUT  +$0", AcademyTheme.EMERALD, 18)

	var rock_box := VBoxContainer.new()
	rock_box.custom_minimum_size = Vector2(150, 0)
	rock_box.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(rock_box)
	var rl := Label.new()
	rl.text = "CROWD HYPE"
	rl.add_theme_font_size_override("font_size", 10)
	rl.add_theme_color_override("font_color", AcademyTheme.MUTED)
	rock_box.add_child(rl)
	_rock_bar = ProgressBar.new()
	_rock_bar.min_value = 0.0
	_rock_bar.max_value = 100.0
	_rock_bar.value = 65.0
	_rock_bar.show_percentage = false
	_rock_bar.custom_minimum_size = Vector2(150, 12)
	rock_box.add_child(_rock_bar)

	var prog_box := VBoxContainer.new()
	prog_box.custom_minimum_size = Vector2(140, 0)
	prog_box.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(prog_box)
	var pl := Label.new()
	pl.text = "SONG PROGRESS"
	pl.add_theme_font_size_override("font_size", 10)
	pl.add_theme_color_override("font_color", AcademyTheme.MUTED)
	prog_box.add_child(pl)
	_song_bar = ProgressBar.new()
	_song_bar.min_value = 0.0
	_song_bar.max_value = 100.0
	_song_bar.value = 0.0
	_song_bar.show_percentage = false
	_song_bar.custom_minimum_size = Vector2(140, 12)
	prog_box.add_child(_song_bar)

	var exit_btn := Button.new()
	exit_btn.text = "Leave [Esc]"
	exit_btn.pressed.connect(_show_select)
	row.add_child(exit_btn)


func _hud_stat(parent: Control, txt: String, col: Color, sz: int) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l


func _build_select_panel() -> void:
	_select_panel = PanelContainer.new()
	_select_panel.anchor_left = 0.5
	_select_panel.anchor_right = 0.5
	_select_panel.anchor_top = 0.5
	_select_panel.anchor_bottom = 0.5
	_select_panel.offset_left = -350
	_select_panel.offset_right = 350
	_select_panel.offset_top = -230
	_select_panel.offset_bottom = 230
	_select_panel.add_theme_stylebox_override("panel", AcademyTheme.glass_panel(Color(0.036, 0.048, 0.095, 0.90), Color("#c85cff"), 2, 18, 26, 20, 0.65, 26))
	add_child(_select_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_select_panel.add_child(vb)

	var eyebrow := Label.new()
	eyebrow.text = "VITERBI ACOUSTIC STAGE  ·  LIVE CONCERT GIG"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyebrow.add_theme_font_size_override("font_size", 11)
	eyebrow.add_theme_color_override("font_color", AcademyTheme.CYAN)
	vb.add_child(eyebrow)

	var title := Label.new()
	title.text = "SHRED FOR CASH"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", AcademyTheme.GOLD)
	vb.add_child(title)

	_select_stats = Label.new()
	_select_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_select_stats.add_theme_font_size_override("font_size", 13)
	_select_stats.add_theme_color_override("font_color", AcademyTheme.MUTED)
	vb.add_child(_select_stats)

	for s in SONGS:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", AcademyTheme.glass_panel(Color(0.07, 0.09, 0.16, 0.92), s["accent"], 4, 12, 16, 10, 0.35, 10))
		vb.add_child(card)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		card.add_child(h)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(info)
		var st := Label.new()
		st.text = "%s  [%s]" % [s["title"], s["diff"]]
		st.add_theme_font_size_override("font_size", 17)
		st.add_theme_color_override("font_color", AcademyTheme.TEXT)
		info.add_child(st)
		var sm := Label.new()
		sm.text = "%.0f BPM  ·  %.0fs  ·  Earn up to $%d" % [float(s["bpm"]), float(s["duration"]), int(s["max_payout"])]
		sm.add_theme_font_size_override("font_size", 12)
		sm.add_theme_color_override("font_color", s["accent"])
		info.add_child(sm)
		var play_btn := Button.new()
		play_btn.text = "PLAY GIG"
		play_btn.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		play_btn.custom_minimum_size = Vector2(126, 40)
		var song_copy: Dictionary = s
		play_btn.pressed.connect(func() -> void: _start_song(song_copy))
		h.add_child(play_btn)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 14)
	vb.add_child(footer)

	var dm_chk := CheckButton.new()
	dm_chk.text = "Stage Demo: Dark Matter RG"
	dm_chk.button_pressed = _preview_dark_matter
	dm_chk.toggled.connect(func(on: bool) -> void:
		_preview_dark_matter = on
		_rebuild_performer()
	)
	footer.add_child(dm_chk)

	var keys_lbl := Label.new()
	keys_lbl.text = "Controls: [A] [S] [D] [F]  or  [1-4]"
	keys_lbl.add_theme_font_size_override("font_size", 12)
	keys_lbl.add_theme_color_override("font_color", AcademyTheme.MUTED)
	footer.add_child(keys_lbl)

	var back_btn := Button.new()
	back_btn.text = "Back to Campus [Esc]"
	back_btn.pressed.connect(close_stage)
	footer.add_child(back_btn)


func _build_results_panel() -> void:
	_results_panel = PanelContainer.new()
	_results_panel.anchor_left = 0.5
	_results_panel.anchor_right = 0.5
	_results_panel.anchor_top = 0.5
	_results_panel.anchor_bottom = 0.5
	_results_panel.offset_left = -280
	_results_panel.offset_right = 280
	_results_panel.offset_top = -180
	_results_panel.offset_bottom = 180
	_results_panel.add_theme_stylebox_override("panel", AcademyTheme.glass_panel(Color(0.036, 0.052, 0.10, 0.94), AcademyTheme.GOLD, 2, 18, 28, 22, 0.65, 28))
	_results_panel.visible = false
	add_child(_results_panel)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	_results_panel.add_child(vb)

	_results_title = Label.new()
	_results_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_results_title.add_theme_font_size_override("font_size", 28)
	_results_title.add_theme_color_override("font_color", AcademyTheme.GOLD)
	vb.add_child(_results_title)

	_results_body = Label.new()
	_results_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_results_body.add_theme_font_size_override("font_size", 16)
	_results_body.add_theme_color_override("font_color", AcademyTheme.TEXT)
	vb.add_child(_results_body)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 12)
	vb.add_child(btns)

	var again := Button.new()
	again.text = "Encore! (Replay)"
	again.pressed.connect(func() -> void: _start_song(_active_song))
	btns.add_child(again)

	var songs_btn := Button.new()
	songs_btn.text = "Change Song"
	songs_btn.pressed.connect(_show_select)
	btns.add_child(songs_btn)

	var exit_btn := Button.new()
	exit_btn.text = "Leave Stage"
	exit_btn.pressed.connect(close_stage)
	btns.add_child(exit_btn)


func _show_select() -> void:
	_mode = "select"
	_select_panel.visible = true
	_hud_top.visible = false
	_results_panel.visible = false
	var gname := str(GameState.purchased_guitar.get("name", "RG1070PBZ Dark Matter (Loaner)"))
	_select_stats.text = "Budget: $%d  ·  Gigs Played: %d  ·  Best Score: %d  ·  Guitar: %s" % [
		GameState.credits, GameState.gigs_played, GameState.high_score_gig, gname
	]


func _start_song(song: Dictionary) -> void:
	_active_song = song
	_mode = "playing"
	_select_panel.visible = false
	_results_panel.visible = false
	_hud_top.visible = true
	var f := get_viewport().gui_get_focus_owner()
	if f != null:
		f.release_focus()

	var bpm := float(song["bpm"])
	_song_len = float(song["duration"])
	var step := 60.0 / bpm
	var pat: Array = song["pattern"]
	var notes: Array = song["notes"]
	_chart.clear()
	var t := 1.6
	var idx := 0
	while t < _song_len - 1.2:
		var lane := int(pat[idx % pat.size()])
		_chart.append({"time": t, "lane": lane, "hit": false, "missed": false, "freq": float(notes[lane])})
		# Add upbeat doubles on Hard for extra Guitar Hero energy!
		if str(song["id"]) == "darkmatter" and idx % 4 == 2 and t + step * 0.5 < _song_len - 1.2:
			var lane2 := (lane + 1) % 4
			_chart.append({"time": t + step * 0.5, "lane": lane2, "hit": false, "missed": false, "freq": float(notes[lane2])})
		t += step if str(song["id"]) != "warmup" else step * 1.15
		idx += 1

	_song_time = 0.0
	_last_beat = -1
	_score = 0
	_combo = 0
	_max_combo = 0
	_hits = 0
	_perfects = 0
	_misses = 0
	_rock_meter = 0.65
	_payout_earned = 0
	_feedback_text = ""
	_feedback_timer = 0.0
	_refresh_hud()


func _finish_song() -> void:
	_mode = "results"
	_hud_top.visible = false
	_results_panel.visible = true
	var total := maxi(_chart.size(), 1)
	var acc := float(_hits) / float(total)
	var max_pay := int(_active_song["max_payout"])
	var grade := "C"
	if acc >= 0.96:
		grade = "S+"
	elif acc >= 0.88:
		grade = "S"
	elif acc >= 0.75:
		grade = "A"
	elif acc >= 0.58:
		grade = "B"
	_payout_earned = int(round(maxf(0.18, acc) * float(max_pay)))
	if _max_combo >= 15:
		_payout_earned += 25
	GameState.record_gig(_score, _payout_earned, str(_active_song["title"]))
	_results_title.text = "GIG COMPLETE  ·  GRADE %s" % grade
	_results_body.text = (
		"%s\n\n" % str(_active_song["title"])
		+ "Score: %d    |    Max Streak: %d\n" % [_score, _max_combo]
		+ "Accuracy: %.1f%%  (%d/%d hit, %d perfect)\n\n" % [acc * 100.0, _hits, total, _perfects]
		+ "EARNED: +$%d    (New Budget: $%d)" % [_payout_earned, GameState.credits]
	)


func _refresh_hud() -> void:
	var mult := _multiplier()
	_score_lbl.text = "SCORE  %d" % _score
	_combo_lbl.text = "STREAK  %d" % _combo
	_mult_lbl.text = "%dx" % mult
	var est := int(round(float(_active_song["max_payout"]) * clampf(float(_hits) / float(maxi(_chart.size(), 1)), 0.0, 1.0)))
	_cash_lbl.text = "PAYOUT  +$%d" % est
	_rock_bar.value = clampf(_rock_meter * 100.0, 0.0, 100.0)
	_song_bar.value = clampf(_song_time / maxf(_song_len, 1.0) * 100.0, 0.0, 100.0)


func _multiplier() -> int:
	if _combo >= 24:
		return 4
	if _combo >= 14:
		return 3
	if _combo >= 6:
		return 2
	return 1


func _process(delta: float) -> void:
	if not visible:
		return
	_stage_time += delta
	_beat_pulse = maxf(0.0, _beat_pulse - delta * 4.0)
	_strum_kick = maxf(0.0, _strum_kick - delta * 7.0)
	for i in range(4):
		_lane_glow[i] = maxf(0.0, _lane_glow[i] - delta * 5.0)
		_lane_press[i] = maxf(0.0, _lane_press[i] - delta * 7.5)
	if _feedback_timer > 0.0:
		_feedback_timer -= delta

	# Animate stage spotlights, performer sway, guitar strum & cheering crowd!
	if _spot_l != null and _spot_r != null:
		_spot_l.look_at(Vector3(sin(_stage_time * 1.1) * 1.5, 1.15, -0.4), Vector3.UP)
		_spot_r.look_at(Vector3(cos(_stage_time * 0.95) * 1.5, 1.15, -0.4), Vector3.UP)
		var energy := 7.0 + _beat_pulse * 4.5 + (_rock_meter * 2.5)
		_spot_l.light_energy = energy
		_spot_r.light_energy = energy
	if _performer != null:
		_performer.rotation.y = sin(_stage_time * 1.9) * 0.14
		_performer.position.y = absf(sin(_stage_time * 3.8)) * (0.04 + 0.04 * _beat_pulse)
	if _guitar_pivot != null:
		_guitar_pivot.rotation_degrees.z = -56.0 + sin(_stage_time * 3.8) * 3.5 + _strum_kick * 9.0
	for ci in range(_crowd.size()):
		var speed := 4.2 + _rock_meter * 3.4
		_crowd[ci].position.y = -0.52 + absf(sin(_stage_time * speed + float(ci) * 0.7)) * (0.12 + 0.10 * _rock_meter)

	if _mode == "playing":
		_song_time += delta
		var bpm := float(_active_song["bpm"])
		var beat := int(floor(_song_time / (60.0 / bpm)))
		if beat > _last_beat:
			_last_beat = beat
			_beat_pulse = 1.0
			# Subtle low backing root thump on beat
			AudioManager.play_guitar_pluck(82.41 if beat % 4 != 2 else 110.0, 0.22)
		for n in _chart:
			if not n["hit"] and not n["missed"] and _song_time - float(n["time"]) > HIT_WINDOW_GOOD:
				n["missed"] = true
				_misses += 1
				_combo = 0
				_rock_meter = maxf(0.05, _rock_meter - 0.055)
				_feedback_text = "MISS"
				_feedback_color = Color("#ff5b7c")
				_feedback_timer = 0.45
		_refresh_hud()
		if _song_time >= _song_len:
			_finish_song()

	_highway.queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if _mode == "select":
			if event.keycode == KEY_1:
				_start_song(SONGS[0])
				get_viewport().set_input_as_handled()
				return
			elif event.keycode == KEY_2:
				_start_song(SONGS[1])
				get_viewport().set_input_as_handled()
				return
			elif event.keycode == KEY_3:
				_start_song(SONGS[2])
				get_viewport().set_input_as_handled()
				return
		if _mode == "playing":
				_show_select()
			else:
				close_stage()
			get_viewport().set_input_as_handled()
			return
		if _mode == "select":
			if event.keycode == KEY_1:
				_start_song(SONGS[0])
				get_viewport().set_input_as_handled()
				return
			elif event.keycode == KEY_2:
				_start_song(SONGS[1])
				get_viewport().set_input_as_handled()
				return
			elif event.keycode == KEY_3:
				_start_song(SONGS[2])
				get_viewport().set_input_as_handled()
				return
		if _mode == "playing":
			for lane in range(4):
				if event.keycode == LANE_KEYS[lane] or event.keycode == LANE_ALT_KEYS[lane]:
					_hit_lane(lane)
					get_viewport().set_input_as_handled()
					return


func _hit_lane(lane: int) -> void:
	_lane_press[lane] = 1.0
	_strum_kick = 1.0
	var best_idx := -1
	var best_err := 999.0
	for i in range(_chart.size()):
		var n: Dictionary = _chart[i]
		if n["hit"] or n["missed"] or int(n["lane"]) != lane:
			continue
		var err := absf(_song_time - float(n["time"]))
		if err <= HIT_WINDOW_GOOD and err < best_err:
			best_err = err
			best_idx = i
	if best_idx >= 0:
		var note: Dictionary = _chart[best_idx]
		note["hit"] = true
		_hits += 1
		_combo += 1
		_max_combo = maxi(_max_combo, _combo)
		_lane_glow[lane] = 1.0
		_beat_pulse = maxf(_beat_pulse, 0.85)
		_rock_meter = minf(1.0, _rock_meter + 0.045)
		AudioManager.play_guitar_pluck(float(note["freq"]), 0.78)
		if best_err <= HIT_WINDOW_PERFECT:
			_perfects += 1
			_score += 100 * _multiplier()
			_feedback_text = "PERFECT!  +%d" % (100 * _multiplier())
			_feedback_color = AcademyTheme.EMERALD
		else:
			_score += 50 * _multiplier()
			_feedback_text = "GOOD  +%d" % (50 * _multiplier())
			_feedback_color = AcademyTheme.GOLD
		_feedback_timer = 0.50
	else:
		_combo = 0
		_rock_meter = maxf(0.05, _rock_meter - 0.03)
		AudioManager.play_guitar_pluck(92.5, 0.16)
		_feedback_text = "STRUM!"
		_feedback_color = Color("#ff8a9f")
		_feedback_timer = 0.30


func _draw_highway() -> void:
	if _mode != "playing":
		return
	var c := _highway
	var sz := c.size
	var cx := sz.x * 0.56
	var top_y := sz.y * 0.30
	var bot_y := sz.y * 0.91
	var top_w := 180.0
	var bot_w := 520.0
	var hit_t := 0.88
	var hit_y := lerpf(top_y, bot_y, hit_t)

	# Translucent obsidian perspective highway deck
	var deck := PackedVector2Array([
		Vector2(cx - top_w * 0.5, top_y),
		Vector2(cx + top_w * 0.5, top_y),
		Vector2(cx + bot_w * 0.5, bot_y),
		Vector2(cx - bot_w * 0.5, bot_y),
	])
	c.draw_colored_polygon(deck, Color(0.03, 0.04, 0.09, 0.76))
	# Neon outer rails
	c.draw_line(deck[0], deck[3], Color(0.31, 0.85, 1.0, 0.75), 3.0, true)
	c.draw_line(deck[1], deck[2], Color(0.84, 0.34, 1.0, 0.75), 3.0, true)

	# Lane dividers
	for i in range(1, 4):
		var frac := float(i) / 4.0
		var p1 := Vector2(cx + lerpf(-top_w * 0.5, top_w * 0.5, frac), top_y)
		var p2 := Vector2(cx + lerpf(-bot_w * 0.5, bot_w * 0.5, frac), bot_y)
		c.draw_line(p1, p2, Color(1.0, 1.0, 1.0, 0.16), 1.5, true)

	# Scrolling beat grid bars
	var bpm := float(_active_song["bpm"])
	var step := 60.0 / bpm
	var first_b := int(floor(_song_time / step))
	for b in range(first_b, first_b + 5):
		var dt := float(b) * step - _song_time
		var p := 1.0 - (dt / NOTE_TRAVEL_SEC)
		if p >= 0.0 and p <= 1.0:
			var persp := p * p * 0.55 + p * 0.45
			var y := lerpf(top_y, hit_y, persp)
			var w := lerpf(top_w, bot_w, (y - top_y) / (bot_y - top_y))
			c.draw_line(Vector2(cx - w * 0.5, y), Vector2(cx + w * 0.5, y), Color(1.0, 1.0, 1.0, 0.14), 1.5)

	# Glowing hit receptors
	var hit_w := lerpf(top_w, bot_w, hit_t)
	for lane in range(4):
		var frac := (float(lane) + 0.5) / 4.0
		var rx := cx + lerpf(-hit_w * 0.5, hit_w * 0.5, frac)
		var col := LANE_COLORS[lane]
		var g := _lane_glow[lane]
		var pr := _lane_press[lane]
		var r := 24.0 + g * 8.0 + pr * 4.0
		c.draw_circle(Vector2(rx, hit_y), r + 8.0, Color(col.r, col.g, col.b, 0.14 + g * 0.35 + pr * 0.18))
		c.draw_circle(Vector2(rx, hit_y), r, Color(0.05, 0.07, 0.12, 0.92))
		c.draw_arc(Vector2(rx, hit_y), r, 0.0, TAU, 28, col.lightened(g * 0.5), 3.0 + g * 2.0, true)
		c.draw_string(ThemeDB.fallback_font, Vector2(rx - 5, hit_y + 6), LANE_LABELS[lane], HORIZONTAL_ALIGNMENT_CENTER, -1, 16, col.lightened(0.3))

	# Scrolling notes
	for n in _chart:
		if n["hit"] or n["missed"]:
			continue
		var dt := float(n["time"]) - _song_time
		if dt < -HIT_WINDOW_GOOD or dt > NOTE_TRAVEL_SEC:
			continue
		var p := 1.0 - (dt / NOTE_TRAVEL_SEC)
		var persp := p * p * 0.55 + p * 0.45
		var y := lerpf(top_y, hit_y, persp)
		var w := lerpf(top_w, bot_w, (y - top_y) / (bot_y - top_y))
		var lane := int(n["lane"])
		var frac := (float(lane) + 0.5) / 4.0
		var nx := cx + lerpf(-w * 0.5, w * 0.5, frac)
		var col := LANE_COLORS[lane]
		var nr := lerpf(10.0, 24.0, clampf(persp, 0.0, 1.1))
		c.draw_circle(Vector2(nx, y), nr + 6.0, Color(col.r, col.g, col.b, 0.28))
		c.draw_circle(Vector2(nx, y), nr, col)
		c.draw_circle(Vector2(nx, y - nr * 0.22), nr * 0.42, Color(1.0, 1.0, 1.0, 0.65))

	# Intuitive live controls hint during first 7 seconds of song
	if _song_time < 7.5:
		var ha := clampf(1.0 - maxf(0.0, _song_time - 5.5) / 2.0, 0.0, 1.0)
		c.draw_string(ThemeDB.fallback_font, Vector2(cx - 210, top_y - 46), "PRESS  [A]  [S]  [D]  [F]  WHEN NOTES HIT THE RINGS", HORIZONTAL_ALIGNMENT_CENTER, 420, 14, Color(0.92, 0.96, 1.0, ha))

	# Hit judgement callout
	if _feedback_timer > 0.0:
		var fc := _feedback_color
		fc.a = clampf(_feedback_timer / 0.35, 0.0, 1.0)
		c.draw_string(ThemeDB.fallback_font, Vector2(cx - 120, top_y - 24), _feedback_text, HORIZONTAL_ALIGNMENT_CENTER, 240, 26, fc)
