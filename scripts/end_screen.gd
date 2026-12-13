extends CanvasLayer

signal restart_requested
signal quit_requested

@onready var title_label: Label = $Overlay/CenterContainer/Panel/MarginContainer/VBoxContainer/TitleLabel
@onready var subtitle_label: Label = $Overlay/CenterContainer/Panel/MarginContainer/VBoxContainer/SubtitleLabel
@onready var stats_label: Label = $Overlay/CenterContainer/Panel/MarginContainer/VBoxContainer/StatsLabel
@onready var restart_button: Button = $Overlay/CenterContainer/Panel/MarginContainer/VBoxContainer/Buttons/RestartButton
@onready var quit_button: Button = $Overlay/CenterContainer/Panel/MarginContainer/VBoxContainer/Buttons/QuitButton


func _ready() -> void:
	visible = false
	restart_button.pressed.connect(func() -> void: restart_requested.emit())
	quit_button.pressed.connect(func() -> void: quit_requested.emit())


func show_game_over(coins: int, elapsed_sec: float) -> void:
	title_label.text = "ÖLDÜN!"
	title_label.modulate = Color(1.0, 0.28, 0.25, 1.0)
	subtitle_label.text = "Zindan seni alt etti..."
	stats_label.text = "Toplanan Altın: %d\nGeçen Süre: %s" % [coins, _format_time(elapsed_sec)]
	restart_button.text = "Tekrar Dene"
	visible = true


func show_victory(coins: int, hp: int, max_hp: int, elapsed_sec: float) -> void:
	title_label.text = "ZİNDANDAN KAÇTIN!"
	title_label.modulate = Color(1.0, 0.88, 0.28, 1.0)
	subtitle_label.text = "Tebrikler, 1. Katı başarıyla tamamladın!"
	stats_label.text = "Toplanan Altın: %d\nKalan Can: %d / %d\nSüre: %s" % [coins, hp, max_hp, _format_time(elapsed_sec)]
	restart_button.text = "Tekrar Oyna"
	visible = true


func _format_time(seconds: float) -> String:
	var total := int(seconds)
	var mins := int(floor(seconds / 60.0))
	var secs := total % 60
	return "%02d:%02d" % [mins, secs]
