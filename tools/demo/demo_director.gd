extends Node
## Video çekimi için geçici sahne yönetmeni.
## Normal oyunu etkilemez; yalnızca tools/demo/demo_main.tscn üzerinden çalışır.
## Kullanım: godot --path . --write-movie out.avi --fixed-fps 60 \
##   res://tools/demo/demo_main.tscn -- --shot=1

const SHOT_ARG := "--shot="

@onready var player: CharacterBody3D = get_node("../Main/Player")

var _shot: int = 0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(SHOT_ARG):
			_shot = int(arg.trim_prefix(SHOT_ARG))

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_prepare_camera_and_hud()
	# Kamera yumuşatmasını kapat ki kadraj otursun
	await _wait(0.2)

	match _shot:
		1:
			await _shot_arrival_and_fight()
		2:
			await _shot_barrel()
		3:
			await _shot_gate()
		4:
			await _shot_victory()
		_:
			push_warning("Bilinmeyen sahne: %d" % _shot)
			await _wait(1.0)

	Input.action_release("move_forward")
	Input.action_release("move_back")
	Input.action_release("attack")
	await _wait(0.3)
	get_tree().quit()


# ---------------------------------------------------------------- sahneler

## 1) Giriş yürüyüşü + zombiyle dövüş (tek plan, ~8 sn)
func _shot_arrival_and_fight() -> void:
	_teleport(Vector3(1.6, 0.1, 2.6))
	_look(Vector3(-0.52, 0.0, -0.85), -18.0)
	await _wait(0.6)  # zombi fark edip yaklaşsın

	# Dört vuruş: her vuruşta geri itilen zombiye doğru bir adım at
	for i in range(4):
		if i > 0:
			await _walk(0.18)
		_swing()
		await _wait(0.55)

	await _wait(1.8)  # duman + altınlar düşsün


## 2) Fıçı kırma + altın (yandan yakın plan, ~3.5 sn)
func _shot_barrel() -> void:
	_park_hostiles()
	_teleport(Vector3(-4.4, 0.1, -4.0))
	_look(Vector3(-1.0, 0.0, 0.0), -18.0, 55.0)
	await _wait(0.5)

	_swing()
	await _wait(0.6)
	_swing()
	await _wait(1.6)


## 3) Anahtar + kapı açılma (~4.5 sn)
func _shot_gate() -> void:
	_park_hostiles()
	player.call("give_key")
	_teleport(Vector3(0.0, 0.1, -3.2))
	_look(Vector3(0.0, 0.0, -1.0), -16.0)
	await _wait(0.5)

	await _walk(0.62)     # kapının tetik alanına gir
	await _wait(2.2)      # altın ışık + kapı yukarı kayması
	await _walk(0.22)     # eşikten geç (merdivene varmadan)


## 4) Merdiven + zafer ekranı (~3.5 sn)
func _shot_victory() -> void:
	_park_hostiles()
	player.call("give_key")
	_teleport(Vector3(0.0, 0.1, -6.9))
	_look(Vector3(0.0, 0.0, -1.0), -18.0)
	await _wait(0.6)

	await _walk(0.35)
	await _wait(2.6)


# ---------------------------------------------------------------- hazırlık

## Dikey (9:16) kadraj için kamera ve HUD ayarı — yalnızca demo çekiminde geçerli.
func _prepare_camera_and_hud() -> void:
	var camera: Camera3D = player.get_node("CameraPivot/SpringArm3D/Camera3D")
	camera.fov = 70.0
	var arm: SpringArm3D = player.get_node("CameraPivot/SpringArm3D")
	arm.spring_length = 6.0

	# HUD 1280 genişlik için tasarlandığından dikey kadrajda kenarlardan taşıyor;
	# tanıtım videosunda temiz görüntü için gizliyoruz. Metinler kurguda ekleniyor.
	var hud: CanvasLayer = get_node_or_null("../Main/HUD")
	if hud != null:
		hud.visible = false


# ---------------------------------------------------------------- yardımcılar

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _teleport(pos: Vector3) -> void:
	player.velocity = Vector3.ZERO
	player.global_position = pos


## dir: kameranın ileri bakış yönü (y ekseni 0 kabul edilir)
func _look(dir: Vector3, pitch_deg: float, cam_yaw_offset_deg: float = 0.0) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z).normalized()
	var yaw := atan2(-flat.x, -flat.z) + deg_to_rad(cam_yaw_offset_deg)
	player.get_node("CameraPivot").rotation.y = yaw
	player.get_node("CameraPivot/SpringArm3D").rotation.x = deg_to_rad(pitch_deg)
	player.get_node("Visuals").rotation.y = atan2(flat.x, flat.z)


## Diğer sahnelerde düşmanlar kovalamasın diye sahne dışına park et.
func _park_hostiles() -> void:
	var level: Node = get_node_or_null("../Main/Level1")
	if level == null:
		return
	for child in level.get_children():
		if child.has_method("take_damage") and child != player:
			child.set_physics_process(false)
			child.global_position = Vector3(40.0, 0.0, 40.0)


func _walk(duration: float) -> void:
	Input.action_press("move_forward")
	await _wait(duration)
	Input.action_release("move_forward")


func _swing() -> void:
	# Oyuncunun saldırı durum makinesini doğrudan tetikle (girdi olayına gerek yok)
	if not player.get("_is_attacking"):
		player.call("_start_attack")
