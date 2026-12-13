extends Area3D

@export var potion_amount: int = 1
@export var spin_speed: float = 1.8
@export var bob_amplitude: float = 0.06
@export var bob_speed: float = 2.6

@onready var model: Node3D = $Model

var _base_y: float = 0.0
var _time: float = 0.0
var _collected: bool = false


func _ready() -> void:
	_base_y = model.position.y
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	model.rotate_y(spin_speed * delta)
	model.position.y = _base_y + sin(_time * bob_speed) * bob_amplitude


func _on_body_entered(body: Node3D) -> void:
	if _collected:
		return
	if body.has_method("add_potions"):
		_collected = true
		body.add_potions(potion_amount)
		queue_free()
