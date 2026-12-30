class_name FreeRoamScene
extends PrologueScene
## A set you walk around in as the brothers: both fighters, the [E] prompt, the dialogue camera, the respawn
## fader, the OPTIONAL card and the fight ring. Scenes override prompt_for(id) and interact(id).

signal shop_wanted  # someone sat down at the kettle
signal leave(stop: Dictionary)  # a road or a visit is over: {"place": index} or {"road": index, "back": bool}

const FighterBars := preload("res://ui/fighter_bars.gd")
const MiniMap := preload("res://ui/mini_map.gd")
const TALK_RANGE := 2.8

var player: Brother      # whichever brother you control right now
var amoras_body: Brother
var momoras_body: Brother
var amoras: Node3D       # Amoras's visual (inside amoras_body): cues put props in his hand
var momoras: Node3D
var fight: Combat
var env: Environment
var fader: ColorRect
var interactables := {}  # id -> Node3D the player walks up to
var nearest := ""        # id of the interactable the prompt is showing
var land := Callable()  # height of the ground at (x, z), before far_hills()
var touring := false  # the arrival pan is running
var _skip := false
var framing := false     # the scene camera is on a conversation
var hold_shot := false   # a cue just set its own shot: the next line keeps it
var frame_mid: Vector3
var frame_pos: Vector3
var camera_back: Tween
var prompt_panel: PanelContainer
var prompt: Label
var optional_box: PanelContainer
var optional_label: Label
var arena_ring: StaticBody3D  # invisible ring that keeps a fight in its clearing
var coin_box: Label
var last_speaker := ""   # of the conversation being filmed
var cuts := 0
var visiting := -1       # its index in main.SCENES when you come back to it after its act; -1 = the story
var visits := {}         # id -> [prompt, dialogue id], who there is to talk to on a visit
var retry_id := ""  # the line said after a lost fight


## Until vista_pan() takes over.
func hold_for_arrival() -> void:
	touring = true
	amoras_body.frozen = true
	momoras_body.frozen = true


## A slow wide look over the land on arrival. E / Space / click skips it.
func vista_pan(from: Vector3, from_look: Vector3, to: Vector3, to_look: Vector3, seconds := 5.0,
		entry := Vector3(0, 0, 5.5)) -> void:
	touring = true
	_skip = false  # a press during the fade doesn't count
	Pad.zoom = 1.0
	letterbox.emit(true)
	amoras_body.frozen = true
	momoras_body.frozen = true
	camera.fov = 62
	camera.make_current()
	move_camera(from, from_look, 0.0)
	move_camera(to, to_look, seconds)
	DialogueManager.cutscene(true)
	var left := seconds
	while left > 0.0 and not _skip and not DialogueManager.skipping:
		await get_tree().process_frame
		left -= 0.0 if get_tree().paused else get_process_delta_time()
	if camera_tween:
		camera_tween.kill()
	move_camera(to, to_look, 0.0)
	camera.fov = 50
	await _walk_in(entry)
	_skip = false
	DialogueManager.cutscene(false)


## The brothers walk up to where they stand now from `entry` away, seen from behind. Nobody can be left half way:
## the walk is a tween, and skipping it puts them at its end.
func _walk_in(entry: Vector3, seconds := 2.2) -> void:
	touring = true
	var walk := create_tween().set_parallel()
	for b in [amoras_body, momoras_body]:
		var to: Vector3 = b.global_position
		b.frozen = true
		b.body.rotation.y = atan2(-entry.x, -entry.z)
		b.global_position = to + entry
		walk.tween_property(b, "global_position:x", to.x, seconds)
		walk.tween_property(b, "global_position:z", to.z, seconds)
	var goal: Vector3 = amoras_body.global_position - entry
	shot(goal + entry * 1.5 + Vector3(1.9, 2.3, 0), goal + Vector3(0.6, 1.1, 0) - entry * 0.4, 1.6, seconds)
	while walk.is_valid() and walk.is_running():
		if _skip or DialogueManager.skipping:
			walk.custom_step(60.0)
		await get_tree().process_frame
	hold_shot = false
	touring = false


## What the [E] prompt says for an interactable right now, or "" if there's nothing to do there.
func prompt_for(_id: String) -> String:
	return ""


func interact(_id: String) -> void:
	pass


func _unhandled_input(event: InputEvent) -> void:
	if touring:
		if (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_E, KEY_SPACE, KEY_ENTER]) \
				or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or Pad.pressed(event, JOY_BUTTON_A):
			_skip = true
			get_viewport().set_input_as_handled()
		return
	var asked: bool = (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E) \
		or (Pad.pressed(event, JOY_BUTTON_A) and not Pad.is_p2(event))
	if asked and nearest != "" and not DialogueManager.is_active():
		get_viewport().set_input_as_handled()  # so the same press doesn't also skip the first line
		player.thawed_at = Time.get_ticks_msec()  # the same button jumps
		if nearest == "stall":
			Fx.sfx("kettle", -8.0)
			shop_wanted.emit()
		elif nearest == "on":
			leave.emit({"road": visiting})
		elif nearest == "back":
			leave.emit({"place": get("stretch")} if visiting < 0 else {"road": visiting - 1, "back": true})
		elif visiting >= 0:
			_visit_talk(nearest)
		else:
			interact(nearest)


## The optional card holds translated text, so it is written again when the language changes.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and has_method("_refresh_optional"):
		call("_refresh_optional")


## Call every frame: finds the closest thing to interact with and shows the prompt.
func update_prompt() -> void:
	if Pad.coop() and player.who == "Momoras" and not amoras_body.is_out():
		momoras_body.give_control_to(amoras_body)  # player 2 is always Momoras
	nearest = ""
	if not DialogueManager.is_active() and fight == null and free_roam and not touring:
		var best := TALK_RANGE
		for id in interactables:
			if _prompt(id) == "":
				continue
			var d := _flat_distance(player.global_position, interactables[id].global_position)
			if d < best:
				best = d
				nearest = id
	prompt_panel.visible = nearest != ""
	if nearest != "":
		prompt.text = Pad.text("[E]  " + Lang.t(_prompt(nearest)))
	if visiting >= 0:
		optional_box.hide()
	coin_box.text = Lang.t("Sparks  %d") % GameState.coins
	coin_box.visible = free_roam and not touring and not DialogueManager.is_active()


func _prompt(id: String) -> String:
	match id:
		"stall":
			return "Warm up at the kettle"
		"on":
			return "Take the road north"
		"back":
			return "Take the road back"
	if visiting >= 0:
		return visits[id][0] if visits.has(id) else ""
	return prompt_for(id)


# --- coming back to a village whose act is over ---------------------------------------------------

## Puts the set the way its act left it and fills `visits`. Scenes override this. Nothing in a visit writes flags.
func settle() -> void:
	pass


## Someone, or a spot, to talk at during a visit.
func visit_at(id: String, node: Node3D, words: String, dialogue: String) -> void:
	node.show()
	interactables[id] = node
	visits[id] = [words, dialogue]


func marker(at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	add_child(n)
	return n


## A signpost you can take: "on" (north) or "back" (south).
func sign_at(id: String, at: Vector3, yaw: float) -> void:
	Village._signpost(self, at, yaw)
	interactables[id] = marker(at)


## main.gd calls this instead of play(), and waits for `leave`.
func visit(place: String) -> void:
	for id in interactables.keys():
		if id != "stall":
			interactables.erase(id)
	settle()
	sign_at("on", player.global_position + Vector3(-3.4, 0, -1.0), 20.0)
	if visiting > 4:
		sign_at("back", player.global_position + Vector3(-4.2, 0, 2.4), 60.0)
	arm_awakened()
	place_title(place)
	DialogueManager.cutscene(true)
	letterbox.emit(true)
	await _walk_in(Vector3(0, 0, 5.5))
	_skip = false
	DialogueManager.cutscene(false)
	letterbox.emit(false)
	amoras_body.frozen = false
	momoras_body.frozen = false
	_camera_home()


func _visit_talk(id: String) -> void:
	var at: Node3D = interactables[id]
	turn_toward(amoras, at.global_position, 0.3)
	turn_toward(momoras, at.global_position, 0.5)
	if brothers.values().has(at):
		turn_toward(at, player.global_position, 0.3)
	_frame(player.global_position, at.global_position, 1.1, 0.4)
	DialogueManager.start(visits[id][1])


## A name across the screen that comes and goes by itself.
func place_title(text: String, hold := 2.4) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", UiStyle.title_font())
	l.add_theme_font_size_override("font_size", 62)
	l.add_theme_color_override("font_color", UiStyle.CREAM)
	l.add_theme_color_override("font_outline_color", Color("7a3f2c"))
	l.add_theme_constant_override("outline_size", 12)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.offset_top = 120
	l.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(l, "modulate:a", 1.0, 1.0)
	t.tween_interval(hold)
	t.tween_property(l, "modulate:a", 0.0, 1.0)
	t.tween_callback(layer.queue_free)


## A kettle over a small fire with a bench beside it: where sparks are spent (ui/menu.gd shows the shop).
func stall(at: Vector3) -> void:
	var root := Node3D.new()
	root.position = at
	add_child(root)
	var k := MeshKit.new()
	var wood := Color("7a5238")
	var copper := Color("c9743f")
	for i in 7:
		var a := TAU * i / 7.0
		k.ball(Vector3(0.13, 0.09, 0.13), Vector3(sin(a) * 0.42, 0.06, cos(a) * 0.42), Color("8d8790"), Vector3(0, i * 40, 0), 0.0, 7)
	for i in 3:
		var a := TAU * i / 3.0
		var foot := Vector3(sin(a) * 0.62, 0, cos(a) * 0.62)
		k.limb(foot, Vector3(0, 1.55, 0), 0.035, 0.03, wood)
		k.limb(Vector3(sin(a + 0.5) * 0.3, 0.05, cos(a + 0.5) * 0.3), Vector3(-sin(a + 0.5) * 0.1, 0.16, -cos(a + 0.5) * 0.1), 0.05, 0.045, wood.darkened(0.2))
	k.cone(Vector3(0, 0.1, 0), Vector3(0, 0.55, 0), 0.17, Color("ff9a3d"), 0.8)
	k.cone(Vector3(0.08, 0.1, 0.04), Vector3(0.12, 0.38, 0.06), 0.1, Color("ffd27a"), 0.9)
	k.limb(Vector3(0, 1.5, 0), Vector3(0, 1.12, 0), 0.012, 0.012, Color("3a2c30"))
	k.ball(Vector3(0.24, 0.19, 0.24), Vector3(0, 0.86, 0), copper)
	k.ball(Vector3(0.12, 0.05, 0.12), Vector3(0, 1.03, 0), copper.lightened(0.2))
	k.limb(Vector3(0.18, 0.84, 0), Vector3(0.38, 1.0, 0), 0.05, 0.025, copper)
	k.box(Vector3(0.42, 0.09, 1.2), Vector3(1.15, 0.42, 0), wood.lightened(0.1))  # the bench, a mug on it
	for z in [-0.45, 0.45]:
		k.box(Vector3(0.34, 0.4, 0.1), Vector3(1.15, 0.2, z), wood)
	k.tube(0.06, 0.05, 0.12, Vector3(1.15, 0.53, 0.25), Color("e9dcc4"))
	k.build(MeshKit.toon(), root)
	var glow := OmniLight3D.new()
	glow.light_color = Color("ffb066")
	glow.light_energy = 0.9
	glow.omni_range = 4.5
	glow.position.y = 0.6
	root.add_child(glow)
	var block := CylinderShape3D.new()
	block.radius = 0.6
	solid(block, at + Vector3(0, 1, 0))
	interactables["stall"] = root


func build_brothers(amoras_at: Vector3, momoras_at: Vector3) -> void:
	amoras_body = _make_brother("Amoras", amoras_at)
	momoras_body = _make_brother("Momoras", momoras_at)
	amoras = amoras_body.body
	momoras = momoras_body.body
	amoras_body.partner = momoras_body
	momoras_body.partner = amoras_body
	momoras_body.controlled = false
	player = amoras_body
	amoras_body.cam.make_current()


func _build_ui() -> void:
	var ui := CanvasLayer.new()
	ui.layer = 6
	add_child(ui)
	ui.add_child(FighterBars.new(self))
	ui.add_child(MiniMap.new(self))
	coin_box = Label.new()
	coin_box.add_theme_stylebox_override("normal", UiStyle.pill())
	coin_box.add_theme_font_size_override("font_size", 18)
	coin_box.add_theme_color_override("font_color", UiStyle.GOLD)
	coin_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(coin_box)
	coin_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	coin_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	coin_box.offset_right = -36
	coin_box.offset_top = 24
	coin_box.hide()  # update_prompt() shows it; the Spire has no kettle and never does
	prompt_panel = PanelContainer.new()
	prompt_panel.add_theme_stylebox_override("panel", UiStyle.pill())
	prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(prompt_panel)
	prompt_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	prompt_panel.offset_bottom = -100
	prompt_panel.offset_top = -100
	prompt_panel.hide()
	prompt = Label.new()
	prompt.add_theme_font_size_override("font_size", 24)
	prompt_panel.add_child(prompt)

	fader = ColorRect.new()  # for the respawn fade
	fader.color = Color(0, 0, 0, 0)
	fader.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fader.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(fader)

	optional_box = UiStyle.card("OPTIONAL", VisualSpec.color("ui.optional", VisualSpec.color("ui.success", Color("a8f0c6"))), 17)
	optional_box.position = Vector2(36, 168)
	optional_label = optional_box.get_meta("label")
	ui.add_child(optional_box)
	optional_box.hide()


## Invisible posts around a clearing while a fight runs.
func ring_arena(on: bool, centre: Vector3, rx := 9.0, rz := 8.0) -> void:
	if arena_ring:
		arena_ring.queue_free()
		arena_ring = null
	if not on:
		return
	arena_ring = StaticBody3D.new()
	arena_ring.collision_layer = 4  # fight-only wall: characters bump into it, the camera ignores it
	add_child(arena_ring)
	for i in 40:
		var a := TAU * i / 40.0
		var cs := CollisionShape3D.new()
		var post := CylinderShape3D.new()
		post.radius = 0.8
		post.height = 3.0
		cs.shape = post
		cs.position = centre + Vector3(sin(a) * rx, 1.5, cos(a) * rz)
		arena_ring.add_child(cs)


## A two-shot from the side of whoever is talking to whom, on the side with the clearest view.
func _frame(a: Vector3, b: Vector3, seconds := 1.1, behind := 1.1) -> void:
	framing = true
	last_speaker = ""
	cuts = 0
	frame_mid = (a + b) / 2.0 + Vector3(0, 1.2, 0)
	var line := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	if line == Vector3.ZERO:
		line = Vector3.RIGHT
	var best := -INF
	for side in [line.cross(Vector3.UP), Vector3.UP.cross(line)]:
		var to: Vector3 = frame_mid + side * 3.5 - line * behind + Vector3(0, 0.45, 0)  # a bit behind the player: we see who they talk to
		var ray := PhysicsRayQueryParameters3D.create(frame_mid, to, 1)  # 1 = world
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		var clear: float = frame_mid.distance_to(hit["position"]) - 0.4 if hit else 3.7
		var score: float = clear + side.z * 0.4
		for who in [amoras_body, momoras_body]:  # not over the shoulder of someone who is only listening
			var at: Vector3 = who.global_position
			if minf(_flat_distance(at, a), _flat_distance(at, b)) > 0.3 and (at - frame_mid).dot(side) > 0.2:
				score -= 2.0
		if score > best:
			best = score
			frame_pos = frame_mid + (to - frame_mid).normalized() * clear
	_glide(frame_pos, frame_mid, seconds)


## The scene camera takes over from wherever the player's camera is, then glides.
func _glide(to: Vector3, look: Vector3, seconds: float) -> void:
	if camera_back:
		camera_back.kill()
	if not camera.current:
		camera.global_transform = player.cam.global_transform
		camera.fov = player.cam.fov
		look_point = camera.global_position - camera.global_basis.z * 6.0
		camera.make_current()
	create_tween().tween_property(camera, "fov", 50.0, seconds)
	move_camera(to, look, seconds)


## Right up to someone's face for a line that matters.
func _close_up(who: Node3D, distance: float, seconds: float) -> void:
	var head := rig_of(who).head_position()
	var out := (frame_pos - head) * Vector3(1, 0.2, 1)
	_glide(head + out.normalized() * distance, head, seconds)
	hold_shot = true


## Filmed like a conversation: the pair first, then a cut to whoever answers, and back to the pair now and then.
func _on_line_started(speaker: String) -> void:
	super(speaker)
	if coin_box:
		coin_box.hide()  # it sits where the skip button is
	var answers := last_speaker != "" and speaker != last_speaker
	last_speaker = speaker
	if hold_shot:
		hold_shot = false
	elif framing and answers and brothers.has(speaker) and rig_of(brothers[speaker]).head_position().distance_to(frame_mid) < 5.0:
		var head := rig_of(brothers[speaker]).head_position()
		cuts += 1
		if cuts % 3 == 0:
			shot(frame_pos, frame_mid.lerp(head, 0.25), 0.25, 5.0)
		else:
			shot(frame_pos.lerp(head, 0.36), frame_mid.lerp(head, 0.8) - Vector3(0, 0.12, 0), 0.25, 5.0)
		hold_shot = false
	elif framing and brothers.has(speaker):
		var head := rig_of(brothers[speaker]).head_position()
		if head.distance_to(frame_mid) < 5.0:  # not for voices from far away
			_glide(frame_pos.lerp(head, 0.15), frame_mid.lerp(head, 0.35), 0.9)


## Glide back behind the player.
func _camera_home() -> void:
	if not camera.current:
		return
	if camera_tween:
		camera_tween.kill()
	if camera_back:
		camera_back.kill()
	if DialogueManager.skipping:
		player.cam.make_current()
		return
	var from := camera.global_transform
	var fov := camera.fov
	camera_back = create_tween()
	camera_back.tween_method(func(k: float):
		camera.global_transform = from.interpolate_with(player.cam.global_transform, k)
		camera.fov = lerpf(fov, player.cam.fov, k), 0.0, 1.0, 0.6).set_trans(Tween.TRANS_SINE)
	camera_back.tween_callback(func(): player.cam.make_current())


# --- staging and losing --------------------------------------------------------------------------

func _say(id: String) -> void:
	DialogueManager.start(id)
	await DialogueManager.finished


func latch_hint() -> String:
	if player.who == "Amoras" and player.partner.state == Brother.S.LATCHED:
		return "[I]  Clinch: pull it off Momoras!"
	return ""


## No game over: fade out, `clear` the fight away, both brothers back on their feet and walking up to `at` from
## `entry` away while it fades back in.
func respawn(at: Vector3, clear: Callable, entry := Vector3(0, 0, 4.5)) -> void:
	DialogueManager.cutscene(true)
	letterbox.emit(true)
	await create_tween().tween_property(fader, "color:a", 1.0, 0.8).finished
	clear.call()
	GameState.retries += 1
	_place(amoras_body, at, at + Vector3(0, 0, -4))
	_place(momoras_body, at + Vector3(1.6, 0, 0.6), at + Vector3(0, 0, -4))
	await DialogueManager.beat(0.4)
	create_tween().tween_property(fader, "color:a", 0.0, 0.8)
	await _walk_in(entry)
	for b in [amoras_body, momoras_body]:
		b.frozen = false
	player.cam.make_current()
	_skip = false
	DialogueManager.cutscene(false)
	await _say(retry_id)


## On: letterbox, nobody moves, any fight waits, scene camera. Off: back to the player.
func cutscene(on: bool) -> void:
	free_roam = not on
	if on:
		Pad.zoom = 1.0
	letterbox.emit(on)
	amoras_body.frozen = on
	momoras_body.frozen = on
	if fight:
		fight.suspended = on
	if not on:
		player.cam.make_current()


## Before a boss fight: low, close, with its name. Can be skipped.
func boss_card(boss: Enemy) -> void:
	DialogueManager.cutscene(true)
	place_title(boss.kind, 0.6)
	var head := boss.visual.head_position()
	var out := ((player.global_position - boss.global_position) * Vector3(1, 0, 1)).normalized()
	var away := maxf(head.y * 1.15, 2.4)
	shot(head + out.rotated(Vector3.UP, 0.4) * away - Vector3(0, head.y * 0.45, 0), head - Vector3(0, head.y * 0.12, 0), away * 0.25, 2.6)
	Fx.sfx("drain", -4.0, 0.7)
	var left := 2.4
	while left > 0.0 and not DialogueManager.skipping:
		await get_tree().process_frame
		left -= 0.0 if get_tree().paused else get_process_delta_time()
	hold_shot = false
	DialogueManager.cutscene(false)


## The last hit of a won fight, slowly and from close by. The camera goes home unless the story took it meanwhile.
func finisher(foe: Enemy) -> void:
	if not free_roam or DialogueManager.is_active():
		return
	var at := foe.global_position
	var out := ((player.cam.global_position - at) * Vector3(1, 0, 1)).normalized()
	Fx.slow(0.9)
	var tall := maxf(foe.visual.head_position().y - at.y, 1.4)
	shot(at + out * (1.6 + tall * 1.8) + Vector3(0, tall * 1.15, 0), at + Vector3(0, tall * 0.55, 0), 0.7, 1.0)
	hold_shot = false
	await get_tree().create_timer(0.9, false).timeout
	if free_roam and not DialogueManager.is_active() and not DialogueManager.in_cutscene:
		_camera_home()


## Cut to a camera position looking at `target`, creeping closer over `seconds`.
func shot(from: Vector3, target: Vector3, creep: float, seconds: float) -> void:
	if camera_back:
		camera_back.kill()
	camera.fov = 50
	camera.make_current()
	move_camera(from, target, 0.0)
	move_camera(from.move_toward(target, creep), target, seconds)
	hold_shot = true


func _place(b: Brother, pos: Vector3, look_at_pos: Vector3) -> void:
	b.revive()
	b.global_position = pos
	var d := look_at_pos - pos
	b.body.rotation.y = atan2(d.x, d.z)


## From Act 3 on the brothers arrive awakened and armed, with whatever Snooze Fields gave them.
func arm_awakened() -> void:
	for b in [amoras_body, momoras_body]:
		b.awakened = true
	amoras_body.visual.give_weapon(CharacterLooks.sword(), 0.15, 1.0)
	momoras_body.visual.give_weapon(CharacterLooks.spear(), 0.9, 1.6)
	amoras_body.trail_color = Color("ff8a2a")
	momoras_body.trail_color = Color("4d9dff")
	amoras_body.visual.set_weapon_glow(Color("ff8a2a"), 0.3)
	momoras_body.visual.set_weapon_glow(Color("4d9dff"), 0.3)
	if GameState.flags.get("silent_sunflower_done", false):  # Thundervein, from Snooze Fields
		momoras_body.charged = true
		momoras_body.trail_color = Color("9fd0ff")
		momoras_body.visual.set_weapon_glow(Color("4d9dff"), 1.0)


# --- cutscene beats (cues from dialogue.json) ----------------------------------------------------


func walk_to(node: Node3D, target: Vector3, seconds: float) -> Tween:
	turn_toward(node, target, 0.25)
	var t := create_tween()
	t.set_parallel()
	t.tween_property(node, "position:x", target.x, seconds)
	t.tween_property(node, "position:z", target.z, seconds)
	t.set_parallel(false)
	return t


## Moves a prop into someone's left hand; whoever had it lowers their arms.
func _hold(prop: Node3D, who: Node3D, at: Vector3) -> void:
	for other in brothers.values():
		if other.is_ancestor_of(prop):
			rig_of(other).stance = "idle"
	var rig := rig_of(who)
	prop.reparent(rig.grip, false)
	prop.position = at
	prop.rotation = Vector3.ZERO
	prop.show()
	rig.stance = "carry"


func _make_brother(who: String, pos: Vector3) -> Brother:
	var b := Brother.new()
	b.who = who
	b.body = character(who, Vector3.ZERO, 180, b)
	b.cam_distance = 6.8
	b.cam_pitch = -21
	b.position = pos
	add_child(b)
	b.swapped.connect(_on_swapped)
	return b


func _on_swapped(to: Brother) -> void:
	player = to


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- dialogue camera ------------------------------------------------------------------------------
