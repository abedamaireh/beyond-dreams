extends Control
## Health and shield over every fighter's head. Shown in a fight and while a brother is still healing, faded out otherwise.
## The Hollow Keeper and its reflections get none: a bar over a head would tell which one is real.

const SHIELD := Color("6fc8ff")

var scene: Node          # the FreeRoamScene these fighters stand in
var alphas := {}         # fighter -> how visible its bar is
var back := StyleBoxFlat.new()
var fill := StyleBoxFlat.new()


func _init(of: Node) -> void:
	scene = of
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.bg_color = Color(0.1, 0.07, 0.1, 0.85)
	back.set_corner_radius_all(3)
	back.set_expand_margin_all(1)
	fill.set_corner_radius_all(2)


func _process(delta: float) -> void:
	var fight = scene.fight
	var quiet: bool = DialogueManager.is_active() or scene.touring or (fight != null and fight.suspended)
	var now := {}
	for f in [scene.amoras_body, scene.momoras_body] + (fight.enemies if fight else []):
		if not is_instance_valid(f) or f.has_meta("no_bar") or f.get("kind") == "Hollow Keeper":
			continue
		var on: bool = not quiet and not f.is_out() and f.is_visible_in_tree()
		if f is Brother:
			on = on and (fight != null or f.hp < f.max_hp or f.shield < f.max_shield)
		now[f] = move_toward(alphas.get(f, 0.0), 1.0 if on else 0.0, delta * 4.0)
	alphas = now
	queue_redraw()


func _draw() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for f in alphas:
		if not is_instance_valid(f):
			continue
		var a: float = alphas[f]
		var tall: float = 2.0 if f is Brother else float(Enemy.KINDS[f.kind]["height"]) + 0.25
		var at: Vector3 = f.global_position + Vector3(0, tall, 0)
		if a <= 0.0 or cam.is_position_behind(at):
			continue
		var big := clampf(9.0 / maxf(cam.global_position.distance_to(at), 1.0), 0.6, 1.4)
		var size_px := Vector2(46, 4) * big
		var corner := cam.unproject_position(at) - Vector2(size_px.x / 2.0, size_px.y)
		var color := Color("f0705a")
		var guard := 0.0
		var guarded := true
		if f is Brother:
			color = VisualSpec.color("combat.health_" + f.who.to_lower(), Color("ff9a3d") if f.who == "Amoras" else Color("a184ff"))
			guard = f.shield / f.max_shield
			if f.mending:  # healing: the bar breathes and a small + stands beside it
				color = color.lerp(Color("a8f0c6"), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.01))
				var c := corner + Vector2(size_px.x + 8.0 * big, size_px.y / 2.0)
				for arm in [Vector2(3, 0), Vector2(0, 3)]:
					draw_line(c - arm * big, c + arm * big, Color(0.66, 0.94, 0.78, a), 2.0 * big)
		else:
			guard = f.guard_state()[0]
			guarded = f.has_guard()
		_bar(Rect2(corner, size_px), f.hp / f.max_hp, color, a)
		if guarded:
			_bar(Rect2(corner - Vector2(0, 4.5 * big), Vector2(size_px.x, 2.5 * big)), guard, SHIELD, a)


func _bar(r: Rect2, share: float, color: Color, a: float) -> void:
	back.bg_color.a = 0.85 * a
	draw_style_box(back, r)
	if share > 0.01:
		fill.bg_color = Color(color, a)
		draw_style_box(fill, Rect2(r.position, Vector2(maxf(r.size.x * minf(share, 1.0), 2.0), r.size.y)))
