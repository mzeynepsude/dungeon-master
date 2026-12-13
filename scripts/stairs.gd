extends Area3D

signal stairs_reached

var _triggered: bool = false


func _ready() -> void:
	add_to_group("exit_stairs")
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if _triggered:
		return
	if body.is_in_group("player"):
		_triggered = true
		stairs_reached.emit()
