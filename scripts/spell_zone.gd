class_name SpellZone
extends Node2D
## Persistent AoE spell field for Rage, Heal, and Freeze spells.

var kind: String = "rage" # rage | heal | freeze
var source_team: String = "player"
var radius: float = 135.0
var duration: float = 5.0
var elapsed: float = 0.0
var heal_tick: float = 0.0
var is_client_proxy: bool = false


func setup(p_kind: String, p_team: String, p_pos: Vector2, p_radius: float, p_dur: float, p_proxy: bool = false) -> void:
	kind = p_kind
	source_team = p_team
	global_position = p_pos
	radius = p_radius
	duration = p_dur
	is_client_proxy = p_proxy


func _ready() -> void:
	z_index = -5


func _draw() -> void:
	var fill_col := Color(0.8, 0.25, 0.95, 0.22)
	var ring_col := Color(0.95, 0.45, 1.0, 0.85)
	if kind == "heal":
		fill_col = Color(0.25, 0.95, 0.48, 0.22)
		ring_col = Color(0.45, 1.0, 0.62, 0.85)
	elif kind == "freeze":
		fill_col = Color(0.35, 0.85, 1.0, 0.26)
		ring_col = Color(0.6, 0.95, 1.0, 0.9)

	var pulse := 1.0 + sin(elapsed * 6.0) * 0.03
	draw_circle(Vector2.ZERO, radius * pulse, fill_col)
	draw_arc(Vector2.ZERO, radius * pulse, 0.0, TAU, 40, ring_col, 3.0)


func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()

	if elapsed >= duration:
		queue_free()
		return

	if is_client_proxy:
		return

	match kind:
		"rage":
			var grp := "player_units" if source_team == "player" else "goblin_units"
			for node in get_tree().get_nodes_in_group(grp):
				var u := node as Unit
				if is_instance_valid(u) and not u.is_dead and u.global_position.distance_to(global_position) <= radius:
					u.apply_rage(0.35)
		"heal":
			heal_tick += delta
			if heal_tick >= 0.5:
				heal_tick = 0.0
				var grp := "player_units" if source_team == "player" else "goblin_units"
				for node in get_tree().get_nodes_in_group(grp):
					var u := node as Unit
					if is_instance_valid(u) and not u.is_dead and u.global_position.distance_to(global_position) <= radius:
						u.heal_unit(26)
		"freeze":
			var enemy_grp := "goblin_units" if source_team == "player" else "player_units"
			for node in get_tree().get_nodes_in_group(enemy_grp):
				var u := node as Unit
				if is_instance_valid(u) and not u.is_dead and u.global_position.distance_to(global_position) <= radius:
					u.apply_freeze(0.3)
			var bldg_grp := "goblin_buildings" if source_team == "player" else "player_buildings"
			for node in get_tree().get_nodes_in_group(bldg_grp):
				var b := node as Building
				if is_instance_valid(b) and not b.is_destroyed and b.global_position.distance_to(global_position) <= radius + b.hit_radius * 0.5:
					b.apply_freeze(0.3)
