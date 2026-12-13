extends StaticBody3D

signal broken(prop: Node3D)

@export var hits_to_break: int = 2
@export var min_coins: int = 1
@export var max_coins: int = 2
@export_range(0.0, 1.0, 0.05) var potion_drop_chance: float = 0.2
@export var drop_coins_with_potion: bool = false
@export var debris_color: Color = Color(0.55, 0.36, 0.2, 1.0)

const COIN_PICKUP_SCENE := preload("res://scenes/pickups/Coin.tscn")
const POTION_PICKUP_SCENE := preload("res://scenes/pickups/Potion.tscn")

@onready var model: Node3D = $Model
@onready var collision_shape: CollisionShape3D = $CollisionShape3D

var _hits_remaining: int = 2
var _is_broken: bool = false
var _base_scale: Vector3 = Vector3(2.0, 2.0, 2.0)


func _ready() -> void:
	_hits_remaining = maxi(1, hits_to_break)
	_base_scale = model.scale


func take_damage(_amount: int, hit_from: Vector3 = Vector3.ZERO) -> void:
	if _is_broken:
		return

	_hits_remaining -= 1
	if _hits_remaining > 0:
		_play_hit_jolt(hit_from)
		return

	_is_broken = true
	collision_shape.set_deferred("disabled", true)
	broken.emit(self)

	_spawn_debris(hit_from, 9)
	_drop_loot()
	queue_free()


func _play_hit_jolt(hit_from: Vector3) -> void:
	var jolt := create_tween()
	jolt.tween_property(model, "scale", Vector3(_base_scale.x * 1.15, _base_scale.y * 0.84, _base_scale.z * 1.15), 0.05)
	jolt.tween_property(model, "scale", _base_scale, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_spawn_debris(hit_from, 3)


func _drop_loot() -> void:
	var world := get_tree().current_scene
	if world == null:
		return

	var dropped_potion := false
	if randf() < potion_drop_chance:
		var potion := POTION_PICKUP_SCENE.instantiate() as Node3D
		potion.position = global_position + Vector3(randf_range(-0.25, 0.25), 0.0, randf_range(-0.25, 0.25))
		world.add_child(potion)
		_pop_pickup(potion)
		dropped_potion = true

	if dropped_potion and not drop_coins_with_potion:
		return

	var coin_count := randi_range(min_coins, max_coins)
	for i in range(coin_count):
		var coin := COIN_PICKUP_SCENE.instantiate() as Node3D
		var angle := (TAU / float(maxi(1, coin_count))) * i + randf_range(-0.45, 0.45)
		var radius := 0.55 if coin_count >= 3 else 0.4
		var offset := Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		coin.position = global_position + offset
		world.add_child(coin)
		_pop_pickup(coin)


func _pop_pickup(pickup: Node3D) -> void:
	var target_pos := pickup.position
	pickup.position.y = target_pos.y + 0.55
	var tween := pickup.create_tween()
	tween.tween_property(pickup, "position:y", target_pos.y, 0.28).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _spawn_debris(hit_from: Vector3, count: int) -> void:
	var world := get_tree().current_scene
	if world == null:
		return

	var push_dir := Vector3.ZERO
	if hit_from != Vector3.ZERO:
		push_dir = global_position - hit_from
		push_dir.y = 0.0
		if push_dir.length() > 0.01:
			push_dir = push_dir.normalized()

	var chunk_mesh := BoxMesh.new()
	chunk_mesh.size = Vector3(0.22, 0.14, 0.12)

	for i in range(count):
		var chunk := MeshInstance3D.new()
		chunk.mesh = chunk_mesh

		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 0.9
		var shade := randf_range(0.85, 1.15)
		mat.albedo_color = Color(
			clampf(debris_color.r * shade, 0.0, 1.0),
			clampf(debris_color.g * shade, 0.0, 1.0),
			clampf(debris_color.b * shade, 0.0, 1.0),
			1.0
		)
		chunk.material_override = mat

		var start_pos := global_position + Vector3(
			randf_range(-0.3, 0.3),
			randf_range(0.25, 0.75),
			randf_range(-0.3, 0.3)
		)
		chunk.position = start_pos
		chunk.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		var s := randf_range(0.7, 1.25)
		chunk.scale = Vector3(s, s, s)
		world.add_child(chunk)

		var scatter := Vector3(randf_range(-1.1, 1.1), 0.0, randf_range(-1.1, 1.1)) + push_dir * randf_range(0.5, 1.2)
		var end_pos := Vector3(start_pos.x + scatter.x, 0.08, start_pos.z + scatter.z)
		var peak_y := start_pos.y + randf_range(0.55, 1.05)
		var duration := randf_range(0.42, 0.65)

		var tween := chunk.create_tween()
		tween.set_parallel(true)
		tween.tween_property(chunk, "position:x", end_pos.x, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(chunk, "position:z", end_pos.z, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(chunk, "rotation", chunk.rotation + Vector3(randf_range(-5.0, 5.0), randf_range(-5.0, 5.0), randf_range(-5.0, 5.0)), duration)
		tween.tween_property(mat, "albedo_color:a", 0.0, 0.25).set_delay(duration * 0.65)

		var y_tween := chunk.create_tween()
		y_tween.tween_property(chunk, "position:y", peak_y, duration * 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		y_tween.tween_property(chunk, "position:y", end_pos.y, duration * 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		y_tween.tween_callback(chunk.queue_free)
