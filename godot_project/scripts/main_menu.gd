extends Control

var _continue_btn: Button
var _status_lbl: Label
var _settings_panel: PanelContainer
var _confirm_dialog: ConfirmationDialog
var _sens_slider: HSlider
var _fov_slider: HSlider
var _vol_slider: HSlider
var _bob_check: CheckButton
var _hints_check: CheckButton
var _gfx_opt: OptionButton


func _ready() -> void:
	theme = AcademyTheme.shared_theme()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color("#293956"), Color("#0b0f15")])
	var backdrop := GradientTexture2D.new()
	backdrop.gradient = gradient
	backdrop.fill = GradientTexture2D.FILL_RADIAL
	backdrop.fill_from = Vector2(.48, .4)
	backdrop.fill_to = Vector2(.96, .82)
	bg.texture = backdrop
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(460, 500)
	var style := StyleBoxFlat.new()
	style.bg_color = AcademyTheme.PANEL
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_color = AcademyTheme.GOLD
	style.content_margin_left = 32
	style.content_margin_right = 32
	style.content_margin_top = 28
	style.content_margin_bottom = 28
	card.add_theme_stylebox_override("panel", style)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	var title := Label.new()
	title.text = "STRING THEORY"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(0.96, 0.82, 0.42))
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = "Thermal Frontiers  |  USC AME 310"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color(0.68, 0.80, 0.94))
	vbox.add_child(sub)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	vbox.add_child(spacer)

	var new_btn := _menu_btn("New Game", _on_new_game)
	vbox.add_child(new_btn)
	AcademyTheme.guide(new_btn, not GameState.has_active_save)

	_continue_btn = _menu_btn("Continue", _on_continue)
	_continue_btn.disabled = not GameState.has_active_save
	if GameState.has_active_save:
		_continue_btn.text = "Continue (%s — $%d)" % [GameState.player_name, GameState.credits]
	vbox.add_child(_continue_btn)
	AcademyTheme.guide(_continue_btn, GameState.has_active_save)

	vbox.add_child(_menu_btn("Virtual Laboratory (Python)", _on_virtual_lab))
	vbox.add_child(_menu_btn("Settings", _on_open_settings))
	vbox.add_child(_menu_btn("Quit", _on_quit))

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_lbl.add_theme_font_size_override("font_size", 12)
	_status_lbl.add_theme_color_override("font_color", Color(0.62, 0.78, 0.92))
	vbox.add_child(_status_lbl)

	_confirm_dialog = ConfirmationDialog.new()
	_confirm_dialog.title = "Overwrite Existing Career?"
	_confirm_dialog.dialog_text = "Starting a New Game will replace your saved progress for %s. Continue?" % GameState.player_name
	_confirm_dialog.confirmed.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/character_creator.tscn")
	)
	add_child(_confirm_dialog)

	_build_settings_panel(style)


func _menu_btn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_font_size_override("font_size", 16)
	b.pressed.connect(func() -> void:
		AudioManager.play_click()
		cb.call()
	)
	return b


func _build_settings_panel(style: StyleBoxFlat) -> void:
	_settings_panel = PanelContainer.new()
	_settings_panel.anchor_left = 0.5
	_settings_panel.anchor_right = 0.5
	_settings_panel.anchor_top = 0.5
	_settings_panel.anchor_bottom = 0.5
	_settings_panel.offset_left = -230
	_settings_panel.offset_right = 230
	_settings_panel.offset_top = -235
	_settings_panel.offset_bottom = 235
	_settings_panel.add_theme_stylebox_override("panel", style)
	_settings_panel.visible = false
	add_child(_settings_panel)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 9)
	_settings_panel.add_child(sv)

	var st := Label.new()
	st.text = "Settings"
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st.add_theme_font_size_override("font_size", 22)
	sv.add_child(st)

	sv.add_child(_slider_label("Mouse Sensitivity"))
	_sens_slider = HSlider.new()
	_sens_slider.min_value = 0.0008
	_sens_slider.max_value = 0.0060
	_sens_slider.step = 0.0002
	_sens_slider.value = GameState.mouse_sensitivity
	sv.add_child(_sens_slider)

	sv.add_child(_slider_label("Field of View (FOV)"))
	_fov_slider = HSlider.new()
	_fov_slider.min_value = 60.0
	_fov_slider.max_value = 100.0
	_fov_slider.step = 1.0
	_fov_slider.value = GameState.fov
	sv.add_child(_fov_slider)

	sv.add_child(_slider_label("Audio Volume"))
	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 1.0
	_vol_slider.step = 0.05
	_vol_slider.value = GameState.master_volume
	sv.add_child(_vol_slider)

	sv.add_child(_slider_label("Graphics Preset (Integrated GPU friendly)"))
	_gfx_opt = OptionButton.new()
	_gfx_opt.add_item("Low (Max Battery / FPS)", 0)
	_gfx_opt.add_item("Medium (Balanced)", 1)
	_gfx_opt.add_item("High (Sharp Shadows & MSAA)", 2)
	_gfx_opt.selected = clampi(GameState.graphics_quality, 0, 2)
	sv.add_child(_gfx_opt)

	_bob_check = CheckButton.new()
	_bob_check.text = "Head Bob"
	_bob_check.button_pressed = GameState.head_bob_enabled
	sv.add_child(_bob_check)

	_hints_check = CheckButton.new()
	_hints_check.text = "Show Educational Hints"
	_hints_check.button_pressed = GameState.show_hints
	sv.add_child(_hints_check)

	sv.add_child(_menu_btn("Save & Close", _on_save_settings))


func _slider_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 13)
	return l


func _on_new_game() -> void:
	if GameState.has_active_save:
		_confirm_dialog.popup_centered()
	else:
		get_tree().change_scene_to_file("res://scenes/character_creator.tscn")


func _on_continue() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _on_virtual_lab() -> void:
	var root_dir := ProjectSettings.globalize_path("res://").path_join("..")
	var py_exe := root_dir.path_join(".venv/Scripts/python.exe").simplify_path()
	var lab_py := root_dir.path_join("python_lab/standalone_lab.py").simplify_path()
	if not FileAccess.file_exists(py_exe) or not FileAccess.file_exists(lab_py):
		_status_lbl.text = "Standalone lab not found at python_lab/standalone_lab.py"
		return
	var pid := OS.create_process(py_exe, PackedStringArray([lab_py]))
	if pid > 0:
		_status_lbl.text = "Launched standalone Python Virtual Laboratory."
	else:
		_status_lbl.text = "Failed to start standalone Python Virtual Laboratory."


func _on_open_settings() -> void:
	_settings_panel.visible = true


func _on_save_settings() -> void:
	GameState.mouse_sensitivity = float(_sens_slider.value)
	GameState.fov = float(_fov_slider.value)
	GameState.master_volume = float(_vol_slider.value)
	GameState.graphics_quality = _gfx_opt.selected
	GameState.head_bob_enabled = _bob_check.button_pressed
	GameState.show_hints = _hints_check.button_pressed
	GameState.save_game()
	_settings_panel.visible = false


func _on_quit() -> void:
	get_tree().quit()
