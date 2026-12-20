class_name AcademyTheme
extends RefCounted

const GOLD := Color("#f0c86e")
const CYAN := Color("#5fd0f0")
const TEXT := Color("#eef3fb")
const MUTED := Color("#96adc7")
const PANEL := Color(0.055, 0.082, 0.128, 0.94)
const CARD := Color(0.095, 0.135, 0.205, 0.96)
const EDGE := Color("#2f4562")
static var _theme: Theme
static var _glow: StyleBoxFlat
static var _glow_hover: StyleBoxFlat


static func panel(color: Color, edge: Color, line: int = 1, radius: int = 10, pad_x: int = 12, pad_y: int = 7) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = edge
	box.set_border_width_all(line)
	box.set_corner_radius_all(radius)
	box.content_margin_left = pad_x
	box.content_margin_right = pad_x
	box.content_margin_top = pad_y
	box.content_margin_bottom = pad_y
	return box


static func shared_theme() -> Theme:
	if _theme == null:
		_theme = Theme.new()
		_theme.default_font_size = 15
		_theme.set_color("font_color", "Label", TEXT)
		for state in ["normal", "hover", "pressed", "disabled", "focus"]:
			var colors := {
				"normal": [CARD, EDGE, 1],
				"hover": [Color("#1d324c"), CYAN, 1],
				"pressed": [Color("#28405c"), GOLD, 2],
				"disabled": [Color(0.055, 0.078, 0.115, 0.9), Color("#253142"), 1],
				"focus": [Color.TRANSPARENT, CYAN, 2],
			}
			for kind in ["Button", "OptionButton", "CheckButton"]:
				var sb := panel(colors[state][0], colors[state][1], colors[state][2], 9, 12, 6)
				_theme.set_stylebox(state, kind, sb)
				_theme.set_color("font_color", kind, TEXT)
				_theme.set_color("font_hover_color", kind, Color.WHITE)
				_theme.set_color("font_disabled_color", kind, Color("#7387a0"))
		_glow = panel(Color("#4a361a"), GOLD, 2, 9, 12, 6)
		_glow.shadow_color = Color(0.94, 0.72, 0.30, 0.45)
		_glow.shadow_size = 7
		_glow_hover = _glow.duplicate()
		_glow_hover.bg_color = Color("#634923")
		_glow_hover.shadow_size = 9
	return _theme


static func guide(button: Button, next: bool) -> void:
	if button == null:
		return
	var enabled := next and GameState.show_hints and not button.disabled and button.visible
	if bool(button.get_meta("academy_guided", false)) == enabled:
		return
	button.set_meta("academy_guided", enabled)
	if enabled:
		shared_theme()
		button.add_theme_stylebox_override("normal", _glow)
		button.add_theme_stylebox_override("hover", _glow_hover)
	else:
		button.remove_theme_stylebox_override("normal")
		button.remove_theme_stylebox_override("hover")
