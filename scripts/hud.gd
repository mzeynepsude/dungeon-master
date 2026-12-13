extends CanvasLayer

@onready var hp_bar: ProgressBar = $MarginContainer/TopRow/LeftStats/HPBar
@onready var hp_label: Label = $MarginContainer/TopRow/LeftStats/HPLabel
@onready var potion_label: Label = $MarginContainer/TopRow/LeftStats/PotionLabel
@onready var floor_label: Label = $MarginContainer/TopRow/RightStats/FloorLabel
@onready var coin_label: Label = $MarginContainer/TopRow/RightStats/CoinLabel
@onready var key_label: Label = $MarginContainer/TopRow/RightStats/KeyLabel
@onready var interact_prompt: Label = $MarginContainer/BottomBox/InteractPrompt


func update_health(current_hp: int, max_hp: int) -> void:
	hp_bar.max_value = max_hp
	hp_bar.value = current_hp
	hp_label.text = "Can: %d / %d" % [current_hp, max_hp]


func update_potions(amount: int) -> void:
	potion_label.text = "İksir [Q]: %d" % amount


func update_coins(amount: int) -> void:
	coin_label.text = "Altın: %d" % amount


func update_key(has_key: bool) -> void:
	key_label.text = "Anahtar: Var" if has_key else "Anahtar: Yok"


func set_floor_number(current_floor: int, total_floors: int = 3) -> void:
	floor_label.text = "Kat %d / %d" % [current_floor, total_floors]


func show_interact_prompt(text: String) -> void:
	interact_prompt.text = text
	interact_prompt.visible = true


func hide_interact_prompt() -> void:
	interact_prompt.visible = false
