class_name PlayerController
extends CharacterBody3D

signal interact_prompt_changed(prompt: String)
signal bed_state_changed(in_bed: bool)

@export var walk_speed: float = 4.6
@export var sprint_speed: float = 7.4
@export var jump_velocity: float = 4.6
@export var interact_distance: float = 3.2
@export var max_step_height: float = 0.28

var _camera: Camera3D
var _ray: RayCast3D
var _pitch: float = 0.0
var _gravity: float = 12.0
var _bob_time: float = 0.0
var _step_accum: float = 0.0
var _cam_step_offset: float = 0.0
var _base_cam_y: float = 1.62
var _current_target: Node = null
var _ui_locked: bool = false
var _hand_anchor: Node3D
var _carried_node: Node3D = null
var _carried_kind: String = "none"
var _in_bed: bool = false
var _bed_exit_pos: Vector3 = Vector3.ZERO
var _drag_looking: bool = false


func _ready() -> void:
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)) * 1.15
	floor_max_angle = deg_to_rad(46.0)
	floor_snap_length = 0.24

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.72
	col.shape = cap
	col.position = Vector3(0.0, 0.86, 0.0)
	add_child(col)

	_camera = Camera3D.new()
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_camera.position = Vector3(0.0, _base_cam_y, 0.0)
	_camera.fov = GameState.fov
	_camera.current = true
	add_child(_camera)

	_ray = RayCast3D.new()
	_ray.target_position = Vector3(0.0, 0.0, -interact_distance)
	_ray.enabled = true
	_ray.collide_with_areas = true
	_ray.collide_with_bodies = true
	_camera.add_child(_ray)

	_hand_anchor = Node3D.new()
	_hand_anchor.position = Vector3(0.32, -0.32, -0.58)
	_camera.add_child(_hand_anchor)

	call_deferred("_capture_mouse")


func get_view_camera() -> Camera3D:
	return _camera


func get_held_anchor() -> Node3D:
	return _hand_anchor


func set_carried_item(kind: String, spec: Dictionary = {}) -> void:
	if kind == _carried_kind and _carried_node != null and kind != "guitar":
		return
	_carried_kind = kind
	if _carried_node != null:
		_carried_node.queue_free()
		_carried_node = null
	if kind == "case":
		var packed := load("res://assets/models/guitar_case.glb") as PackedScene
		if packed != null:
			_carried_node = packed.instantiate() as Node3D
			if _carried_node != null:
				_carried_node.scale = Vector3.ONE * 0.42
				_carried_node.rotation_degrees = Vector3(-18.0, -72.0, 12.0)
				_carried_node.position = Vector3(0.0, -0.22, 0.0)
				_hand_anchor.add_child(_carried_node)
	elif kind == "guitar":
		var packed := load(str(spec.get("glb", "res://assets/models/guitar_lp.glb"))) as PackedScene
		if packed != null:
			_carried_node = packed.instantiate() as Node3D
			if _carried_node != null:
				GuitarCatalog.apply_visual_spec(_carried_node, spec)
				_carried_node.scale = Vector3.ONE * 0.46
				_carried_node.rotation_degrees = Vector3(14.0, -35.0, 26.0)
				_carried_node.position = Vector3(-0.04, -0.24, 0.0)
				_hand_anchor.add_child(_carried_node)


func _capture_mouse() -> void:
	if not _ui_locked:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func set_ui_locked(locked: bool) -> void:
	_ui_locked = locked
	if locked:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		velocity.x = 0.0
		velocity.z = 0.0
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func is_in_bed() -> bool:
	return _in_bed


func enter_bed_mode(pillow_pos: Vector3, exit_pos: Vector3) -> void:
	_in_bed = true
	_bed_exit_pos = exit_pos
	global_position = pillow_pos
	velocity = Vector3.ZERO
	rotation_degrees = Vector3(0.0, -145.0, 0.0)
	_pitch = deg_to_rad(78.0)
	_camera.rotation.x = _pitch
	_camera.position.y = 0.74
	set_ui_locked(false)
	bed_state_changed.emit(true)


func exit_bed_mode() -> void:
	if not _in_bed:
		return
	_in_bed = false
	global_position = _bed_exit_pos
	velocity = Vector3.ZERO
	_pitch = 0.0
	_camera.rotation.x = 0.0
	_camera.position.y = _base_cam_y
	bed_state_changed.emit(false)


func unstuck_to(pos: Vector3, yaw_deg: float = 0.0) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	_cam_step_offset = 0.0


func _input(event: InputEvent) -> void:
	if _ui_locked:
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_drag_looking = event.pressed
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_drag_looking = event.pressed
			if event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				get_viewport().set_input_as_handled()
				return

	if event is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or _drag_looking):
		var sens := GameState.mouse_sensitivity
		rotate_y(-event.relative.x * sens)
		var max_pitch := deg_to_rad(88.0) if _in_bed else deg_to_rad(82.0)
		var min_pitch := deg_to_rad(-25.0) if _in_bed else deg_to_rad(-82.0)
		var y_sign := -1.0 if GameState.invert_y else 1.0
		_pitch = clampf(_pitch - event.relative.y * sens * y_sign, min_pitch, max_pitch)
		_camera.rotation.x = _pitch


func _unhandled_input(event: InputEvent) -> void:
	if _ui_locked:
		return
	if _in_bed:
		if event.is_action_pressed("interact") or event.is_action_pressed("jump"):
			exit_bed_mode()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact"):
		if _current_target != null and _current_target.has_method("on_interact"):
			_current_target.on_interact(self)


func _physics_process(delta: float) -> void:
	_camera.fov = lerpf(_camera.fov, GameState.fov, clampf(10.0 * delta, 0.0, 1.0))

	if not _ui_locked:
		var yaw_k := float(Input.is_key_pressed(KEY_LEFT)) - float(Input.is_key_pressed(KEY_RIGHT))
		var pitch_k := float(Input.is_key_pressed(KEY_UP)) - float(Input.is_key_pressed(KEY_DOWN))
		if absf(yaw_k) > 0.0 or absf(pitch_k) > 0.0:
			rotate_y(yaw_k * 2.0 * delta)
			var max_p := deg_to_rad(88.0) if _in_bed else deg_to_rad(82.0)
			var min_p := deg_to_rad(-25.0) if _in_bed else deg_to_rad(-82.0)
			_pitch = clampf(_pitch + pitch_k * 1.6 * delta, min_p, max_p)
			_camera.rotation.x = _pitch

	if _in_bed:
		_camera.position.y = lerpf(_camera.position.y, 0.74, clampf(12.0 * delta, 0.0, 1.0))
		return

	if not is_on_floor():
		velocity.y -= _gravity * delta

	if _ui_locked:
		move_and_slide()
		return

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var move_dir := (transform.basis * Vector3(input_vec.x, 0.0, input_vec.y)).normalized()
	var sprinting := Input.is_action_pressed("sprint")
	var target_speed := sprint_speed if sprinting else walk_speed

	var accel := 14.0 if is_on_floor() else 4.0
	velocity.x = lerpf(velocity.x, move_dir.x * target_speed, clampf(accel * delta, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, move_dir.z * target_speed, clampf(accel * delta, 0.0, 1.0))

	var was_on_floor := is_on_floor()
	var pre_pos := global_position
	var expected_horiz := Vector3(velocity.x, 0.0, velocity.z) * delta

	move_and_slide()

	# Smooth curb / stair step-up when horizontally blocked on floor
	if was_on_floor and expected_horiz.length() > 0.002 and velocity.y <= 0.1:
		var actual_horiz := Vector3(global_position.x - pre_pos.x, 0.0, global_position.z - pre_pos.z)
		if actual_horiz.length() < expected_horiz.length() * 0.65:
			_try_step_up(expected_horiz)

	# Decay smooth step-up camera offset without jitter
	_cam_step_offset = lerpf(_cam_step_offset, 0.0, clampf(16.0 * delta, 0.0, 1.0))

	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	var bob_y := 0.0
	if is_on_floor() and horiz_speed > 0.35:
		_step_accum += horiz_speed * delta
		if _step_accum >= (1.65 if sprinting else 1.45):
			_step_accum = 0.0
			AudioManager.play_footstep()
		if GameState.head_bob_enabled and not GameState.reduced_motion:
			_bob_time += delta * (11.5 if sprinting else 8.2)
			bob_y = sin(_bob_time) * (0.036 if sprinting else 0.020)

	_camera.position.y = lerpf(_camera.position.y, _base_cam_y + bob_y + _cam_step_offset, clampf(18.0 * delta, 0.0, 1.0))
	if _hand_anchor != null:
		if _carried_kind == "guitar":
			# Keep guitar and hands steady while holding the instrument
			_hand_anchor.position.y = lerpf(_hand_anchor.position.y, -0.32, clampf(14.0 * delta, 0.0, 1.0))
		else:
			var sway_mult := 0.0 if GameState.reduced_motion else GameState.sway_intensity
			var breath := sin(Time.get_ticks_msec() * 0.0014) * 0.003 * sway_mult
			_hand_anchor.position.y = lerpf(_hand_anchor.position.y, -0.32 + bob_y * 0.22 * sway_mult + breath, clampf(10.0 * delta, 0.0, 1.0))
	_update_interaction_ray()


func _try_step_up(horiz_motion: Vector3) -> void:
	var params := PhysicsTestMotionParameters3D.new()
	var result := PhysicsTestMotionResult3D.new()

	# 1. Sweep up by max_step_height
	params.from = global_transform
	params.motion = Vector3(0.0, max_step_height, 0.0)
	var up_dist := max_step_height
	if PhysicsServer3D.body_test_motion(get_rid(), params, result):
		up_dist = result.get_travel().y
	if up_dist < 0.04:
		return

	# 2. Sweep horizontally at elevated height
	var elevated_tf := global_transform.translated(Vector3(0.0, up_dist, 0.0))
	params.from = elevated_tf
	params.motion = horiz_motion
	var fwd_travel := horiz_motion
	if PhysicsServer3D.body_test_motion(get_rid(), params, result):
		fwd_travel = result.get_travel()
	if Vector3(fwd_travel.x, 0.0, fwd_travel.z).length() < 0.002:
		return

	# 3. Sweep back down to rest on the curb/step surface
	var top_tf := elevated_tf.translated(fwd_travel)
	params.from = top_tf
	params.motion = Vector3(0.0, -up_dist - 0.02, 0.0)
	if not PhysicsServer3D.body_test_motion(get_rid(), params, result):
		return
	var normal := result.get_collision_normal()
	if normal.y < 0.72:
		return
	var final_pos := top_tf.origin + result.get_travel()
	var dy := final_pos.y - global_position.y
	if dy > 0.01 and dy <= max_step_height:
		global_position = final_pos
		_cam_step_offset -= dy


func _update_interaction_ray() -> void:
	var new_target: Node = null
	var prompt := ""
	if _ray.is_colliding():
		var hit := _ray.get_collider()
		if hit != null and hit.has_meta("interact_owner"):
			new_target = hit.get_meta("interact_owner")
		elif hit != null and hit.has_method("on_interact"):
			new_target = hit
		if new_target != null and new_target.has_method("get_prompt"):
			prompt = str(new_target.get_prompt())
	_current_target = new_target
	interact_prompt_changed.emit(prompt)
