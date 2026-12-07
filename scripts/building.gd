class_name Building
extends Node2D
## Clash Royale King and Princess/Lane Towers for Player (Blue) and Enemy (Red).

signal destroyed(building: Building)
signal spawn_unit_requested(unit_type: String, team: String, pos: Vector2)

var building_type: String = "player_princess" # player_king, player_princess, enemy_king, enemy_princess, deploy_tower, deploy_barracks
var team: String = "player" # player | goblin
var lane: String = "center" # left | right | center
var is_king: bool = false
var is_awake: bool = true
var is_client_proxy: bool = false
var is_temporary: bool = false
var net_id: int = 0
var lifetime: float = 36.0
var spawn_timer: float = 4.0
var freeze_timer: float = 0.0

var max_hp: int = 1200
var hp: int = 1200
var is_destroyed: bool = false
var hit_radius: float = 48.0

var attack_range: float = 340.0
var attack_damage: int = 34
var attack_cooldown: float = 0.9
var attack_timer: float = 0.0

var sprite_node: Node2D
var fire_fx: AnimatedSprite2D
var hp_bg: ColorRect
var hp_fill: ColorRect
var hp_label: Label


func setup(p_type: String, p_team: String, p_pos: Vector2, p_lane: String = "center", p_level_mult: float = 1.0) -> void:
	building_type = p_type
	team = p_team
	lane = p_lane
	global_position = p_pos

	match building_type:
		"player_king", "enemy_king":
			is_king = true
			is_awake = false
			max_hp = 2400
			hit_radius = 66.0
			attack_range = 340.0
			attack_damage = 42
			attack_cooldown = 0.95
		"player_princess", "enemy_princess":
			is_king = false
			is_awake = true
			max_hp = 1200
			hit_radius = 46.0
			attack_range = 325.0
			attack_damage = 34
			attack_cooldown = 0.85
		"deploy_tower":
			is_king = false
			is_awake = true
			is_temporary = true
			lifetime = 35.0
			max_hp = int(round(680.0 * p_level_mult))
			hit_radius = 40.0
			attack_range = 310.0
			attack_damage = int(round(32.0 * p_level_mult))
			attack_cooldown = 0.78
		"deploy_barracks":
			is_king = false
			is_awake = false
			is_temporary = true
			lifetime = 38.0
			spawn_timer = 2.5
			max_hp = int(round(760.0 * p_level_mult))
			hit_radius = 42.0
	hp = max_hp


func _ready() -> void:
	z_index = int(global_position.y * 0.01)
	if team == "player":
		add_to_group("player_buildings")
	else:
		add_to_group("goblin_buildings")

	_create_visuals()
	_create_hp_bar()


func _create_visuals() -> void:
	match building_type:
		"player_king":
			var spr := Sprite2D.new()
			spr.texture = load("res://assets/tiny_swords/Factions/Knights/Buildings/Castle/Castle_Blue.png")
			spr.offset = Vector2(0, -40)
			spr.scale = Vector2(0.85, 0.85)
			sprite_node = spr
			add_child(spr)
		"enemy_king":
			var spr := Sprite2D.new()
			spr.texture = load("res://assets/tiny_swords/Factions/Knights/Buildings/Castle/Castle_Red.png")
			spr.offset = Vector2(0, -40)
			spr.scale = Vector2(0.85, 0.85)
			sprite_node = spr
			add_child(spr)
		"player_princess":
			var spr := Sprite2D.new()
			spr.texture = load("res://assets/tiny_swords/Factions/Knights/Buildings/Tower/Tower_Blue.png")
			spr.offset = Vector2(0, -56)
			spr.scale = Vector2(0.9, 0.9)
			sprite_node = spr
			add_child(spr)
		"enemy_princess":
			var anim := AnimatedSprite2D.new()
			anim.sprite_frames = SpriteHelper.make_wood_tower_frames("Red")
			anim.offset = Vector2(0, -38)
			anim.scale = Vector2(0.85, 0.85)
			anim.play("idle")
			sprite_node = anim
			add_child(anim)
		"deploy_tower":
			if team == "player":
				var spr := Sprite2D.new()
				spr.texture = load("res://assets/tiny_swords/Factions/Knights/Buildings/Tower/Tower_Blue.png")
				spr.offset = Vector2(0, -52)
				spr.scale = Vector2(0.76, 0.76)
				sprite_node = spr
				add_child(spr)
			else:
				var anim := AnimatedSprite2D.new()
				anim.sprite_frames = SpriteHelper.make_wood_tower_frames("Red")
				anim.offset = Vector2(0, -36)
				anim.scale = Vector2(0.75, 0.75)
				anim.play("idle")
				sprite_node = anim
				add_child(anim)
		"deploy_barracks":
			var spr := Sprite2D.new()
			var path := "res://assets/tiny_swords/Factions/Knights/Buildings/House/House_Blue.png" if team == "player" else "res://assets/tiny_swords/Factions/Goblins/Buildings/Wood_House/Goblin_House.png"
			spr.texture = load(path)
			spr.offset = Vector2(0, -34)
			spr.scale = Vector2(0.82, 0.82)
			sprite_node = spr
			add_child(spr)

	fire_fx = AnimatedSprite2D.new()
	fire_fx.sprite_frames = SpriteHelper.make_fire_frames()
	fire_fx.position = Vector2(0, -30)
	fire_fx.visible = false
	fire_fx.z_index = 2
	add_child(fire_fx)


func _create_hp_bar() -> void:
	var bar_w := 98.0 if is_king else 76.0
	var bar_y := -112.0 if is_king else -102.0
	hp_bg = ColorRect.new()
	hp_bg.color = Color(0.08, 0.08, 0.1, 0.88)
	hp_bg.size = Vector2(bar_w, 10)
	hp_bg.position = Vector2(-bar_w * 0.5, bar_y)
	hp_bg.z_index = 25
	add_child(hp_bg)

	hp_fill = ColorRect.new()
	hp_fill.color = Color(0.24, 0.72, 1.0) if team == "player" else Color(0.96, 0.3, 0.25)
	hp_fill.size = Vector2(bar_w - 2, 8)
	hp_fill.position = Vector2(1, 1)
	hp_bg.add_child(hp_fill)

	hp_label = Label.new()
	hp_label.position = Vector2(-bar_w * 0.5, bar_y - 16)
	hp_label.size = Vector2(bar_w, 16)
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_label.add_theme_font_size_override("font_size", 12)
	hp_label.add_theme_color_override("font_outline_color", Color.BLACK)
	hp_label.add_theme_constant_override("outline_size", 3)
	hp_label.z_index = 26
	add_child(hp_label)

	_update_hp_bar()


func wake_king() -> void:
	if is_king and not is_awake:
		is_awake = true


func apply_freeze(dur: float) -> void:
	freeze_timer = maxf(freeze_timer, dur)


func _process(delta: float) -> void:
	if is_client_proxy or is_destroyed:
		return

	freeze_timer = maxf(0.0, freeze_timer - delta)
	if freeze_timer > 0.0:
		if sprite_node:
			sprite_node.modulate = Color(0.55, 0.9, 1.35)
		return
	elif sprite_node and sprite_node.modulate != Color.WHITE and sprite_node.modulate.g > 0.7:
		sprite_node.modulate = Color.WHITE

	if is_temporary:
		lifetime -= delta
		if lifetime <= 0.0:
			_destroy()
			return
		if building_type == "deploy_barracks":
			spawn_timer -= delta
			if spawn_timer <= 0.0:
				spawn_timer = 7.2
				var spawn_off := Vector2(0, -48) if team == "player" else Vector2(0, 48)
				spawn_unit_requested.emit("warrior", team, global_position + spawn_off)

	if not is_awake:
		return

	attack_timer = maxf(0.0, attack_timer - delta)
	if attack_timer <= 0.0:
		var target := _find_nearest_enemy_unit()
		if target:
			attack_timer = attack_cooldown
			_fire_tower_shot(target)


func _find_nearest_enemy_unit() -> Node2D:
	var group_name := "goblin_units" if team == "player" else "player_units"
	var best: Node2D = null
	var best_dist := attack_range
	for node in get_tree().get_nodes_in_group(group_name):
		var u := node as Unit
		if is_instance_valid(u) and not u.is_dead:
			var d: float = global_position.distance_to(u.global_position)
			if d <= best_dist:
				best_dist = d
				best = u
	return best


func _fire_tower_shot(target: Node2D) -> void:
	var proj := Projectile.new()
	var origin := global_position + Vector2(0, -72)
	proj.setup(Projectile.Kind.ARROW, team, origin, target.global_position, attack_damage, target)
	get_parent().add_child(proj)


func apply_proxy_state(new_hp: int, destroyed_flag: bool, awake_flag: bool) -> void:
	is_awake = awake_flag
	if new_hp < hp and sprite_node:
		sprite_node.modulate = Color(1.6, 0.65, 0.65)
		var tw := create_tween()
		tw.tween_property(sprite_node, "modulate", Color.WHITE, 0.14)
	hp = new_hp
	_update_hp_bar()
	if hp <= int(max_hp * 0.45) and hp > 0 and not fire_fx.visible:
		fire_fx.visible = true
		fire_fx.play("burn")
	if destroyed_flag and not is_destroyed:
		_destroy()


func take_damage(amount: int) -> void:
	if is_destroyed:
		return
	if is_king and not is_awake:
		is_awake = true

	hp = maxi(0, hp - amount)
	_update_hp_bar()
	FloatingText.spawn_number(get_parent(), global_position + Vector2(0, -24), amount, false)

	if sprite_node:
		sprite_node.modulate = Color(1.6, 0.65, 0.65)
		var tw := create_tween()
		tw.tween_property(sprite_node, "modulate", Color.WHITE, 0.14)

	if hp <= int(max_hp * 0.45) and hp > 0 and not fire_fx.visible:
		fire_fx.visible = true
		fire_fx.play("burn")

	if hp <= 0:
		_destroy()


func _update_hp_bar() -> void:
	if not hp_fill or not hp_bg:
		return
	var ratio := float(hp) / float(maxi(1, max_hp))
	hp_fill.size.x = (hp_bg.size.x - 2.0) * ratio
	if hp_label:
		hp_label.text = str(hp)


func _destroy() -> void:
	is_destroyed = true
	remove_from_group("player_buildings")
	remove_from_group("goblin_buildings")
	fire_fx.visible = false
	fire_fx.stop()
	hp_bg.visible = false
	if hp_label:
		hp_label.visible = false

	Projectile.spawn_explosion(get_parent(), global_position + Vector2(0, -24), 0, "none", 110.0)

	match building_type:
		"player_king", "enemy_king":
			(sprite_node as Sprite2D).texture = load("res://assets/tiny_swords/Factions/Knights/Buildings/Castle/Castle_Destroyed.png")
		"player_princess", "deploy_tower":
			if sprite_node is Sprite2D:
				(sprite_node as Sprite2D).texture = load("res://assets/tiny_swords/Factions/Knights/Buildings/Tower/Tower_Destroyed.png")
			else:
				var spr := Sprite2D.new()
				spr.texture = load("res://assets/tiny_swords/Factions/Goblins/Buildings/Wood_Tower/Wood_Tower_Destroyed.png")
				spr.offset = Vector2(0, -36)
				spr.scale = Vector2(0.75, 0.75)
				sprite_node.queue_free()
				sprite_node = spr
				add_child(spr)
		"deploy_barracks":
			var p := "res://assets/tiny_swords/Factions/Knights/Buildings/House/House_Destroyed.png" if team == "player" else "res://assets/tiny_swords/Factions/Goblins/Buildings/Wood_House/Goblin_House_Destroyed.png"
			(sprite_node as Sprite2D).texture = load(p)
		"enemy_princess":
			var spr := Sprite2D.new()
			spr.texture = load("res://assets/tiny_swords/Factions/Goblins/Buildings/Wood_Tower/Wood_Tower_Destroyed.png")
			spr.offset = Vector2(0, -38)
			spr.scale = Vector2(0.85, 0.85)
			sprite_node.queue_free()
			sprite_node = spr
			add_child(spr)

	destroyed.emit(self)
	if is_temporary and not is_client_proxy:
		var tw := create_tween()
		tw.tween_interval(1.4)
		tw.tween_callback(queue_free)
