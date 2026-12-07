extends Node2D
## Clash Royale mode main controller: Offline/Online 1v1, Modes, Buildings, Spells, Emotes, SFX, and Progression.

const ARENA_W := float(WorldMap.ARENA_COLS * WorldMap.TILE_SIZE)
const ARENA_H := float(WorldMap.ARENA_ROWS * WorldMap.TILE_SIZE)

var net_mgr: NetworkManager
var profile_mgr: ProfileManager
var sound_mgr: SoundManager
var game_manager: GameManager
var world_map: WorldMap
var camera: Camera2D
var deploy_controller: DeployController
var hud: GameHUD
var entities_root: Node2D

var remote_client_deck: Array[String] = []
var remote_client_levels: Dictionary = {}

var player_king: Building
var enemy_king: Building
var towers_by_key: Dictionary = {} # p_king, p_left, p_right, e_king, e_left, e_right

var selected_match_mode: GameManager.MatchMode = GameManager.MatchMode.CLASSIC
var ai_think_timer: float = 1.4
var snapshot_timer: float = 0.0
var state_sync_timer: float = 0.0
var next_net_id: int = 1
var shake_strength: float = 0.0

var proxy_units: Dictionary = {} # int -> Unit
var proxy_projs: Dictionary = {} # int -> Projectile
var proxy_temp_bldgs: Dictionary = {} # int -> Building


func _ready() -> void:
	randomize()

	net_mgr = NetworkManager.new()
	net_mgr.name = "NetworkManager"
	net_mgr.peer_joined.connect(_on_net_peer_joined)
	net_mgr.peer_left.connect(_on_net_peer_left)
	net_mgr.connection_succeeded.connect(_on_net_connected)
	net_mgr.connection_failed.connect(_on_net_conn_failed)
	add_child(net_mgr)

	profile_mgr = ProfileManager.new()
	profile_mgr.name = "ProfileManager"
	add_child(profile_mgr)

	sound_mgr = SoundManager.new()
	sound_mgr.name = "SoundManager"
	add_child(sound_mgr)

	game_manager = GameManager.new()
	game_manager.name = "GameManager"
	add_child(game_manager)
	game_manager.game_ended.connect(_on_game_ended)

	world_map = WorldMap.new()
	world_map.name = "WorldMap"
	add_child(world_map)
	world_map.apply_arena_theme(profile_mgr.get_current_arena().get("id", 1))

	camera = Camera2D.new()
	camera.name = "ArenaCamera"
	camera.position = world_map.get_arena_center()
	camera.zoom = Vector2(0.67, 0.67)
	add_child(camera)

	entities_root = Node2D.new()
	entities_root.name = "Entities"
	entities_root.y_sort_enabled = true
	add_child(entities_root)

	deploy_controller = DeployController.new()
	deploy_controller.name = "DeployController"
	deploy_controller.setup(world_map, game_manager)
	deploy_controller.card_deployed.connect(_on_player_card_deployed)
	add_child(deploy_controller)

	hud = GameHUD.new()
	hud.name = "GameHUD"
	hud.setup(game_manager, profile_mgr, sound_mgr)
	hud.start_requested.connect(_start_offline_match)
	hud.restart_requested.connect(_on_restart_requested)
	hud.host_requested.connect(_on_host_requested)
	hud.join_requested.connect(_on_join_requested)
	hud.cancel_net_requested.connect(_on_cancel_net_requested)
	hud.menu_requested.connect(_on_return_to_menu)
	hud.card_slot_clicked.connect(_on_hud_card_clicked)
	hud.card_drag_started.connect(deploy_controller.start_card_drag)
	hud.mode_selected.connect(func(m: int): selected_match_mode = m as GameManager.MatchMode)
	hud.emote_requested.connect(_on_emote_requested)
	add_child(hud)

	_spawn_arena_towers(false)


func _process(delta: float) -> void:
	if shake_strength > 0.1:
		shake_strength = maxf(0.0, shake_strength - delta * 28.0)
		camera.offset = Vector2(randf_range(-shake_strength, shake_strength), randf_range(-shake_strength, shake_strength))
	else:
		camera.offset = Vector2.ZERO

	if game_manager.state != GameManager.State.PLAYING:
		return

	if net_mgr.is_client():
		return

	if not net_mgr.is_online():
		ai_think_timer -= delta
		if ai_think_timer <= 0.0:
			ai_think_timer = 1.25 if game_manager.is_double_elixir() else 1.95
			_run_enemy_ai()
	elif net_mgr.is_host() and net_mgr.connected_peer_id > 0:
		snapshot_timer -= delta
		if snapshot_timer <= 0.0:
			snapshot_timer = 0.05 # 20 Hz
			_send_snapshot_to_client()
		state_sync_timer -= delta
		if state_sync_timer <= 0.0:
			state_sync_timer = 0.25 # 4 Hz
			_send_match_state_to_client()


func add_camera_shake(amount: float) -> void:
	shake_strength = maxf(shake_strength, amount)


# --- Menu / Lobby Handlers ---

func _start_offline_match() -> void:
	net_mgr.disconnect_net()
	_begin_match(false, selected_match_mode, profile_mgr.get_current_arena().get("id", 1))


func _on_host_requested(port: int) -> void:
	var err := net_mgr.host_game(port)
	if err != OK:
		hud.set_lobby_status("Oda kurulamadı (Port %d kullanımda olabilir)." % port, true)
		return
	var ips := ", ".join(net_mgr.get_local_ipv4_list())
	hud.set_lobby_status("Oda açık! IP: %s  |  Port: %d\nRakip bekleniyor..." % [ips, port], false)


func _on_join_requested(ip: String, port: int) -> void:
	var err := net_mgr.join_game(ip, port)
	if err != OK:
		hud.set_lobby_status("Bağlantı başlatılamadı (%s:%d)." % [ip, port], true)
		return
	hud.set_lobby_status("%s:%d adresine bağlanılıyor..." % [ip, port], false)


func _on_cancel_net_requested() -> void:
	net_mgr.disconnect_net()
	hud.set_lobby_status("", false)


func _on_return_to_menu() -> void:
	net_mgr.disconnect_net()
	game_manager.state = GameManager.State.MENU
	world_map.apply_arena_theme(profile_mgr.get_current_arena().get("id", 1))
	hud.show_menu()


func _on_net_peer_joined(_peer_id: int) -> void:
	if net_mgr.is_host():
		var arena_id: int = profile_mgr.get_current_arena().get("id", 1)
		_begin_match(false, selected_match_mode, arena_id)
		rpc_start_online_match.rpc(int(selected_match_mode), arena_id)
		_push_client_hand_sync()
		_send_match_state_to_client()
		_send_towers_to_client()


func _on_net_connected() -> void:
	hud.set_lobby_status("Bağlandı! Maç başlatılıyor...", false)
	rpc_register_client_deck.rpc_id(1, profile_mgr.active_deck.duplicate(), profile_mgr.card_levels.duplicate())


func _on_net_conn_failed() -> void:
	hud.show_menu()
	hud.set_lobby_status("Bağlantı başarısız! IP ve portu kontrol et.", true)


func _on_net_peer_left(_peer_id: int) -> void:
	if game_manager.state == GameManager.State.PLAYING or game_manager.state in [GameManager.State.VICTORY, GameManager.State.DEFEAT, GameManager.State.DRAW]:
		net_mgr.disconnect_net()
		game_manager.state = GameManager.State.MENU
		hud.show_menu()
		hud.set_lobby_status("Rakip bağlantısı kesildi.", true)
	else:
		hud.set_lobby_status("Bağlantı kapandı.", true)


func _on_restart_requested() -> void:
	if not net_mgr.is_online():
		_begin_match(false, selected_match_mode, profile_mgr.get_current_arena().get("id", 1))
	elif net_mgr.is_host():
		if net_mgr.connected_peer_id > 0:
			var arena_id: int = profile_mgr.get_current_arena().get("id", 1)
			_begin_match(false, selected_match_mode, arena_id)
			rpc_start_online_match.rpc(int(selected_match_mode), arena_id)
			_push_client_hand_sync()
			_send_match_state_to_client()
			_send_towers_to_client()
	else:
		rpc_request_rematch.rpc_id(1)
		hud.show_toast("Rövanş isteği gönderildi...")


# --- Match Setup ---

func _begin_match(as_client: bool, p_mode: GameManager.MatchMode, arena_id: int) -> void:
	for child in entities_root.get_children():
		child.queue_free()
	proxy_units.clear()
	proxy_projs.clear()
	proxy_temp_bldgs.clear()
	towers_by_key.clear()

	world_map.apply_arena_theme(arena_id)
	deploy_controller.left_enemy_down = false
	deploy_controller.right_enemy_down = false
	ai_think_timer = 1.3
	next_net_id = 1
	game_manager.reset_for_new_game(as_client, profile_mgr.active_deck, remote_client_deck, p_mode)

	await get_tree().process_frame
	_spawn_arena_towers(as_client)
	hud.show_playing()
	if net_mgr.is_online():
		hud.show_toast("Online 1v1 Maç Başladı! İyi şanslar!")
	elif p_mode == GameManager.MatchMode.DOUBLE_ELIXIR:
		hud.show_toast("2x İksir Çılgınlığı Başladı!")
	elif p_mode == GameManager.MatchMode.SUDDEN_DEATH:
		hud.show_toast("Ani Ölüm! İlk kuleyi yıkan kazanır!")
	else:
		hud.show_toast("Savaş Başladı! Kart seç veya sürükleyip sahaya bırak!")


func _spawn_arena_towers(as_client_proxy: bool) -> void:
	var ts := float(WorldMap.TILE_SIZE)

	player_king = _spawn_building("player_king", "player", Vector2(6.5 * ts, 14.0 * ts), "center", as_client_proxy)
	var p_left := _spawn_building("player_princess", "player", Vector2(2.5 * ts, 12.0 * ts), "left", as_client_proxy)
	var p_right := _spawn_building("player_princess", "player", Vector2(10.5 * ts, 12.0 * ts), "right", as_client_proxy)

	enemy_king = _spawn_building("enemy_king", "goblin", Vector2(6.5 * ts, 2.0 * ts), "center", as_client_proxy)
	var e_left := _spawn_building("enemy_princess", "goblin", Vector2(2.5 * ts, 4.0 * ts), "left", as_client_proxy)
	var e_right := _spawn_building("enemy_princess", "goblin", Vector2(10.5 * ts, 4.0 * ts), "right", as_client_proxy)

	towers_by_key = {
		"p_king": player_king,
		"p_left": p_left,
		"p_right": p_right,
		"e_king": enemy_king,
		"e_left": e_left,
		"e_right": e_right,
	}

	if not as_client_proxy:
		player_king.destroyed.connect(func(_b):
			sound_mgr.play("crown")
			add_camera_shake(9.0)
			game_manager.register_tower_destroyed("player", true)
		)
		p_left.destroyed.connect(func(_b):
			player_king.wake_king()
			sound_mgr.play("crown")
			add_camera_shake(6.5)
			game_manager.register_tower_destroyed("player", false)
			hud.show_toast("Sol kulen düştü!", 2.4)
			_send_towers_if_host()
		)
		p_right.destroyed.connect(func(_b):
			player_king.wake_king()
			sound_mgr.play("crown")
			add_camera_shake(6.5)
			game_manager.register_tower_destroyed("player", false)
			hud.show_toast("Sağ kulen düştü!", 2.4)
			_send_towers_if_host()
		)

		enemy_king.destroyed.connect(func(_b):
			sound_mgr.play("crown")
			add_camera_shake(9.0)
			game_manager.register_tower_destroyed("goblin", true)
		)
		e_left.destroyed.connect(func(_b):
			enemy_king.wake_king()
			deploy_controller.left_enemy_down = true
			sound_mgr.play("crown")
			add_camera_shake(6.5)
			game_manager.register_tower_destroyed("goblin", false)
			hud.show_toast("Sol Rakip Kulesi yıkıldı! +1 Taç!", 2.8)
			_send_towers_if_host()
			_bot_emote_reaction("😱 Eyvah!")
		)
		e_right.destroyed.connect(func(_b):
			enemy_king.wake_king()
			deploy_controller.right_enemy_down = true
			sound_mgr.play("crown")
			add_camera_shake(6.5)
			game_manager.register_tower_destroyed("goblin", false)
			hud.show_toast("Sağ Rakip Kulesi yıkıldı! +1 Taç!", 2.8)
			_send_towers_if_host()
			_bot_emote_reaction("😡 Çok iyisin!")
		)

	hud.set_kings(player_king, enemy_king)


func _spawn_building(b_type: String, team: String, pos: Vector2, lane: String, as_proxy: bool, level_mult: float = 1.0) -> Building:
	var b := Building.new()
	b.setup(b_type, team, pos, lane, level_mult)
	b.is_client_proxy = as_proxy
	if b.is_temporary and not as_proxy:
		b.net_id = _alloc_net_id()
		b.spawn_unit_requested.connect(_on_barracks_spawn_unit)
	entities_root.add_child(b)
	return b


func _on_barracks_spawn_unit(u_type: String, team: String, pos: Vector2) -> void:
	var col := "Blue" if team == "player" else "Red"
	_spawn_unit_group(u_type, team, col, 1, pos, 1.0)


# --- Card Playing & Execution ---

func _on_hud_card_clicked(slot_idx: int) -> void:
	if game_manager.state != GameManager.State.PLAYING:
		return
	if not game_manager.can_play_slot(slot_idx):
		hud.show_toast("Yetersiz iksir!", 1.2)
		return
	sound_mgr.play("click")
	game_manager.selected_slot = -1 if game_manager.selected_slot == slot_idx else slot_idx
	deploy_controller.queue_redraw()


func _on_player_card_deployed(slot_idx: int, world_pos: Vector2) -> void:
	if net_mgr.is_client():
		if not game_manager.can_play_slot(slot_idx):
			return
		game_manager.selected_slot = -1
		sound_mgr.play("card_drop")
		rpc_client_play_card.rpc_id(1, slot_idx, world_pos)
		return

	var card_id := game_manager.play_slot(slot_idx)
	if card_id == "":
		return
	sound_mgr.play("card_drop")
	_execute_card("player", card_id, world_pos, profile_mgr.get_level_multiplier(card_id))


func _execute_card(team: String, card_id: String, world_pos: Vector2, level_mult: float = 1.0) -> void:
	var card := CardData.get_card(card_id)
	if card.is_empty():
		return

	var kind: String = card.get("kind", "troop")
	if kind == "spell":
		var victim := "goblin" if team == "player" else "player"
		var radius: float = card.get("radius", 120.0)
		sound_mgr.play("spell")
		match card_id:
			"arrows_spell":
				Projectile.spawn_arrow_rain(entities_root, world_pos, int(round(115 * level_mult)), int(round(45 * level_mult)), victim, radius)
				if net_mgr.is_host():
					rpc_spawn_fx.rpc("arrow_rain", world_pos, radius)
			"fireball_spell":
				var origin := player_king.global_position if team == "player" else enemy_king.global_position
				var proj := Projectile.new()
				proj.setup(Projectile.Kind.DYNAMITE, team, origin + Vector2(0, -64), world_pos, int(round(220 * level_mult)), null, radius, int(round(95 * level_mult)))
				proj.net_id = _alloc_net_id()
				proj.exploded.connect(_on_host_projectile_exploded)
				entities_root.add_child(proj)
			"rage_spell":
				_spawn_spell_zone("rage", team, world_pos, radius, 5.5, false)
				if net_mgr.is_host():
					rpc_spawn_fx.rpc("zone_rage:" + team, world_pos, radius)
			"heal_spell":
				_spawn_spell_zone("heal", team, world_pos, radius, 4.5, false)
				if net_mgr.is_host():
					rpc_spawn_fx.rpc("zone_heal:" + team, world_pos, radius)
			"freeze_spell":
				_spawn_spell_zone("freeze", team, world_pos, radius, 3.5, false)
				if net_mgr.is_host():
					rpc_spawn_fx.rpc("zone_freeze:" + team, world_pos, radius)
		return

	if kind == "building":
		var b_type: String = card.get("building_type", "deploy_tower")
		var clamped := world_map.clamp_to_walkable(world_pos, world_pos)
		_spawn_building(b_type, team, clamped, "center", false, level_mult)
		return

	var unit_type: String = card.get("unit_type", "warrior")
	var count: int = card.get("count", 1)
	var color_name: String = card.get("color", "Blue") if team == "player" else "Red"
	_spawn_unit_group(unit_type, team, color_name, count, world_pos, level_mult)


func _spawn_spell_zone(z_kind: String, team: String, pos: Vector2, radius: float, dur: float, is_proxy: bool) -> void:
	var z := SpellZone.new()
	z.setup(z_kind, team, pos, radius, dur, is_proxy)
	entities_root.add_child(z)


func _alloc_net_id() -> int:
	var id := next_net_id
	next_net_id += 1
	return id


func _spawn_unit_group(u_type: String, team: String, col: String, count: int, pos: Vector2, level_mult: float = 1.0) -> void:
	var offsets: Array[Vector2] = [Vector2.ZERO]
	if count == 2:
		offsets = [Vector2(-24, 0), Vector2(24, 0)]
	elif count == 3:
		offsets = [Vector2(0, -18), Vector2(-24, 16), Vector2(24, 16)]

	for off in offsets:
		var sp := world_map.clamp_to_walkable(pos, pos + off)
		var u := Unit.new()
		u.setup(u_type, team, col, sp, world_map, game_manager, level_mult, sound_mgr)
		u.net_id = _alloc_net_id()
		u.died.connect(_on_host_unit_died)
		u.scale = Vector2(0.5, 0.5)
		entities_root.add_child(u)
		var tw := u.create_tween()
		tw.tween_property(u, "scale", Vector2.ONE, 0.16)


func _on_host_unit_died(u: Unit) -> void:
	if u.unit_type == "barrel":
		sound_mgr.play("explosion")
		add_camera_shake(5.5)
	if net_mgr.is_host():
		if u.unit_type == "barrel":
			rpc_spawn_fx.rpc("explosion", u.global_position, 95.0)
		else:
			rpc_spawn_fx.rpc("dead", u.global_position, 0.0)


func _on_host_projectile_exploded(pos: Vector2, radius: float) -> void:
	sound_mgr.play("explosion")
	add_camera_shake(4.5)
	if net_mgr.is_host():
		rpc_spawn_fx.rpc("explosion", pos, radius)


# --- Emotes ---

func _on_emote_requested(text: String) -> void:
	if game_manager.state != GameManager.State.PLAYING:
		return
	if is_instance_valid(player_king):
		FloatingText.spawn_emote_bubble(entities_root, player_king.global_position, text, true)
	sound_mgr.play("click")
	if net_mgr.is_online():
		rpc_send_emote.rpc(text)
	elif randf() < 0.55 and is_instance_valid(enemy_king):
		var replies := ["👍 İyi Oyun!", "😄 Bol Şans!", "🔥 Hazırım!"]
		FloatingText.spawn_emote_bubble(entities_root, enemy_king.global_position, replies[randi() % replies.size()], false)


func _bot_emote_reaction(text: String) -> void:
	if not net_mgr.is_online() and is_instance_valid(enemy_king):
		FloatingText.spawn_emote_bubble(entities_root, enemy_king.global_position, text, false)


# --- Offline Smart AI ---

func _run_enemy_ai() -> void:
	var el := game_manager.enemy_elixir
	if el < 3.0:
		return

	var ts := float(WorldMap.TILE_SIZE)
	var mid_x := world_map.get_arena_center().x
	var river_y := world_map.get_river_y()

	var left_threat := 0
	var right_threat := 0
	var cluster_pos := Vector2.ZERO
	var cluster_count := 0
	for node in get_tree().get_nodes_in_group("player_units"):
		var u := node as Unit
		if is_instance_valid(u) and not u.is_dead and u.global_position.y < river_y + 140.0:
			if u.global_position.x < mid_x:
				left_threat += 1
			else:
				right_threat += 1
			cluster_pos += u.global_position
			cluster_count += 1

	if cluster_count >= 3 and el >= 4.0:
		game_manager.enemy_elixir -= 4.0
		var center := cluster_pos / float(cluster_count)
		var proj := Projectile.new()
		proj.setup(Projectile.Kind.DYNAMITE, "goblin", enemy_king.global_position + Vector2(0, -64), center, 175, null, 110.0, 75)
		proj.exploded.connect(_on_host_projectile_exploded)
		entities_root.add_child(proj)
		return

	var lane_x := 2.5 * ts
	if right_threat > left_threat:
		lane_x = 10.5 * ts
	elif left_threat == right_threat and randf() < 0.5:
		lane_x = 10.5 * ts

	var spawn_y := 5.2 * ts if (left_threat + right_threat) > 0 else 3.2 * ts
	var spawn_pos := Vector2(lane_x + randf_range(-24.0, 24.0), spawn_y)

	var arena_id: int = profile_mgr.get_current_arena().get("id", 1)
	var bot_mult := 1.0 + float(arena_id - 1) * 0.1
	var choice := ""
	var cost := 0.0
	if arena_id >= 4 and el >= 6.0 and randf() < 0.38:
		choice = "champion_warrior"
		cost = 6.0
	elif arena_id >= 2 and el >= 6.0 and randf() < 0.42:
		choice = "giant_warrior"
		cost = 5.0
	elif el >= 4.0 and randf() < 0.35:
		choice = "barrel"
		cost = 4.0
	elif arena_id >= 2 and el >= 4.5 and randf() < 0.25:
		choice = "deploy_tower"
		cost = 4.0
	elif el >= 3.0:
		var pool: Array[String] = ["torch_pair", "tnt_goblin", "red_archers", "red_knight"]
		if arena_id >= 3:
			pool.append("royal_archer")
		choice = pool[randi() % pool.size()]
		cost = 4.0 if choice == "royal_archer" else 3.0

	if choice == "":
		return
	game_manager.enemy_elixir -= cost

	match choice:
		"deploy_tower":
			_spawn_building("deploy_tower", "goblin", Vector2(lane_x, 5.2 * ts), "center", false, bot_mult)
		"champion_warrior":
			_spawn_unit_group("champion_warrior", "goblin", "Red", 1, spawn_pos, bot_mult)
		"royal_archer":
			_spawn_unit_group("royal_archer", "goblin", "Red", 1, spawn_pos, bot_mult)
		"giant_warrior":
			_spawn_unit_group("giant_warrior", "goblin", "Red", 1, spawn_pos, bot_mult)
		"barrel":
			_spawn_unit_group("barrel", "goblin", "Red", 1, spawn_pos, bot_mult)
		"torch_pair":
			_spawn_unit_group("torch", "goblin", "Red", 2, spawn_pos, bot_mult)
		"tnt_goblin":
			_spawn_unit_group("tnt", "goblin", "Red", 1, spawn_pos, bot_mult)
		"red_archers":
			_spawn_unit_group("archer", "goblin", "Red", 2, spawn_pos, bot_mult)
		"red_knight":
			_spawn_unit_group("warrior", "goblin", "Red", 1, spawn_pos, bot_mult)


# --- Mirror Coordinate & Online Sync Helpers ---

func _mirror_pos(p: Vector2) -> Vector2:
	return Vector2(ARENA_W - p.x, ARENA_H - p.y)


func _mirror_anim(anim: String) -> String:
	if anim == "attack_up":
		return "attack_down"
	if anim == "attack_down":
		return "attack_up"
	return anim


func _send_towers_if_host() -> void:
	if net_mgr.is_host() and net_mgr.connected_peer_id > 0:
		_send_towers_to_client()


func _push_client_hand_sync() -> void:
	if net_mgr.is_host() and net_mgr.connected_peer_id > 0:
		rpc_sync_client_hand.rpc_id(
			net_mgr.connected_peer_id,
			game_manager.enemy_hand.duplicate(),
			game_manager.get_enemy_next_card(),
			game_manager.enemy_elixir
		)


func _send_match_state_to_client() -> void:
	rpc_sync_match_state.rpc(
		game_manager.match_time,
		game_manager.overtime,
		game_manager.player_crowns,
		game_manager.enemy_crowns,
		game_manager.enemy_elixir
	)
	_send_towers_to_client()


func _send_towers_to_client() -> void:
	var arr: Array = []
	for key in ["p_king", "p_left", "p_right", "e_king", "e_left", "e_right"]:
		var b: Building = towers_by_key.get(key)
		if is_instance_valid(b):
			arr.append([key, b.hp, b.is_destroyed, b.is_awake])
	rpc_sync_towers.rpc(arr)


func _send_snapshot_to_client() -> void:
	var units_arr: Array = []
	for grp in ["player_units", "goblin_units"]:
		for node in get_tree().get_nodes_in_group(grp):
			var u := node as Unit
			if is_instance_valid(u) and not u.is_dead:
				if u.net_id <= 0:
					u.net_id = _alloc_net_id()
				var anim_n: String = str(u.anim_sprite.animation) if u.anim_sprite else "idle"
				var flip: bool = u.anim_sprite.flip_h if u.anim_sprite else false
				units_arr.append([u.net_id, u.unit_type, u.team, u.global_position, u.hp, anim_n, flip])

	var projs_arr: Array = []
	var temp_bldgs_arr: Array = []
	for child in entities_root.get_children():
		if child is Projectile:
			var p := child as Projectile
			if p.net_id <= 0:
				p.net_id = _alloc_net_id()
			var rot := p.sprite.rotation if p.sprite else 0.0
			projs_arr.append([p.net_id, int(p.kind), p.source_team, p.global_position, rot])
		elif child is Building:
			var b := child as Building
			if b.is_temporary:
				if b.net_id <= 0:
					b.net_id = _alloc_net_id()
				temp_bldgs_arr.append([b.net_id, b.building_type, b.team, b.global_position, b.hp, b.max_hp, b.is_destroyed])

	rpc_sync_snapshot.rpc(units_arr, projs_arr, temp_bldgs_arr)


func _on_game_ended(result: String) -> void:
	if result == "victory":
		sound_mgr.play("victory")
	elif result == "defeat":
		sound_mgr.play("defeat")

	var crowns_taken := game_manager.player_crowns
	var cards_cnt := game_manager.cards_played_count
	var reward := profile_mgr.apply_match_result(result, crowns_taken, cards_cnt)
	if net_mgr.is_host() and net_mgr.connected_peer_id > 0:
		_send_towers_to_client()
		_send_match_state_to_client()
		rpc_match_ended.rpc(result, game_manager.player_crowns, game_manager.enemy_crowns, game_manager.enemies_killed)
	hud.show_end(result, reward)


# --- RPCs ---

@rpc("any_peer", "reliable")
func rpc_register_client_deck(deck_arr: Array, levels_dict: Dictionary = {}) -> void:
	if not net_mgr.is_host():
		return
	remote_client_deck.clear()
	for c in deck_arr:
		var cid := str(c)
		if not CardData.get_card(cid).is_empty() and cid not in remote_client_deck:
			remote_client_deck.append(cid)
	remote_client_levels = levels_dict.duplicate()
	if game_manager.state == GameManager.State.PLAYING:
		game_manager._init_enemy_deck(remote_client_deck)
		_push_client_hand_sync()


@rpc("any_peer", "reliable")
func rpc_client_play_card(slot_idx: int, client_local_pos: Vector2) -> void:
	if not net_mgr.is_host():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	if slot_idx < 0 or slot_idx >= game_manager.enemy_hand.size():
		return
	var card_id := game_manager.enemy_hand[slot_idx]
	var card := CardData.get_card(card_id)
	if card.is_empty():
		return

	var p_left_down := (towers_by_key["p_left"] as Building).is_destroyed
	var p_right_down := (towers_by_key["p_right"] as Building).is_destroyed
	var is_spell: bool = card.get("is_spell", false)
	var valid := world_map.is_inside_arena(client_local_pos) if is_spell else world_map.is_valid_player_deploy(client_local_pos, p_right_down, p_left_down)
	if not valid or not game_manager.can_play_enemy_slot(slot_idx):
		_push_client_hand_sync()
		return

	var played := game_manager.play_enemy_slot(slot_idx)
	if played == "":
		return
	var canonical_pos := _mirror_pos(client_local_pos)
	var lvl := clampi(int(remote_client_levels.get(played, 1)), 1, ProfileManager.MAX_CARD_LEVEL)
	var mult := 1.0 + float(lvl - 1) * 0.15
	_execute_card("goblin", played, canonical_pos, mult)
	rpc_sync_client_hand.rpc_id(
		sender_id,
		game_manager.enemy_hand.duplicate(),
		game_manager.get_enemy_next_card(),
		game_manager.enemy_elixir
	)


@rpc("any_peer", "reliable")
func rpc_send_emote(text: String) -> void:
	if is_instance_valid(enemy_king):
		FloatingText.spawn_emote_bubble(entities_root, enemy_king.global_position, text, false)


@rpc("any_peer", "reliable")
func rpc_request_rematch() -> void:
	if not net_mgr.is_host():
		return
	_on_restart_requested()


@rpc("authority", "reliable")
func rpc_start_online_match(mode_int: int = 0, arena_id: int = 1) -> void:
	if net_mgr.is_client():
		_begin_match(true, mode_int as GameManager.MatchMode, arena_id)


@rpc("authority", "reliable")
func rpc_sync_client_hand(hand_arr: Array, next_c: String, elixir_val: float) -> void:
	if net_mgr.is_client():
		game_manager.apply_client_hand_sync(hand_arr, next_c, elixir_val)


@rpc("authority", "reliable")
func rpc_sync_match_state(m_time: float, ot: bool, host_crowns: int, client_crowns: int, client_elix: float) -> void:
	if not net_mgr.is_client():
		return
	game_manager.match_time = m_time
	game_manager.overtime = ot
	game_manager.player_crowns = client_crowns
	game_manager.enemy_crowns = host_crowns
	game_manager.player_elixir = client_elix
	game_manager.state_changed.emit()


@rpc("authority", "reliable")
func rpc_sync_towers(tower_states: Array) -> void:
	if not net_mgr.is_client():
		return
	var mirror_key := {
		"p_king": "e_king",
		"p_left": "e_right",
		"p_right": "e_left",
		"e_king": "p_king",
		"e_left": "p_right",
		"e_right": "p_left",
	}
	for item in tower_states:
		var host_k: String = item[0]
		var local_k: String = mirror_key.get(host_k, "")
		var b: Building = towers_by_key.get(local_k)
		if is_instance_valid(b):
			b.apply_proxy_state(int(item[1]), bool(item[2]), bool(item[3]))

	if is_instance_valid(towers_by_key.get("e_left")):
		deploy_controller.left_enemy_down = (towers_by_key["e_left"] as Building).is_destroyed
	if is_instance_valid(towers_by_key.get("e_right")):
		deploy_controller.right_enemy_down = (towers_by_key["e_right"] as Building).is_destroyed


@rpc("authority", "unreliable_ordered")
func rpc_sync_snapshot(units_arr: Array, projs_arr: Array, temp_bldgs_arr: Array = []) -> void:
	if not net_mgr.is_client() or game_manager.state != GameManager.State.PLAYING:
		return

	var seen_units: Dictionary = {}
	for udata in units_arr:
		var nid: int = int(udata[0])
		var utype: String = str(udata[1])
		var host_team: String = str(udata[2])
		var m_pos := _mirror_pos(udata[3] as Vector2)
		var uhp: int = int(udata[4])
		var m_anim := _mirror_anim(str(udata[5]))
		var m_flip := not bool(udata[6])
		seen_units[nid] = true

		var u: Unit = proxy_units.get(nid)
		if not is_instance_valid(u):
			var local_team := "player" if host_team == "goblin" else "goblin"
			var local_color := "Red"
			if local_team == "player":
				if utype in ["royal_archer", "champion_warrior"]:
					local_color = "Purple"
				elif utype == "giant_warrior":
					local_color = "Yellow"
				else:
					local_color = "Blue"
			u = Unit.new()
			u.setup(utype, local_team, local_color, m_pos, world_map, game_manager)
			u.net_id = nid
			u.is_client_proxy = true
			entities_root.add_child(u)
			proxy_units[nid] = u
		u.apply_proxy_state(m_pos, uhp, m_anim, m_flip)

	for old_id in proxy_units.keys():
		if not seen_units.has(old_id):
			var old_u: Unit = proxy_units[old_id]
			if is_instance_valid(old_u):
				old_u.queue_free()
			proxy_units.erase(old_id)

	var seen_projs: Dictionary = {}
	for pdata in projs_arr:
		var pid: int = int(pdata[0])
		var pkind := int(pdata[1]) as Projectile.Kind
		var pteam: String = str(pdata[2])
		var m_pos := _mirror_pos(pdata[3] as Vector2)
		var m_rot := float(pdata[4]) + PI
		seen_projs[pid] = true

		var p: Projectile = proxy_projs.get(pid)
		if not is_instance_valid(p):
			var local_team := "player" if pteam == "goblin" else "goblin"
			p = Projectile.new()
			p.setup(pkind, local_team, m_pos, m_pos, 0, null)
			p.net_id = pid
			p.is_client_proxy = true
			p.proxy_target_pos = m_pos
			p.proxy_rot = m_rot
			entities_root.add_child(p)
			proxy_projs[pid] = p
		p.apply_proxy_state(m_pos, m_rot)

	for old_pid in proxy_projs.keys():
		if not seen_projs.has(old_pid):
			var old_p: Projectile = proxy_projs[old_pid]
			if is_instance_valid(old_p):
				old_p.queue_free()
			proxy_projs.erase(old_pid)

	var seen_tb: Dictionary = {}
	for tbdata in temp_bldgs_arr:
		var bid: int = int(tbdata[0])
		var btype: String = str(tbdata[1])
		var bteam: String = str(tbdata[2])
		var m_pos := _mirror_pos(tbdata[3] as Vector2)
		var bhp: int = int(tbdata[4])
		var bmax: int = int(tbdata[5])
		var bdest: bool = bool(tbdata[6])
		seen_tb[bid] = true

		var b: Building = proxy_temp_bldgs.get(bid)
		if not is_instance_valid(b):
			var local_team := "player" if bteam == "goblin" else "goblin"
			b = Building.new()
			b.setup(btype, local_team, m_pos, "center")
			b.max_hp = bmax
			b.hp = bhp
			b.net_id = bid
			b.is_client_proxy = true
			entities_root.add_child(b)
			proxy_temp_bldgs[bid] = b
		b.apply_proxy_state(bhp, bdest, false)

	for old_bid in proxy_temp_bldgs.keys():
		if not seen_tb.has(old_bid):
			var old_b: Building = proxy_temp_bldgs[old_bid]
			if is_instance_valid(old_b):
				old_b.queue_free()
			proxy_temp_bldgs.erase(old_bid)


@rpc("authority", "reliable")
func rpc_spawn_fx(fx_type: String, canonical_pos: Vector2, radius: float) -> void:
	if not net_mgr.is_client():
		return
	var m_pos := _mirror_pos(canonical_pos)
	if fx_type.begins_with("zone_"):
		var parts := fx_type.split(":")
		var z_kind := parts[0].replace("zone_", "")
		var host_team := parts[1] if parts.size() > 1 else "player"
		var local_team := "player" if host_team == "goblin" else "goblin"
		var dur := 5.5 if z_kind == "rage" else (4.5 if z_kind == "heal" else 3.5)
		_spawn_spell_zone(z_kind, local_team, m_pos, radius, dur, true)
		sound_mgr.play("spell")
		return

	match fx_type:
		"explosion":
			Projectile.spawn_explosion(entities_root, m_pos, 0, "none", radius)
			sound_mgr.play("explosion")
			add_camera_shake(4.5)
		"arrow_rain":
			Projectile.spawn_arrow_rain(entities_root, m_pos, 0, 0, "none", radius)
			sound_mgr.play("spell")
		"dead":
			var dead_fx := AnimatedSprite2D.new()
			dead_fx.sprite_frames = SpriteHelper.make_dead_frames()
			dead_fx.global_position = m_pos + Vector2(0, -14)
			dead_fx.scale = Vector2(0.8, 0.8)
			dead_fx.play("die")
			dead_fx.animation_finished.connect(dead_fx.queue_free)
			entities_root.add_child(dead_fx)


@rpc("authority", "reliable")
func rpc_match_ended(host_result: String, host_crowns: int, client_crowns: int, kills: int) -> void:
	if not net_mgr.is_client():
		return
	var client_result := "draw"
	if host_result == "victory":
		client_result = "defeat"
	elif host_result == "defeat":
		client_result = "victory"
	game_manager.player_crowns = client_crowns
	game_manager.enemy_crowns = host_crowns
	game_manager.enemies_killed = kills
	game_manager.end_match(client_result)
