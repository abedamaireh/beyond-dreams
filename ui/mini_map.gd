extends Control
## The small round map in the corner: north up, roads, who there is to talk to, both brothers. Drawn from positions,
## without a second camera (that would draw the whole set twice).

const RADIUS := 54.0
const METRES := 30.0  # from the middle to the rim

var scene: Node  # the FreeRoamScene


func _init(of: Node) -> void:
	scene = of
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -36 - RADIUS * 2
	offset_right = -36
	offset_top = 78


func _process(_delta: float) -> void:
	visible = scene.free_roam and not scene.touring and scene.fight == null and scene.player.cam.current \
		and not scene.roads.is_empty() and not DialogueManager.is_active()
	if visible:
		queue_redraw()


func _at(p: Vector3) -> Vector2:
	var d: Vector3 = p - scene.player.global_position
	return Vector2(d.x, d.z) * RADIUS / METRES


func _draw() -> void:
	draw_set_transform(Vector2(RADIUS, RADIUS))
	draw_circle(Vector2.ZERO, RADIUS + 3.0, Color(UiStyle.GOLD, 0.75))
	draw_circle(Vector2.ZERO, RADIUS, Color(0.13, 0.1, 0.14, 0.86))
	for road: Array in scene.roads:
		for i in road.size() - 1:
			var a := _at(road[i])
			var b := _at(road[i + 1])
			if a.length() < RADIUS - 2.0 and b.length() < RADIUS - 2.0:
				draw_line(a, b, Color(0.85, 0.72, 0.52, 0.55), 4.0)
	for id in scene.interactables:
		if scene._prompt(id) == "":
			continue
		var p := _at(scene.interactables[id].global_position)
		p = p.limit_length(RADIUS - 5.0)  # further away: on the rim, in its direction
		draw_circle(p, 4.5, Color(0, 0, 0, 0.6))
		draw_circle(p, 3.3, Color("ff9a3d") if id == "stall" else Color("8fd0ff") if id in ["on", "back"] else Color("ffe27a"))
	draw_circle(_at(scene.player.partner.global_position).limit_length(RADIUS - 4.0), 3.0, Color("a8f0c6"))
	var face: float = scene.player.body.rotation.y
	var ahead := Vector2(sin(face), cos(face))
	draw_colored_polygon([ahead * 8.0, ahead.rotated(2.5) * 6.5, ahead.rotated(-2.5) * 6.5], Color.WHITE)
	draw_string(get_theme_default_font(), Vector2(-4, -RADIUS + 13), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiStyle.CREAM)
