extends Node

signal stats_changed
signal coins_changed(amount: int)

const BASE_MAX_HP: int = 100
const BASE_ATTACK_DAMAGE: int = 25
const BASE_DASH_COOLDOWN: float = 1.2
const STARTING_POTIONS: int = 3
const MAX_UPGRADE_LEVEL: int = 3

const UPGRADE_COSTS: Dictionary = {
	"damage": [5, 10, 15],
	"hp": [5, 10, 15],
	"dash": [4, 8, 12],
}

var coins: int = 0
var potions: int = STARTING_POTIONS
var current_hp: int = BASE_MAX_HP

var damage_level: int = 0
var hp_level: int = 0
var dash_level: int = 0


func reset_run() -> void:
	coins = 0
	potions = STARTING_POTIONS
	damage_level = 0
	hp_level = 0
	dash_level = 0
	current_hp = BASE_MAX_HP
	coins_changed.emit(coins)
	stats_changed.emit()


func get_max_hp() -> int:
	return BASE_MAX_HP + hp_level * 20


func get_attack_damage() -> int:
	return BASE_ATTACK_DAMAGE + damage_level * 5


func get_dash_cooldown() -> float:
	return maxf(0.4, BASE_DASH_COOLDOWN - dash_level * 0.2)


func get_upgrade_level(upgrade_id: String) -> int:
	match upgrade_id:
		"damage":
			return damage_level
		"hp":
			return hp_level
		"dash":
			return dash_level
		_:
			return 0


func get_upgrade_cost(upgrade_id: String) -> int:
	if not UPGRADE_COSTS.has(upgrade_id):
		return -1
	var level := get_upgrade_level(upgrade_id)
	var costs: Array = UPGRADE_COSTS[upgrade_id]
	if level >= costs.size():
		return -1
	return int(costs[level])


func can_afford_upgrade(upgrade_id: String) -> bool:
	var cost := get_upgrade_cost(upgrade_id)
	return cost > 0 and coins >= cost


func buy_upgrade(upgrade_id: String) -> bool:
	var cost := get_upgrade_cost(upgrade_id)
	if cost <= 0 or coins < cost:
		return false

	coins -= cost
	match upgrade_id:
		"damage":
			damage_level += 1
		"hp":
			hp_level += 1
			current_hp = mini(get_max_hp(), current_hp + 20)
		"dash":
			dash_level += 1
		_:
			return false

	coins_changed.emit(coins)
	stats_changed.emit()
	return true


func add_coins(amount: int) -> void:
	coins = maxi(0, coins + amount)
	coins_changed.emit(coins)


func set_hp(new_hp: int) -> void:
	current_hp = clampi(new_hp, 0, get_max_hp())


func set_potions(new_potions: int) -> void:
	potions = maxi(0, new_potions)
