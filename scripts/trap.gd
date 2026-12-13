extends Area3D

@export var damage_per_tick: int = 5
@export var tick_interval: float = 0.65

@onready var model: Node3D = $Model

var _anim_player: AnimationPlayer = null
var _overlapping_targets: Dictionary = {} # Node -> float (time until next damage tick)


func _ready() -> void:
	_anim_player = _find_anim_player(model)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	if _overlapping_targets.is_empty():
		return

	var to_remove: Array[Node] = []
	for target in _overlapping_targets.keys():
		if not is_instance_valid(target):
			to_remove.append(target)
			continue
		_overlapping_targets[target] -= delta
		if _overlapping_targets[target] <= 0.0:
			_overlapping_targets[target] = tick_interval
			_deal_spike_damage(target)

	for target in to_remove:
		_overlapping_targets.erase(target)


func _on_body_entered(body: Node3D) -> void:
	if not body.has_method("take_damage"):
		return
	# Deal 5 damage immediately upon stepping onto the spikes
	_deal_spike_damage(body)
	_overlapping_targets[body] = tick_interval


func _on_body_exited(body: Node3D) -> void:
	_overlapping_targets.erase(body)


func _deal_spike_damage(target: Node) -> void:
	if not is_instance_valid(target):
		return
	if _anim_player != null and _anim_player.has_animation("show"):
		_anim_player.stop()
		_anim_player.play("show")
	if target.has_method("take_damage"):
		target.take_damage(damage_per_tick, true)


func _find_anim_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root as AnimationPlayer
	for child in root.get_children():
		var found := _find_anim_player(child)
		if found != null:
			return found
	return null
