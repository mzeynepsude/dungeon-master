extends Node3D

@onready var player: CharacterBody3D = $Player
@onready var hud: CanvasLayer = $HUD
@onready var end_screen: CanvasLayer = $EndScreen
@onready var merchant_ui: CanvasLayer = $MerchantUI

var _elapsed_time: float = 0.0
var _run_finished: bool = false


func _ready() -> void:
	player.health_changed.connect(hud.update_health)
	player.potions_changed.connect(hud.update_potions)
	player.coins_changed.connect(hud.update_coins)
	player.key_changed.connect(hud.update_key)
	player.player_died.connect(_on_player_died)

	end_screen.restart_requested.connect(_on_restart_requested)
	end_screen.quit_requested.connect(_on_quit_requested)
	merchant_ui.shop_closed.connect(_on_shop_closed)

	hud.set_floor_number(1, 3)
	hud.update_health(player.hp, player.max_hp)
	hud.update_potions(player.potions)
	hud.update_coins(player.coins)
	hud.update_key(player.has_key)

	# Connect exit stairs and merchants created by Level1 builder
	call_deferred("_connect_level_nodes")


func _process(delta: float) -> void:
	if not _run_finished:
		_elapsed_time += delta


func _connect_level_nodes() -> void:
	for stairs in get_tree().get_nodes_in_group("exit_stairs"):
		if stairs.has_signal("stairs_reached") and not stairs.stairs_reached.is_connected(_on_stairs_reached):
			stairs.stairs_reached.connect(_on_stairs_reached)

	for merchant in get_tree().get_nodes_in_group("merchants"):
		if merchant.has_signal("player_in_range_changed") and not merchant.player_in_range_changed.is_connected(_on_merchant_range_changed):
			merchant.player_in_range_changed.connect(_on_merchant_range_changed)
		if merchant.has_signal("shop_requested") and not merchant.shop_requested.is_connected(_on_shop_requested):
			merchant.shop_requested.connect(_on_shop_requested)


func _on_merchant_range_changed(in_range: bool, prompt_text: String) -> void:
	if in_range and not _run_finished:
		hud.show_interact_prompt(prompt_text)
	else:
		hud.hide_interact_prompt()


func _on_shop_requested() -> void:
	if _run_finished or not player.is_alive():
		return
	hud.hide_interact_prompt()
	get_tree().paused = true
	merchant_ui.open_shop()


func _on_shop_closed() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_player_died() -> void:
	if _run_finished:
		return
	_run_finished = true
	var delay := create_tween()
	delay.tween_interval(0.75)
	delay.tween_callback(func() -> void:
		end_screen.show_game_over(player.coins, _elapsed_time)
	)


func _on_stairs_reached() -> void:
	if _run_finished or not player.is_alive():
		return
	_run_finished = true
	player.set_controls_locked(true)
	end_screen.show_victory(player.coins, player.hp, player.max_hp, _elapsed_time)


func _on_restart_requested() -> void:
	get_tree().paused = false
	GameState.reset_run()
	get_tree().reload_current_scene()


func _on_quit_requested() -> void:
	get_tree().quit()
