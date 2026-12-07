class_name GameManager
extends Node
## Manages Clash Royale Elixir, 4-card cycling decks (Player & Online Opponent), Crowns, and Timer.

signal state_changed
signal hand_changed
signal game_ended(result: String) # "victory" | "defeat" | "draw"

enum State { MENU, PLAYING, VICTORY, DEFEAT, DRAW }
enum MatchMode { CLASSIC, DOUBLE_ELIXIR, SUDDEN_DEATH }

const MAX_ELIXIR := 10.0
const NORMAL_ELIXIR_RATE := 0.50 # 1 elixir every 2.0s
const DOUBLE_ELIXIR_RATE := 1.00 # 1 elixir every 1.0s

var state: State = State.MENU
var match_mode: MatchMode = MatchMode.CLASSIC
var is_client_mode: bool = false
var match_time: float = 150.0 # 2m 30s
var overtime: bool = false
var player_elixir: float = 5.0
var enemy_elixir: float = 5.0

var player_crowns: int = 0
var enemy_crowns: int = 0
var enemies_killed: int = 0
var cards_played_count: int = 0
var enemy_cards_played_count: int = 0

var hand: Array[String] = []
var deck_queue: Array[String] = []
var selected_slot: int = -1

# Second player's deck (used on Host in Online 1v1 mode)
var enemy_hand: Array[String] = []
var enemy_deck_queue: Array[String] = []


func reset_for_new_game(
	p_is_client: bool = false,
	p_player_deck: Array[String] = [],
	p_enemy_deck: Array[String] = [],
	p_mode: MatchMode = MatchMode.CLASSIC
) -> void:
	is_client_mode = p_is_client
	match_mode = p_mode
	overtime = (match_mode == MatchMode.SUDDEN_DEATH)
	match_time = 150.0 if match_mode == MatchMode.CLASSIC else 120.0
	player_elixir = 5.0
	enemy_elixir = 5.0
	player_crowns = 0
	enemy_crowns = 0
	enemies_killed = 0
	cards_played_count = 0
	enemy_cards_played_count = 0
	selected_slot = -1
	_init_deck(p_player_deck)
	_init_enemy_deck(p_enemy_deck)
	state = State.PLAYING
	state_changed.emit()
	hand_changed.emit()


func _init_deck(custom_deck: Array[String] = []) -> void:
	var pool: Array[String] = custom_deck.duplicate() if custom_deck.size() >= 5 else CardData.DECK_IDS.slice(0, 8)
	pool.shuffle()
	hand.clear()
	deck_queue.clear()
	for i in range(pool.size()):
		if i < 4:
			hand.append(pool[i])
		else:
			deck_queue.append(pool[i])


func _init_enemy_deck(custom_deck: Array[String] = []) -> void:
	var pool: Array[String] = custom_deck.duplicate() if custom_deck.size() >= 5 else CardData.DECK_IDS.slice(0, 8)
	pool.shuffle()
	enemy_hand.clear()
	enemy_deck_queue.clear()
	for i in range(pool.size()):
		if i < 4:
			enemy_hand.append(pool[i])
		else:
			enemy_deck_queue.append(pool[i])


func _process(delta: float) -> void:
	if state != State.PLAYING:
		return

	var rate := DOUBLE_ELIXIR_RATE if is_double_elixir() else NORMAL_ELIXIR_RATE
	player_elixir = minf(MAX_ELIXIR, player_elixir + rate * delta)
	enemy_elixir = minf(MAX_ELIXIR, enemy_elixir + rate * delta)

	# Client receives authoritative timer/end state from Host
	if is_client_mode:
		match_time = maxf(0.0, match_time - delta)
		return

	match_time -= delta
	if match_time <= 0.0:
		if not overtime:
			if player_crowns > enemy_crowns:
				end_match("victory")
			elif enemy_crowns > player_crowns:
				end_match("defeat")
			else:
				overtime = true
				match_time = 60.0
				state_changed.emit()
		else:
			if player_crowns > enemy_crowns:
				end_match("victory")
			elif enemy_crowns > player_crowns:
				end_match("defeat")
			else:
				end_match("draw")


func is_double_elixir() -> bool:
	return match_mode == MatchMode.DOUBLE_ELIXIR or match_mode == MatchMode.SUDDEN_DEATH or overtime or match_time <= 60.0


func get_next_card() -> String:
	return deck_queue[0] if not deck_queue.is_empty() else ""


func get_enemy_next_card() -> String:
	return enemy_deck_queue[0] if not enemy_deck_queue.is_empty() else ""


func can_play_slot(slot_idx: int) -> bool:
	if slot_idx < 0 or slot_idx >= hand.size():
		return false
	var card := CardData.get_card(hand[slot_idx])
	return player_elixir >= float(card.get("cost", 99))


func play_slot(slot_idx: int) -> String:
	if not can_play_slot(slot_idx):
		return ""
	var played_id := hand[slot_idx]
	var cost := float(CardData.get_card(played_id).get("cost", 0))
	player_elixir -= cost
	cards_played_count += 1
	deck_queue.append(played_id)
	hand[slot_idx] = deck_queue.pop_front()
	selected_slot = -1
	hand_changed.emit()
	state_changed.emit()
	return played_id


func can_play_enemy_slot(slot_idx: int) -> bool:
	if slot_idx < 0 or slot_idx >= enemy_hand.size():
		return false
	var card := CardData.get_card(enemy_hand[slot_idx])
	return enemy_elixir >= float(card.get("cost", 99))


func play_enemy_slot(slot_idx: int) -> String:
	if not can_play_enemy_slot(slot_idx):
		return ""
	var played_id := enemy_hand[slot_idx]
	var cost := float(CardData.get_card(played_id).get("cost", 0))
	enemy_elixir -= cost
	enemy_cards_played_count += 1
	enemy_deck_queue.append(played_id)
	enemy_hand[slot_idx] = enemy_deck_queue.pop_front()
	return played_id


func apply_client_hand_sync(new_hand: Array, next_c: String, elixir_val: float) -> void:
	hand.clear()
	for c in new_hand:
		hand.append(str(c))
	deck_queue.clear()
	if next_c != "":
		deck_queue.append(next_c)
	player_elixir = elixir_val
	hand_changed.emit()


func register_tower_destroyed(team_owner: String, is_king: bool) -> void:
	if state != State.PLAYING or is_client_mode:
		return
	if team_owner == "goblin":
		if is_king:
			player_crowns = 3
			end_match("victory")
		else:
			player_crowns = mini(3, player_crowns + 1)
			if overtime:
				end_match("victory")
	else:
		if is_king:
			enemy_crowns = 3
			end_match("defeat")
		else:
			enemy_crowns = mini(3, enemy_crowns + 1)
			if overtime:
				end_match("defeat")
	state_changed.emit()


func end_match(result: String) -> void:
	if state != State.PLAYING:
		return
	match result:
		"victory":
			state = State.VICTORY
		"defeat":
			state = State.DEFEAT
		_:
			state = State.DRAW
	selected_slot = -1
	game_ended.emit(result)
	state_changed.emit()
