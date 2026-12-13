extends Node3D

signal gate_opened

@onready var gate_model: Node3D = $GateModel
@onready var door_collider: CollisionShape3D = $DoorBlocker/CollisionShape3D
@onready var trigger_area: Area3D = $TriggerArea
@onready var status_label: Label3D = $StatusLabel
@onready var unlock_light: OmniLight3D = $UnlockLight

var _is_open: bool = false
var _anim_player: AnimationPlayer = null


func _ready() -> void:
	_anim_player = _find_anim_player(gate_model)
	status_label.visible = false
	unlock_light.light_energy = 0.0
	trigger_area.body_entered.connect(_on_trigger_body_entered)
	trigger_area.body_exited.connect(_on_trigger_body_exited)


func _on_trigger_body_entered(body: Node3D) -> void:
	if _is_open:
		return

	if body.has_method("use_key") and body.use_key():
		_open_gate()
	else:
		status_label.text = "Kilitli — Anahtar Gerekli"
		status_label.modulate = Color(1.0, 0.45, 0.35, 1.0)
		status_label.visible = true


func _on_trigger_body_exited(_body: Node3D) -> void:
	if not _is_open:
		status_label.visible = false


func _open_gate() -> void:
	_is_open = true
	gate_opened.emit()

	# Show unlock feedback text
	status_label.text = "Anahtar Kullanıldı — Kapı Açılıyor!"
	status_label.modulate = Color(1.0, 0.88, 0.3, 1.0)
	status_label.visible = true

	# Golden unlock flash
	var light_tween := create_tween()
	light_tween.tween_property(unlock_light, "light_energy", 3.0, 0.18)
	light_tween.tween_property(unlock_light, "light_energy", 0.0, 0.7)

	# Play built-in gate opening animation (with smooth slide-up fallback)
	if _anim_player != null and _anim_player.has_animation("open"):
		_anim_player.play("open")
	else:
		var door_tween := create_tween()
		door_tween.tween_property(gate_model, "position:y", 1.8, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Disable solid blocker so player can walk through as the gate opens
	var unlock_tween := create_tween()
	unlock_tween.tween_interval(0.35)
	unlock_tween.tween_callback(func() -> void:
		door_collider.set_deferred("disabled", true)
	)
	unlock_tween.tween_interval(1.2)
	unlock_tween.tween_property(status_label, "modulate:a", 0.0, 0.4)
	unlock_tween.tween_callback(func() -> void:
		status_label.visible = false
	)


func _find_anim_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root as AnimationPlayer
	for child in root.get_children():
		var found := _find_anim_player(child)
		if found != null:
			return found
	return null
