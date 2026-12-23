class_name EquationCard
extends PanelContainer

## Reusable MathText equation display card with variable definitions, SI units,
## assumptions, physical meaning, and dynamic active-variable highlighting.

var _tex_rect: TextureRect
var _base_tex: Texture2D
var _active_tex: Texture2D
var _var_label: Label
var _meaning_label: Label
var _assumptions_label: Label
var _live_readout: Label


var _built: bool = false


func _ready() -> void:
	_ensure_built()


func _ensure_built() -> void:
	if _built:
		return
	_built = true
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.07, 0.11, 0.17, 0.92)
	st.corner_radius_top_left = 10
	st.corner_radius_top_right = 10
	st.corner_radius_bottom_left = 10
	st.corner_radius_bottom_right = 10
	st.border_width_top = 1
	st.border_width_bottom = 1
	st.border_width_left = 1
	st.border_width_right = 1
	st.border_color = Color(0.28, 0.56, 0.84, 0.55)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 10
	st.content_margin_bottom = 10
	add_theme_stylebox_override("panel", st)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	add_child(vbox)

	var hdr := Label.new()
	hdr.text = "MATHEMATICAL MODEL (IDEAL VIBRATING STRING)"
	hdr.add_theme_font_size_override("font_size", 11)
	hdr.add_theme_color_override("font_color", Color(0.48, 0.82, 0.98))
	vbox.add_child(hdr)

	_tex_rect = TextureRect.new()
	_tex_rect.custom_minimum_size = Vector2(260, 68)
	_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vbox.add_child(_tex_rect)

	_live_readout = Label.new()
	_live_readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_live_readout.add_theme_font_size_override("font_size", 12)
	_live_readout.add_theme_color_override("font_color", Color(0.98, 0.82, 0.42))
	vbox.add_child(_live_readout)

	_var_label = Label.new()
	_var_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_var_label.add_theme_font_size_override("font_size", 12)
	_var_label.add_theme_color_override("font_color", Color(0.88, 0.92, 0.97))
	vbox.add_child(_var_label)

	_meaning_label = Label.new()
	_meaning_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_meaning_label.add_theme_font_size_override("font_size", 11)
	_meaning_label.add_theme_color_override("font_color", Color(0.74, 0.82, 0.90))
	vbox.add_child(_meaning_label)

	_assumptions_label = Label.new()
	_assumptions_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_assumptions_label.add_theme_font_size_override("font_size", 11)
	_assumptions_label.add_theme_color_override("font_color", Color(0.64, 0.74, 0.84))
	vbox.add_child(_assumptions_label)


func configure_ideal_string() -> void:
	_ensure_built()
	_base_tex = load("res://assets/equations/eq_ideal_string.png") as Texture2D
	_active_tex = load("res://assets/equations/eq_ideal_string_active.png") as Texture2D
	_tex_rect.texture = _base_tex
	_var_label.text = (
		"Variables (SI):  f = fundamental frequency (Hz)  |  L = vibrating length (m)\n"
		+ "F = string tension (N)  |  mu = linear mass density (kg/m)"
	)
	_meaning_label.text = (
		"Meaning: With L and mu held fixed at room temperature, tightening a peg increases tension F, "
		+ "raising frequency f proportional to sqrt(F). (Mechanical law, not a thermodynamic law.)"
	)
	_assumptions_label.text = (
		"Assumptions: Uniform tension, rigid end supports (nut & saddle), negligible bending stiffness, small amplitude."
	)


func set_highlighted_values(freq_hz: float, tension_n: float, length_m: float, mu_kg_m: float, highlight_active: bool) -> void:
	_ensure_built()
	if _active_tex != null and _base_tex != null:
		_tex_rect.texture = _active_tex if highlight_active else _base_tex
	_live_readout.text = "Live: f = %.2f Hz  |  F = %.2f N  |  L = %.4f m  |  mu = %.5f kg/m" % [freq_hz, tension_n, length_m, mu_kg_m]
