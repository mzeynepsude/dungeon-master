extends CanvasLayer

signal shop_closed

@onready var coins_label: Label = $Overlay/CenterContainer/Panel/MarginContainer/VBoxContainer/HeaderRow/CoinsLabel
@onready var damage_title: Label = $Overlay/CenterContainer/Panel/MarginContainer/VBoxContainer/DamageRow/Info/TitleLabel
@onready var damage_detail: Label = $Overlay/CenterContainer/Panel/MarginContainer/VBoxContainer/DamageRow/Info/DetailLabel
@onready var damage_button: Button = $Overlay/CenterContainer/Panel/MarginContainer/VBoxContainer/DamageRow/BuyButton

@onready var hp_title: Label = $Overlay/CenterContainer/Panel/MarginContainer/VBoxContainer/HPRow/Info/TitleLabel
@onready var hp_detail: Label = $Overlay/CenterContainer/Panel/MarginContainer/VBoxContainer/HPRow/Info/DetailLabel
@onready var hp_button: Button = $Overlay/CenterContainer/Panel/MarginContainer/VBoxContainer/HPRow/BuyButton

@onready var dash_title: Label = $Overlay/CenterContainer/Panel/MarginContainer/VBoxContainer/DashRow/Info/TitleLabel
@onready var dash_detail: Label = $Overlay/CenterContainer/Panel/MarginContainer/VBoxContainer/DashRow/Info/DetailLabel
@onready var dash_button: Button = $Overlay/CenterContainer/Panel/MarginContainer/VBoxContainer/DashRow/BuyButton

@onready var feedback_label: Label = $Overlay/CenterContainer/Panel/MarginContainer/VBoxContainer/FeedbackLabel
@onready var close_button: Button = $Overlay/CenterContainer/Panel/MarginContainer/VBoxContainer/CloseButton


func _ready() -> void:
	visible = false
	damage_button.pressed.connect(func() -> void: _try_buy("damage", "Kılıç Bileme"))
	hp_button.pressed.connect(func() -> void: _try_buy("hp", "Zırh Takviyesi"))
	dash_button.pressed.connect(func() -> void: _try_buy("dash", "Çevik Adım"))
	close_button.pressed.connect(close_shop)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		close_shop()


func open_shop() -> void:
	feedback_label.text = ""
	refresh()
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_shop() -> void:
	if not visible:
		return
	visible = false
	shop_closed.emit()


func refresh() -> void:
	coins_label.text = "Altın: %d" % GameState.coins

	# 1. Kılıç Bileme (Hasar)
	var dmg_lvl := GameState.damage_level
	var dmg_cur := GameState.get_attack_damage()
	var dmg_cost := GameState.get_upgrade_cost("damage")
	damage_title.text = "Kılıç Bileme (Sev. %d/%d)" % [dmg_lvl, GameState.MAX_UPGRADE_LEVEL]
	if dmg_cost > 0:
		damage_detail.text = "Saldırı Hasarı: %d -> %d (+5)" % [dmg_cur, dmg_cur + 5]
		damage_button.text = "%d Altın" % dmg_cost
		damage_button.disabled = GameState.coins < dmg_cost
	else:
		damage_detail.text = "Saldırı Hasarı: %d (Maksimum)" % dmg_cur
		damage_button.text = "MAKS"
		damage_button.disabled = true

	# 2. Zırh Takviyesi (Max Can)
	var hp_lvl := GameState.hp_level
	var hp_cur := GameState.get_max_hp()
	var hp_cost := GameState.get_upgrade_cost("hp")
	hp_title.text = "Zırh Takviyesi (Sev. %d/%d)" % [hp_lvl, GameState.MAX_UPGRADE_LEVEL]
	if hp_cost > 0:
		hp_detail.text = "Max Can: %d -> %d (+20 & İyileşme)" % [hp_cur, hp_cur + 20]
		hp_button.text = "%d Altın" % hp_cost
		hp_button.disabled = GameState.coins < hp_cost
	else:
		hp_detail.text = "Max Can: %d (Maksimum)" % hp_cur
		hp_button.text = "MAKS"
		hp_button.disabled = true

	# 3. Çevik Adım (Dash Bekleme Süresi)
	var dash_lvl := GameState.dash_level
	var dash_cur := GameState.get_dash_cooldown()
	var dash_cost := GameState.get_upgrade_cost("dash")
	dash_title.text = "Çevik Adım (Sev. %d/%d)" % [dash_lvl, GameState.MAX_UPGRADE_LEVEL]
	if dash_cost > 0:
		dash_detail.text = "Dash Bekleme: %.1f sn -> %.1f sn (-0.2 sn)" % [dash_cur, maxf(0.4, dash_cur - 0.2)]
		dash_button.text = "%d Altın" % dash_cost
		dash_button.disabled = GameState.coins < dash_cost
	else:
		dash_detail.text = "Dash Bekleme: %.1f sn (Maksimum)" % dash_cur
		dash_button.text = "MAKS"
		dash_button.disabled = true


func _try_buy(upgrade_id: String, display_name: String) -> void:
	if GameState.buy_upgrade(upgrade_id):
		var new_lvl := GameState.get_upgrade_level(upgrade_id)
		feedback_label.modulate = Color(0.45, 1.0, 0.55, 1.0)
		feedback_label.text = "%s (Sev. %d) satın alındı!" % [display_name, new_lvl]
		refresh()
	else:
		feedback_label.modulate = Color(1.0, 0.45, 0.35, 1.0)
		feedback_label.text = "Yeterli altının yok!"
