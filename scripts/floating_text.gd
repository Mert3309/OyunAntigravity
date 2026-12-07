class_name FloatingText
extends Node2D
## Lightweight floating combat number / emote bubble that rises and fades out.


static func spawn_number(parent: Node, pos: Vector2, value: int, is_heal: bool = false) -> void:
	if parent == null or value <= 0:
		return
	var lbl := Label.new()
	lbl.text = ("+%d" % value) if is_heal else ("-%d" % value)
	lbl.position = pos + Vector2(randf_range(-14.0, 14.0) - 24.0, -54.0)
	lbl.size = Vector2(48, 22)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.z_index = 85
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(0.35, 1.0, 0.45) if is_heal else Color(1.0, 0.38, 0.32))
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 3)
	parent.add_child(lbl)

	var tw := lbl.create_tween()
	tw.tween_property(lbl, "position:y", lbl.position.y - 32.0, 0.55)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.55)
	tw.tween_callback(lbl.queue_free)


static func spawn_emote_bubble(parent: Node, pos: Vector2, text: String, is_player: bool) -> void:
	if parent == null:
		return
	var panel := PanelContainer.new()
	panel.position = pos + Vector2(-72, -138)
	panel.z_index = 95
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.15, 0.35, 0.65, 0.94) if is_player else Color(0.65, 0.18, 0.18, 0.94)
	sb.border_color = Color(1.0, 0.92, 0.55)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	panel.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(lbl)
	parent.add_child(panel)

	panel.scale = Vector2(0.5, 0.5)
	var tw := panel.create_tween()
	tw.tween_property(panel, "scale", Vector2.ONE, 0.14)
	tw.tween_interval(1.7)
	tw.tween_property(panel, "modulate:a", 0.0, 0.35)
	tw.tween_callback(panel.queue_free)
