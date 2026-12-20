class_name PlayerController
extends CharacterBody3D

signal interact_prompt_changed(prompt: String)

@export var walk_speed: float = 4.6
@export var sprint_speed: float = 7.4
@export var jump_velocity: float = 4.6
@export var mouse_sensitivity: float = 0.0022
@export var interact_distance: float = 3.2

var _camera: Camera3D
var _ray: RayCast3D
var _pitch: float = 0.0
var _gravity: float = 12.0
var _bob_time: float = 0.0
var _base_cam_y: float = 1.62
var _current_target: Node = null
var _dialogue_locked: bool = false


func _ready() -> void:
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)) * 1.15
	floor_max_angle = deg_to_rad(46.0)

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.72
	col.shape = cap
	col.position = Vector3(0.0, 0.86, 0.0)
	add_child(col)

	_camera = Camera3D.new()
	_camera.position = Vector3(0.0, _base_cam_y, 0.0)
	_camera.fov = 72.0
	_camera.current = true
	add_child(_camera)

	_ray = RayCast3D.new()
	_ray.target_position = Vector3(0.0, 0.0, -interact_distance)
	_ray.enabled = true
	_ray.collide_with_areas = true
	_ray.collide_with_bodies = true
	_camera.add_child(_ray)

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func set_dialogue_locked(locked: bool) -> void:
	_dialogue_locked = locked
	if locked:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		velocity.x = 0.0
		velocity.z = 0.0
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if _dialogue_locked:
			return
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
		return

	if event is InputEventMouseButton and event.pressed and not _dialogue_locked:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not _dialogue_locked:
		rotate_y(-event.relative.x * mouse_sensitivity)
		_pitch = clampf(_pitch - event.relative.y * mouse_sensitivity, deg_to_rad(-80.0), deg_to_rad(80.0))
		_camera.rotation.x = _pitch

	if event.is_action_pressed("interact") and not _dialogue_locked:
		if _current_target != null and _current_target.has_method("on_interact"):
			_current_target.on_interact(self)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta

	if _dialogue_locked:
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

	move_and_slide()

	# Subtle head-bob
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and horiz_speed > 0.25:
		_bob_time += delta * (11.5 if sprinting else 8.2)
		_camera.position.y = _base_cam_y + sin(_bob_time) * (0.042 if sprinting else 0.025)
	else:
		_camera.position.y = lerpf(_camera.position.y, _base_cam_y, clampf(10.0 * delta, 0.0, 1.0))

	_update_interaction_ray()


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
