class_name Unit
extends Node2D
## Clash Royale lane unit supporting Blue Knights and Red Goblins/Warriors.

signal died(unit: Unit)

const STATS := {
	"warrior": {"hp": 290, "dmg": 42, "speed": 105.0, "range": 48.0, "cd": 0.85, "aggro": 220.0, "scale": 0.85},
	"giant_warrior": {"hp": 650, "dmg": 62, "speed": 76.0, "range": 52.0, "cd": 1.15, "aggro": 180.0, "scale": 1.12},
	"champion_warrior": {"hp": 780, "dmg": 78, "speed": 112.0, "range": 54.0, "cd": 0.85, "aggro": 240.0, "scale": 1.15},
	"archer": {"hp": 125, "dmg": 26, "speed": 108.0, "range": 225.0, "cd": 1.00, "aggro": 250.0, "scale": 0.82},
	"royal_archer": {"hp": 195, "dmg": 52, "speed": 112.0, "range": 275.0, "cd": 0.90, "aggro": 300.0, "scale": 0.90},
	"pawn": {"hp": 95, "dmg": 18, "speed": 122.0, "range": 44.0, "cd": 0.80, "aggro": 210.0, "scale": 0.78},
	"torch": {"hp": 140, "dmg": 24, "speed": 115.0, "range": 46.0, "cd": 0.88, "aggro": 220.0, "scale": 0.82},
	"tnt": {"hp": 120, "dmg": 34, "speed": 96.0, "range": 210.0, "cd": 1.70, "aggro": 240.0, "scale": 0.82},
	"barrel": {"hp": 110, "dmg": 145, "speed": 148.0, "range": 50.0, "cd": 0.45, "aggro": 260.0, "scale": 0.85},
}

var unit_type: String = "warrior"
var team: String = "player" # player | goblin
var color_name: String = "Blue"
var net_id: int = 0
var is_client_proxy: bool = false
var proxy_target_pos: Vector2 = Vector2.ZERO

var max_hp: int = 290
var hp: int = 290
var damage: int = 42
var move_speed: float = 105.0
var attack_range: float = 48.0
var attack_cooldown: float = 0.85
var aggro_range: float = 220.0

var is_dead: bool = false
var attack_target: Node2D = null
var attack_timer: float = 0.0
var is_attack_animating: bool = false
var barrel_fusing: bool = false
var barrel_fuse_timer: float = 0.38
var rage_timer: float = 0.0
var freeze_timer: float = 0.0

var world_map: WorldMap
var game_manager: GameManager
var sound_mgr: SoundManager

var anim_sprite: AnimatedSprite2D
var hp_bg: ColorRect
var hp_fill: ColorRect


func setup(
	p_type: String,
	p_team: String,
	p_color: String,
	p_pos: Vector2,
	p_map: WorldMap,
	p_gm: GameManager,
	p_level_mult: float = 1.0,
	p_sfx: SoundManager = null
) -> void:
	unit_type = p_type
	team = p_team
	color_name = p_color
	global_position = p_pos
	proxy_target_pos = p_pos
	world_map = p_map
	game_manager = p_gm
	sound_mgr = p_sfx

	var st: Dictionary = STATS[unit_type]
	max_hp = int(round(float(st["hp"]) * p_level_mult))
	hp = max_hp
	damage = int(round(float(st["dmg"]) * p_level_mult))
	move_speed = st["speed"]
	attack_range = st["range"]
	attack_cooldown = st["cd"]
	aggro_range = st["aggro"]


func _ready() -> void:
	if team == "player":
		add_to_group("player_units")
	else:
		add_to_group("goblin_units")

	var s: float = STATS[unit_type]["scale"]
	anim_sprite = AnimatedSprite2D.new()
	anim_sprite.sprite_frames = _build_frames()
	anim_sprite.offset = Vector2(0, -24) if unit_type == "barrel" else Vector2(0, -28)
	anim_sprite.scale = Vector2(s, s)
	anim_sprite.play("idle")
	anim_sprite.animation_finished.connect(_on_anim_finished)
	add_child(anim_sprite)

	hp_bg = ColorRect.new()
	hp_bg.color = Color(0.08, 0.08, 0.1, 0.85)
	hp_bg.size = Vector2(40, 6)
	hp_bg.position = Vector2(-20, -56 * s)
	hp_bg.visible = false
	add_child(hp_bg)

	hp_fill = ColorRect.new()
	hp_fill.color = Color(0.24, 0.74, 1.0) if team == "player" else Color(0.95, 0.3, 0.25)
	hp_fill.size = Vector2(38, 4)
	hp_fill.position = Vector2(1, 1)
	hp_bg.add_child(hp_fill)


func _build_frames() -> SpriteFrames:
	match unit_type:
		"warrior", "giant_warrior", "champion_warrior":
			return SpriteHelper.make_warrior_frames(color_name)
		"archer", "royal_archer":
			return SpriteHelper.make_archer_frames(color_name)
		"pawn":
			return SpriteHelper.make_pawn_frames(color_name)
		"torch":
			return SpriteHelper.make_torch_goblin_frames(color_name)
		"tnt":
			return SpriteHelper.make_tnt_goblin_frames(color_name)
		"barrel":
			return SpriteHelper.make_barrel_goblin_frames(color_name)
	return SpriteHelper.make_warrior_frames("Blue")


func _process(delta: float) -> void:
	if is_client_proxy:
		z_index = int(global_position.y * 0.01)
		global_position = global_position.lerp(proxy_target_pos, clampf(delta * 16.0, 0.0, 1.0))
		return

	if is_dead or (game_manager and game_manager.state != GameManager.State.PLAYING):
		return

	z_index = int(global_position.y * 0.01)
	rage_timer = maxf(0.0, rage_timer - delta)
	freeze_timer = maxf(0.0, freeze_timer - delta)

	if freeze_timer > 0.0:
		anim_sprite.modulate = Color(0.55, 0.9, 1.35)
		anim_sprite.pause()
		return
	elif rage_timer > 0.0:
		anim_sprite.modulate = Color(1.25, 0.72, 1.35)
		if not anim_sprite.is_playing():
			anim_sprite.play()
	else:
		if anim_sprite.modulate != Color.WHITE and anim_sprite.modulate.g > 0.7:
			anim_sprite.modulate = Color.WHITE
		if not anim_sprite.is_playing() and not is_attack_animating:
			anim_sprite.play()

	var speed_mult := 1.4 if rage_timer > 0.0 else 1.0
	attack_timer = maxf(0.0, attack_timer - delta * speed_mult)

	if barrel_fusing:
		barrel_fuse_timer -= delta
		anim_sprite.modulate = Color(1.8, 0.55, 0.45) if int(barrel_fuse_timer * 18.0) % 2 == 0 else Color.WHITE
		if barrel_fuse_timer <= 0.0:
			_detonate_barrel()
		return

	# Validate current target
	if is_instance_valid(attack_target):
		if attack_target.get("is_dead") or attack_target.get("is_destroyed"):
			attack_target = null
	else:
		attack_target = null

	# Always re-check nearby enemy troops (so Giant Knight or Torch stops to fight blockers!)
	if unit_type != "barrel":
		var nearby_troop := _find_nearest_enemy_unit()
		if nearby_troop and (attack_target == null or attack_target is Building):
			attack_target = nearby_troop

	if attack_target == null:
		attack_target = _find_lane_tower_target()

	if is_instance_valid(attack_target):
		var target_radius := float(attack_target.get("hit_radius")) if "hit_radius" in attack_target else 14.0
		var dist := global_position.distance_to(attack_target.global_position) - target_radius
		if dist <= attack_range:
			if unit_type == "barrel":
				barrel_fusing = true
				anim_sprite.play("fuse")
				return
			_perform_attack(attack_target)
		elif not is_attack_animating:
			_move_toward(attack_target.global_position, delta)
	elif not is_attack_animating:
		if anim_sprite.animation != "idle":
			anim_sprite.play("idle")


func _move_toward(dest: Vector2, delta: float) -> void:
	var waypoint := dest
	if world_map:
		waypoint = world_map.get_next_waypoint(global_position, dest)

	var dir := waypoint - global_position
	if dir.length_squared() < 1.0:
		return
	var desired_dir := dir.normalized()

	var sep := Vector2.ZERO
	var grp := "player_units" if team == "player" else "goblin_units"
	for node in get_tree().get_nodes_in_group(grp):
		var other := node as Unit
		if other == self or not is_instance_valid(other) or other.is_dead:
			continue
		var diff: Vector2 = global_position - other.global_position
		var d2: float = diff.length_squared()
		if d2 > 0.01 and d2 < 784.0:
			sep += diff.normalized() * (1.0 - sqrt(d2) / 28.0)

	var speed_mult := 1.4 if rage_timer > 0.0 else 1.0
	var vel := (desired_dir + sep * 0.6).normalized() * (move_speed * speed_mult)
	var next_pos := global_position + vel * delta
	if world_map:
		next_pos = world_map.clamp_to_walkable(global_position, next_pos)
	global_position = next_pos

	if absf(vel.x) > 4.0:
		anim_sprite.flip_h = vel.x < 0.0

	if anim_sprite.animation != "run":
		anim_sprite.play("run")


func _perform_attack(target: Node2D) -> void:
	var dir := target.global_position - global_position
	anim_sprite.flip_h = dir.x < 0.0

	if attack_timer > 0.0:
		if not is_attack_animating and anim_sprite.animation != "idle":
			anim_sprite.play("idle")
		return

	attack_timer = attack_cooldown
	is_attack_animating = true

	var anim_name := "attack_side"
	if absf(dir.y) > absf(dir.x) * 1.15 and anim_sprite.sprite_frames.has_animation("attack_down"):
		anim_name = "attack_down" if dir.y > 0.0 else "attack_up"
	if anim_sprite.sprite_frames.has_animation(anim_name):
		anim_sprite.play(anim_name)
	else:
		is_attack_animating = false

	if unit_type in ["archer", "royal_archer"]:
		var proj := Projectile.new()
		proj.setup(Projectile.Kind.ARROW, team, global_position + Vector2(0, -22), target.global_position, damage, target)
		get_parent().add_child(proj)
		if sound_mgr:
			sound_mgr.play("arrow", -6.0)
	elif unit_type == "tnt":
		var proj := Projectile.new()
		proj.setup(Projectile.Kind.DYNAMITE, team, global_position + Vector2(0, -24), target.global_position, damage, null, 72.0)
		get_parent().add_child(proj)
		if sound_mgr:
			sound_mgr.play("arrow", -4.0)
	else:
		if target.has_method("take_damage"):
			target.take_damage(damage)
		if sound_mgr:
			sound_mgr.play("sword", -6.0)


func _on_anim_finished() -> void:
	is_attack_animating = false


func _detonate_barrel() -> void:
	is_dead = true
	var victim := "goblin" if team == "player" else "player"
	Projectile.spawn_explosion(get_parent(), global_position, damage, victim, 95.0, int(damage * 0.85))
	died.emit(self)
	queue_free()


func _find_nearest_enemy_unit() -> Node2D:
	var enemy_group := "goblin_units" if team == "player" else "player_units"
	var best: Node2D = null
	var best_dist := aggro_range
	for node in get_tree().get_nodes_in_group(enemy_group):
		var u := node as Unit
		if is_instance_valid(u) and not u.is_dead:
			var d: float = global_position.distance_to(u.global_position)
			if d < best_dist:
				best_dist = d
				best = u
	return best


func _find_lane_tower_target() -> Node2D:
	var bldg_group := "goblin_buildings" if team == "player" else "player_buildings"
	var arena_mid_x := world_map.get_arena_center().x if world_map else 416.0
	var on_left := global_position.x < arena_mid_x

	var lane_princess: Building = null
	var king_tower: Building = null
	var fallback_princess: Building = null

	for node in get_tree().get_nodes_in_group(bldg_group):
		var b := node as Building
		if not is_instance_valid(b) or b.is_destroyed:
			continue
		if b.is_king:
			king_tower = b
		elif (on_left and b.lane == "left") or (not on_left and b.lane == "right"):
			lane_princess = b
		else:
			fallback_princess = b

	if lane_princess:
		return lane_princess
	if king_tower:
		return king_tower
	return fallback_princess


func apply_rage(dur: float) -> void:
	rage_timer = maxf(rage_timer, dur)


func apply_freeze(dur: float) -> void:
	freeze_timer = maxf(freeze_timer, dur)


func heal_unit(amount: int) -> void:
	if is_dead or hp >= max_hp:
		return
	var gained := mini(amount, max_hp - hp)
	hp += gained
	hp_bg.visible = hp < max_hp
	hp_fill.size.x = 38.0 * (float(hp) / float(maxi(1, max_hp)))
	FloatingText.spawn_number(get_parent(), global_position, gained, true)


func apply_proxy_state(pos: Vector2, new_hp: int, anim_name: String, flip: bool) -> void:
	proxy_target_pos = pos
	if global_position.distance_to(pos) > 160.0:
		global_position = pos
	if new_hp < hp:
		FloatingText.spawn_number(get_parent(), global_position, hp - new_hp, false)
	elif new_hp > hp:
		FloatingText.spawn_number(get_parent(), global_position, new_hp - hp, true)
	hp = new_hp
	hp_bg.visible = hp < max_hp
	hp_fill.size.x = 38.0 * (float(hp) / float(maxi(1, max_hp)))
	if anim_sprite:
		anim_sprite.flip_h = flip
		if anim_name != "" and anim_sprite.sprite_frames.has_animation(anim_name) and anim_sprite.animation != anim_name:
			anim_sprite.play(anim_name)


func take_damage(amount: int) -> void:
	if is_dead:
		return
	hp = maxi(0, hp - amount)
	hp_bg.visible = hp < max_hp
	hp_fill.size.x = 38.0 * (float(hp) / float(maxi(1, max_hp)))
	FloatingText.spawn_number(get_parent(), global_position, amount, false)

	anim_sprite.modulate = Color(1.7, 0.55, 0.55)
	var tw := create_tween()
	tw.tween_property(anim_sprite, "modulate", Color.WHITE, 0.12)

	if hp <= 0:
		_die()


func _die() -> void:
	is_dead = true
	if team == "goblin" and game_manager:
		game_manager.enemies_killed += 1

	var dead_fx := AnimatedSprite2D.new()
	dead_fx.sprite_frames = SpriteHelper.make_dead_frames()
	dead_fx.global_position = global_position + Vector2(0, -14)
	dead_fx.z_index = z_index - 1
	dead_fx.scale = Vector2(0.8, 0.8)
	dead_fx.play("die")
	dead_fx.animation_finished.connect(dead_fx.queue_free)
	if get_parent():
		get_parent().add_child(dead_fx)

	died.emit(self)
	queue_free()
