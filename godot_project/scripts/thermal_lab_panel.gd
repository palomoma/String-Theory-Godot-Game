class_name ThermalLabPanel
extends VBoxContainer

signal reading_updated(data: Dictionary)
signal experiment_logged(mission_id: int, record: Dictionary)

var reading: Dictionary = {}
var _http: HTTPRequest
var _server_url := "http://127.0.0.1:8765"
var _mount: Dictionary
var _session := ""
var _commands: Array[Dictionary] = []
var _awaiting := false
var _elapsed := 0.0
var _choice_index := ""
var _choices_key := ""
var _brief: Label
var _temp: Label
var _summary: Label
var _message: Label
var _progress: ProgressBar
var _start: Button
var _parts: HBoxContainer
var _select_part: OptionButton
var _adjustment: HSlider
var _fit: Button
var _probe: Button
var _unclamp: Button
var _question: Label
var _answers: Array[Button] = []
var _equations: Dictionary = {}
var _chart: Control
var _trace: Array[Dictionary] = []
var _plot_trial := 0
var _plot_selected := 0
var _last_sample := -1.0


func _ready() -> void:
	hide()
	set_process(false)
	add_theme_constant_override("separation", 3)
	_http = HTTPRequest.new()
	_http.timeout = 5.0
	add_child(_http)
	_http.request_completed.connect(_on_response)
	_brief = _add_label(AcademyTheme.TEXT)
	_summary = _add_label(AcademyTheme.TEXT)
	_temp = _add_label(AcademyTheme.CYAN)
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 6)
	add_child(actions)
	_start = _add_button(actions, "Begin exposure", _on_main_action)
	_probe = _add_button(actions, "Read neck probe", func() -> void: touch("neck"))
	_unclamp = _add_button(actions, "Release locking nut", func() -> void: touch("nut"))

	_parts = HBoxContainer.new()
	_parts.add_theme_constant_override("separation", 6)
	add_child(_parts)
	_select_part = OptionButton.new()
	_select_part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_select_part.item_selected.connect(func(index: int) -> void:
		_choice_index = str(_select_part.get_item_metadata(index))
		_update_fit_hint()
	)
	_parts.add_child(_select_part)
	_adjustment = HSlider.new()
	_adjustment.tooltip_text = "Left: more compliant flexure (or less linkage gain). Right: stiffer flexure (or more gain)."
	_adjustment.custom_minimum_size.x = 85
	_adjustment.min_value = 0
	_adjustment.max_value = 1
	_adjustment.step = .05
	_adjustment.value = .25
	_adjustment.value_changed.connect(func(_value: float) -> void: _update_fit_hint())
	_parts.add_child(_adjustment)
	_fit = _add_button(_parts, "Fit selected part", _install)
	_question = _add_label(Color("#f4db8d"))
	var ans_row := HBoxContainer.new()
	ans_row.add_theme_constant_override("separation", 6)
	add_child(ans_row)
	for i in range(3):
		var choice := i
		var button := _add_button(ans_row, "", func() -> void: _queue({"action": "answer", "choice": choice}))
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 11)
		_answers.append(button)
	_message = _add_label(Color("#ffc87a"))

	_progress = ProgressBar.new()
	_progress.show_percentage = false
	_progress.custom_minimum_size.y = 5
	add_child(_progress)
	_chart = Control.new()
	_chart.custom_minimum_size.y = 46
	_chart.draw.connect(_draw_temperatures)
	add_child(_chart)

	var equations := {
		"thermal": ["Thermal strain  ΔL/L₀ = αΔT", "eq_thermal_strain.png"],
		"energy": ["Energy audit  Q = ΔU for this exposure", "eq_first_law.png"],
		"radiation": ["Radiation uses absolute temperature (K)", "eq_radiation.png"],
	}
	for key in equations:
		var card := VBoxContainer.new()
		var note := Label.new()
		note.text = equations[key][0]
		note.add_theme_font_size_override("font_size", 12)
		card.add_child(note)
		var image := TextureRect.new()
		image.texture = load("res://assets/equations/" + equations[key][1])
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.custom_minimum_size = Vector2(0, 30)
		card.add_child(image)
		add_child(card)
		_equations[key] = card
		card.hide()


func _add_label(color: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label


func _add_button(parent: Container, title: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func mount(mission_id: int, gear: Dictionary, server_url: String) -> void:
	dismount()
	_server_url = server_url
	_mount = {"action": "mount", "mission": mission_id, "gear": gear}
	_choices_key = ""
	_plot_trial = 0
	_plot_selected = 0
	_last_sample = -1.0
	_trace.clear()
	show()
	set_process(true)
	_refresh()
	_queue(_mount)


func dismount() -> void:
	_http.cancel_request()
	hide()
	set_process(false)
	_commands.clear()
	_elapsed = 0.0
	_session = ""
	_awaiting = false
	reading = {}


func select_string(index: int) -> void:
	_plot_selected = index
	_chart.queue_redraw()


func pluck(index: int) -> void:
	select_string(index)
	if str(reading.get("stage", "")) in ["prepare", "revise"] and int(reading.get("mission", 0)) == 8:
		_install()
		return
	if str(reading.get("stage", "")) in ["inspect", "review"] and index not in reading.get("samples", []):
		_queue({"action": "pluck", "index": index})


func touch(part: String) -> void:
	var stage := str(reading.get("stage", ""))
	if part == "bridge" and int(reading.get("mission", 0)) == 9 and stage in ["prepare", "revise"]:
		_install()
	elif part == "neck" and stage == "review" and reading.get("probe_required", false):
		_queue({"action": "probe"})
	elif part == "nut" and reading.get("nut_clamped", false) and not reading.get("fine_tuners", false):
		_queue({"action": "unclamp"})


func retune(index: int, cents: float) -> void:
	if reading.get("can_tune", false):
		_queue({"action": "retune", "index": index, "cents": cents})


func _install() -> void:
	if not _choice_index.is_empty() and str(reading.get("stage", "")) in ["prepare", "revise"]:
		_queue({"action": "install", "part": _choice_index, "adjustment": _adjustment.value})


func _on_main_action() -> void:
	if reading.is_empty() or _session.is_empty():
		mount(int(_mount["mission"]), _mount["gear"], _server_url)
	elif reading.get("stage") == "failed":
		_queue({"action": "retry"})
	elif reading.get("can_start", false):
		_queue({"action": "start"})


func _queue(command: Dictionary) -> void:
	if not is_visible_in_tree():
		return
	if command.get("action") == "retune" and not _commands.is_empty():
		var last: Dictionary = _commands.back()
		if last.get("action") == "retune" and last["index"] == command["index"] and signf(last["cents"]) == signf(command["cents"]):
			last["cents"] += command["cents"]
			return
	if command.get("action") in ["start", "retry", "install", "answer"] and not _commands.is_empty():
		if _commands.back().get("action") == command["action"]:
			return
	_commands.append(command.duplicate())
	_send_next()


func _process(delta: float) -> void:
	if reading.get("stage") == "running":
		_elapsed = minf(4.0, _elapsed + delta)
		_send_next()
	else:
		_elapsed = 0.0


func _send_next() -> void:
	if _awaiting or not visible:
		return
	var command := {}
	# Bound time slices, even when a drag sends retune deltas every frame.
	if _elapsed >= .28 and not _session.is_empty():
		var spent := minf(_elapsed, 2.0)
		command = {"action": "step", "seconds": spent}
		_elapsed -= spent
	elif not _commands.is_empty():
		command = _commands.pop_front()
	else:
		return
	command["session"] = _session
	_awaiting = true
	var error := _http.request(_server_url + "/campaign/guitar", ["Content-Type: application/json"],
		HTTPClient.METHOD_POST, JSON.stringify(command))
	if error != OK:
		_offline("Could not contact the local Python server.")


func _on_response(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if not visible:
		return
	_awaiting = false
	var response: Variant = JSON.parse_string(body.get_string_from_utf8())
	if result != HTTPRequest.RESULT_SUCCESS or code < 200 or code >= 300 or not response is Dictionary:
		var reason := str(response.get("error", "")) if response is Dictionary else ""
		_offline(reason if not reason.is_empty() else "The local Python server did not respond.")
		return
	var before := str(reading.get("stage", ""))
	reading = response
	# JSON numbers arrive as floats. Keep note indices typed consistently for membership checks.
	for key in ["samples", "requested_samples"]:
		reading[key] = Array(reading[key]).map(func(index: Variant) -> int: return int(index))
	_session = str(reading["session"])
	if reading.get("stage") != "running":
		_elapsed = 0.0
	_ingest_sample()
	_refresh()
	reading_updated.emit(reading)
	if reading.get("stage") == "complete" and before != "complete":
		experiment_logged.emit(int(reading["mission"]), reading["record"])
	_send_next()


func _offline(reason: String) -> void:
	_awaiting = false
	_commands.clear()
	_elapsed = 0.0
	_session = ""
	reading = {}
	_refresh()
	var retry := "Reload the page and retry." if OS.has_feature("web") else "Start the updated game with Play_String_Theory.bat, then retry."
	_message.text = "%s %s" % [reason, retry]
	_message.show()


func _refresh() -> void:
	var stage := str(reading.get("stage", ""))
	var mission := int(reading.get("mission", 0))
	_progress.visible = stage == "running"
	_start.visible = stage in ["", "inspect", "prepare", "failed"]
	_start.disabled = stage not in ["", "failed"] and not bool(reading.get("can_start", false))
	_start.text = str(reading.get("action_text", "Retry Python connection"))
	if stage == "failed":
		_start.text = "Reset for another sound check"
	_probe.visible = stage == "review" and reading.get("probe_required", false)
	_probe.disabled = bool(reading.get("probe_taken", false))
	_unclamp.visible = stage in ["inspect", "running", "tune"] and mission in [4, 6] and reading.get("nut_clamped", false) and not reading.get("fine_tuners", false)
	_parts.visible = stage in ["prepare", "revise"] and not Array(reading.get("parts", [])).is_empty()
	_adjustment.visible = mission == 9
	_brief.visible = stage == "inspect" and not reading.get("can_start", false)
	_brief.text = str(reading.get("brief", ""))
	_summary.visible = stage != ""
	_chart.visible = stage != ""
	_question.visible = stage == "review"
	for button in _answers:
		button.visible = stage == "review"
		button.disabled = not bool(reading.get("can_answer", false))
	for key in _equations.keys():
		_equations[key].visible = stage in ["review", "complete"] and key == ("energy" if mission == 4 else ("radiation" if mission in [7, 9] else "thermal"))
	_message.text = str(reading.get("message", ""))
	_message.visible = not _message.text.is_empty()
	if reading.is_empty():
		_temp.show()
		_temp.text = "Connecting the guitar's thermal and acoustic probes…"
		_message.text = ""
		return

	var boundaries := "%s · h %.0f W/(m²·K) · radiation %s" % [
		"%.0f °C %s" % [reading["air"], "wall" if is_zero_approx(float(reading["h"])) else "air"],
		reading["h"], "on" if reading["radiation"] else "off"]
	var temperatures := "E4 %.1f °C  ·  E2 %.1f °C  ·  Neck %.1f °C" % [
		reading["strings_temp"][0], reading["strings_temp"][5], reading["neck"]]
	_temp.visible = stage != "inspect" or not reading["can_start"]
	_temp.text = temperatures if stage == "inspect" else temperatures + "\n" + boundaries
	_progress.value = 100.0 * float(reading["phase_time"]) / maxf(1.0, float(reading["phase_duration"]))
	_summary.text = _summarize(stage, mission)
	if stage == "review":
		_question.text = str(reading["question"])
		for i in range(_answers.size()):
			_answers[i].text = str(reading["choices"][i])
	var options: Array = reading["parts"]
	if _parts.visible and _choices_key != str(options):
		_choices_key = str(options)
		_select_part.clear()
		for option: Array in options:
			_select_part.add_item(str(option[1]))
			_select_part.set_item_metadata(_select_part.item_count - 1, str(option[0]))
		_select_part.select(0)
		_choice_index = str(options[0][0])
	_update_fit_hint()


func refresh_action_guides() -> void:
	var stage := str(reading.get("stage", ""))
	var needs_part := stage == "revise" or (stage == "prepare" and str(reading.get("part", "")) == "")
	AcademyTheme.guide(_start, reading.get("can_start", false) or stage == "failed")
	AcademyTheme.guide(_fit, needs_part)
	AcademyTheme.guide(_select_part, needs_part)
	AcademyTheme.guide(_probe, stage == "review" and not reading.get("probe_taken", false))
	AcademyTheme.guide(_unclamp, _unclamp.visible)
	for answer in _answers:
		AcademyTheme.guide(answer, reading.get("can_answer", false))


func _update_fit_hint() -> void:
	if not _parts.visible:
		return
	var target := "string" if int(reading["mission"]) == 8 else "bridge"
	_fit.tooltip_text = "Click the %s on the guitar to fit this part. This button is an alternate control." % target
	_fit.text = "Fit strings" if target == "string" else "Fit saddle"
	if target == "bridge":
		var setting := "%.1f N/mm" % (1.0 + 11.0 * _adjustment.value) if _choice_index == "compliance" else "%.0f%% gain" % (60.0 + 80.0 * _adjustment.value)
		_fit.text += " · " + setting
		_adjustment.tooltip_text = setting



func _summarize(stage: String, mission: int) -> String:
	var result: Dictionary = reading["report"]
	var reference: Dictionary = reading["reference"]
	match stage:
		"inspect":
			if reading["can_start"]:
				return "Baseline saved  ·  E4 %.1f °C  ·  E2 %.1f °C  ·  Neck %.1f °C" % [
					reading["baseline"]["strings_temp"][0], reading["baseline"]["strings_temp"][5], reading["baseline"]["neck"]]
			return "Pluck a string to unlock the exposure."
		"running":
			if mission == 6:
				return "Encore in %d s  ·  Worst pitch error %.1f¢" % [int(reading["time_left"]), reading["drift"]]
			var phase := str(reading["phase"]) if mission in [5, 9] else "Exposure"
			if mission in [7, 8, 9]:
				phase = ("Control trial" if int(reading["trial"]) == 0 else "Comparison trial") + "  ·  " + phase
			return "%s  ·  %.0f / %.0f simulated s  ·  Peak drift %.1f¢" % [
				phase, reading["phase_time"], reading["phase_duration"], reading["peak"]]
		"tune":
			return "Exposure paused at the measurement. E4 %.1f °C · E2 %.1f °C. Retune all six strings within ±4¢." % [
				reading["strings_temp"][0], reading["strings_temp"][5]]
		"prepare", "revise":
			if mission == 7:
				return "Closed shutter: E4 %.1f °C · neck %.1f °C. Keep the vacuum and open the radiant shutter." % [reference["strings_temp"][0], reference["neck"]]
			var fitted := str(reading.get("part", ""))
			var lead := "Reference peak %.1f¢." % reference.get("flight_peak" if mission == 9 else "peak", 0.0)
			if stage == "revise":
				lead += " This saddle reduced flight drift by %.1f%%. Try another setup to reach a 20%% reduction." % reading["improvement"]
			var fitted_name := ""
			for part: Array in reading["parts"]:
				if part[0] == fitted:
					fitted_name = str(part[1])
			if mission == 8:
				return lead + (" Click a string to fit the selected alloy." if fitted.is_empty()
					else " %s fitted. Repeat the same exposure." % fitted_name)
			return lead + (" Select a mechanism and click the bridge to fit it." if fitted.is_empty() or stage == "revise"
				else " %s fitted. Re-run with the same exposure and strings." % fitted_name)
		"failed":
			return "The encore started before all six strings were within ±4¢. Reset the sound check and try again."
		"review", "complete":
			var finding := "Peak %.1f¢ · Exposure ended at %.1f¢" % [result["peak"], result["drift"]]
			match mission:
				3:
					finding = "Cold start −10 °C → E4 %.1f °C · E2 %.1f °C · neck %.1f °C." % [
						result["strings_temp"][0], result["strings_temp"][5], result["neck"]]
				4:
					finding = "Heat in Q %.1f J · Stored ΔU %.1f J · Residual %.6f J" % [result["heat"], result["energy"], result["residual"]]
				5:
					for leg: Dictionary in reading["phase_log"]:
						finding += "\n%s  %.1f¢ peak" % [leg["name"], leg["peak"]]
				6:
					finding = "Encore ready at %.1f seconds · all six strings within ±4¢." % reading["time"]
				7:
					finding = "Closed / open shutter  ·  E4 %.1f / %.1f °C  ·  Q %.1f / %.1f J" % [
						reference["strings_temp"][0], result["strings_temp"][0], reference["heat"], result["heat"]]
				8:
					finding = "Nickel steel %.1f¢ peak vs %s %.1f¢ peak  ·  %+.1f%% reduction" % [
						reference["peak"], reading["alloy"], result["peak"], reading["improvement"]]
				9:
					finding = "Flight peak %.1f¢ → %.1f¢ (%.1f%% lower)  ·  Saddle travel %.3f mm" % [
						reference["flight_peak"], result["flight_peak"], reading["improvement"], reading["saddle_mm"]]
					var phases: Array = reading["phase_log"]
					var controls: Array = reading["reference_phases"]
					for i in range(mini(phases.size(), controls.size())):
						finding += "\n%s · %.1f → %.1f¢ peak" % [phases[i]["name"], controls[i]["peak"], phases[i]["peak"]]
			if stage == "complete":
				return finding + "\nLogged in your Research Notebook. " + str(reading["lesson"])
			var needed: Array = reading["requested_samples"]
			var measured: Array = reading["samples"]
			if not bool(reading["can_answer"]):
				var count := measured.filter(func(index: Variant) -> bool: return index in needed).size()
				if count < needed.size():
					finding += "\nSamples %d/%d. Pluck the highlighted strings." % [count, needed.size()]
				if reading["probe_required"] and not reading["probe_taken"]:
					finding += "\nTouch the neck to record the probe reading."
			return finding
	return ""


func _ingest_sample() -> void:
	var stamp := float(reading.get("time", 0.0))
	var trial := int(reading.get("trial", 0))
	if trial != _plot_trial or stamp < _last_sample:
		_trace.clear()
		_last_sample = -1.0
		_plot_trial = trial
	if stamp > _last_sample:
		_trace.append({"time": stamp, "neck": reading["neck"], "strings": reading["strings_temp"]})
		if _trace.size() > 180:
			_trace.pop_front()
		_last_sample = stamp
	_chart.queue_redraw()


func _draw_temperatures() -> void:
	var rect := Rect2(Vector2.ZERO, _chart.size)
	_chart.draw_rect(rect, Color("#111f30"))
	if _trace.is_empty() or rect.size.x < 160:
		return
	var font := ThemeDB.fallback_font
	var grid := Color("#314457")
	var text_color := Color("#a2b7ca")
	var area := Rect2(42, 8, rect.size.x - 53, rect.size.y - 28)
	var min_temp := -20.0
	var max_temp := 60.0
	var first := float(_trace.front()["time"])
	var latest := float(_trace.back()["time"])
	var duration := maxf(1.0, latest - first)
	for temperature in [60.0, 20.0, -20.0]:
		var y := area.end.y - inverse_lerp(min_temp, max_temp, temperature) * area.size.y
		_chart.draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), grid)
		_chart.draw_string(font, Vector2(5, y + 4), "%.0f °C" % temperature, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, text_color)
	for node in ["strings", "neck"]:
		var color := Color("#8ce1e8") if node == "strings" else Color("#ffbf73")
		var points := PackedVector2Array()
		for sample in _trace:
			var temp := float(sample["strings"][_plot_selected] if node == "strings" else sample["neck"])
			points.append(Vector2(
				area.position.x + (float(sample["time"]) - first) / duration * area.size.x,
				area.end.y - clampf(inverse_lerp(min_temp, max_temp, temp), 0.0, 1.0) * area.size.y))
		if points.size() > 1:
			_chart.draw_polyline(points, color, 2.0, true)
		_chart.draw_circle(points[-1], 2.3, color, true, -1, true)
	var note: String = ["E4", "B3", "G3", "D3", "A2", "E2"][_plot_selected]
	_chart.draw_string(font, Vector2(42, rect.size.y - 5), note + " string", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#8ce1e8"))
	_chart.draw_string(font, Vector2(120, rect.size.y - 5), "Neck", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#ffbf73"))
	_chart.draw_string(font, Vector2(rect.size.x - 142, rect.size.y - 5), "%.0f–%.0f s simulated" % [first, latest], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, text_color)
