extends Control
## One small drawn icon for an ability card: "grab", "guard", "dash", "burst", "sweep", "bolt", "ghost", "parry".

var kind := ""
var color := Color.WHITE


func _init(of_kind: String, tint: Color) -> void:
	kind = of_kind
	color = tint
	custom_minimum_size = Vector2(46, 46)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_circle(Vector2(23, 23), 22.0, Color(color, 0.18))
	draw_arc(Vector2(23, 23), 22.0, 0, TAU, 40, Color(color, 0.8), 2.0, true)
	match kind:
		"grab":  # a hook on a line
			_line([8, 10, 24, 26])
			draw_arc(Vector2(28, 30), 7.0, -PI * 0.75, PI * 0.9, 20, color, 3.0, true)
		"guard":
			_line([23, 9, 35, 15, 33, 29, 23, 37, 13, 29, 11, 15, 23, 9])
		"dash":
			for x in [12, 22]:
				_line([x, 13, x + 11, 23, x, 33])
		"burst":
			for i in 8:
				var d := Vector2.from_angle(TAU * i / 8.0)
				draw_line(Vector2(23, 23) + d * 6.0, Vector2(23, 23) + d * (15.0 if i % 2 == 0 else 11.0), color, 3.0, true)
		"sweep":
			draw_arc(Vector2(23, 23), 13.0, PI * 0.15, PI * 1.75, 24, color, 3.0, true)
			_line([31, 9, 33, 17, 25, 17])
		"bolt":
			draw_colored_polygon(PackedVector2Array([Vector2(26, 7), Vector2(13, 26), Vector2(22, 26), Vector2(19, 39),
				Vector2(33, 19), Vector2(24, 19)]), color)
		"ghost":  # one body and its afterimage
			draw_circle(Vector2(17, 23), 8.0, Color(color, 0.4))
			draw_circle(Vector2(28, 23), 9.0, color)
		"parry":
			_line([11, 11, 35, 35])
			_line([35, 11, 11, 35])
			draw_circle(Vector2(23, 23), 5.0, color)


func _line(points: Array) -> void:
	var p := PackedVector2Array()
	for i in range(0, points.size(), 2):
		p.append(Vector2(points[i], points[i + 1]))
	draw_polyline(p, color, 3.0, true)
