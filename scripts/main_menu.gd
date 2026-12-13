extends Control

const MAIN_GAME_SCENE: String = "res://scenes/main/Main.tscn"

@onready var play_button: Button = $CenterContainer/Panel/MarginContainer/VBoxContainer/Buttons/PlayButton
@onready var quit_button: Button = $CenterContainer/Panel/MarginContainer/VBoxContainer/Buttons/QuitButton


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	play_button.pressed.connect(_on_play_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

	# İlk butona odak vererek klavye/gamepad ile hemen gezinilebilmesini sağla.
	play_button.grab_focus()


func _on_play_pressed() -> void:
	GameState.reset_run()
	get_tree().change_scene_to_file(MAIN_GAME_SCENE)


func _on_quit_pressed() -> void:
	get_tree().quit()
