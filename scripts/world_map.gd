class_name WorldMap
extends Node2D
## Builds the vertical two-lane Clash Royale arena separated by a river and two bridges.

const TILE_SIZE := 64
const ARENA_COLS := 13
const ARENA_ROWS := 16

const ARENA_X0 := 0
const ARENA_X1 := 12
const TOP_HALF_Y0 := 0
const TOP_HALF_Y1 := 6
const RIVER_Y0 := 7
const RIVER_Y1 := 8
const BOT_HALF_Y0 := 9
const BOT_HALF_Y1 := 15

const LEFT_BRIDGE_X := 2
const RIGHT_BRIDGE_X := 10

var water_layer: TileMapLayer
var ground_layer: TileMapLayer
var road_layer: TileMapLayer
var bridge_layer: TileMapLayer
var deco_container: Node2D
var walkable_grid: Dictionary = {}


func _ready() -> void:
	_build_layers()
	_populate_arena()


func _build_layers() -> void:
	var tileset := TileSet.new()
	tileset.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)

	# Source 0: Water
	var water_src := TileSetAtlasSource.new()
	water_src.texture = load("res://assets/tiny_swords/Terrain/Water/Water.png")
	water_src.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
	water_src.create_tile(Vector2i(0, 0))
	tileset.add_source(water_src, 0)

	# Source 1: Flat ground + sand
	var flat_src := TileSetAtlasSource.new()
	flat_src.texture = load("res://assets/tiny_swords/Terrain/Ground/Tilemap_Flat.png")
	flat_src.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
	for x in range(10):
		for y in range(4):
			if x != 4 and x != 9:
				flat_src.create_tile(Vector2i(x, y))
	tileset.add_source(flat_src, 1)

	# Source 2: Bridge
	var bridge_src := TileSetAtlasSource.new()
	bridge_src.texture = load("res://assets/tiny_swords/Terrain/Bridge/Bridge_All.png")
	bridge_src.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
	for x in range(3):
		for y in range(4):
			bridge_src.create_tile(Vector2i(x, y))
	tileset.add_source(bridge_src, 2)

	water_layer = TileMapLayer.new()
	water_layer.tile_set = tileset
	water_layer.z_index = -30
	add_child(water_layer)

	ground_layer = TileMapLayer.new()
	ground_layer.tile_set = tileset
	ground_layer.z_index = -20
	add_child(ground_layer)

	road_layer = TileMapLayer.new()
	road_layer.tile_set = tileset
	road_layer.z_index = -19
	add_child(road_layer)

	bridge_layer = TileMapLayer.new()
	bridge_layer.tile_set = tileset
	bridge_layer.z_index = -18
	add_child(bridge_layer)

	deco_container = Node2D.new()
	deco_container.z_index = -10
	add_child(deco_container)


func _populate_arena() -> void:
	# Wide ocean border around arena so 1280x720 screen is always filled with water
	for x in range(-12, ARENA_COLS + 12):
		for y in range(-4, ARENA_ROWS + 4):
			water_layer.set_cell(Vector2i(x, y), 0, Vector2i(0, 0))

	# Top Half (Enemy Red Goblin Arena) & Bottom Half (Player Blue Knight Arena)
	_paint_grass_rect(ARENA_X0, ARENA_X1, TOP_HALF_Y0, TOP_HALF_Y1)
	_paint_grass_rect(ARENA_X0, ARENA_X1, BOT_HALF_Y0, BOT_HALF_Y1)

	# Sandy battle lanes (Left lane x=2, Right lane x=10, and King paths)
	_paint_sand_rect(LEFT_BRIDGE_X, LEFT_BRIDGE_X, 2, 6)
	_paint_sand_rect(RIGHT_BRIDGE_X, RIGHT_BRIDGE_X, 2, 6)
	_paint_sand_rect(LEFT_BRIDGE_X, RIGHT_BRIDGE_X, 2, 2)

	_paint_sand_rect(LEFT_BRIDGE_X, LEFT_BRIDGE_X, 9, 13)
	_paint_sand_rect(RIGHT_BRIDGE_X, RIGHT_BRIDGE_X, 9, 13)
	_paint_sand_rect(LEFT_BRIDGE_X, RIGHT_BRIDGE_X, 13, 13)

	# Vertical bridges crossing the river (y = 6..9, spanning rows 7..8)
	_build_vertical_bridge(LEFT_BRIDGE_X)
	_build_vertical_bridge(RIGHT_BRIDGE_X)

	_spawn_foam_and_rocks()
	_spawn_decorations()


func _paint_grass_rect(x0: int, x1: int, y0: int, y1: int) -> void:
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			var ax := 1
			if x == x0:
				ax = 0
			elif x == x1:
				ax = 2
			var ay := 1
			if y == y0:
				ay = 0
			elif y == y1:
				ay = 2
			var cell := Vector2i(x, y)
			ground_layer.set_cell(cell, 1, Vector2i(ax, ay))
			walkable_grid[cell] = true


func _paint_sand_rect(x0: int, x1: int, y0: int, y1: int) -> void:
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			var ax := 6
			if x0 == x1:
				ax = 8
			elif x == x0:
				ax = 5
			elif x == x1:
				ax = 7
			var ay := 1
			if y0 == y1:
				ay = 3
			elif y == y0:
				ay = 0
			elif y == y1:
				ay = 2
			road_layer.set_cell(Vector2i(x, y), 1, Vector2i(ax, ay))


func _build_vertical_bridge(col: int) -> void:
	# Col 0 of Bridge_All.png: (0,1) top, (0,2) middle, (0,3) bottom
	var rows := [
		{"y": 6, "atlas": Vector2i(0, 1)},
		{"y": 7, "atlas": Vector2i(0, 2)},
		{"y": 8, "atlas": Vector2i(0, 2)},
		{"y": 9, "atlas": Vector2i(0, 3)},
	]
	for item in rows:
		var cell := Vector2i(col, item["y"])
		bridge_layer.set_cell(cell, 2, item["atlas"])
		walkable_grid[cell] = true


func _spawn_foam_and_rocks() -> void:
	var foam_frames := SpriteHelper.make_foam_frames()
	for x in range(ARENA_X0, ARENA_X1 + 1, 2):
		if x != LEFT_BRIDGE_X and x != RIGHT_BRIDGE_X:
			_add_foam(foam_frames, Vector2((x + 0.5) * TILE_SIZE, 7.0 * TILE_SIZE), x)
			_add_foam(foam_frames, Vector2((x + 0.5) * TILE_SIZE, 9.0 * TILE_SIZE), x + 3)

	var rock_spots: Array[Vector2] = [
		Vector2(6.5 * TILE_SIZE, 8.0 * TILE_SIZE),
		Vector2(-2.2 * TILE_SIZE, 4.5 * TILE_SIZE),
		Vector2(-2.5 * TILE_SIZE, 11.5 * TILE_SIZE),
		Vector2(15.2 * TILE_SIZE, 5.0 * TILE_SIZE),
		Vector2(15.0 * TILE_SIZE, 12.0 * TILE_SIZE),
	]
	for i in range(rock_spots.size()):
		var rock := AnimatedSprite2D.new()
		rock.sprite_frames = SpriteHelper.make_rock_frames((i % 4) + 1)
		rock.position = rock_spots[i]
		rock.z_index = -25
		rock.play("idle")
		rock.frame = i % 8
		add_child(rock)


func _add_foam(frames: SpriteFrames, pos: Vector2, seed_offset: int) -> void:
	var foam := AnimatedSprite2D.new()
	foam.sprite_frames = frames
	foam.position = pos
	foam.z_index = -24
	foam.play("foam")
	foam.frame = seed_offset % 8
	add_child(foam)


func _spawn_decorations() -> void:
	var tree_frames := SpriteHelper.make_tree_frames()
	var tree_spots: Array[Vector2] = [
		Vector2(0.7 * TILE_SIZE, 1.0 * TILE_SIZE),
		Vector2(12.3 * TILE_SIZE, 1.0 * TILE_SIZE),
		Vector2(0.7 * TILE_SIZE, 15.0 * TILE_SIZE),
		Vector2(12.3 * TILE_SIZE, 15.0 * TILE_SIZE),
	]
	for i in range(tree_spots.size()):
		var t := AnimatedSprite2D.new()
		t.sprite_frames = tree_frames
		t.position = tree_spots[i]
		t.offset = Vector2(0, -48)
		t.z_index = int(tree_spots[i].y * 0.01)
		t.play("idle")
		t.frame = i % 4
		deco_container.add_child(t)

	var deco_specs: Array[Dictionary] = [
		{"id": "01", "pos": Vector2(4.2 * TILE_SIZE, 1.2 * TILE_SIZE)},
		{"id": "05", "pos": Vector2(8.8 * TILE_SIZE, 1.2 * TILE_SIZE)},
		{"id": "02", "pos": Vector2(4.2 * TILE_SIZE, 14.8 * TILE_SIZE)},
		{"id": "06", "pos": Vector2(8.8 * TILE_SIZE, 14.8 * TILE_SIZE)},
		{"id": "16", "pos": Vector2(1.1 * TILE_SIZE, 6.2 * TILE_SIZE)},
		{"id": "17", "pos": Vector2(11.9 * TILE_SIZE, 9.6 * TILE_SIZE)},
	]
	for spec in deco_specs:
		var spr := Sprite2D.new()
		spr.texture = load("res://assets/tiny_swords/Deco/%s.png" % spec["id"])
		spr.position = spec["pos"]
		deco_container.add_child(spr)


func get_arena_center() -> Vector2:
	return Vector2(ARENA_COLS * TILE_SIZE * 0.5, ARENA_ROWS * TILE_SIZE * 0.5)


func apply_arena_theme(arena_id: int) -> void:
	match arena_id:
		1:
			ground_layer.modulate = Color.WHITE
			road_layer.modulate = Color.WHITE
			water_layer.modulate = Color.WHITE
		2:
			ground_layer.modulate = Color(0.92, 0.88, 0.72)
			road_layer.modulate = Color(1.0, 0.86, 0.68)
			water_layer.modulate = Color(0.84, 0.94, 0.92)
		3:
			ground_layer.modulate = Color(1.05, 0.9, 0.72)
			road_layer.modulate = Color(0.95, 0.82, 0.65)
			water_layer.modulate = Color(0.78, 0.88, 1.0)
		_:
			ground_layer.modulate = Color(0.82, 0.92, 1.05)
			road_layer.modulate = Color(1.05, 0.98, 0.82)
			water_layer.modulate = Color(0.72, 0.82, 1.08)


func get_river_y() -> float:
	return 8.0 * TILE_SIZE


func get_left_bridge_x() -> float:
	return (LEFT_BRIDGE_X + 0.5) * TILE_SIZE


func get_right_bridge_x() -> float:
	return (RIGHT_BRIDGE_X + 0.5) * TILE_SIZE


func world_to_cell(world_pos: Vector2) -> Vector2i:
	return Vector2i(floori(world_pos.x / TILE_SIZE), floori(world_pos.y / TILE_SIZE))


func is_walkable_world(world_pos: Vector2) -> bool:
	return walkable_grid.get(world_to_cell(world_pos), false)


func is_valid_player_deploy(world_pos: Vector2, left_enemy_down: bool, right_enemy_down: bool) -> bool:
	if not is_walkable_world(world_pos):
		return false
	var c := world_to_cell(world_pos)
	# Never spawn directly on river/bridge
	if c.y == RIVER_Y0 or c.y == RIVER_Y1:
		return false
	# Bottom half is always valid
	if c.y >= BOT_HALF_Y0:
		return true
	# Pocket deploy unlocked when enemy Princess Tower falls on that side!
	if c.y >= 4 and c.x <= 5 and left_enemy_down:
		return true
	if c.y >= 4 and c.x >= 7 and right_enemy_down:
		return true
	return false


func is_inside_arena(world_pos: Vector2) -> bool:
	var c := world_to_cell(world_pos)
	return c.x >= ARENA_X0 and c.x <= ARENA_X1 and c.y >= TOP_HALF_Y0 and c.y <= BOT_HALF_Y1


func get_next_waypoint(from_pos: Vector2, target_pos: Vector2) -> Vector2:
	var river_top := float(RIVER_Y0) * TILE_SIZE
	var river_bot := float(RIVER_Y1 + 1) * TILE_SIZE
	var from_top := from_pos.y < river_top
	var to_bot := target_pos.y > river_bot
	var from_bot := from_pos.y > river_bot
	var to_top := target_pos.y < river_top

	if not ((from_top and to_bot) or (from_bot and to_top)):
		return target_pos

	var lx := get_left_bridge_x()
	var rx := get_right_bridge_x()
	var bridge_x := lx if absf(from_pos.x - lx) <= absf(from_pos.x - rx) else rx

	var entry_y := (river_top - 24.0) if from_top else (river_bot + 24.0)
	var exit_y := (river_bot + 24.0) if from_top else (river_top - 24.0)

	if absf(from_pos.x - bridge_x) > 36.0 and ((from_top and from_pos.y < river_top) or (from_bot and from_pos.y > river_bot)):
		return Vector2(bridge_x, entry_y)
	return Vector2(bridge_x, exit_y)


func clamp_to_walkable(from_pos: Vector2, desired_pos: Vector2) -> Vector2:
	if is_walkable_world(desired_pos):
		return desired_pos
	var try_x := Vector2(desired_pos.x, from_pos.y)
	if is_walkable_world(try_x):
		return try_x
	var try_y := Vector2(from_pos.x, desired_pos.y)
	if is_walkable_world(try_y):
		return try_y
	return from_pos
