class_name AcademyTheme
extends RefCounted

const GOLD := Color("#e5bc73")
const CYAN := Color("#6ec4df")
const TEXT := Color("#e7edf7")
const PANEL := Color("#131a24")
const CARD := Color("#1a2332")
static var _theme: Theme
static var _glow: StyleBoxFlat
static var _glow_hover: StyleBoxFlat

static func panel(color: Color, edge: Color, line: int = 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = edge
	box.set_border_width_all(line)
	box.set_corner_radius_all(8)
	box.content_margin_left = 11
	box.content_margin_right = 11
	box.content_margin_top = 5
	box.content_margin_bottom = 5
	return box

static func shared_theme() -> Theme:
	if _theme == null:
		_theme = Theme.new()
		_theme.default_font_size = 15
		_theme.set_color("font_color", "Label", TEXT)
		for state in ["normal", "hover", "pressed", "disabled", "focus"]:
			var colors := {
				"normal": [CARD, Color("#3d4a60")],
				"hover": [Color("#273c50"), CYAN],
				"pressed": [Color("#314059"), GOLD],
				"disabled": [PANEL, Color("#2b3545")],
				"focus": [Color.TRANSPARENT, CYAN],
			}
			for kind in ["Button", "OptionButton", "CheckButton"]:
				_theme.set_stylebox(state, kind, panel(colors[state][0], colors[state][1]))
				_theme.set_color("font_color", kind, TEXT)
				_theme.set_color("font_disabled_color", kind, Color("#8998ab"))
		_glow = panel(Color("#4d371b"), GOLD, 2)
		_glow.shadow_color = Color(0.9, 0.66, 0.27, .42)
		_glow.shadow_size = 5
		_glow_hover = _glow.duplicate()
		_glow_hover.bg_color = Color("#69502b")
		_glow_hover.shadow_size = 7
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
