extends Area3D

@export var spin_speed: float = 2.2
@export var bob_amplitude: float = 0.1
@export var bob_speed: float = 3.0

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
	if body.has_method("give_key"):
		_collected = true
		body.give_key()
		_spawn_pickup_label()
		queue_free()


func _spawn_pickup_label() -> void:
	var label := Label3D.new()
	label.text = "+ Anahtar!"
	label.font_size = 56
	label.outline_size = 10
	label.modulate = Color(1.0, 0.86, 0.25, 1.0)
	label.outline_modulate = Color(0.25, 0.15, 0.02, 1.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.shaded = false

	var start_pos := global_position + Vector3(0.0, 1.1, 0.0)
	label.position = start_pos
	get_tree().current_scene.add_child(label)

	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", start_pos.y + 0.9, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.35).set_delay(0.45)
	tween.tween_property(label, "outline_modulate:a", 0.0, 0.35).set_delay(0.45)
	tween.chain().tween_callback(label.queue_free)
