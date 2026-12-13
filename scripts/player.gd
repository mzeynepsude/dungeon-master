extends CharacterBody3D

signal health_changed(current_hp: int, max_hp: int)
signal coins_changed(amount: int)
signal potions_changed(amount: int)
signal key_changed(has_key: bool)
signal player_died

@export_group("Movement")
@export var move_speed: float = 5.0
@export var block_speed_multiplier: float = 0.5
@export var drink_speed_multiplier: float = 0.35
@export var rotation_speed: float = 12.0
@export var dash_speed: float = 13.0
@export var dash_duration: float = 0.2
@export var dash_cooldown: float = 1.2
@export var jump_velocity: float = 5.6
@export var gravity_multiplier: float = 1.6

@export_group("Camera")
@export var mouse_sensitivity: float = 0.0025
@export var min_pitch_deg: float = -50.0
@export var max_pitch_deg: float = 20.0

@export_group("Combat & Stats")
@export var max_hp: int = 100
@export var attack_damage: int = 25
@export var attack_cooldown: float = 0.45
@export var starting_potions: int = 3
@export var potion_heal_amount: int = 40
@export var drink_duration: float = 1.1

const SWORD_SCENE := preload("res://assets/mini_dungeon/weapon-sword.glb")
const SHIELD_SCENE := preload("res://assets/mini_dungeon/shield-round.glb")
const POTION_SCENE := preload("res://assets/mini_dungeon/potion.glb")

@onready var visuals: Node3D = $Visuals
@onready var character_model: Node3D = $Visuals/CharacterModel
@onready var attack_hitbox: Area3D = $Visuals/AttackHitbox
@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D

var hp: int = 100
var coins: int = 0
var potions: int = 3
var has_key: bool = false

var _anim_player: AnimationPlayer = null
var _sword_node: Node3D = null
var _potion_hand_node: Node3D = null
var _heal_light: OmniLight3D = null
var _mesh_instances: Array[MeshInstance3D] = []
var _hurt_flash_material: StandardMaterial3D = null
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

var _is_dashing: bool = false
var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _dash_direction: Vector3 = Vector3.ZERO

var _is_attacking: bool = false
var _attack_timer: float = 0.0
var _attack_hit_active: bool = false
var _hit_targets_this_swing: Array[Node] = []
var _is_blocking: bool = false
var _is_drinking: bool = false
var _drink_timer: float = 0.0
var _heal_tick_timer: float = 0.0
var _heal_remaining: int = 0
var _plus_spawn_timer: float = 0.0
var _is_dead: bool = false
var _controls_locked: bool = false


func _ready() -> void:
	add_to_group("player")
	_sync_from_game_state()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	_anim_player = _find_node_of_type(character_model, "AnimationPlayer") as AnimationPlayer
	_attach_equipment()
	_setup_heal_light()
	_setup_hurt_flash()
	attack_hitbox.body_entered.connect(_on_attack_hitbox_body_entered)
	GameState.stats_changed.connect(_on_game_state_stats_changed)
	GameState.coins_changed.connect(_on_game_state_coins_changed)

	health_changed.emit(hp, max_hp)
	coins_changed.emit(coins)
	potions_changed.emit(potions)
	key_changed.emit(has_key)


func _sync_from_game_state() -> void:
	max_hp = GameState.get_max_hp()
	attack_damage = GameState.get_attack_damage()
	dash_cooldown = GameState.get_dash_cooldown()
	hp = clampi(GameState.current_hp, 1, max_hp)
	coins = GameState.coins
	potions = GameState.potions


func _on_game_state_stats_changed() -> void:
	max_hp = GameState.get_max_hp()
	attack_damage = GameState.get_attack_damage()
	dash_cooldown = GameState.get_dash_cooldown()
	hp = clampi(GameState.current_hp, 0, max_hp)
	health_changed.emit(hp, max_hp)


func _on_game_state_coins_changed(amount: int) -> void:
	coins = amount
	coins_changed.emit(coins)


func _unhandled_input(event: InputEvent) -> void:
	if _is_dead or _controls_locked:
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_pivot.rotate_y(-event.relative.x * mouse_sensitivity)
		spring_arm.rotate_x(-event.relative.y * mouse_sensitivity)
		spring_arm.rotation.x = clampf(
			spring_arm.rotation.x,
			deg_to_rad(min_pitch_deg),
			deg_to_rad(max_pitch_deg)
		)

	if event.is_action_pressed("pause"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	if event.is_action_pressed("attack") and not _is_attacking and not _is_dashing and not _is_drinking:
		_start_attack()

	if event.is_action_pressed("use_potion"):
		use_potion()


func _physics_process(delta: float) -> void:
	if _is_dead or _controls_locked:
		if not is_on_floor():
			velocity.y -= _gravity * delta
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	_update_timers(delta)

	if not is_on_floor():
		velocity.y -= _gravity * gravity_multiplier * delta
	elif Input.is_action_just_pressed("jump") and not _is_dashing and not _is_drinking:
		velocity.y = jump_velocity
		_play_anim("jump", true)

	_is_blocking = Input.is_action_pressed("block") and not _is_attacking and not _is_dashing and not _is_drinking

	var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var cam_basis := camera_pivot.global_transform.basis
	var forward := -cam_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var right := cam_basis.x
	right.y = 0.0
	right = right.normalized()

	var move_dir := (right * input_vec.x + forward * -input_vec.y)
	if move_dir.length() > 0.01:
		move_dir = move_dir.normalized()

	if Input.is_action_just_pressed("dash") and _dash_cooldown_timer <= 0.0 and not _is_dashing and not _is_drinking:
		_start_dash(move_dir)

	if _is_dashing:
		velocity.x = _dash_direction.x * dash_speed
		velocity.z = _dash_direction.z * dash_speed
	else:
		var target_speed := move_speed
		if _is_drinking:
			target_speed *= drink_speed_multiplier
		elif _is_blocking:
			target_speed *= block_speed_multiplier
		elif _is_attacking:
			target_speed *= 0.35
		velocity.x = move_dir.x * target_speed
		velocity.z = move_dir.z * target_speed

	if move_dir.length() > 0.01 and not _is_dashing:
		var target_yaw := atan2(move_dir.x, move_dir.z)
		visuals.rotation.y = lerp_angle(visuals.rotation.y, target_yaw, rotation_speed * delta)

	move_and_slide()
	_update_animation(move_dir)


func _update_timers(delta: float) -> void:
	if _dash_cooldown_timer > 0.0:
		_dash_cooldown_timer -= delta

	if _is_dashing:
		_dash_timer -= delta
		if _dash_timer <= 0.0:
			_is_dashing = false

	if _is_attacking:
		_attack_timer -= delta
		var elapsed := attack_cooldown - _attack_timer
		var should_be_active := elapsed >= 0.06 and elapsed <= 0.28
		if should_be_active and not _attack_hit_active:
			_attack_hit_active = true
			attack_hitbox.monitoring = true
		elif not should_be_active and _attack_hit_active:
			_attack_hit_active = false
			attack_hitbox.monitoring = false

		if _attack_hit_active:
			_apply_hitbox_overlaps()

		if _attack_timer <= 0.0:
			_is_attacking = false
			_attack_hit_active = false
			attack_hitbox.monitoring = false

	if _is_drinking:
		_drink_timer -= delta
		_heal_tick_timer -= delta
		_plus_spawn_timer -= delta

		if _plus_spawn_timer <= 0.0:
			_plus_spawn_timer = 0.14
			_spawn_heal_plus()

		if _heal_tick_timer <= 0.0 and _heal_remaining > 0:
			_heal_tick_timer = 0.25
			var step_heal := mini(10, _heal_remaining)
			_heal_remaining -= step_heal
			if hp < max_hp:
				hp = mini(max_hp, hp + step_heal)
				GameState.set_hp(hp)
				health_changed.emit(hp, max_hp)

		if _drink_timer <= 0.0:
			_finish_drinking()


func _start_dash(move_dir: Vector3) -> void:
	_is_dashing = true
	_dash_timer = dash_duration
	_dash_cooldown_timer = dash_cooldown
	if move_dir.length() > 0.01:
		_dash_direction = move_dir
	else:
		_dash_direction = Vector3(sin(visuals.rotation.y), 0.0, cos(visuals.rotation.y)).normalized()


func _start_attack() -> void:
	_is_attacking = true
	_attack_timer = attack_cooldown
	_attack_hit_active = false
	_hit_targets_this_swing.clear()
	_play_anim("attack-melee-right", true)


func _on_attack_hitbox_body_entered(body: Node3D) -> void:
	_try_damage_target(body)


func _apply_hitbox_overlaps() -> void:
	for body in attack_hitbox.get_overlapping_bodies():
		_try_damage_target(body)


func _try_damage_target(target: Node) -> void:
	if not _attack_hit_active or target == self:
		return
	if target in _hit_targets_this_swing:
		return
	if target.has_method("take_damage"):
		_hit_targets_this_swing.append(target)
		target.take_damage(attack_damage, global_position)


func _update_animation(move_dir: Vector3) -> void:
	if _anim_player == null:
		return
	if _is_attacking or _is_drinking:
		return
	if not is_on_floor():
		_play_anim("jump")
	elif _is_dashing:
		_play_anim("sprint")
	elif _is_blocking:
		_play_anim("holding-left")
	elif move_dir.length() > 0.05:
		_play_anim("walk")
	else:
		_play_anim("idle")


func _play_anim(anim_name: String, force_restart: bool = false) -> void:
	if _anim_player == null or not _anim_player.has_animation(anim_name):
		return
	if force_restart or _anim_player.current_animation != anim_name:
		_anim_player.play(anim_name, 0.12)


func _attach_equipment() -> void:
	var skeleton := _find_node_of_type(character_model, "Skeleton3D") as Skeleton3D
	if skeleton == null:
		return

	if skeleton.find_bone("arm-right") != -1:
		var right_attach := BoneAttachment3D.new()
		right_attach.name = "RightHandAttachment"
		right_attach.bone_name = "arm-right"
		skeleton.add_child(right_attach)

		_sword_node = SWORD_SCENE.instantiate() as Node3D
		_sword_node.position = Vector3(-0.24, 0.0, 0.02)
		_sword_node.rotation_degrees = Vector3(70.0, 0.0, 0.0)
		right_attach.add_child(_sword_node)

		_potion_hand_node = POTION_SCENE.instantiate() as Node3D
		_potion_hand_node.position = Vector3(-0.23, 0.02, 0.05)
		_potion_hand_node.rotation_degrees = Vector3(0.0, 0.0, 0.0)
		_potion_hand_node.scale = Vector3(0.85, 0.85, 0.85)
		_potion_hand_node.visible = false
		right_attach.add_child(_potion_hand_node)

	if skeleton.find_bone("arm-left") != -1:
		var left_attach := BoneAttachment3D.new()
		left_attach.name = "LeftHandAttachment"
		left_attach.bone_name = "arm-left"
		skeleton.add_child(left_attach)

		var shield := SHIELD_SCENE.instantiate() as Node3D
		shield.position = Vector3(0.22, 0.02, 0.04)
		shield.rotation_degrees = Vector3(0.0, 60.0, 0.0)
		left_attach.add_child(shield)


func _setup_heal_light() -> void:
	_heal_light = OmniLight3D.new()
	_heal_light.name = "HealGlowLight"
	_heal_light.position = Vector3(0.0, 1.2, 0.0)
	_heal_light.light_color = Color(0.2, 1.0, 0.4, 1.0)
	_heal_light.light_energy = 0.0
	_heal_light.omni_range = 3.5
	add_child(_heal_light)


func _setup_hurt_flash() -> void:
	_collect_meshes(character_model)
	_hurt_flash_material = StandardMaterial3D.new()
	_hurt_flash_material.albedo_color = Color(1.0, 0.25, 0.25, 1.0)
	_hurt_flash_material.emission_enabled = true
	_hurt_flash_material.emission = Color(1.0, 0.15, 0.15, 1.0)
	_hurt_flash_material.emission_energy_multiplier = 0.7


func take_damage(amount: int, ignore_block: bool = false) -> void:
	if hp <= 0:
		return
	if _is_dashing and not ignore_block:
		return
	var final_damage := amount if ignore_block else (int(round(amount * 0.3)) if _is_blocking else amount)
	if final_damage <= 0:
		return
	hp = maxi(0, hp - final_damage)
	GameState.set_hp(hp)
	health_changed.emit(hp, max_hp)
	_spawn_damage_number(final_damage)
	_play_hurt_flash()
	if hp <= 0:
		_die()


func _die() -> void:
	if _is_dead:
		return
	_is_dead = true
	_is_attacking = false
	_attack_hit_active = false
	attack_hitbox.monitoring = false
	_is_dashing = false
	_is_blocking = false
	_is_drinking = false
	if _potion_hand_node != null:
		_potion_hand_node.visible = false
	if _sword_node != null:
		_sword_node.visible = true
	_play_anim("die", true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player_died.emit()


func is_alive() -> bool:
	return not _is_dead


func set_controls_locked(locked: bool) -> void:
	_controls_locked = locked
	if locked:
		_is_attacking = false
		_attack_hit_active = false
		attack_hitbox.monitoring = false
		_play_anim("idle")
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _play_hurt_flash() -> void:
	for mesh_inst in _mesh_instances:
		if is_instance_valid(mesh_inst):
			mesh_inst.material_override = _hurt_flash_material
	var flash_tween := create_tween()
	flash_tween.tween_interval(0.14)
	flash_tween.tween_callback(func() -> void:
		for mesh_inst in _mesh_instances:
			if is_instance_valid(mesh_inst):
				mesh_inst.material_override = null
	)


func _spawn_damage_number(amount: int) -> void:
	var dmg_label := Label3D.new()
	dmg_label.text = "-%d" % amount
	dmg_label.font_size = 64
	dmg_label.outline_size = 12
	dmg_label.modulate = Color(1.0, 0.22, 0.2, 1.0)
	dmg_label.outline_modulate = Color(0.28, 0.02, 0.02, 1.0)
	dmg_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	dmg_label.shaded = false

	var start_pos := global_position + Vector3(randf_range(-0.2, 0.2), 1.85, randf_range(-0.2, 0.2))
	dmg_label.position = start_pos
	get_tree().current_scene.add_child(dmg_label)

	var tween := dmg_label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(dmg_label, "position:y", start_pos.y + 0.8, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(dmg_label, "modulate:a", 0.0, 0.3).set_delay(0.3)
	tween.tween_property(dmg_label, "outline_modulate:a", 0.0, 0.3).set_delay(0.3)
	tween.chain().tween_callback(dmg_label.queue_free)


func _collect_meshes(root: Node) -> void:
	if root is MeshInstance3D:
		_mesh_instances.append(root as MeshInstance3D)
	for child in root.get_children():
		_collect_meshes(child)


func use_potion() -> void:
	if potions <= 0 or _is_drinking or _is_attacking or _is_dashing:
		return

	potions -= 1
	GameState.set_potions(potions)
	potions_changed.emit(potions)

	_is_drinking = true
	_drink_timer = drink_duration
	_heal_remaining = potion_heal_amount
	_heal_tick_timer = 0.15
	_plus_spawn_timer = 0.0

	_play_anim("holding-right", true)

	if _sword_node != null:
		_sword_node.visible = false

	if _potion_hand_node != null:
		_potion_hand_node.visible = true
		_potion_hand_node.position = Vector3(-0.23, 0.02, 0.05)
		_potion_hand_node.rotation_degrees = Vector3(0.0, 0.0, 0.0)

		var drink_tween := create_tween()
		# 1. Lift bottle up to mouth and tilt to drink
		drink_tween.set_parallel(true)
		drink_tween.tween_property(_potion_hand_node, "position", Vector3(-0.14, 0.19, 0.08), 0.25).set_trans(Tween.TRANS_SINE)
		drink_tween.tween_property(_potion_hand_node, "rotation_degrees", Vector3(-115.0, 0.0, -35.0), 0.28).set_trans(Tween.TRANS_SINE)
		# 2. Subtle gulp tilt while drinking
		drink_tween.chain().tween_property(_potion_hand_node, "rotation_degrees", Vector3(-132.0, 0.0, -40.0), 0.22)
		drink_tween.chain().tween_property(_potion_hand_node, "rotation_degrees", Vector3(-115.0, 0.0, -35.0), 0.22)
		# 3. Lower bottle back down
		drink_tween.chain().tween_property(_potion_hand_node, "position", Vector3(-0.23, 0.02, 0.05), 0.25)
		drink_tween.parallel().tween_property(_potion_hand_node, "rotation_degrees", Vector3(0.0, 0.0, 0.0), 0.25)

	# Slight head/body lean back while drinking
	var body_tween := create_tween()
	body_tween.tween_property(character_model, "rotation_degrees:x", -10.0, 0.25).set_trans(Tween.TRANS_SINE)
	body_tween.tween_interval(0.55)
	body_tween.tween_property(character_model, "rotation_degrees:x", 0.0, 0.25).set_trans(Tween.TRANS_SINE)

	# Soft green healing aura pulse
	if _heal_light != null:
		var light_tween := create_tween()
		light_tween.tween_property(_heal_light, "light_energy", 2.2, 0.2)
		light_tween.tween_interval(0.6)
		light_tween.tween_property(_heal_light, "light_energy", 0.0, 0.3)

	# Spawn an initial burst of green pluses immediately
	for i in range(2):
		_spawn_heal_plus()


func _finish_drinking() -> void:
	_is_drinking = false
	if _heal_remaining > 0:
		if hp < max_hp:
			hp = mini(max_hp, hp + _heal_remaining)
			GameState.set_hp(hp)
			health_changed.emit(hp, max_hp)
		_heal_remaining = 0

	if _potion_hand_node != null:
		_potion_hand_node.visible = false
	if _sword_node != null:
		_sword_node.visible = true


func _spawn_heal_plus() -> void:
	var plus_label := Label3D.new()
	plus_label.text = "+"
	plus_label.font_size = 72
	plus_label.outline_size = 14
	plus_label.modulate = Color(0.18, 1.0, 0.38, 1.0)
	plus_label.outline_modulate = Color(0.04, 0.35, 0.12, 1.0)
	plus_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	plus_label.shaded = false

	var angle := randf() * TAU
	var radius := randf_range(0.25, 0.6)
	var start_pos := global_position + Vector3(
		cos(angle) * radius,
		randf_range(1.25, 1.65),
		sin(angle) * radius
	)
	plus_label.position = start_pos
	plus_label.scale = Vector3(0.45, 0.45, 0.45)

	get_tree().current_scene.add_child(plus_label)

	var tween := plus_label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(plus_label, "position:y", start_pos.y + randf_range(1.0, 1.45), 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(plus_label, "scale", Vector3(1.05, 1.05, 1.05), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(plus_label, "modulate:a", 0.0, 0.45).set_delay(0.4)
	tween.tween_property(plus_label, "outline_modulate:a", 0.0, 0.45).set_delay(0.4)
	tween.chain().tween_callback(plus_label.queue_free)


func add_coins(amount: int) -> void:
	GameState.add_coins(amount)


func add_potions(amount: int) -> void:
	potions += amount
	GameState.set_potions(potions)
	potions_changed.emit(potions)


func give_key() -> void:
	has_key = true
	key_changed.emit(has_key)


func use_key() -> bool:
	if not has_key:
		return false
	has_key = false
	key_changed.emit(has_key)
	return true


func _find_node_of_type(root: Node, type_name: String) -> Node:
	if root.is_class(type_name):
		return root
	for child in root.get_children():
		var found := _find_node_of_type(child, type_name)
		if found != null:
			return found
	return null
