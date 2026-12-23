class_name FreePlayUI
extends PanelContainer

## Guitar Free Play Mode with chord families, fret diagram, strumming,
## amp & tone modeling, metronome, and chord progression sequencer.

signal closed

const OPEN_HZ: Array[float] = [82.41, 110.00, 146.83, 196.00, 246.94, 329.63]
const STRING_NAMES: Array[String] = ["E2", "A2", "D3", "G3", "B3", "E4"]

# Frets from low E2 to high E4 (-1 = muted, 0 = open)
const CHORDS: Array[Dictionary] = [
	{"name": "E Major", "family": "Major", "frets": [0, 2, 2, 1, 0, 0]},
	{"name": "A Major", "family": "Major", "frets": [-1, 0, 2, 2, 2, 0]},
	{"name": "D Major", "family": "Major", "frets": [-1, -1, 0, 2, 3, 2]},
	{"name": "G Major", "family": "Major", "frets": [3, 2, 0, 0, 0, 3]},
	{"name": "C Major", "family": "Major", "frets": [-1, 3, 2, 0, 1, 0]},
	{"name": "E Minor", "family": "Minor", "frets": [0, 2, 2, 0, 0, 0]},
	{"name": "A Minor", "family": "Minor", "frets": [-1, 0, 2, 2, 1, 0]},
	{"name": "D Minor", "family": "Minor", "frets": [-1, -1, 0, 2, 3, 1]},
	{"name": "E7", "family": "7th", "frets": [0, 2, 0, 1, 0, 0]},
	{"name": "A7", "family": "7th", "frets": [-1, 0, 2, 0, 2, 0]},
	{"name": "G7", "family": "7th", "frets": [3, 2, 0, 0, 0, 1]},
	{"name": "Cmaj7", "family": "Maj7", "frets": [-1, 3, 2, 0, 0, 0]},
	{"name": "Am7", "family": "Min7", "frets": [-1, 0, 2, 0, 1, 0]},
	{"name": "Dsus2", "family": "Sus", "frets": [-1, -1, 0, 2, 3, 0]},
	{"name": "Dsus4", "family": "Sus", "frets": [-1, -1, 0, 2, 3, 3]},
	{"name": "E5 Power", "family": "Power", "frets": [0, 2, 2, -1, -1, -1]},
	{"name": "A5 Power", "family": "Power", "frets": [-1, 0, 2, 2, -1, -1]},
	{"name": "G5 Power", "family": "Power", "frets": [3, 5, 5, -1, -1, -1]},
]

var _selected: Dictionary = CHORDS[0]
var _diagram: Control
var _chord_lbl: Label
var _prog_lbl: Label
var _progression: Array[Dictionary] = []
var _playing_prog: bool = false
var _metro_on: bool = false
var _bpm: float = 96.0
var _beat_accum: float = 0.0
var _beat_idx: int = 0
var _prog_step: int = 0


func _ready() -> void:
	theme = AcademyTheme.shared_theme()
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(900, 560)
	position = Vector2(190, 80)
	add_theme_stylebox_override("panel", AcademyTheme.glass_panel(AcademyTheme.PANEL, AcademyTheme.GOLD, 2, 12, 20, 16))

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	add_child(root)

	var hdr := HBoxContainer.new()
	root.add_child(hdr)
	var title := Label.new()
	title.text = "GUITAR FREE PLAY STUDIO"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", AcademyTheme.GOLD)
	hdr.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "Close [Esc]"
	close_btn.pressed.connect(func() -> void:
		_playing_prog = false
		_metro_on = false
		visible = false
		closed.emit()
	)
	hdr.add_child(close_btn)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	root.add_child(body)

	# Left: Chord Palette Grid
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.25
	left.add_theme_constant_override("separation", 8)
	body.add_child(left)

	var hint := Label.new()
	hint.text = "Select any chord to preview it with Karplus-Strong physical string audio."
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", AcademyTheme.MUTED)
	left.add_child(hint)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	left.add_child(grid)
	for ch in CHORDS:
		var b := Button.new()
		b.text = str(ch["name"])
		b.custom_minimum_size = Vector2(0, 38)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			_selected = ch
			_chord_lbl.text = str(ch["name"])
			_diagram.queue_redraw()
			_strum(false)
		)
		grid.add_child(b)

	# Progression Builder Row
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 8)
	left.add_child(prow)
	var add_p := Button.new()
	add_p.text = "+ Add to Progression"
	add_p.pressed.connect(func() -> void:
		if _progression.size() < 8:
			_progression.append(_selected)
			_update_prog_label()
	)
	prow.add_child(add_p)
	var play_p := Button.new()
	play_p.text = "Play / Stop Loop"
	play_p.pressed.connect(func() -> void:
		_playing_prog = not _playing_prog
		_beat_accum = 0.0
		_prog_step = 0
	)
	prow.add_child(play_p)
	var clr_p := Button.new()
	clr_p.text = "Clear"
	clr_p.pressed.connect(func() -> void:
		_playing_prog = false
		_progression.clear()
		_update_prog_label()
	)
	prow.add_child(clr_p)

	_prog_lbl = Label.new()
	_prog_lbl.text = "Progression: (empty; click chords above and add)"
	_prog_lbl.add_theme_font_size_override("font_size", 12)
	_prog_lbl.add_theme_color_override("font_color", AcademyTheme.CYAN)
	left.add_child(_prog_lbl)

	# Right: Visual Chord Diagram + Amp/Tone/Tempo + Individual Strings
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	body.add_child(right)

	_chord_lbl = Label.new()
	_chord_lbl.text = str(_selected["name"])
	_chord_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chord_lbl.add_theme_font_size_override("font_size", 20)
	_chord_lbl.add_theme_color_override("font_color", AcademyTheme.TEXT)
	right.add_child(_chord_lbl)

	_diagram = Control.new()
	_diagram.custom_minimum_size = Vector2(240, 190)
	_diagram.draw.connect(_draw_chord_diagram)
	right.add_child(_diagram)

	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 8)
	right.add_child(srow)
	var dn := Button.new()
	dn.text = "Downstroke"
	dn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dn.pressed.connect(func() -> void: _strum(false))
	srow.add_child(dn)
	var up := Button.new()
	up.text = "Upstroke"
	up.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	up.pressed.connect(func() -> void: _strum(true))
	srow.add_child(up)

	# Individual String Pluck Buttons
	var prow_s := HBoxContainer.new()
	prow_s.add_theme_constant_override("separation", 4)
	right.add_child(prow_s)
	for i in range(6):
		var sb := Button.new()
		sb.text = STRING_NAMES[i]
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.pressed.connect(func() -> void:
			var fr: int = int(_selected["frets"][i])
			if fr >= 0:
				AudioManager.play_guitar_pluck(OPEN_HZ[i] * pow(2.0, float(fr) / 12.0), 0.65)
		)
		prow_s.add_child(sb)

	# Amp Mode & Tone
	var amp_opt := OptionButton.new()
	amp_opt.add_item("Amp: Clean Electric", 0)
	amp_opt.add_item("Amp: Acoustic Body", 1)
	amp_opt.add_item("Amp: Light Overdrive", 2)
	amp_opt.add_item("Amp: High-Gain Lead", 3)
	amp_opt.item_selected.connect(func(idx: int) -> void:
		var ids := ["clean", "acoustic", "overdrive", "high_gain"]
		AudioManager.set_amp_mode(ids[clampi(idx, 0, 3)])
	)
	right.add_child(amp_opt)

	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 8)
	right.add_child(trow)
	var tlbl := Label.new()
	tlbl.text = "Tone"
	trow.add_child(tlbl)
	var tsl := HSlider.new()
	tsl.min_value = 0.0
	tsl.max_value = 1.0
	tsl.step = 0.05
	tsl.value = AudioManager.tone_knob
	tsl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tsl.value_changed.connect(func(v: float) -> void: AudioManager.set_tone(v))
	trow.add_child(tsl)

	# Metronome & BPM
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 8)
	right.add_child(mrow)
	var mchk := CheckButton.new()
	mchk.text = "Metronome"
	mchk.toggled.connect(func(on: bool) -> void: _metro_on = on)
	mrow.add_child(mchk)
	var bpm_sl := HSlider.new()
	bpm_sl.min_value = 60.0
	bpm_sl.max_value = 160.0
	bpm_sl.step = 2.0
	bpm_sl.value = _bpm
	bpm_sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bpm_lbl := Label.new()
	bpm_lbl.text = "%d BPM" % int(_bpm)
	bpm_sl.value_changed.connect(func(v: float) -> void:
		_bpm = v
		bpm_lbl.text = "%d BPM" % int(v)
	)
	mrow.add_child(bpm_sl)
	mrow.add_child(bpm_lbl)


func _update_prog_label() -> void:
	if _progression.is_empty():
		_prog_lbl.text = "Progression: (empty; click chords above and add)"
		return
	var names: Array[String] = []
	for p in _progression:
		names.append(str(p["name"]))
	_prog_lbl.text = "Progression: " + "  >  ".join(names)


func _strum(upstroke: bool) -> void:
	var freqs: Array = []
	var frets: Array = _selected["frets"]
	for i in range(6):
		var fr := int(frets[i])
		if fr >= 0:
			freqs.append(OPEN_HZ[i] * pow(2.0, float(fr) / 12.0))
	AudioManager.play_guitar_chord(freqs, upstroke, 0.65)


func _process(delta: float) -> void:
	if not visible:
		return
	if not _metro_on and not _playing_prog:
		return
	_beat_accum += delta
	var interval := 60.0 / maxf(40.0, _bpm)
	if _beat_accum >= interval:
		_beat_accum -= interval
		if _metro_on:
			AudioManager.play_metronome((_beat_idx % 4) == 0)
		if _playing_prog and not _progression.is_empty() and (_beat_idx % 4) == 0:
			_selected = _progression[_prog_step % _progression.size()]
			_chord_lbl.text = str(_selected["name"])
			_diagram.queue_redraw()
			_strum(false)
			_prog_step += 1
		_beat_idx += 1


func _draw_chord_diagram() -> void:
	var sz := _diagram.size
	var x0 := (sz.x - 160.0) * 0.5
	var y0 := 32.0
	var dx := 32.0
	var dy := 28.0
	# Nut line
	_diagram.draw_line(Vector2(x0, y0), Vector2(x0 + dx * 5.0, y0), AcademyTheme.GOLD, 4.0)
	for f in range(1, 6):
		_diagram.draw_line(Vector2(x0, y0 + f * dy), Vector2(x0 + dx * 5.0, y0 + f * dy), AcademyTheme.EDGE, 1.5)
	for s in range(6):
		var sx := x0 + s * dx
		_diagram.draw_line(Vector2(sx, y0), Vector2(sx, y0 + 5.0 * dy), Color(0.75, 0.78, 0.82), 1.8 - float(s) * 0.14)
		var fr := int(_selected["frets"][s])
		if fr < 0:
			_diagram.draw_string(ThemeDB.fallback_font, Vector2(sx - 5.0, y0 - 10.0), "X", HORIZONTAL_ALIGNMENT_CENTER, -1, 14, AcademyTheme.CARDINAL)
		elif fr == 0:
			_diagram.draw_arc(Vector2(sx, y0 - 14.0), 5.5, 0.0, TAU, 16, AcademyTheme.EMERALD, 1.8)
		else:
			var draw_f := clampi(fr, 1, 5)
			_diagram.draw_circle(Vector2(sx, y0 + (float(draw_f) - 0.5) * dy), 8.5, AcademyTheme.CYAN)
