class_name HingedDoor
extends Node3D

@export var door_label: String = "Door"
@export var open_angle_deg: float = 95.0
@export var swing_speed: float = 5.0
@export var starts_open: bool = false

var is_open: bool = false
var _current_angle: float = 0.0
var _pivot: Node3D
var _prompt_body: StaticBody3D


func setup(width: float, height: float, thickness: float, color: Color, label: String, open_dir: float = 1.0) -> void:
	door_label = label
	open_angle_deg = 95.0 * open_dir

	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	add_child(_pivot)

	var body := StaticBody3D.new()
	body.name = "DoorLeafBody"
	body.position = Vector3(width * 0.5, height * 0.5, 0.0)
	body.set_meta("interact_owner", self)
	_pivot.add_child(body)
	_prompt_body = body

	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(width, height, thickness)
	mesh_inst.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.55
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, height, thickness)
	col.shape = shape
	body.add_child(col)

	# Door handle on both sides
	var handle_mat := StandardMaterial3D.new()
	handle_mat.albedo_color = Color(0.84, 0.72, 0.38)
	handle_mat.metallic = 0.85
	handle_mat.roughness = 0.25
	for side in [-1.0, 1.0]:
		var knob := MeshInstance3D.new()
		var cyl := SphereMesh.new()
		cyl.radius = 0.045
		cyl.height = 0.09
		knob.mesh = cyl
		knob.material_override = handle_mat
		knob.position = Vector3(width * 0.36, -0.05, side * (thickness * 0.5 + 0.055))
		body.add_child(knob)

	is_open = starts_open
	_current_angle = deg_to_rad(open_angle_deg) if is_open else 0.0
	_pivot.rotation.y = _current_angle


func get_prompt() -> String:
	return "[E] Close %s" % door_label if is_open else "[E] Open %s" % door_label


func on_interact(_actor: Node) -> void:
	is_open = not is_open
	AudioManager.play_door()


func _process(delta: float) -> void:
	if _pivot == null:
		return
	var target := deg_to_rad(open_angle_deg) if is_open else 0.0
	_current_angle = lerp(_current_angle, target, clampf(swing_speed * delta, 0.0, 1.0))
	_pivot.rotation.y = _current_angle
