extends SceneTree

func _initialize() -> void:
	var sheet := Image.create(900, 400, false, Image.FORMAT_RGBA8)
	sheet.fill(Color.TRANSPARENT)
	var rows := ["Idle", "Walk", "Attack03", "Death"]
	for row in range(rows.size()):
		var source := Image.load_from_file("res://assets/characters/player/soldier/Soldier_%s.png" % rows[row])
		sheet.blit_rect(source, Rect2i(0, 0, source.get_width(), 100), Vector2i(0, row * 100))
	sheet.resize(2700, 1200, Image.INTERPOLATE_NEAREST)
	assert(sheet.save_png("res://tmp/jailer-soldier-layout-reference.png") == OK)
	print("JAILER_REFERENCE_OK")
	quit()
