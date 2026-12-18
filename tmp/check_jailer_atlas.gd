extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var frames: SpriteFrames = load("res://assets/characters/enemies/jailer/frames_v1.tres")
	var expected := {"idle": 6, "walk": 8, "net_throw": 9, "death": 4}
	var image: Image = load("res://assets/characters/enemies/jailer/jailer_atlas_v1.png").get_image()
	assert(image.get_size() == Vector2i(1881, 836))
	for animation: String in expected:
		assert(frames.get_frame_count(animation) == expected[animation])
		assert(frames.get_animation_loop(animation) == (animation in ["idle", "walk"]))
		for index in range(expected[animation]):
			var texture: AtlasTexture = frames.get_frame_texture(animation, index)
			assert(texture.region.size == Vector2(209, 209))
			var crop := image.get_region(Rect2i(texture.region))
			var visible := 0
			for y in range(crop.get_height()):
				for x in range(crop.get_width()):
					if crop.get_pixel(x, y).a > 0.5:
						visible += 1
			assert(visible > 100, "Animation frame must contain a character")
	var visual: Node2D = load("res://scenes/enemies/types/jailer/jailer_visual.tscn").instantiate()
	root.add_child(visual)
	await process_frame
	var sprite: AnimatedSprite2D = visual.get_node("Sprite")
	for animation: String in expected:
		sprite.play(animation)
		await process_frame
		assert(sprite.animation == animation)
	visual.queue_free()
	print("JAILER_ATLAS_OK: 6 idle, 8 walk, 9 net_throw, 4 death; visual loads")
	quit()
