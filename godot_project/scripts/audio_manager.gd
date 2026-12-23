extends Node

var _sfx_player: AudioStreamPlayer
var _sfx_gen: AudioStreamGenerator
var _ambient_player: AudioStreamPlayer
var _ambient_gen: AudioStreamGenerator
var _ambient_phase: float = 0.0
var _ambient_phase2: float = 0.0
var _sample_rate: float = 22050.0
var _tuning_player: AudioStreamPlayer
var _tuning_hz: float = 0.0
var _tuning_pitch: float = 0.0
var _tuning_phase: float = 0.0
var _tuning_amp: float = 0.0


func _ready() -> void:
	_sfx_gen = AudioStreamGenerator.new()
	_sfx_gen.mix_rate = _sample_rate
	_sfx_gen.buffer_length = 0.45
	_sfx_player = AudioStreamPlayer.new()
	if OS.has_feature("web"):
		_sfx_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	_sfx_player.stream = _sfx_gen
	add_child(_sfx_player)
	_sfx_player.play()

	var tuning_stream := AudioStreamGenerator.new()
	tuning_stream.mix_rate = _sample_rate
	tuning_stream.buffer_length = 0.075
	_tuning_player = AudioStreamPlayer.new()
	if OS.has_feature("web"):
		_tuning_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	_tuning_player.stream = tuning_stream
	add_child(_tuning_player)

	_ambient_gen = AudioStreamGenerator.new()
	_ambient_gen.mix_rate = _sample_rate
	_ambient_gen.buffer_length = 0.25
	_ambient_player = AudioStreamPlayer.new()
	if OS.has_feature("web"):
		_ambient_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	_ambient_player.stream = _ambient_gen
	add_child(_ambient_player)
	_ambient_player.play()


func _exit_tree() -> void:
	if _sfx_player != null:
		_sfx_player.stop()
		_sfx_player.stream = null
		_sfx_player.free()
		_sfx_player = null
	if _ambient_player != null:
		_ambient_player.stop()
		_ambient_player.stream = null
		_ambient_player.free()
		_ambient_player = null
	if _tuning_player != null:
		_tuning_player.stop()
		_tuning_player.stream = null
		_tuning_player.free()
		_tuning_player = null
	_sfx_gen = null
	_ambient_gen = null


func _process(_delta: float) -> void:
	var vol := clampf(GameState.master_volume, 0.0, 1.0)
	_sfx_player.volume_db = linear_to_db(maxf(vol, 0.0001))
	_ambient_player.volume_db = linear_to_db(maxf(vol * 0.14, 0.0001))
	if _tuning_player != null:
		_tuning_player.volume_db = linear_to_db(maxf(vol, 0.0001))
	_fill_ambient()
	_fill_tuning_tone()
	if not _strum_queue.is_empty():
		var now_s := Time.get_ticks_msec() * 0.001
		while not _strum_queue.is_empty() and float(_strum_queue[0]["t"]) <= now_s:
			var item: Dictionary = _strum_queue.pop_front()
			play_guitar_pluck(float(item["f"]), float(item["b"]))


func start_tuning_tone(freq: float) -> void:
	if _tuning_player == null:
		return
	_tuning_hz = freq
	_tuning_pitch = freq
	_tuning_phase = 0.0
	_tuning_amp = 0.0
	_tuning_player.play()
	_fill_tuning_tone()


func update_tuning_tone(freq: float) -> void:
	_tuning_hz = freq


func stop_tuning_tone() -> void:
	_tuning_hz = 0.0


func _fill_tuning_tone() -> void:
	if _tuning_player == null or not _tuning_player.playing:
		return
	var playback := _tuning_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null:
		return
	var frames := mini(playback.get_frames_available(), int(0.041 * _sample_rate))
	for _i in range(frames):
		_tuning_amp = lerpf(_tuning_amp, 0.17 if _tuning_hz > 0.0 else 0.0, 0.004)
		if _tuning_hz > 0.0:
			_tuning_pitch = lerpf(_tuning_pitch, _tuning_hz, 0.013)
		_tuning_phase = fposmod(_tuning_phase + TAU * _tuning_pitch / _sample_rate, TAU)
		var tone := sin(_tuning_phase) + 0.27 * sin(2.0 * _tuning_phase) + 0.08 * sin(3.0 * _tuning_phase)
		var sample := tone * _tuning_amp
		playback.push_frame(Vector2(sample, sample))
	if _tuning_hz <= 0.0 and _tuning_amp < 0.0001:
		_tuning_player.stop()


func _fill_ambient() -> void:
	if not _ambient_player.playing:
		return
	var pb := _ambient_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return
	var frames := pb.get_frames_available()
	if frames <= 0:
		return
	var inc1 := 110.0 / _sample_rate
	var inc2 := 164.81 / _sample_rate
	for _i in range(frames):
		_ambient_phase = fmod(_ambient_phase + inc1, 1.0)
		_ambient_phase2 = fmod(_ambient_phase2 + inc2, 1.0)
		var s := 0.28 * sin(TAU * _ambient_phase) + 0.18 * sin(TAU * _ambient_phase2)
		pb.push_frame(Vector2(s, s))


func play_footstep() -> void:
	_push_tone(95.0, 0.055, 0.28, true)


func play_door() -> void:
	_push_tone(190.0, 0.11, 0.24, true)


func play_click() -> void:
	_push_tone(620.0, 0.035, 0.18, false)


func play_voice_blip(base_hz: float = 340.0) -> void:
	# Animal Crossing-style warm pitched vocal chirp
	var jitter := randf_range(0.92, 1.14)
	_push_tone(base_hz * jitter, 0.042, 0.16, false)


func play_purchase() -> void:
	_push_chord([329.63, 415.30, 493.88, 659.25], 0.36, 0.22)


var amp_mode: String = "clean" # clean | acoustic | overdrive | high_gain
var tone_knob: float = 0.65 # 0.0 warm .. 1.0 bright
var _strum_queue: Array[Dictionary] = []


func set_amp_mode(mode_id: String) -> void:
	amp_mode = mode_id


func set_tone(val: float) -> void:
	tone_knob = clampf(val, 0.0, 1.0)


func play_metronome(accent: bool = false) -> void:
	_push_tone(1100.0 if accent else 760.0, 0.025, 0.22 if accent else 0.14, false)


func play_guitar_chord(freqs: Array, upstroke: bool = false, brightness: float = 0.58) -> void:
	var ordered := freqs.duplicate()
	if upstroke:
		ordered.reverse()
	var now_s := Time.get_ticks_msec() * 0.001
	var spacing := 0.026
	for idx in range(ordered.size()):
		var f := float(ordered[idx])
		if f > 20.0:
			_strum_queue.append({"t": now_s + idx * spacing, "f": f, "b": brightness})


func play_guitar_pluck(freq: float = 246.94, brightness: float = 0.52) -> void:
	var playback := _sfx_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null:
		return
	var clamped_f := clampf(freq, 65.0, 1400.0)
	var period := maxi(8, int(round(_sample_rate / clamped_f)))
	var buf := PackedFloat32Array()
	buf.resize(period)
	# Seed waveguide delay line with pick excitation shaped by tone & pickup brightness
	var bright := clampf(brightness * 0.6 + tone_knob * 0.4, 0.12, 0.96)
	var prev_noise := 0.0
	for i in range(period):
		var raw := randf_range(-1.0, 1.0)
		var shaped := lerpf(prev_noise, raw, bright)
		prev_noise = shaped
		buf[i] = shaped

	var dur := 0.62 if amp_mode == "acoustic" else 0.52
	var count := mini(int(dur * _sample_rate), playback.get_frames_available())
	var decay := 0.9965 if amp_mode == "acoustic" else (0.9955 if amp_mode == "clean" else 0.9972)
	var drive := 1.0
	if amp_mode == "overdrive":
		drive = 2.6
	elif amp_mode == "high_gain":
		drive = 5.4
	var ptr := 0
	var prev_out := 0.0
	var body_lp := 0.30 + bright * 0.48
	for i in range(count):
		var cur := buf[ptr]
		var nxt := buf[(ptr + 1) % period]
		var filtered := 0.5 * (cur + nxt) * decay
		buf[ptr] = filtered
		ptr = (ptr + 1) % period
		var out := lerpf(prev_out, cur, body_lp)
		prev_out = out
		var sample := tanh(out * drive) * (0.28 if drive > 1.5 else 0.36)
		var env := minf(1.0, float(i) / 14.0) * exp(-2.4 * float(i) / maxf(float(count), 1.0))
		sample *= env
		playback.push_frame(Vector2(sample, sample))


func _push_tone(freq: float, dur: float, amp: float, noisy: bool) -> void:
	var pb := _sfx_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return
	var count := mini(int(dur * _sample_rate), pb.get_frames_available())
	var phase := 0.0
	var inc := freq / _sample_rate
	for i in range(count):
		var env := exp(-5.0 * float(i) / maxf(float(count), 1.0))
		phase += inc
		var s := sin(TAU * phase)
		if noisy:
			s = s * 0.45 + randf_range(-0.55, 0.55)
		var v := s * env * amp
		pb.push_frame(Vector2(v, v))


func _push_chord(freqs: Array, dur: float, amp: float) -> void:
	var pb := _sfx_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return
	var count := mini(int(dur * _sample_rate), pb.get_frames_available())
	for i in range(count):
		var t := float(i) / _sample_rate
		var env := exp(-4.2 * float(i) / maxf(float(count), 1.0))
		var s := 0.0
		for f in freqs:
			s += sin(TAU * float(f) * t)
		var v := (s / maxf(float(freqs.size()), 1.0)) * env * amp
		pb.push_frame(Vector2(v, v))
