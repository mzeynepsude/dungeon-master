extends CharacterBody3D

signal died(zombie: Node3D)

enum State { IDLE, CHASE, WINDUP, COOLDOWN, DEAD }

@export_group("Stats")
@export var max_hp: int = 100
@export var move_speed: float = 2.6
@export var rotation_speed: float = 8.0

@export_group("Combat & AI")
@export var detect_range: float = 4.2
@export var attack_range: float = 1.85
@export var attack_hit_range: float = 2.25
@export var attack_damage: int = 15
@export var windup_duration: float = 0.35
@export var attack_cooldown: float = 1.15
@export var coins_dropped: int = 2

const SWORD_SCENE := preload("res://assets/mini_dungeon/weapon-sword.glb")
const COIN_PICKUP_SCENE := preload("res://scenes/pickups/Coin.tscn")

@onready var model: Node3D = $Model
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var hp_label: Label3D = $HPLabel
@onready var hp_bar_fill: MeshInstance3D = $HPBarBg/HPBarFill

var hp: int = 100
var _state: State = State.IDLE
var _state_timer: float = 0.0
var _player: Node3D = null
var _anim_player: AnimationPlayer = null
var _mesh_instances: Array[MeshInstance3D] = []
var _flash_material: StandardMaterial3D = null
var _knockback_velocity: Vector3 = Vector3.ZERO
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	hp = max_hp
	_anim_player = _find_anim_player(model)
	_play_anim("idle")
	_attach_weapon()

	_collect_meshes(model)
	_flash_material = StandardMaterial3D.new()
	_flash_material.albedo_color = Color(1.0, 0.25, 0.25, 1.0)
	_flash_material.emission_enabled = true
	_flash_material.emission = Color(1.0, 0.15, 0.15, 1.0)
	_flash_material.emission_energy_multiplier = 0.8

	_update_hp_ui()


func _physics_process(delta: float) -> void:
	if _state == State.DEAD:
		return

	if not is_on_floor():
		velocity.y -= _gravity * delta

	_find_player_if_needed()

	# Decay knockback smoothly
	_knockback_velocity = _knockback_velocity.move_toward(Vector3.ZERO, 16.0 * delta)

	var desired_vel := Vector3.ZERO
	var player_alive := _is_player_alive()

	if not player_alive:
		_state = State.IDLE
		_play_anim("idle")
	else:
		var to_player := _player.global_position - global_position
		to_player.y = 0.0
		var dist := to_player.length()
		var dir := to_player.normalized() if dist > 0.01 else Vector3.ZERO

		match _state:
			State.IDLE:
				_play_anim("idle")
				if dist <= detect_range:
					_state = State.CHASE

			State.CHASE:
				if dist > detect_range * 1.4:
					_state = State.IDLE
				elif dist <= attack_range:
					_state = State.WINDUP
					_state_timer = windup_duration
					_play_anim("attack-melee-right", true)
				else:
					_face_direction(dir, delta)
					desired_vel = dir * move_speed
					_play_anim("walk")

			State.WINDUP:
				_face_direction(dir, delta)
				_state_timer -= delta
				if _state_timer <= 0.0:
					_perform_attack()
					_state = State.COOLDOWN
					_state_timer = attack_cooldown

			State.COOLDOWN:
				_face_direction(dir, delta)
				_state_timer -= delta
				if _state_timer <= 0.0:
					_state = State.CHASE if dist <= detect_range * 1.4 else State.IDLE

	velocity.x = desired_vel.x + _knockback_velocity.x
	velocity.z = desired_vel.z + _knockback_velocity.z
	move_and_slide()


func _find_player_if_needed() -> void:
	if _player != null and is_instance_valid(_player):
		return
	var nodes := get_tree().get_nodes_in_group("player")
	if not nodes.is_empty():
		_player = nodes[0] as Node3D


func _is_player_alive() -> bool:
	if _player == null or not is_instance_valid(_player):
		return false
	if _player.has_method("is_alive"):
		return _player.is_alive()
	return true


func _face_direction(dir: Vector3, delta: float) -> void:
	if dir.length() < 0.01:
		return
	var target_yaw := atan2(dir.x, dir.z)
	model.rotation.y = lerp_angle(model.rotation.y, target_yaw, rotation_speed * delta)


func _perform_attack() -> void:
	if not _is_player_alive():
		return
	var dist := global_position.distance_to(_player.global_position)
	if dist <= attack_hit_range and _player.has_method("take_damage"):
		_player.take_damage(attack_damage, false)


func take_damage(amount: int, hit_from: Vector3 = Vector3.ZERO) -> void:
	if _state == State.DEAD:
		return

	hp = maxi(0, hp - amount)
	_update_hp_ui()
	_spawn_damage_number(amount)
	_play_hit_feedback(hit_from)

	# Aggro immediately when hit
	if _state == State.IDLE:
		_state = State.CHASE

	if hp <= 0:
		_die()


func _update_hp_ui() -> void:
	var ratio := clampf(float(hp) / float(max_hp), 0.0, 1.0)
	hp_label.text = "Zombi: %d / %d" % [hp, max_hp]
	hp_bar_fill.scale.x = maxf(0.001, ratio)
	hp_bar_fill.visible = hp > 0


func _play_hit_feedback(hit_from: Vector3) -> void:
	if hit_from != Vector3.ZERO:
		var push_dir := global_position - hit_from
		push_dir.y = 0.0
		if push_dir.length() > 0.01:
			push_dir = push_dir.normalized()
			_knockback_velocity = push_dir * 5.0

	for mesh_inst in _mesh_instances:
		if is_instance_valid(mesh_inst):
			mesh_inst.material_override = _flash_material

	var jolt := create_tween()
	jolt.tween_property(model, "scale", Vector3(2.25, 1.75, 2.25), 0.06)
	jolt.tween_property(model, "scale", Vector3(2.0, 2.0, 2.0), 0.1)
	jolt.tween_callback(_clear_flash)


func _clear_flash() -> void:
	if _state == State.DEAD:
		return
	for mesh_inst in _mesh_instances:
		if is_instance_valid(mesh_inst):
			mesh_inst.material_override = null


func _spawn_damage_number(amount: int) -> void:
	var dmg_label := Label3D.new()
	dmg_label.text = "-%d" % amount
	dmg_label.font_size = 64
	dmg_label.outline_size = 12
	dmg_label.modulate = Color(1.0, 0.25, 0.22, 1.0)
	dmg_label.outline_modulate = Color(0.25, 0.02, 0.02, 1.0)
	dmg_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	dmg_label.shaded = false

	var start_pos := global_position + Vector3(randf_range(-0.25, 0.25), 1.95, randf_range(-0.25, 0.25))
	dmg_label.position = start_pos
	get_tree().current_scene.add_child(dmg_label)

	var tween := dmg_label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(dmg_label, "position:y", start_pos.y + 0.85, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(dmg_label, "modulate:a", 0.0, 0.35).set_delay(0.3)
	tween.tween_property(dmg_label, "outline_modulate:a", 0.0, 0.35).set_delay(0.3)
	tween.chain().tween_callback(dmg_label.queue_free)


func _die() -> void:
	_state = State.DEAD
	died.emit(self)
	collision_shape.set_deferred("disabled", true)
	hp_label.visible = false
	$HPBarBg.visible = false

	_spawn_death_smoke()
	_drop_coins()
	queue_free()


func _drop_coins() -> void:
	var world := get_tree().current_scene
	if world == null:
		return
	for i in range(coins_dropped):
		var coin := COIN_PICKUP_SCENE.instantiate() as Node3D
		var angle := (TAU / float(maxi(1, coins_dropped))) * i + randf_range(-0.4, 0.4)
		var offset := Vector3(cos(angle) * 0.55, 0.0, sin(angle) * 0.55)
		coin.position = global_position + offset
		world.add_child(coin)


func _spawn_death_smoke() -> void:
	var world := get_tree().current_scene
	if world == null:
		return

	var origin := global_position + Vector3(0.0, 0.8, 0.0)
	var puff_mesh := SphereMesh.new()
	puff_mesh.radius = 0.38
	puff_mesh.height = 0.76
	puff_mesh.radial_segments = 10
	puff_mesh.rings = 6

	for i in range(18):
		var puff := MeshInstance3D.new()
		puff.mesh = puff_mesh

		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 1.0
		var shade := randf_range(0.55, 0.85)
		mat.albedo_color = Color(shade, shade * 1.03, shade * 0.98, 0.88)
		puff.material_override = mat

		var offset := Vector3(
			randf_range(-0.45, 0.45),
			randf_range(-0.35, 0.55),
			randf_range(-0.45, 0.45)
		)
		puff.position = origin + offset
		var start_s := randf_range(0.3, 0.55)
		puff.scale = Vector3(start_s, start_s, start_s)
		world.add_child(puff)

		var drift := Vector3(
			randf_range(-0.9, 0.9),
			randf_range(1.1, 2.2),
			randf_range(-0.9, 0.9)
		)
		var duration := randf_range(0.75, 1.25)
		var end_s := randf_range(1.15, 1.85)

		var tween := puff.create_tween()
		tween.set_parallel(true)
		tween.tween_property(puff, "position", puff.position + drift, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_property(puff, "scale", Vector3(end_s, end_s, end_s), duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_property(mat, "albedo_color:a", 0.0, duration * 0.75).set_delay(duration * 0.25)
		tween.chain().tween_callback(puff.queue_free)


func _attach_weapon() -> void:
	var skeleton := _find_node_of_type(model, "Skeleton3D") as Skeleton3D
	if skeleton == null:
		return
	if skeleton.find_bone("arm-right") != -1:
		var right_attach := BoneAttachment3D.new()
		right_attach.name = "RightHandAttachment"
		right_attach.bone_name = "arm-right"
		skeleton.add_child(right_attach)

		var sword := SWORD_SCENE.instantiate() as Node3D
		sword.position = Vector3(-0.24, 0.0, 0.02)
		sword.rotation_degrees = Vector3(70.0, 0.0, 0.0)
		right_attach.add_child(sword)


func _play_anim(anim_name: String, force_restart: bool = false) -> void:
	if _anim_player == null or not _anim_player.has_animation(anim_name):
		return
	if force_restart or _anim_player.current_animation != anim_name:
		_anim_player.play(anim_name, 0.12)


func _collect_meshes(root: Node) -> void:
	if root is MeshInstance3D:
		_mesh_instances.append(root as MeshInstance3D)
	for child in root.get_children():
		_collect_meshes(child)


func _find_anim_player(root: Node) -> AnimationPlayer:
	return _find_node_of_type(root, "AnimationPlayer") as AnimationPlayer


func _find_node_of_type(root: Node, type_name: String) -> Node:
	if root.is_class(type_name):
		return root
	for child in root.get_children():
		var found := _find_node_of_type(child, type_name)
		if found != null:
			return found
	return null
