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


func play_guitar_pluck(freq: float = 246.94, brightness: float = 0.52) -> void:
	var playback := _sfx_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null:
		return
	var count := mini(int(0.34 * _sample_rate), playback.get_frames_available())
	for i in range(count):
		var phase := TAU * freq * float(i) / _sample_rate
		var envelope := exp(-4.2 * float(i) / maxf(float(count), 1.0))
		var attack := minf(1.0, float(i) / 40.0)
		var wave := sin(phase) + brightness * (0.8 * sin(2.0 * phase) + 0.43 * sin(3.0 * phase))
		var sample := wave * envelope * attack * 0.17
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
