extends Node3D

const TILE_SIZE: float = 2.0
const MODEL_SCALE: Vector3 = Vector3(2.0, 2.0, 2.0)

const FLOOR_SCENE := preload("res://assets/mini_dungeon/floor.glb")
const FLOOR_DETAIL_SCENE := preload("res://assets/mini_dungeon/floor-detail.glb")
const WALL_SCENE := preload("res://assets/mini_dungeon/wall.glb")
const WALL_OPENING_SCENE := preload("res://assets/mini_dungeon/wall-opening.glb")
const COLUMN_SCENE := preload("res://assets/mini_dungeon/column.glb")
const STAIRS_PROP_SCENE := preload("res://scenes/props/Stairs.tscn")
const CHEST_PROP_SCENE := preload("res://scenes/props/Chest.tscn")
const BARREL_PROP_SCENE := preload("res://scenes/props/Barrel.tscn")
const POT_PROP_SCENE := preload("res://scenes/props/Pot.tscn")
const BANNER_SCENE := preload("res://assets/mini_dungeon/banner.glb")
const TABLE_SCENE := preload("res://assets/mini_dungeon/table.glb")
const CHAIR_SCENE := preload("res://assets/mini_dungeon/chair.glb")
const TRAP_PROP_SCENE := preload("res://scenes/props/Trap.tscn")
const GATE_PROP_SCENE := preload("res://scenes/props/Gate.tscn")
const KEY_PICKUP_SCENE := preload("res://scenes/pickups/Key.tscn")
const POTION_PICKUP_SCENE := preload("res://scenes/pickups/Potion.tscn")
const ZOMBIE_SCENE := preload("res://scenes/enemies/Zombie.tscn")
const COIN_PICKUP_SCENE := preload("res://scenes/pickups/Coin.tscn")
const MERCHANT_SCENE := preload("res://scenes/props/Merchant.tscn")

# Legend:
# '#' = Wall, '.' = Floor, ',' = Floor detail, 'C' = Column
# 'G' = Gate (exit archway), 'S' = Stairs, 'X' = Chest, 'T' = Trap
# 'B' = Barrel, 'P' = Pot, 'K' = Key, 'o' = Coin pickup, 'h' = Potion, 'E' = Orc preview
const LEVEL_MAP: Array[String] = [
	"####S####",
	"####G####",
	"#B.oTo.P#",
	"#.C...C.#",
	"#X.,E,.K#",
	"#.CTo.C.#",
	"#P.o.h.B#",
	"#..o,o..#",
	"#########",
]


func _ready() -> void:
	_build_dungeon()


func _build_dungeon() -> void:
	var rows := LEVEL_MAP.size()
	var cols := LEVEL_MAP[0].length()
	var offset_x := -(cols - 1) * 0.5 * TILE_SIZE
	var offset_z := -(rows - 1) * 0.5 * TILE_SIZE

	# Solid floor collider covering the whole room
	_add_static_box(
		"FloorCollider",
		Vector3(0.0, -0.5, 0.0),
		Vector3(cols * TILE_SIZE, 1.0, rows * TILE_SIZE)
	)

	for r in range(rows):
		var line := LEVEL_MAP[r]
		for c in range(cols):
			var ch := line[c]
			var pos := Vector3(offset_x + c * TILE_SIZE, 0.0, offset_z + r * TILE_SIZE)

			var floor_scene := FLOOR_DETAIL_SCENE if ch == "," else FLOOR_SCENE
			_spawn_model(floor_scene, pos, 0.0)

			match ch:
				"#":
					_spawn_model(WALL_SCENE, pos, 0.0)
					_add_static_box(
						"Wall_%d_%d" % [r, c],
						pos + Vector3(0.0, 1.1, 0.0),
						Vector3(TILE_SIZE, 2.2, TILE_SIZE)
					)
				"G":
					var gate := GATE_PROP_SCENE.instantiate() as Node3D
					gate.position = pos
					add_child(gate)
				"S":
					var stairs := STAIRS_PROP_SCENE.instantiate() as Node3D
					stairs.position = pos
					add_child(stairs)
					# Back boundary behind stairs so player stays inside the dungeon
					_add_static_box(
						"StairsBackWall_%d_%d" % [r, c],
						pos + Vector3(0.0, 1.1, -TILE_SIZE * 0.55),
						Vector3(TILE_SIZE, 2.2, 0.3)
					)
				"C":
					_spawn_model(COLUMN_SCENE, pos, 0.0)
					_add_static_box(
						"Col_%d_%d" % [r, c],
						pos + Vector3(0.0, 1.1, 0.0),
						Vector3(0.95, 2.2, 0.95)
					)
				"X":
					var chest := CHEST_PROP_SCENE.instantiate() as Node3D
					chest.position = pos
					chest.rotation_degrees.y = 90.0
					add_child(chest)
				"T":
					var trap := TRAP_PROP_SCENE.instantiate() as Node3D
					trap.position = pos
					add_child(trap)
				"B":
					var barrel := BARREL_PROP_SCENE.instantiate() as Node3D
					barrel.position = pos
					barrel.rotation_degrees.y = 15.0
					add_child(barrel)
				"P":
					var pot := POT_PROP_SCENE.instantiate() as Node3D
					pot.position = pos
					pot.rotation_degrees.y = -20.0
					add_child(pot)
				"K":
					var key_pickup := KEY_PICKUP_SCENE.instantiate() as Node3D
					key_pickup.position = pos
					add_child(key_pickup)
				"o":
					var coin := COIN_PICKUP_SCENE.instantiate() as Node3D
					coin.position = pos
					add_child(coin)
				"h":
					var potion_pickup := POTION_PICKUP_SCENE.instantiate() as Node3D
					potion_pickup.position = pos
					add_child(potion_pickup)
				"E":
					var zombie := ZOMBIE_SCENE.instantiate() as Node3D
					zombie.position = pos
					add_child(zombie)

	# Wall banners hung neatly on the north wall
	_spawn_model(BANNER_SCENE, Vector3(-3.0, 0.0, -5.95), 0.0)
	_spawn_model(BANNER_SCENE, Vector3(3.0, 0.0, -5.95), 0.0)

	# NPC Merchant camp corner in the safe southwest area
	var merchant := MERCHANT_SCENE.instantiate() as Node3D
	merchant.position = Vector3(-4.4, 0.0, 5.4)
	merchant.rotation_degrees.y = 135.0
	add_child(merchant)


func _spawn_model(scene: PackedScene, pos: Vector3, rot_y_deg: float) -> Node3D:
	var inst := scene.instantiate() as Node3D
	inst.position = pos
	inst.rotation_degrees.y = rot_y_deg
	inst.scale = MODEL_SCALE
	add_child(inst)
	return inst


func _add_static_box(
	node_name: String,
	pos: Vector3,
	box_size: Vector3,
	layer: int = 1
) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.collision_layer = layer
	body.collision_mask = 0

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = box_size
	shape.shape = box
	body.add_child(shape)
	add_child(body)


func _add_static_cylinder(
	node_name: String,
	pos: Vector3,
	radius: float,
	height: float,
	layer: int = 1
) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.collision_layer = layer
	body.collision_mask = 0

	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = height
	shape.shape = cyl
	body.add_child(shape)
	add_child(body)


func _find_anim_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root as AnimationPlayer
	for child in root.get_children():
		var found := _find_anim_player(child)
		if found != null:
			return found
	return null
