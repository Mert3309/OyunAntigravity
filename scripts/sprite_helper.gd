class_name SpriteHelper
extends RefCounted
## Builds SpriteFrames and AtlasTextures cleanly from Tiny Swords spritesheets.


static func add_anim(
	frames: SpriteFrames,
	anim_name: String,
	texture: Texture2D,
	frame_size: Vector2i,
	row: int,
	count: int,
	fps: float = 10.0,
	loop: bool = true
) -> void:
	if not frames.has_animation(anim_name):
		frames.add_animation(anim_name)
	frames.set_animation_speed(anim_name, fps)
	frames.set_animation_loop(anim_name, loop)
	for col in range(count):
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(
			col * frame_size.x,
			row * frame_size.y,
			frame_size.x,
			frame_size.y
		)
		frames.add_frame(anim_name, atlas)


static func single_frame(
	texture: Texture2D,
	frame_size: Vector2i,
	col: int,
	row: int
) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = Rect2(
		col * frame_size.x,
		row * frame_size.y,
		frame_size.x,
		frame_size.y
	)
	return atlas


static func make_warrior_frames(color_name: String = "Blue") -> SpriteFrames:
	var tex: Texture2D = load(
		"res://assets/tiny_swords/Factions/Knights/Troops/Warrior/%s/Warrior_%s.png" % [color_name, color_name]
	)
	var frames := SpriteFrames.new()
	var sz := Vector2i(192, 192)
	add_anim(frames, "idle", tex, sz, 0, 6, 10.0, true)
	add_anim(frames, "run", tex, sz, 1, 6, 12.0, true)
	add_anim(frames, "attack_side", tex, sz, 2, 6, 14.0, false)
	add_anim(frames, "attack_down", tex, sz, 4, 6, 14.0, false)
	add_anim(frames, "attack_up", tex, sz, 6, 6, 14.0, false)
	return frames


static func make_archer_frames(color_name: String = "Blue") -> SpriteFrames:
	var file_color := "Purlple" if color_name == "Purple" else color_name
	var tex: Texture2D = load(
		"res://assets/tiny_swords/Factions/Knights/Troops/Archer/%s/Archer_%s.png" % [color_name, file_color]
	)
	var frames := SpriteFrames.new()
	var sz := Vector2i(192, 192)
	add_anim(frames, "idle", tex, sz, 0, 6, 10.0, true)
	add_anim(frames, "run", tex, sz, 1, 6, 12.0, true)
	add_anim(frames, "attack_up", tex, sz, 2, 8, 14.0, false)
	add_anim(frames, "attack_side", tex, sz, 4, 8, 14.0, false)
	add_anim(frames, "attack_down", tex, sz, 6, 8, 14.0, false)
	return frames


static func make_pawn_frames(color_name: String = "Blue") -> SpriteFrames:
	var tex: Texture2D = load(
		"res://assets/tiny_swords/Factions/Knights/Troops/Pawn/%s/Pawn_%s.png" % [color_name, color_name]
	)
	var frames := SpriteFrames.new()
	var sz := Vector2i(192, 192)
	add_anim(frames, "idle", tex, sz, 0, 6, 10.0, true)
	add_anim(frames, "run", tex, sz, 1, 6, 12.0, true)
	add_anim(frames, "chop", tex, sz, 2, 6, 12.0, true)
	add_anim(frames, "mine", tex, sz, 3, 6, 12.0, true)
	add_anim(frames, "carry_idle", tex, sz, 4, 6, 10.0, true)
	add_anim(frames, "carry_run", tex, sz, 5, 6, 12.0, true)
	return frames


static func make_torch_goblin_frames(color_name: String = "Red") -> SpriteFrames:
	var tex: Texture2D = load(
		"res://assets/tiny_swords/Factions/Goblins/Troops/Torch/%s/Torch_%s.png" % [color_name, color_name]
	)
	var frames := SpriteFrames.new()
	var sz := Vector2i(192, 192)
	add_anim(frames, "idle", tex, sz, 0, 7, 10.0, true)
	add_anim(frames, "run", tex, sz, 1, 6, 12.0, true)
	add_anim(frames, "attack_side", tex, sz, 2, 6, 13.0, false)
	add_anim(frames, "attack_down", tex, sz, 3, 6, 13.0, false)
	add_anim(frames, "attack_up", tex, sz, 4, 6, 13.0, false)
	return frames


static func make_tnt_goblin_frames(color_name: String = "Red") -> SpriteFrames:
	var tex: Texture2D = load(
		"res://assets/tiny_swords/Factions/Goblins/Troops/TNT/%s/TNT_%s.png" % [color_name, color_name]
	)
	var frames := SpriteFrames.new()
	var sz := Vector2i(192, 192)
	add_anim(frames, "idle", tex, sz, 0, 6, 10.0, true)
	add_anim(frames, "run", tex, sz, 1, 6, 12.0, true)
	add_anim(frames, "attack_side", tex, sz, 2, 7, 13.0, false)
	add_anim(frames, "attack_down", tex, sz, 2, 7, 13.0, false)
	add_anim(frames, "attack_up", tex, sz, 2, 7, 13.0, false)
	return frames


static func make_barrel_goblin_frames(color_name: String = "Red") -> SpriteFrames:
	var tex: Texture2D = load(
		"res://assets/tiny_swords/Factions/Goblins/Troops/Barrel/%s/Barrel_%s.png" % [color_name, color_name]
	)
	var frames := SpriteFrames.new()
	var sz := Vector2i(128, 128)
	add_anim(frames, "idle", tex, sz, 2, 1, 6.0, true)
	add_anim(frames, "run", tex, sz, 3, 6, 13.0, true)
	add_anim(frames, "fuse", tex, sz, 4, 3, 10.0, true)
	add_anim(frames, "attack_side", tex, sz, 5, 3, 12.0, false)
	return frames


static func make_explosion_frames() -> SpriteFrames:
	var tex: Texture2D = load("res://assets/tiny_swords/Effects/Explosion/Explosions.png")
	var frames := SpriteFrames.new()
	add_anim(frames, "explode", tex, Vector2i(192, 192), 0, 9, 16.0, false)
	return frames


static func make_fire_frames() -> SpriteFrames:
	var tex: Texture2D = load("res://assets/tiny_swords/Effects/Fire/Fire.png")
	var frames := SpriteFrames.new()
	add_anim(frames, "burn", tex, Vector2i(128, 128), 0, 7, 12.0, true)
	return frames


static func make_dead_frames() -> SpriteFrames:
	var tex: Texture2D = load("res://assets/tiny_swords/Factions/Knights/Troops/Dead/Dead.png")
	var frames := SpriteFrames.new()
	add_anim(frames, "die", tex, Vector2i(128, 128), 0, 7, 10.0, false)
	add_anim(frames, "bury", tex, Vector2i(128, 128), 1, 7, 8.0, false)
	return frames


static func make_dynamite_frames() -> SpriteFrames:
	var tex: Texture2D = load("res://assets/tiny_swords/Factions/Goblins/Troops/TNT/Dynamite/Dynamite.png")
	var frames := SpriteFrames.new()
	add_anim(frames, "spin", tex, Vector2i(64, 64), 0, 6, 14.0, true)
	return frames


static func make_tree_frames() -> SpriteFrames:
	var tex: Texture2D = load("res://assets/tiny_swords/Resources/Trees/Tree.png")
	var frames := SpriteFrames.new()
	var sz := Vector2i(192, 192)
	add_anim(frames, "idle", tex, sz, 0, 4, 6.0, true)
	add_anim(frames, "hit", tex, sz, 1, 2, 10.0, false)
	add_anim(frames, "stump", tex, sz, 2, 1, 1.0, false)
	return frames


static func make_sheep_frames() -> SpriteFrames:
	var tex: Texture2D = load("res://assets/tiny_swords/Resources/Sheep/HappySheep_All.png")
	var frames := SpriteFrames.new()
	var sz := Vector2i(128, 128)
	add_anim(frames, "idle", tex, sz, 0, 8, 8.0, true)
	add_anim(frames, "bounce", tex, sz, 1, 6, 10.0, true)
	return frames


static func make_wood_tower_frames(color_name: String = "Red") -> SpriteFrames:
	var tex: Texture2D = load(
		"res://assets/tiny_swords/Factions/Goblins/Buildings/Wood_Tower/Wood_Tower_%s.png" % color_name
	)
	var frames := SpriteFrames.new()
	add_anim(frames, "idle", tex, Vector2i(256, 192), 0, 4, 8.0, true)
	return frames


static func make_foam_frames() -> SpriteFrames:
	var tex: Texture2D = load("res://assets/tiny_swords/Terrain/Water/Foam/Foam.png")
	var frames := SpriteFrames.new()
	add_anim(frames, "foam", tex, Vector2i(192, 192), 0, 8, 8.0, true)
	return frames


static func make_rock_frames(index: int = 1) -> SpriteFrames:
	var clamped := clampi(index, 1, 4)
	var tex: Texture2D = load("res://assets/tiny_swords/Terrain/Water/Rocks/Rocks_0%d.png" % clamped)
	var frames := SpriteFrames.new()
	add_anim(frames, "idle", tex, Vector2i(128, 128), 0, 8, 7.0, true)
	return frames
