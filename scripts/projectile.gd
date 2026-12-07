class_name Projectile
extends Node2D
## Handles Arrows, arcing Dynamite/Fireball, Explosions, and Arrow Rain spells.

signal exploded(pos: Vector2, radius: float)

enum Kind { ARROW, DYNAMITE }

var kind: Kind = Kind.ARROW
var source_team: String = "player"
var net_id: int = 0
var is_client_proxy: bool = false
var proxy_target_pos: Vector2 = Vector2.ZERO
var proxy_rot: float = 0.0
var start_pos: Vector2
var target_pos: Vector2
var target_node: Node2D = null
var duration: float = 0.42
var elapsed: float = 0.0
var damage: int = 24
var tower_damage: int = 24
var splash_radius: float = 85.0
var arc_height: float = 48.0

var sprite: Node2D


func setup(
	p_kind: Kind,
	p_team: String,
	p_from: Vector2,
	p_to: Vector2,
	p_damage: int,
	p_target_node: Node2D = null,
	p_splash_radius: float = 85.0,
	p_tower_damage: int = -1
) -> void:
	kind = p_kind
	source_team = p_team
	start_pos = p_from
	target_pos = p_to
	target_node = p_target_node
	damage = p_damage
	tower_damage = p_damage if p_tower_damage < 0 else p_tower_damage
	splash_radius = p_splash_radius
	global_position = p_from

	var dist := p_from.distance_to(p_to)
	if kind == Kind.ARROW:
		duration = clampf(dist / 540.0, 0.14, 0.72)
		arc_height = clampf(dist * 0.10, 12.0, 40.0)
	else:
		duration = clampf(dist / 360.0, 0.35, 0.85)
		arc_height = clampf(dist * 0.32, 48.0, 120.0)


func _ready() -> void:
	z_index = 45
	if kind == Kind.ARROW:
		var spr := Sprite2D.new()
		var tex: Texture2D = load("res://assets/tiny_swords/Factions/Knights/Troops/Archer/Arrow/Arrow.png")
		spr.texture = SpriteHelper.single_frame(tex, Vector2i(64, 64), 0, 0)
		sprite = spr
		add_child(spr)
	else:
		var anim := AnimatedSprite2D.new()
		anim.sprite_frames = SpriteHelper.make_dynamite_frames()
		anim.play("spin")
		sprite = anim
		add_child(anim)


func _process(delta: float) -> void:
	if is_client_proxy:
		global_position = global_position.lerp(proxy_target_pos, clampf(delta * 20.0, 0.0, 1.0))
		if kind == Kind.ARROW and sprite:
			sprite.rotation = proxy_rot
		return

	if is_instance_valid(target_node) and not target_node.get("is_dead") and not target_node.get("is_destroyed"):
		target_pos = target_node.global_position

	elapsed += delta
	var t := clampf(elapsed / duration, 0.0, 1.0)
	var linear_pos := start_pos.lerp(target_pos, t)
	var arc_offset := sin(t * PI) * arc_height
	var next_pos := linear_pos + Vector2(0.0, -arc_offset)

	if kind == Kind.ARROW and sprite:
		var dir := next_pos - global_position
		if dir.length_squared() > 0.01:
			sprite.rotation = dir.angle()

	global_position = next_pos

	if t >= 1.0:
		_on_impact()


func apply_proxy_state(pos: Vector2, rot: float) -> void:
	proxy_target_pos = pos
	proxy_rot = rot
	if global_position.distance_to(pos) > 180.0:
		global_position = pos


func _on_impact() -> void:
	if kind == Kind.ARROW:
		if is_instance_valid(target_node) and target_node.has_method("take_damage"):
			target_node.take_damage(damage)
	else:
		var victim_team := "player" if source_team == "goblin" else "goblin"
		spawn_explosion(get_parent(), target_pos, damage, victim_team, splash_radius, tower_damage)
		exploded.emit(target_pos, splash_radius)
	queue_free()


static func spawn_explosion(
	parent: Node,
	pos: Vector2,
	aoe_damage: int,
	victim_team: String,
	radius: float,
	bldg_damage: int = -1
) -> void:
	if parent == null:
		return
	var fx := AnimatedSprite2D.new()
	fx.sprite_frames = SpriteHelper.make_explosion_frames()
	fx.global_position = pos
	fx.z_index = 65
	if radius >= 105.0:
		fx.scale = Vector2(1.3, 1.3)
	fx.play("explode")
	fx.animation_finished.connect(fx.queue_free)
	parent.add_child(fx)

	if victim_team == "none" or aoe_damage <= 0:
		return

	var tower_dmg := aoe_damage if bldg_damage < 0 else bldg_damage
	var unit_group := "player_units" if victim_team == "player" else "goblin_units"
	var bldg_group := "player_buildings" if victim_team == "player" else "goblin_buildings"
	for node in parent.get_tree().get_nodes_in_group(unit_group):
		var u := node as Unit
		if is_instance_valid(u) and not u.is_dead and u.global_position.distance_to(pos) <= radius:
			u.take_damage(aoe_damage)
	for node in parent.get_tree().get_nodes_in_group(bldg_group):
		var b := node as Building
		if is_instance_valid(b) and not b.is_destroyed and b.global_position.distance_to(pos) <= radius + b.hit_radius * 0.5:
			b.take_damage(tower_dmg)


static func spawn_arrow_rain(
	parent: Node,
	center: Vector2,
	troop_dmg: int,
	tower_dmg: int,
	victim_team: String,
	radius: float
) -> void:
	if parent == null:
		return

	# Visual falling arrows
	var tex: Texture2D = load("res://assets/tiny_swords/Factions/Knights/Troops/Archer/Arrow/Arrow.png")
	var frame := SpriteHelper.single_frame(tex, Vector2i(64, 64), 0, 0)
	for i in range(14):
		var angle := randf() * TAU
		var r := randf() * (radius * 0.85)
		var drop_pos := center + Vector2(cos(angle), sin(angle)) * r
		var spr := Sprite2D.new()
		spr.texture = frame
		spr.global_position = drop_pos + Vector2(-90, -240)
		spr.rotation = deg_to_rad(68.0)
		spr.z_index = 70
		parent.add_child(spr)
		var tw := spr.create_tween()
		tw.tween_interval(randf_range(0.0, 0.16))
		tw.tween_property(spr, "global_position", drop_pos, 0.22)
		tw.tween_property(spr, "modulate:a", 0.0, 0.25)
		tw.tween_callback(spr.queue_free)

	# Apply AoE damage cleanly
	var unit_group := "player_units" if victim_team == "player" else "goblin_units"
	var bldg_group := "player_buildings" if victim_team == "player" else "goblin_buildings"
	for node in parent.get_tree().get_nodes_in_group(unit_group):
		var u := node as Unit
		if is_instance_valid(u) and not u.is_dead and u.global_position.distance_to(center) <= radius:
			u.take_damage(troop_dmg)
	for node in parent.get_tree().get_nodes_in_group(bldg_group):
		var b := node as Building
		if is_instance_valid(b) and not b.is_destroyed and b.global_position.distance_to(center) <= radius + b.hit_radius * 0.45:
			b.take_damage(tower_dmg)
