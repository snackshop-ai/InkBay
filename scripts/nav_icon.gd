class_name NavIcon
extends Control

var kind := "home"
var color := UITokens.TEXT_MUTED
var draw_scale := 1.0


func setup(p_kind: String, p_color: Color, p_draw_scale: float = 1.0) -> NavIcon:
	kind = p_kind
	color = p_color
	draw_scale = p_draw_scale
	custom_minimum_size = Vector2(22, 22)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	return self


func set_color(p_color: Color) -> void:
	color = p_color
	queue_redraw()


func _draw() -> void:
	draw_set_transform(size * 0.5, 0.0, Vector2.ONE * draw_scale)
	var c := Vector2.ZERO
	var w := 1.7
	match kind:
		"home":
			draw_polyline(PackedVector2Array([
				c + Vector2(-9, -1), c + Vector2(0, -9), c + Vector2(9, -1),
				c + Vector2(7, 1), c + Vector2(7, 8), c + Vector2(1, 8),
				c + Vector2(1, 3), c + Vector2(-2, 3), c + Vector2(-2, 8),
				c + Vector2(-7, 8), c + Vector2(-7, 1), c + Vector2(-9, -1)
			]), color, w, true)
		"compass":
			draw_arc(c, 8.5, 0.0, TAU, 48, color, w, true)
			draw_line(c + Vector2(0, -10), c + Vector2(0, -8.5), color, w, true)
			draw_line(c + Vector2(0, 8.5), c + Vector2(0, 10), color, w, true)
			draw_line(c + Vector2(-10, 0), c + Vector2(-8.5, 0), color, w, true)
			draw_line(c + Vector2(8.5, 0), c + Vector2(10, 0), color, w, true)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(0, -5), c + Vector2(2.4, 0), c + Vector2(0, 5), c + Vector2(-2.4, 0)
			]), color)
		"library":
			draw_polyline(PackedVector2Array([
				c + Vector2(-9, -7), c + Vector2(-1, -5), c + Vector2(-1, 8),
				c + Vector2(-9, 6), c + Vector2(-9, -7)
			]), color, w, true)
			draw_polyline(PackedVector2Array([
				c + Vector2(9, -7), c + Vector2(1, -5), c + Vector2(1, 8),
				c + Vector2(9, 6), c + Vector2(9, -7)
			]), color, w, true)
			draw_line(c + Vector2(-1, -5), c + Vector2(-1, 8), color, w, true)
			draw_line(c + Vector2(-7, -3), c + Vector2(-3, -2), color, w, true)
			draw_line(c + Vector2(3, -2), c + Vector2(7, -3), color, w, true)
			draw_line(c + Vector2(-7, 1), c + Vector2(-3, 2), color, w, true)
			draw_line(c + Vector2(3, 2), c + Vector2(7, 1), color, w, true)
		"settings":
			draw_arc(c, 4.6, 0.0, TAU, 32, color, w, true)
			for i in 8:
				var angle := TAU * float(i) / 8.0
				var dir := Vector2(cos(angle), sin(angle))
				draw_line(c + dir * 7.0, c + dir * 9.0, color, w, true)
		"pen":
			draw_polyline(PackedVector2Array([
				c + Vector2(-8, 7), c + Vector2(-5, -1), c + Vector2(4, -10),
				c + Vector2(9, -5), c + Vector2(0, 4), c + Vector2(-8, 7)
			]), color, w, true)
			draw_line(c + Vector2(-5, -1), c + Vector2(0, 4), color, w, true)
			draw_line(c + Vector2(-8, 7), c + Vector2(-10, 10), color, w, true)
		"wallet":
			draw_polyline(PackedVector2Array([
				c + Vector2(-9, -5), c + Vector2(-5, -8), c + Vector2(8, -8),
				c + Vector2(9, -5), c + Vector2(9, 8), c + Vector2(-9, 8),
				c + Vector2(-9, -5)
			]), color, w, true)
			draw_line(c + Vector2(-9, -3), c + Vector2(9, -3), color, w, true)
			draw_line(c + Vector2(3, 1), c + Vector2(9, 1), color, w, true)
			draw_circle(c + Vector2(1, 1), 1.2, color)
		"user":
			draw_arc(c + Vector2(0, -5.0), 4.2, 0.0, TAU, 32, color, w, true)
			draw_arc(c + Vector2(0, 9.0), 8.0, PI, TAU, 32, color, w, true)
		"search":
			draw_arc(c + Vector2(-1.5, -1.5), 6.2, 0.0, TAU, 32, color, w, true)
			draw_line(c + Vector2(3.4, 3.4), c + Vector2(8.5, 8.5), color, w, true)
		"bell":
			draw_arc(c + Vector2(0, -2), 6.0, PI, TAU, 24, color, w, true)
			draw_polyline(PackedVector2Array([c + Vector2(-6, -2), c + Vector2(-6, 3), c + Vector2(-8, 5), c + Vector2(8, 5), c + Vector2(6, 3), c + Vector2(6, -2)]), color, w, true)
			draw_arc(c + Vector2(0, 6), 2.0, 0.0, PI, 12, color, w, true)
		_:
			draw_arc(c, 8.0, 0.0, TAU, 32, color, w, true)
