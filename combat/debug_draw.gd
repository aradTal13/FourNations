class_name DebugDraw
## Draws the CollisionShape2D children of an area (used for the F1 hitbox view).


static func draw_shapes(canvas: CanvasItem, color: Color) -> void:
	var fill := Color(color, 0.25)
	for child in canvas.get_children():
		var col := child as CollisionShape2D
		if col == null or col.shape == null or col.disabled:
			continue
		canvas.draw_set_transform(col.position, col.rotation)
		if col.shape is CircleShape2D:
			var r: float = (col.shape as CircleShape2D).radius
			canvas.draw_circle(Vector2.ZERO, r, fill)
			canvas.draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, color, 1.0)
		elif col.shape is RectangleShape2D:
			var size: Vector2 = (col.shape as RectangleShape2D).size
			var rect := Rect2(-size / 2.0, size)
			canvas.draw_rect(rect, fill)
			canvas.draw_rect(rect, color, false, 1.0)
		elif col.shape is ConvexPolygonShape2D:
			var pts: PackedVector2Array = (col.shape as ConvexPolygonShape2D).points
			canvas.draw_colored_polygon(pts, fill)
			pts.append(pts[0])
			canvas.draw_polyline(pts, color, 1.0)
	canvas.draw_set_transform(Vector2.ZERO, 0.0)
