extends SceneTree
func _initialize() -> void:
	var texture := load("res://assets/characters/enemies/skeleton_archer/skeleton_soldier_atlas_v2.png") as Texture2D
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	var actions := [&"idle", &"walk", &"bow", &"death"]
	var rows := [0, 1, 4, 6]
	# The fourth death cell belongs to the soldier. Hold the fallen skeleton instead.
	var counts := [6, 8, 9, 3]
	for index in range(actions.size()):
		frames.add_animation(actions[index])
		frames.set_animation_loop(actions[index], index < 2)
		frames.set_animation_speed(actions[index], 8.0 if index in [0, 3] else 12.0)
		for column in range(counts[index]):
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(column * 100, rows[index] * 100, 100, 100)
			frames.add_frame(actions[index], atlas, 2.0 if actions[index] == &"death" and column == 2 else 1.0)
	assert(ResourceSaver.save(frames, "res://assets/characters/enemies/skeleton_archer/frames_v2.tres") == OK)
	print("SKELETON_V2_ATLAS_OK: original 900x700 atlas, 100x100 cells, 6 idle / 8 walk / 9 bow")
	quit()
