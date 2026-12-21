extends RefCounted


static func draw(canvas: CanvasItem, origin: Vector2, flame_time: float) -> void:
	var tick := floorf(flame_time * 12.0)
	for i in 7:
		var base := origin + Vector2((i - 3) * 17, -56)
		var height := 4 + roundi(1.5 * sin(tick * 0.7 + i * 2.6))
		for row in height:
			var offset := roundi(sin(i + tick * 0.5 - row * 0.9)) * 4
			var tip := base + Vector2(offset, -row * 4)
			var width := 2 + 2 * (height - row)
			canvas.draw_rect(Rect2(tip - Vector2(width, 4), Vector2(width * 2, 4)), Color("e34e22"))
			if row < height - 1:
				canvas.draw_rect(Rect2(tip - Vector2(width - 3, 4), Vector2(width * 2 - 6, 4)), Color("ffac30"))
			if row < 2:
				canvas.draw_rect(Rect2(tip - Vector2(4, 4), Vector2(8, 4)), Color("fff191"))
		var rise := int(tick + i * 3) % 8
		canvas.draw_rect(Rect2(base + Vector2(3, -16 - rise * 3), Vector2(3, 3)), Color("ffb537", 1.0 - rise / 8.0))
	canvas.draw_rect(Rect2(origin - Vector2(61, 61), Vector2(122, 122)), Color("ff9934"), false, 5)
