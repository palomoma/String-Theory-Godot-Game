class_name SlidingDoor
extends Node3D

var is_open := false
var _label: String
var _width: float
var _leaves: Array[AnimatableBody3D] = []
var _animation: Tween

func setup(width: float, height: float, thickness: float, color: Color, label: String, face: float) -> void:
	_width = width
	_label = label
	var metal := StandardMaterial3D.new()
	metal.albedo_color = color.lightened(.17)
	metal.metallic = .48
	metal.roughness = .43
	var glass := StandardMaterial3D.new()
	glass.albedo_color = color.lerp(Color("#79abc7"), .58)
	glass.metallic = .32
	glass.roughness = .25
	if label != "Apartment Door":
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.albedo_color.a = .52
	var z := face * .175
	for i in range(2):
		var leaf := AnimatableBody3D.new()
		leaf.sync_to_physics = false
		leaf.position = Vector3(width * (.25 + .50 * i), height * .5, z)
		leaf.set_meta("interact_owner", self)
		add_child(leaf)
		_leaves.append(leaf)
		var collision := CollisionShape3D.new()
		var body := BoxShape3D.new()
		body.size = Vector3(width * .5, height, thickness)
		collision.shape = body
		leaf.add_child(collision)
		_box(leaf, Vector3(width * .5 - .043, height - .15, thickness * .54), Vector3.ZERO, glass)
		for side in [-1, 1]:
			_box(leaf, Vector3(.041, height, thickness), Vector3(side * (width * .25 - .021), 0, 0), metal)
			_box(leaf, Vector3(width * .5, .08, thickness), Vector3(0, side * (height * .5 - .04), 0), metal)
	_box(self, Vector3(width * 2.05, .065, .085), Vector3(width * .5, height + .035, z), metal)

func _box(parent: Node3D, dimensions: Vector3, at: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh.material = material
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.position = at
	parent.add_child(visual)

func get_prompt() -> String:
	return "[E] Close %s" % _label if is_open else "[E] Open %s" % _label

func on_interact(actor: Node) -> void:
	if is_open and actor is Node3D:
		var point := to_local(actor.global_position)
		if absf(point.z - _leaves[0].position.z) < .48 and point.x > -.28 and point.x < _width + .28:
			return
	is_open = not is_open
	if _animation != null and _animation.is_running():
		_animation.kill()
	_animation = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	for i in range(_leaves.size()):
		var home := _width * (.25 + .5 * i)
		var slide := (-1.0 if i == 0 else 1.0) * (_width * .5 + .065)
		_animation.tween_property(_leaves[i], "position:x", home + (slide if is_open else 0.0), .42)
	AudioManager.play_door()
