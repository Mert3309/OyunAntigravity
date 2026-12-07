class_name DeployController
extends Node2D
## Handles card click-or-drag deployment preview, valid-zone overlay, and arena click placement.

signal card_deployed(slot_idx: int, world_pos: Vector2)
signal selection_cancelled

var world_map: WorldMap
var game_manager: GameManager
var left_enemy_down: bool = false
var right_enemy_down: bool = false
var is_dragging_card: bool = false


func setup(p_map: WorldMap, p_gm: GameManager) -> void:
	world_map = p_map
	game_manager = p_gm


func _ready() -> void:
	z_index = 50


func start_card_drag(slot_idx: int) -> void:
	if game_manager == null or game_manager.state != GameManager.State.PLAYING:
		return
	if not game_manager.can_play_slot(slot_idx):
		return
	game_manager.selected_slot = slot_idx
	is_dragging_card = true
	queue_redraw()


func _process(_delta: float) -> void:
	if game_manager and game_manager.state == GameManager.State.PLAYING and game_manager.selected_slot >= 0:
		queue_redraw()


func _draw() -> void:
	if game_manager == null or game_manager.state != GameManager.State.PLAYING:
		return
	var slot := game_manager.selected_slot
	if slot < 0 or slot >= game_manager.hand.size():
		return

	var card_id := game_manager.hand[slot]
	var card := CardData.get_card(card_id)
	var is_spell: bool = card.get("is_spell", false)
	var ts := float(WorldMap.TILE_SIZE)

	if not is_spell:
		var valid_col := Color(0.25, 0.78, 1.0, 0.16)
		var border_col := Color(0.35, 0.9, 1.0, 0.65)
		var bot_rect := Rect2(0, 9.0 * ts, 13.0 * ts, 7.0 * ts)
		draw_rect(bot_rect, valid_col, true)
		draw_rect(bot_rect, border_col, false, 3.0)

		if left_enemy_down:
			var l_pocket := Rect2(0, 4.0 * ts, 6.0 * ts, 3.0 * ts)
			draw_rect(l_pocket, valid_col, true)
			draw_rect(l_pocket, border_col, false, 3.0)
		if right_enemy_down:
			var r_pocket := Rect2(7.0 * ts, 4.0 * ts, 6.0 * ts, 3.0 * ts)
			draw_rect(r_pocket, valid_col, true)
			draw_rect(r_pocket, border_col, false, 3.0)

	var mouse_pos := get_global_mouse_position()
	if is_spell:
		var radius: float = card.get("radius", 120.0)
		var can_cast := world_map.is_inside_arena(mouse_pos)
		var col := Color(1.0, 0.55, 0.2, 0.24) if can_cast else Color(1.0, 0.2, 0.2, 0.2)
		var edge := Color(1.0, 0.75, 0.25, 0.9) if can_cast else Color(1.0, 0.25, 0.25, 0.85)
		draw_circle(mouse_pos, radius, col)
		draw_arc(mouse_pos, radius, 0.0, TAU, 36, edge, 3.0)
	else:
		var valid := world_map.is_valid_player_deploy(mouse_pos, left_enemy_down, right_enemy_down)
		var col := Color(0.35, 0.95, 0.55, 0.35) if valid else Color(1.0, 0.3, 0.3, 0.35)
		var edge := Color(0.45, 1.0, 0.65, 0.95) if valid else Color(1.0, 0.35, 0.35, 0.95)
		draw_circle(mouse_pos, 26.0, col)
		draw_arc(mouse_pos, 26.0, 0.0, TAU, 24, edge, 2.5)


func _input(event: InputEvent) -> void:
	if not is_dragging_card or game_manager == null or game_manager.state != GameManager.State.PLAYING:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		is_dragging_card = false
		var screen_pos: Vector2 = event.position
		# If released back over the right card panel, keep slot selected for normal click-to-place
		if screen_pos.x >= 940.0:
			queue_redraw()
			return
		var world_pos := get_global_mouse_position()
		_try_deploy(world_pos)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if game_manager == null or game_manager.state != GameManager.State.PLAYING:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				_toggle_slot(0)
			KEY_2:
				_toggle_slot(1)
			KEY_3:
				_toggle_slot(2)
			KEY_4:
				_toggle_slot(3)
			KEY_ESCAPE:
				_cancel()
		return

	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_cancel()
			return
		if event.button_index == MOUSE_BUTTON_LEFT and game_manager.selected_slot >= 0:
			_try_deploy(get_global_mouse_position())


func _try_deploy(world_pos: Vector2) -> void:
	var slot := game_manager.selected_slot
	if slot < 0 or slot >= game_manager.hand.size():
		return
	var card_id := game_manager.hand[slot]
	var card := CardData.get_card(card_id)
	var is_spell: bool = card.get("is_spell", false)
	var ok := world_map.is_inside_arena(world_pos) if is_spell else world_map.is_valid_player_deploy(world_pos, left_enemy_down, right_enemy_down)
	if ok and game_manager.can_play_slot(slot):
		card_deployed.emit(slot, world_pos)
	else:
		_cancel()
	queue_redraw()


func _toggle_slot(idx: int) -> void:
	is_dragging_card = false
	if game_manager.selected_slot == idx:
		_cancel()
	else:
		game_manager.selected_slot = idx
		queue_redraw()


func _cancel() -> void:
	is_dragging_card = false
	game_manager.selected_slot = -1
	selection_cancelled.emit()
	queue_redraw()
