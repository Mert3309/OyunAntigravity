class_name ProfileManager
extends Node
## Persists trophies, gold, card levels/copies, chests, daily quests, and active deck.

signal profile_updated

const SAVE_PATH := "user://clash_profile.cfg"

const ARENAS := [
	{"id": 1, "name": "Arena 1: Eğitim Kampı", "min_trophies": 0},
	{"id": 2, "name": "Arena 2: Goblin Vadisi", "min_trophies": 75},
	{"id": 3, "name": "Arena 3: Barbar Köprüsü", "min_trophies": 160},
	{"id": 4, "name": "Arena 4: Kraliyet Şampiyonası", "min_trophies": 250},
]

const TROPHY_ROAD := [
	{"trophies": 0, "card_id": "knight", "arena": "Arena 1: Eğitim Kampı"},
	{"trophies": 0, "card_id": "archers", "arena": "Arena 1: Eğitim Kampı"},
	{"trophies": 0, "card_id": "pawns", "arena": "Arena 1: Eğitim Kampı"},
	{"trophies": 0, "card_id": "arrows_spell", "arena": "Arena 1: Eğitim Kampı"},
	{"trophies": 0, "card_id": "bomber", "arena": "Arena 1: Eğitim Kampı"},
	{"trophies": 30, "card_id": "barrel", "arena": "Arena 1: Eğitim Kampı"},
	{"trophies": 50, "card_id": "defense_tower", "arena": "Arena 1: Eğitim Kampı"},
	{"trophies": 75, "card_id": "fireball_spell", "arena": "Arena 2: Goblin Vadisi"},
	{"trophies": 100, "card_id": "barracks_house", "arena": "Arena 2: Goblin Vadisi"},
	{"trophies": 130, "card_id": "giant_knight", "arena": "Arena 2: Goblin Vadisi"},
	{"trophies": 160, "card_id": "rage_spell", "arena": "Arena 3: Barbar Köprüsü"},
	{"trophies": 190, "card_id": "royal_archer", "arena": "Arena 3: Barbar Köprüsü"},
	{"trophies": 220, "card_id": "heal_spell", "arena": "Arena 3: Barbar Köprüsü"},
	{"trophies": 250, "card_id": "torch_squad", "arena": "Arena 4: Kraliyet Şampiyonası"},
	{"trophies": 285, "card_id": "freeze_spell", "arena": "Arena 4: Kraliyet Şampiyonası"},
	{"trophies": 320, "card_id": "champion_knight", "arena": "Arena 4: Kraliyet Şampiyonası"},
]

const MIN_DECK_SIZE := 5
const MAX_DECK_SIZE := 8
const MAX_CARD_LEVEL := 5
const MAX_CHESTS := 4

var trophies: int = 0
var best_trophies: int = 0
var wins: int = 0
var losses: int = 0
var gold: int = 120
var unlocked_cards: Array[String] = []
var active_deck: Array[String] = []
var card_levels: Dictionary = {} # card_id -> int
var card_copies: Dictionary = {} # card_id -> int
var chests: Array[Dictionary] = [] # {type, title, gold, cards}
var quests: Array[Dictionary] = [] # {id, title, target, progress, reward_gold, reward_copies}


func _ready() -> void:
	load_profile()


func load_profile() -> void:
	var cfg := ConfigFile.new()
	var err := cfg.load(SAVE_PATH)
	if err != OK:
		_reset_defaults()
		save_profile()
		return

	trophies = maxi(0, int(cfg.get_value("player", "trophies", 0)))
	best_trophies = maxi(trophies, int(cfg.get_value("player", "best_trophies", trophies)))
	wins = maxi(0, int(cfg.get_value("player", "wins", 0)))
	losses = maxi(0, int(cfg.get_value("player", "losses", 0)))
	gold = maxi(0, int(cfg.get_value("player", "gold", 120)))

	unlocked_cards.clear()
	for c in cfg.get_value("cards", "unlocked", []):
		var cid := str(c)
		if not CardData.get_card(cid).is_empty() and cid not in unlocked_cards:
			unlocked_cards.append(cid)

	active_deck.clear()
	for c in cfg.get_value("cards", "deck", []):
		var cid := str(c)
		if cid in unlocked_cards and cid not in active_deck and active_deck.size() < MAX_DECK_SIZE:
			active_deck.append(cid)

	card_levels = cfg.get_value("cards", "levels", {}).duplicate()
	card_copies = cfg.get_value("cards", "copies", {}).duplicate()

	chests.clear()
	for ch in cfg.get_value("rewards", "chests", []):
		if ch is Dictionary:
			chests.append(ch.duplicate())

	quests.clear()
	for q in cfg.get_value("rewards", "quests", []):
		if q is Dictionary:
			quests.append(q.duplicate())
	if quests.is_empty():
		_init_quests()

	_ensure_starter_cards()
	_sync_trophy_unlocks()
	save_profile()


func _reset_defaults() -> void:
	trophies = 0
	best_trophies = 0
	wins = 0
	losses = 0
	gold = 120
	unlocked_cards.clear()
	active_deck.clear()
	card_levels.clear()
	card_copies.clear()
	chests.clear()
	_init_quests()
	_ensure_starter_cards()
	chests.append({"type": "silver", "title": "Hoş Geldin Sandığı", "gold": 60, "cards": 4})


func _init_quests() -> void:
	quests = [
		{"id": "win_matches", "title": "2 Maç Kazan", "target": 2, "progress": 0, "reward_gold": 90, "reward_copies": 4},
		{"id": "destroy_towers", "title": "4 Kule Yık", "target": 4, "progress": 0, "reward_gold": 80, "reward_copies": 3},
		{"id": "play_cards", "title": "15 Kart Oyna", "target": 15, "progress": 0, "reward_gold": 70, "reward_copies": 3},
	]


func _ensure_starter_cards() -> void:
	for step in TROPHY_ROAD:
		if int(step["trophies"]) == 0:
			var cid: String = step["card_id"]
			if cid not in unlocked_cards:
				unlocked_cards.append(cid)
			if not card_levels.has(cid):
				card_levels[cid] = 1
			if not card_copies.has(cid):
				card_copies[cid] = 0
			if cid not in active_deck and active_deck.size() < MAX_DECK_SIZE:
				active_deck.append(cid)

	while active_deck.size() < MIN_DECK_SIZE and active_deck.size() < unlocked_cards.size():
		for cid in unlocked_cards:
			if cid not in active_deck:
				active_deck.append(cid)
				if active_deck.size() >= MIN_DECK_SIZE:
					break


func _sync_trophy_unlocks() -> Array[String]:
	var newly_unlocked: Array[String] = []
	var check_val := maxi(trophies, best_trophies)
	for step in TROPHY_ROAD:
		var req: int = step["trophies"]
		var cid: String = step["card_id"]
		if check_val >= req and cid not in unlocked_cards:
			unlocked_cards.append(cid)
			card_levels[cid] = maxi(1, int(card_levels.get(cid, 1)))
			card_copies[cid] = int(card_copies.get(cid, 0)) + 2
			newly_unlocked.append(cid)
			if active_deck.size() < MAX_DECK_SIZE:
				active_deck.append(cid)
	return newly_unlocked


func save_profile() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "trophies", trophies)
	cfg.set_value("player", "best_trophies", best_trophies)
	cfg.set_value("player", "wins", wins)
	cfg.set_value("player", "losses", losses)
	cfg.set_value("player", "gold", gold)
	cfg.set_value("cards", "unlocked", unlocked_cards)
	cfg.set_value("cards", "deck", active_deck)
	cfg.set_value("cards", "levels", card_levels)
	cfg.set_value("cards", "copies", card_copies)
	cfg.set_value("rewards", "chests", chests)
	cfg.set_value("rewards", "quests", quests)
	cfg.save(SAVE_PATH)


func apply_match_result(result: String, crowns_taken: int = 0, cards_played: int = 0) -> Dictionary:
	var delta_trophies := 0
	var gold_earned := 15
	var chest_earned := ""

	match result:
		"victory":
			delta_trophies = 30
			wins += 1
			gold_earned = 45 + crowns_taken * 10
			if chests.size() < MAX_CHESTS:
				var roll := randf()
				if crowns_taken >= 3 or roll < 0.25:
					chests.append({"type": "royal", "title": "Kraliyet Sandığı", "gold": 110, "cards": 8})
					chest_earned = "Kraliyet Sandığı"
				elif roll < 0.6:
					chests.append({"type": "gold", "title": "Altın Sandık", "gold": 75, "cards": 5})
					chest_earned = "Altın Sandık"
				else:
					chests.append({"type": "silver", "title": "Gümüş Sandık", "gold": 45, "cards": 3})
					chest_earned = "Gümüş Sandık"
		"defeat":
			delta_trophies = -mini(trophies, 15)
			losses += 1
			gold_earned = 15 + crowns_taken * 5
		_:
			delta_trophies = 5
			gold_earned = 25

	trophies = maxi(0, trophies + delta_trophies)
	best_trophies = maxi(best_trophies, trophies)
	gold += gold_earned

	_advance_quests(1 if result == "victory" else 0, crowns_taken, cards_played)
	var newly_unlocked := _sync_trophy_unlocks()
	save_profile()
	profile_updated.emit()
	return {
		"delta": delta_trophies,
		"trophies": trophies,
		"gold_earned": gold_earned,
		"chest_earned": chest_earned,
		"newly_unlocked": newly_unlocked,
	}


func _advance_quests(wins_add: int, towers_add: int, cards_add: int) -> void:
	for q in quests:
		match q["id"]:
			"win_matches":
				q["progress"] = mini(int(q["target"]), int(q["progress"]) + wins_add)
			"destroy_towers":
				q["progress"] = mini(int(q["target"]), int(q["progress"]) + towers_add)
			"play_cards":
				q["progress"] = mini(int(q["target"]), int(q["progress"]) + cards_add)


func claim_quest(idx: int) -> Dictionary:
	if idx < 0 or idx >= quests.size():
		return {}
	var q: Dictionary = quests[idx]
	if int(q["progress"]) < int(q["target"]):
		return {}
	var r_gold: int = int(q["reward_gold"])
	var r_copies: int = int(q["reward_copies"])
	gold += r_gold
	var gained := _grant_random_copies(r_copies)
	q["progress"] = 0
	q["target"] = int(q["target"]) + 1
	q["reward_gold"] = r_gold + 15
	save_profile()
	profile_updated.emit()
	return {"gold": r_gold, "cards": gained}


func open_chest(idx: int) -> Dictionary:
	if idx < 0 or idx >= chests.size():
		return {}
	var ch: Dictionary = chests[idx]
	chests.remove_at(idx)
	var g: int = int(ch.get("gold", 40))
	var cnt: int = int(ch.get("cards", 3))
	gold += g
	var gained := _grant_random_copies(cnt)
	save_profile()
	profile_updated.emit()
	return {"title": ch.get("title", "Sandık"), "gold": g, "cards": gained}


func _grant_random_copies(total: int) -> Dictionary:
	var gained: Dictionary = {}
	if unlocked_cards.is_empty():
		return gained
	for _i in range(total):
		var cid: String = unlocked_cards[randi() % unlocked_cards.size()]
		card_copies[cid] = int(card_copies.get(cid, 0)) + 1
		gained[cid] = int(gained.get(cid, 0)) + 1
	return gained


func get_card_level(card_id: String) -> int:
	return clampi(int(card_levels.get(card_id, 1)), 1, MAX_CARD_LEVEL)


func get_card_copies(card_id: String) -> int:
	return maxi(0, int(card_copies.get(card_id, 0)))


func get_upgrade_cost(card_id: String) -> Dictionary:
	var lvl := get_card_level(card_id)
	return {"copies": lvl * 3, "gold": lvl * 40}


func can_upgrade_card(card_id: String) -> bool:
	if not is_card_unlocked(card_id):
		return false
	var lvl := get_card_level(card_id)
	if lvl >= MAX_CARD_LEVEL:
		return false
	var cost := get_upgrade_cost(card_id)
	return get_card_copies(card_id) >= int(cost["copies"]) and gold >= int(cost["gold"])


func upgrade_card(card_id: String) -> String:
	if not can_upgrade_card(card_id):
		return "Yükseltme için yeterli kart kopyası veya altın yok!"
	var cost := get_upgrade_cost(card_id)
	card_copies[card_id] = get_card_copies(card_id) - int(cost["copies"])
	gold -= int(cost["gold"])
	var new_lvl := get_card_level(card_id) + 1
	card_levels[card_id] = new_lvl
	save_profile()
	profile_updated.emit()
	var cname: String = CardData.get_card(card_id).get("name", card_id)
	return "%s Seviye %d oldu! (+%%15 Güç)" % [cname, new_lvl]


func get_level_multiplier(card_id: String) -> float:
	var lvl := get_card_level(card_id)
	return 1.0 + float(lvl - 1) * 0.15


func get_current_arena() -> Dictionary:
	var current: Dictionary = ARENAS[0]
	for a in ARENAS:
		if trophies >= int(a["min_trophies"]):
			current = a
	return current


func get_next_unlock() -> Dictionary:
	for step in TROPHY_ROAD:
		var cid: String = step["card_id"]
		if cid not in unlocked_cards:
			return step
	return {}


func is_card_unlocked(card_id: String) -> bool:
	return card_id in unlocked_cards


func is_in_deck(card_id: String) -> bool:
	return card_id in active_deck


func toggle_deck_card(card_id: String) -> String:
	if not is_card_unlocked(card_id):
		return "Bu kart henüz kilitli!"
	if card_id in active_deck:
		if active_deck.size() <= MIN_DECK_SIZE:
			return "Destede en az %d kart bulunmalı!" % MIN_DECK_SIZE
		active_deck.erase(card_id)
		save_profile()
		profile_updated.emit()
		return "Kart desteden çıkarıldı."
	else:
		if active_deck.size() >= MAX_DECK_SIZE:
			return "Deste dolu (maksimum %d kart)!" % MAX_DECK_SIZE
		active_deck.append(card_id)
		save_profile()
		profile_updated.emit()
		return "Kart desteye eklendi!"
