extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var stage := Node2D.new()
	root.add_child(stage)
	current_scene = stage
	var sample: Node2D = load("res://scenes/rooms/layouts/dungeon_stone_v2_sample.tscn").instantiate()
	stage.add_child(sample)
	var hero: Node2D = load("res://scenes/player/soldier_visual.tscn").instantiate()
	hero.position = Vector2(280, 296)
	stage.add_child(hero)
	var camera := Camera2D.new()
	camera.position = Vector2(256, 256)
	camera.zoom = Vector2(1.25, 1.25)
	stage.add_child(camera)
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png("res://tmp/dungeon-v2-sample.png") == OK)
	print("DUNGEON_V2_SAMPLE_CAPTURE_OK")
	quit()
