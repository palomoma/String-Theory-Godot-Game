class_name AcademyTheme
extends RefCounted

# Refined Studio Palette inspired by String Theory Classic Lab
const GOLD := Color("#e8bd7b")      # Signature champagne gold
const CYAN := Color("#84c7df")      # Studio ice-blue
const EMERALD := Color("#8ed8c7")   # Mint sage accent
const LAVENDER := Color("#ad88d7")  # Classic Lab royal lavender
const TEXT := Color("#f1eee7")      # Warm ivory text
const MUTED := Color("#a9b5c1")     # Muted slate-silver
const PANEL := Color(0.063, 0.082, 0.106, 0.92) # #10151b
const CARD := Color(0.094, 0.122, 0.157, 0.95)  # #181f28
const EDGE := Color(0.188, 0.235, 0.286, 0.78)  # #303c49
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


static func glass_panel(color: Color = PANEL, edge: Color = EDGE, left_accent: int = 1, radius: int = 14, pad_x: int = 16, pad_y: int = 12, shadow_alpha: float = 0.48, shadow_size: int = 16) -> StyleBoxFlat:
	var box := panel(color, edge, 1, radius, pad_x, pad_y)
	box.border_width_left = maxi(1, left_accent)
	box.anti_aliasing = true
	box.shadow_color = Color(0.0, 0.02, 0.06, shadow_alpha)
	box.shadow_size = shadow_size
	box.shadow_offset = Vector2(0, 6)
	return box


static func chip_style(bg: Color = Color(0.11, 0.16, 0.24, 0.92), edge: Color = Color(0.36, 0.68, 0.88, 0.6), radius: int = 6, pad_x: int = 7, pad_y: int = 2) -> StyleBoxFlat:
	var box := panel(bg, edge, 1, radius, pad_x, pad_y)
	box.anti_aliasing = true
	return box


static func shared_theme() -> Theme:
	if _theme == null:
		_theme = Theme.new()
		_theme.default_font_size = 15
		_theme.set_color("font_color", "Label", TEXT)
		for state in ["normal", "hover", "pressed", "disabled", "focus"]:
			var colors := {
				"normal": [CARD, EDGE, 1],
				"hover": [Color(0.11, 0.19, 0.30, 0.96), CYAN, 1],
				"pressed": [Color(0.14, 0.25, 0.38, 0.98), GOLD, 2],
				"disabled": [Color(0.045, 0.064, 0.095, 0.78), Color(0.18, 0.24, 0.32, 0.42), 1],
				"focus": [Color.TRANSPARENT, CYAN, 2],
			}
			for kind in ["Button", "OptionButton", "CheckButton"]:
				var sb := panel(colors[state][0], colors[state][1], colors[state][2], 10, 14, 7)
				sb.anti_aliasing = true
				if state == "hover":
					sb.shadow_color = Color(0.31, 0.85, 1.0, 0.24)
					sb.shadow_size = 8
				elif state == "pressed":
					sb.shadow_color = Color(0.96, 0.80, 0.43, 0.22)
					sb.shadow_size = 6
				_theme.set_stylebox(state, kind, sb)
				_theme.set_color("font_color", kind, TEXT)
				_theme.set_color("font_hover_color", kind, Color.WHITE)
				_theme.set_color("font_pressed_color", kind, GOLD)
				_theme.set_color("font_disabled_color", kind, Color("#6e829c"))
		var slider_bg := panel(Color(0.09, 0.13, 0.20, 0.95), Color(0.24, 0.36, 0.50, 0.55), 1, 5, 2, 4)
		var slider_fill := panel(CYAN, CYAN, 0, 5, 2, 4)
		_theme.set_stylebox("slider", "HSlider", slider_bg)
		_theme.set_stylebox("grabber_area", "HSlider", slider_fill)
		_theme.set_stylebox("grabber_area_highlight", "HSlider", panel(GOLD, GOLD, 0, 5, 2, 4))
		var line_sb := panel(Color(0.05, 0.075, 0.12, 0.95), EDGE, 1, 8, 10, 6)
		var line_focus := panel(Color(0.06, 0.095, 0.15, 0.98), CYAN, 1, 8, 10, 6)
		_theme.set_stylebox("normal", "LineEdit", line_sb)
		_theme.set_stylebox("focus", "LineEdit", line_focus)
		_theme.set_color("font_color", "LineEdit", TEXT)
		_glow = panel(Color(0.30, 0.21, 0.09, 0.96), GOLD, 2, 10, 14, 7)
		_glow.anti_aliasing = true
		_glow.shadow_color = Color(0.96, 0.78, 0.34, 0.45)
		_glow.shadow_size = 10
		_glow_hover = _glow.duplicate()
		_glow_hover.bg_color = Color(0.40, 0.28, 0.11, 0.98)
		_glow_hover.shadow_size = 14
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
