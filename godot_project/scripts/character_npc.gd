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

var _materials: Dictionary = {} # String -> Array[StandardMaterial3D]
var _head_att: BoneAttachment3D = null
var _held_guitar: Node3D = null
var _held_strap: Node3D = null
var _holding_guitar: bool = false

# Natural roaming AI within each character's own area
var _roam_enabled: bool = false
var _roam_home: Vector3 = Vector3.ZERO
var _roam_radius: float = 2.0
var _roam_speed: float = 0.85
var _roam_target: Vector3 = Vector3.ZERO
var _roam_wait: float = 1.5
var _roam_moving: bool = false
var _roam_rng := RandomNumberGenerator.new()


func setup(
	skin: Color,
	hair: Color,
	jacket: Color,
	shirt: Color,
	pants: Color = Color(0.16, 0.19, 0.25),
	shoes: Color = Color(0.10, 0.10, 0.12),
	track_target: Node3D = null,
	model_path: String = "res://assets/models/character_male_casual.glb",
	show_glasses: bool = false,
	outfit_accessory: String = "none"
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
	shoes: Color = Color(0.10, 0.10, 0.12),
	eyes: Color = Color(0.24, 0.16, 0.10)
) -> void:
	# Exact match on EVERY mesh (head, neck, arms, hands, legs) so skin tones always match!
	_set_mat_color("Mat_Skin", skin)
	_set_mat_color("Mat_SkinDark", skin)
	_set_mat_color("Mat_Hair", hair)
	_set_mat_color("Mat_Brows", hair.darkened(0.22))
	_set_mat_color("Mat_Eyes", eyes)
	_set_mat_color("Mat_Jacket", jacket)
	_set_mat_color("Mat_Shirt", shirt)
	_set_mat_color("Mat_Pants", pants)
	_set_mat_color("Mat_Shoes", shoes)


func apply_custom_profile(
	hair_style: String,
	facial_hair: String,
	headwear: String,
	show_glasses: bool,
	skin: Color,
	hair: Color,
	jacket: Color,
	shirt: Color,
	pants: Color,
	shoes: Color,
	eyes: Color,
	height_sc: float = 1.0,
	build_sc: float = 1.0
) -> void:
	scale = Vector3(build_sc, height_sc, build_sc)
	apply_colors(skin, hair, jacket, shirt, pants, shoes, eyes)

	if _rig_instance != null:
		var glasses_node := _rig_instance.find_child("Glasses", true, false) as Node3D
		if glasses_node != null:
			glasses_node.visible = show_glasses

	# Hide base GLB hair when using a custom Blender hairstyle or buzz cut
	if _materials.has("Mat_Hair"):
		var hide_base := (hair_style != "default")
		for item in _materials["Mat_Hair"]:
			var m := item as StandardMaterial3D
			if m != null:
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if hide_base else BaseMaterial3D.TRANSPARENCY_DISABLED
				m.albedo_color = Color(hair.r, hair.g, hair.b, 0.0 if hide_base else 1.0)

	if _skeleton == null:
		return
	if _head_att == null:
		var head_bone := ""
		for cand in ["Head", "head"]:
			if _skeleton.find_bone(cand) >= 0:
				head_bone = cand
				break
		if head_bone.is_empty():
			return
		_head_att = BoneAttachment3D.new()
		_head_att.bone_name = head_bone
		_skeleton.add_child(_head_att)

	for c in _head_att.get_children():
		c.queue_free()

	var part_paths: Array[String] = []
	if hair_style in ["quiff", "curly", "long", "ponytail"]:
		part_paths.append("res://assets/models/char_hair_%s.glb" % hair_style)
	if facial_hair in ["short", "goatee"]:
		part_paths.append("res://assets/models/char_beard_%s.glb" % facial_hair)
	if headwear in ["beanie", "cap"]:
		part_paths.append("res://assets/models/char_hat_%s.glb" % headwear)
	elif headwear == "headphones":
		part_paths.append("res://assets/models/char_headphones.glb")
	if show_glasses:
		part_paths.append("res://assets/models/char_glasses.glb")

	# Compensate for 100x Mixamo/Quaternius skeleton scale so Blender 1m parts fit 1:1
	var att_scale := _head_att.global_transform.basis.get_scale().x
	var inv_scale := (1.0 / att_scale) if att_scale > 0.001 else 1.0

	for p in part_paths:
		var sc := load(p) as PackedScene
		if sc == null:
			continue
		var inst := sc.instantiate() as Node3D
		if inst == null:
			continue
		inst.scale = Vector3.ONE * inv_scale
		_head_att.add_child(inst)
		_tint_head_part(inst, hair, jacket, shoes)


func _tint_head_part(node: Node, hair: Color, jacket: Color, shoes: Color) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s_idx in range(mi.mesh.get_surface_count()):
				var mat := mi.mesh.surface_get_material(s_idx) as StandardMaterial3D
				if mat != null:
					var dup := mat.duplicate() as StandardMaterial3D
					var mn := str(mat.resource_name)
					if mn.begins_with("Mat_Hair"):
						dup.albedo_color = hair
					elif mn.begins_with("Mat_Jacket"):
						dup.albedo_color = jacket
					elif mn.begins_with("Mat_Shoes"):
						dup.albedo_color = shoes
					elif mn.begins_with("Mat_Accessory"):
						dup.albedo_color = jacket.darkened(0.28)
					mi.set_surface_override_material(s_idx, dup)
	for c in node.get_children():
		_tint_head_part(c, hair, jacket, shoes)


func enable_roaming(home_pos: Vector3, radius: float = 2.2, speed: float = 0.85) -> void:
	_roam_enabled = true
	_roam_home = home_pos
	_roam_radius = maxf(0.4, radius)
	_roam_speed = clampf(speed, 0.3, 1.8)
	_roam_target = home_pos
	_roam_rng.randomize()
	_roam_wait = _roam_rng.randf_range(0.8, 3.0)
	_roam_moving = false


func set_talking(talking: bool) -> void:
	_is_talking = talking
	if _holding_guitar:
		play_anim("Guitar_Hold")
	else:
		play_anim("Talk" if talking else "Idle")


func set_held_guitar(spec: Dictionary, playing: bool = false) -> void:
	if _held_guitar != null:
		_held_guitar.queue_free()
		_held_guitar = null
	if _held_strap != null:
		_held_strap.queue_free()
		_held_strap = null
	_holding_guitar = not spec.is_empty()
	if not _holding_guitar:
		play_anim("Idle")
		return
	var packed := load(str(spec.get("glb", "res://assets/models/guitar_strat.glb"))) as PackedScene
	if packed != null:
		_held_guitar = packed.instantiate() as Node3D
		if _held_guitar != null:
			GuitarCatalog.apply_visual_spec(_held_guitar, spec)
			_held_guitar.position = Vector3(-0.17, 0.99, 0.215)
			_held_guitar.rotation_degrees = Vector3(-4.0, -7.1, -60.2)
			add_child(_held_guitar)
			_build_npc_strap()
	play_anim("Guitar_Play" if playing else "Guitar_Hold", true)


func _build_npc_strap() -> void:
	_held_strap = Node3D.new()
	_held_strap.name = "GuitarStrap"
	add_child(_held_strap)
	var strap_m := StandardMaterial3D.new()
	strap_m.albedo_color = Color(0.11, 0.08, 0.07)
	strap_m.roughness = 0.78
	var add_seg := func(p0: Vector3, p1: Vector3, thick: float = 0.012, width: float = 0.048) -> void:
		var seg := p1 - p0
		var len_s := seg.length()
		if len_s < 0.01:
			return
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(width, len_s, thick)
		mi.mesh = bm
		mi.material_override = strap_m
		mi.position = 0.5 * (p0 + p1)
		_held_strap.add_child(mi)
		mi.look_at_from_position(mi.position, p1, Vector3.UP)
		mi.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	# Continuous leather strap from StrapFront marker -> over left shoulder -> StrapBack marker
	var sf := _held_guitar.find_child("Attach_StrapFront", true, false) as Node3D
	var sb := _held_guitar.find_child("Attach_StrapBack", true, false) as Node3D
	var p_front := to_local(sf.global_position) if sf != null else Vector3(0.08, 1.18, 0.16)
	var p_back := to_local(sb.global_position) if sb != null else Vector3(-0.18, 0.99, 0.21)
	var p_sh_f := Vector3(0.12, 1.44, 0.11)
	var p_sh_t := Vector3(0.13, 1.49, 0.01)
	var p_sh_b := Vector3(0.11, 1.42, -0.10)
	var p_waist := Vector3(-0.04, 1.08, -0.14)
	add_seg.call(p_front, p_sh_f)
	add_seg.call(p_sh_f, p_sh_t)
	add_seg.call(p_sh_t, p_sh_b)
	add_seg.call(p_sh_b, p_waist)
	add_seg.call(p_waist, p_back)


func play_anim(anim_name: String, instant: bool = false) -> void:
	if _anim == null or (_current_anim == anim_name and not instant):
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
		var blend := 0.0 if (instant or _current_anim.is_empty()) else 0.48
		_anim.play(resolved, blend)
		_current_anim = anim_name


func set_track_target(target: Node3D) -> void:
	_track_target = target


func _process(delta: float) -> void:
	# Natural roaming within the character's area (pauses smoothly when player approaches or talks)
	if _roam_enabled:
		var player_near := false
		if _track_target != null:
			var pd := (_track_target.global_position - global_position)
			pd.y = 0.0
			player_near = pd.length() < 3.2
		if _is_talking or player_near:
			if _roam_moving:
				_roam_moving = false
				play_anim("Talk" if _is_talking else "Idle")
			if _track_target != null and (_is_talking or player_near):
				var td := _track_target.global_position - global_position
				td.y = 0.0
				if td.length() > 0.25:
					var want_yaw := atan2(td.x, td.z)
					rotation.y = lerp_angle(rotation.y, want_yaw, 1.0 - exp(-3.5 * delta))
		else:
			if _roam_moving:
				var to_pt := _roam_target - global_position
				to_pt.y = 0.0
				var dist_pt := to_pt.length()
				if dist_pt < 0.18:
					_roam_moving = false
					_roam_wait = _roam_rng.randf_range(2.2, 5.5)
					play_anim("Idle")
				else:
					var dir := to_pt / dist_pt
					global_position += dir * _roam_speed * delta
					var want_yaw := atan2(dir.x, dir.z)
					rotation.y = lerp_angle(rotation.y, want_yaw, 1.0 - exp(-4.8 * delta))
			else:
				_roam_wait -= delta
				if _roam_wait <= 0.0:
					var ang := _roam_rng.randf_range(0.0, TAU)
					var rad := _roam_rng.randf_range(0.45, _roam_radius)
					_roam_target = Vector3(_roam_home.x + cos(ang) * rad, _roam_home.y, _roam_home.z + sin(ang) * rad)
					_roam_moving = true
					play_anim("Walk")

	if _gaze == null:
		return
	if not _animation_in_range:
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
						var key := str(mat.resource_name)
						if not _materials.has(key):
							_materials[key] = []
						(_materials[key] as Array).append(dup)
	for c in node.get_children():
		_prepare_unique_materials(c)


func _attach_outfit(kind: String, jacket_col: Color, accent_col: Color) -> void:
	if _skeleton == null:
		return
	var spine_name := ""
	for cand in ["Chest", "UpperChest", "Torso", "Spine2", "Spine1", "Spine", "Hips"]:
		if _skeleton.find_bone(cand) >= 0:
			spine_name = cand
			break
	var hip_name := ""
	for cand in ["Hips", "Pelvis", "Root", "Spine"]:
		if _skeleton.find_bone(cand) >= 0:
			hip_name = cand
			break

	var add_box := func(parent: Node3D, sz: Vector3, pos: Vector3, rot_deg: Vector3, col: Color, rough: float = 0.72, metal: float = 0.05) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = sz
		mi.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = col
		mat.roughness = rough
		mat.metallic = metal
		mi.material_override = mat
		mi.position = pos
		mi.rotation_degrees = rot_deg
		parent.add_child(mi)

	if kind == "lab_coat":
		var coat_col := Color(0.93, 0.94, 0.97)
		var trim_col := Color(0.80, 0.84, 0.90)
		var badge_col := Color(0.92, 0.74, 0.28)
		var pocket_pen := Color(0.20, 0.42, 0.72)

		# Chest ID badge + pocket + lapels anchored cleanly to chest/spine bone
		if not spine_name.is_empty():
			var att := BoneAttachment3D.new()
			att.bone_name = spine_name
			_skeleton.add_child(att)
			# Subtle tailored coat front panels (open slightly to show blouse/tie underneath)
			add_box.call(att, Vector3(0.11, 0.34, 0.03), Vector3(-0.095, 0.02, 0.115), Vector3(0, 8, 0), coat_col)
			add_box.call(att, Vector3(0.11, 0.34, 0.03), Vector3(0.095, 0.02, 0.115), Vector3(0, -8, 0), coat_col)
			# Back coat panel
			add_box.call(att, Vector3(0.30, 0.36, 0.035), Vector3(0.0, 0.02, -0.105), Vector3.ZERO, coat_col)
			# Crisp lapels
			add_box.call(att, Vector3(0.06, 0.17, 0.02), Vector3(-0.075, 0.10, 0.132), Vector3(0, 12, -16), trim_col)
			add_box.call(att, Vector3(0.06, 0.17, 0.02), Vector3(0.075, 0.10, 0.132), Vector3(0, -12, 16), trim_col)
			# Tie/collar accent between lapels
			add_box.call(att, Vector3(0.038, 0.14, 0.02), Vector3(0.0, 0.09, 0.128), Vector3.ZERO, accent_col)
			# Gold lab name badge + chest pocket pens
			add_box.call(att, Vector3(0.055, 0.032, 0.014), Vector3(0.095, 0.09, 0.138), Vector3.ZERO, badge_col, 0.35, 0.55)
			add_box.call(att, Vector3(0.06, 0.045, 0.014), Vector3(-0.095, 0.05, 0.138), Vector3.ZERO, trim_col)
			add_box.call(att, Vector3(0.012, 0.045, 0.012), Vector3(-0.09, 0.085, 0.142), Vector3(0, 0, -6), pocket_pen)

		# Lower open-front lab coat skirt panels extending cleanly to mid-thigh
		if not hip_name.is_empty():
			var hatt := BoneAttachment3D.new()
			hatt.bone_name = hip_name
			_skeleton.add_child(hatt)
			add_box.call(hatt, Vector3(0.13, 0.38, 0.028), Vector3(-0.10, -0.18, 0.108), Vector3(5, 10, -4), coat_col)
			add_box.call(hatt, Vector3(0.13, 0.38, 0.028), Vector3(0.10, -0.18, 0.108), Vector3(5, -10, 4), coat_col)
			add_box.call(hatt, Vector3(0.32, 0.40, 0.03), Vector3(0.0, -0.18, -0.105), Vector3(-4, 0, 0), coat_col)
			# Patch pockets
			add_box.call(hatt, Vector3(0.078, 0.082, 0.016), Vector3(-0.105, -0.13, 0.125), Vector3(5, 10, -4), trim_col)
			add_box.call(hatt, Vector3(0.078, 0.082, 0.016), Vector3(0.105, -0.13, 0.125), Vector3(5, -10, 4), trim_col)

	elif kind == "apron":
		# Warm leather luthier apron for Andrew
		var leather := jacket_col.darkened(0.18)
		var strap := Color(0.24, 0.16, 0.11)
		if not spine_name.is_empty():
			var att := BoneAttachment3D.new()
			att.bone_name = spine_name
			_skeleton.add_child(att)
			add_box.call(att, Vector3(0.24, 0.30, 0.025), Vector3(0.0, -0.02, 0.122), Vector3.ZERO, leather, 0.68)
			add_box.call(att, Vector3(0.03, 0.18, 0.02), Vector3(-0.08, 0.12, 0.115), Vector3(0, 0, -10), strap)
			add_box.call(att, Vector3(0.03, 0.18, 0.02), Vector3(0.08, 0.12, 0.115), Vector3(0, 0, 10), strap)
			add_box.call(att, Vector3(0.08, 0.055, 0.014), Vector3(0.0, 0.03, 0.138), Vector3.ZERO, strap)
		if not hip_name.is_empty():
			var hatt := BoneAttachment3D.new()
			hatt.bone_name = hip_name
			_skeleton.add_child(hatt)
			add_box.call(hatt, Vector3(0.28, 0.32, 0.024), Vector3(0.0, -0.16, 0.112), Vector3(4, 0, 0), leather, 0.68)
			add_box.call(hatt, Vector3(0.16, 0.09, 0.016), Vector3(0.0, -0.13, 0.128), Vector3(4, 0, 0), strap)


func _set_mat_color(mat_name: String, col: Color) -> void:
	if not _materials.has(mat_name):
		return
	for item in _materials[mat_name]:
		var m := item as StandardMaterial3D
		if m != null:
			m.albedo_color = col
