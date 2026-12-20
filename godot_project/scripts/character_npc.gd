class_name StylizedCharacter
extends Node3D

## Wraps character_human.glb with material customization, Idle/Walk/Talk animations,
## and smooth Head bone tracking toward a target Node3D (e.g. player).

class GazeModifier extends SkeletonModifier3D:
	var neck := -1
	var head := -1
	var yaw := 0.0
	var pitch := 0.0

	func _process_modification() -> void:
		var skeleton := get_skeleton()
		if skeleton == null:
			return
		if neck >= 0:
			var base := skeleton.get_bone_pose_rotation(neck)
			skeleton.set_bone_pose_rotation(neck, base * Quaternion.from_euler(Vector3(pitch * .30, yaw * .32, 0)))
		if head >= 0:
			var base := skeleton.get_bone_pose_rotation(head)
			skeleton.set_bone_pose_rotation(head, base * Quaternion.from_euler(Vector3(pitch * .70, yaw * .68, 0)))


var _rig_instance: Node3D
var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _gaze: GazeModifier
var _animation_in_range := true
var _track_target: Node3D = null
var _is_talking: bool = false
var _current_anim: String = ""
var _head_yaw: float = 0.0
var _head_pitch: float = 0.0

var _materials: Dictionary = {}


func setup(
	skin: Color,
	hair: Color,
	jacket: Color,
	shirt: Color,
	pants: Color = Color(0.16, 0.19, 0.25),
	shoes: Color = Color(0.10, 0.10, 0.12),
	track_target: Node3D = null,
	model_path: String = "res://assets/models/character_male_casual.glb",
	show_glasses: bool = false
) -> void:
	_track_target = track_target
	var packed := load(model_path) as PackedScene
	if packed == null:
		packed = load("res://assets/models/character_human.glb") as PackedScene
	if packed == null:
		return
	_rig_instance = packed.instantiate() as Node3D
	if _rig_instance == null:
		return
	add_child(_rig_instance)

	var glasses_node := _rig_instance.find_child("Glasses", true, false) as Node3D
	if glasses_node != null:
		glasses_node.visible = show_glasses

	_anim = _rig_instance.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_skeleton = _find_skeleton(_rig_instance)
	if _skeleton != null:
		_gaze = GazeModifier.new()
		_gaze.neck = _skeleton.find_bone("Neck")
		_gaze.head = _skeleton.find_bone("Head")
		_skeleton.add_child(_gaze)

	_prepare_unique_materials(_rig_instance)
	apply_colors(skin, hair, jacket, shirt, pants, shoes)
	play_anim("Idle")


func apply_colors(
	skin: Color,
	hair: Color,
	jacket: Color,
	shirt: Color,
	pants: Color = Color(0.16, 0.19, 0.25),
	shoes: Color = Color(0.10, 0.10, 0.12)
) -> void:
	_set_mat_color("Mat_SkinDark", skin.darkened(0.16))
	_set_mat_color("Mat_Skin", skin)
	_set_mat_color("Mat_Hair", hair)
	_set_mat_color("Mat_Brows", hair.darkened(0.22))
	_set_mat_color("Mat_Jacket", jacket)
	_set_mat_color("Mat_Shirt", shirt)
	_set_mat_color("Mat_Pants", pants)
	_set_mat_color("Mat_Shoes", shoes)


func set_talking(talking: bool) -> void:
	_is_talking = talking
	play_anim("Talk" if talking else "Idle")


func play_anim(anim_name: String) -> void:
	if _anim == null or _current_anim == anim_name:
		return
	var resolved := ""
	for candidate in _anim.get_animation_list():
		if str(candidate).to_lower().contains(anim_name.to_lower()):
			resolved = str(candidate)
			break
	if resolved.is_empty() and _anim.get_animation_list().size() > 0:
		resolved = str(_anim.get_animation_list()[0])
	if not resolved.is_empty():
		var anim_res := _anim.get_animation(resolved)
		if anim_res != null:
			anim_res.loop_mode = Animation.LOOP_LINEAR
		var blend := 0.48 if not _current_anim.is_empty() else 0.0
		_anim.play(resolved, blend)
		_current_anim = anim_name


func set_track_target(target: Node3D) -> void:
	_track_target = target


func _process(delta: float) -> void:
	if _gaze == null:
		return
	if _track_target != null and not _is_talking:
		var cutoff := 20.0 if _animation_in_range else 17.0
		var nearby := global_position.distance_squared_to(_track_target.global_position) < cutoff * cutoff
		if nearby != _animation_in_range:
			_animation_in_range = nearby
			_gaze.active = nearby
			if _anim != null:
				_anim.active = nearby
		if not nearby:
			return
	elif not _animation_in_range:
		_animation_in_range = true
		_gaze.active = true
		if _anim != null:
			_anim.active = true
	var target_yaw := 0.0
	var target_pitch := 0.0
	if _track_target != null:
		var to_target := _track_target.global_position - global_position
		to_target.y = 0.0
		var dist := to_target.length()
		if dist < 6.5 and dist > 0.35:
			var local_dir := global_transform.basis.inverse() * to_target.normalized()
			# Character faces +Z in Godot
			var raw_yaw := atan2(local_dir.x, local_dir.z)
			if absf(raw_yaw) < 1.35 or _is_talking:
				var envelope := smoothstep(0.35, 0.85, dist) * (1.0 - smoothstep(4.8, 6.5, dist))
				if not _is_talking:
					envelope *= 1.0 - smoothstep(0.96, 1.35, absf(raw_yaw))
				target_yaw = clampf(raw_yaw, -0.78, 0.78) * envelope
				var dy := (_track_target.global_position.y + 1.56) - (global_position.y + 1.62)
				target_pitch = clampf(-atan2(dy, dist), -0.32, 0.32) * envelope

	var alpha := 1.0 - exp(-5.2 * delta)
	_head_yaw = lerpf(_head_yaw, target_yaw, alpha)
	_head_pitch = lerpf(_head_pitch, target_pitch, alpha)

	_gaze.yaw = _head_yaw
	_gaze.pitch = _head_pitch


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for c in node.get_children():
		var res := _find_skeleton(c)
		if res != null:
			return res
	return null


func _prepare_unique_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s_idx in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(s_idx)
				if mat != null:
					var dup := mat.duplicate() as StandardMaterial3D
					if dup != null:
						mi.set_surface_override_material(s_idx, dup)
						_materials[mat.resource_name] = dup
	for c in node.get_children():
		_prepare_unique_materials(c)


func _set_mat_color(mat_name: String, col: Color) -> void:
	for k in _materials.keys():
		if str(k).begins_with(mat_name):
			var m: StandardMaterial3D = _materials[k]
			m.albedo_color = col
