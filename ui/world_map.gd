extends Control
## The painted map of Beyond Dreams on the map page (ui/menu.gd puts the travel buttons on it).

const SIZE := Vector2(860, 400)
## Index in main.SCENES -> [name, where on the map]. The order is the road.
const PLACES := {4: ["Emberfall", Vector2(120, 300)], 5: ["Snooze Fields", Vector2(290, 190)], 6: ["Porcelain", Vector2(455, 285)],
	7: ["The Bell", Vector2(615, 165)], 8: ["The Spire", Vector2(770, 95)]}
const COLORS := {4: Color("e8877c"), 5: Color("ffc52e"), 6: Color("8fa8e0"), 7: Color("b9a27a"), 8: Color("8a5fc0")}

var reached := 4      # the furthest place on the story's way so far
var here := {}        # {"place": i} or {"road": i}


func _init() -> void:
	custom_minimum_size = SIZE
	layout_direction = Control.LAYOUT_DIRECTION_LTR  # a map is not mirrored in Arabic, and neither is what is drawn on it
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER


static func road_point(i: int, k: float) -> Vector2:
	var a: Vector2 = PLACES[i][1]
	var b: Vector2 = PLACES[i + 1][1]
	return a.lerp(b, k) + (b - a).orthogonal().normalized() * sin(k * TAU) * 14.0


func _draw() -> void:
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("e9d3a6")
	paper.border_color = Color("8a5f38")
	paper.set_border_width_all(5)
	paper.set_corner_radius_all(14)
	draw_style_box(paper, Rect2(Vector2.ZERO, SIZE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for i in 46:  # hills and flowers, inked
		var p := Vector2(rng.randf_range(30, SIZE.x - 30), rng.randf_range(40, SIZE.y - 24))
		if PLACES.values().any(func(v): return p.distance_to(v[1] + Vector2(0, 14)) < 74.0):
			continue
		var ink := Color("a57d4e", 0.55)
		if i % 3 == 0:
			for n in 6:
				draw_circle(p + Vector2.from_angle(n * TAU / 6.0) * 4.0, 2.4, Color("d9a63a", 0.7))
			draw_circle(p, 2.6, Color("7a5232", 0.8))
		else:
			draw_arc(p, 11.0 + i % 5, PI, TAU, 12, ink, 2.0, true)
			draw_arc(p + Vector2(13, 2), 8.0, PI, TAU, 10, ink, 2.0, true)
	for i in range(4, 8):
		for n in 15:
			if n % 2 == 0:
				draw_line(road_point(i, n / 15.0), road_point(i, (n + 1) / 15.0), Color("8a5f38", 1.0 if i < reached else 0.35), 4.0, true)
	for i in PLACES:
		_place(i, PLACES[i][1], COLORS[i] if i <= reached else Color("a89a84"))
	var at: Vector2 = road_point(here["road"], 0.5) if here.has("road") else PLACES[here.get("place", 4)][1] + Vector2(0, -34)
	draw_colored_polygon([at, at + Vector2(-9, -20), at + Vector2(9, -20)], Color("d2402f"))
	draw_circle(at + Vector2(0, -22), 10.0, Color("d2402f"))
	draw_circle(at + Vector2(0, -22), 4.0, Color("fff3dc"))


## A little picture for each place.
func _place(i: int, at: Vector2, c: Color) -> void:
	var ink := Color("4a3222")
	draw_circle(at + Vector2(0, 4), 30.0, Color(c, 0.35))
	match i:
		4:  # the bell tower and a roof
			draw_rect(Rect2(at + Vector2(-6, -24), Vector2(12, 38)), c)
			draw_colored_polygon([at + Vector2(-10, -24), at + Vector2(10, -24), at + Vector2(0, -38)], ink)
			draw_circle(at + Vector2(16, 6), 10.0, c.darkened(0.15))
		5:  # a sunflower
			draw_line(at + Vector2(0, 18), at, Color("5f8f3a"), 4.0)
			for n in 10:
				draw_circle(at + Vector2(0, -8) + Vector2.from_angle(n * TAU / 10.0) * 12.0, 5.0, c)
			draw_circle(at + Vector2(0, -8), 8.0, ink)
		6:  # a cup on its saucer
			draw_colored_polygon([at + Vector2(-16, -14), at + Vector2(16, -14), at + Vector2(9, 10), at + Vector2(-9, 10)], c)
			draw_arc(at + Vector2(17, -4), 7.0, -PI / 2, PI / 2, 10, c, 4.0)
			draw_line(at + Vector2(-20, 13), at + Vector2(20, 13), ink, 4.0)
		7:  # a bell
			draw_colored_polygon([at + Vector2(-5, -20), at + Vector2(5, -20), at + Vector2(10, 2), at + Vector2(16, 10), at + Vector2(-16, 10), at + Vector2(-10, 2)], c)
			draw_circle(at + Vector2(0, 13), 4.5, ink)
		8:
			draw_colored_polygon([at + Vector2(-13, 18), at + Vector2(13, 18), at + Vector2(0, -44)], c)
			draw_line(at + Vector2(-14, 2), at + Vector2(-20, -16), c, 4.0)
			draw_line(at + Vector2(14, 2), at + Vector2(20, -16), c, 4.0)
