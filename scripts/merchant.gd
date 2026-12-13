extends Node3D

signal player_in_range_changed(in_range: bool, prompt_text: String)
signal shop_requested

const PROMPT_TEXT: String = "[E] Tüccarla Konuş"

@onready var character_model: Node3D = $CharacterModel
@onready var interact_area: Area3D = $InteractArea

var _player_in_range: Node3D = null
var _anim_player: AnimationPlayer = null


func _ready() -> void:
	add_to_group("merchants")
	_anim_player = _find_node_of_type(character_model, "AnimationPlayer") as AnimationPlayer
	if _anim_player != null and _anim_player.has_animation("idle"):
		_anim_player.play("idle")

	interact_area.body_entered.connect(_on_interact_area_body_entered)
	interact_area.body_exited.connect(_on_interact_area_body_exited)


func _process(delta: float) -> void:
	if _player_in_range != null and is_instance_valid(_player_in_range):
		var to_player := _player_in_range.global_position - character_model.global_position
		to_player.y = 0.0
		if to_player.length_squared() > 0.01:
			var local_dir := global_transform.basis.inverse() * to_player
			var target_yaw := atan2(local_dir.x, local_dir.z)
			character_model.rotation.y = lerp_angle(character_model.rotation.y, target_yaw, 6.0 * delta)


func _unhandled_input(event: InputEvent) -> void:
	if _player_in_range == null or not is_instance_valid(_player_in_range):
		return
	if get_tree().paused:
		return
	if event.is_action_pressed("interact"):
		if _player_in_range.has_method("is_alive") and not _player_in_range.is_alive():
			return
		get_viewport().set_input_as_handled()
		shop_requested.emit()


func _on_interact_area_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_in_range = body
		player_in_range_changed.emit(true, PROMPT_TEXT)


func _on_interact_area_body_exited(body: Node3D) -> void:
	if body == _player_in_range:
		_player_in_range = null
		player_in_range_changed.emit(false, "")


func _find_node_of_type(root: Node, type_name: String) -> Node:
	if root.is_class(type_name):
		return root
	for child in root.get_children():
		var found := _find_node_of_type(child, type_name)
		if found != null:
			return found
	return null
