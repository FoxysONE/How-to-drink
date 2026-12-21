class_name StarBar
extends Control
## Five reputation stars drawn as polygons (no font glyph dependency).

var value := 0.0:
	set(v):
		value = v
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(124, 24)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _star(center: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + i * PI / 5
		pts.append(center + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	return pts


func _draw() -> void:
	for i in 5:
		var c := Vector2(12 + i * 25, 12)
		var pts := _star(c, 10.5)
		draw_colored_polygon(pts, Color(0, 0, 0, 0.45))
		var fill := clampf(value - i, 0.0, 1.0)
		if fill > 0.0:
			# partial star: clip by scaling a gold star horizontally from its left edge
			var part := PackedVector2Array()
			for p in pts:
				part.append(Vector2(c.x - 10.5 + (p.x - (c.x - 10.5)) * fill, p.y))
			draw_colored_polygon(part, UITheme.GOLD)
		var outline := pts.duplicate()
		outline.append(pts[0])
		draw_polyline(outline, UITheme.GOLD, 1.5, true)
