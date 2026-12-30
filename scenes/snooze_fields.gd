extends FreeRoamScene
## Act 2 — Snooze Fields (village 2). Free roam from the start:
##   Sir Napsalot (riddle) -> flower puzzle Sun, Teacup, Bell -> wake him (gentle / grumpy) -> Ember of Warmth
##   -> straw-dummy mastery of Hearth Surge and Thunderclap. Any time before the boss: Marrow, the silent
##   sunflower (Thundervein) and the dream-seed (Healing Dreamflower). Then walk north: the Drowseman
##   (scenes/drowseman_fight.gd). Afterwards the colour comes back and play() returns.

signal act_done

const START := Vector3(0, 0, 11)
const NAP_POS := Vector3(0, 0, -5)
const FLOWERS := {"sun": Vector3(-7, 0, -3), "teacup": Vector3(7, 0, -4), "bell": Vector3(0, 0, -12)}
const ORDER := ["sun", "teacup", "bell"]
const MARROW_POS := Vector3(-8.5, 0, 5.5)
const GARDEN_POS := Vector3(-10.5, 0, 8.5)
const SILENT_POS := Vector3(10.5, 0, 6)
const DUMMY_SPOTS := [Vector3(-3.2, 0, 1.0), Vector3(3.2, 0, 1.0)]
const BOSS_Z := -19.0                  # walking north of this wakes the Drowseman
const ARENA := Vector3(0, 0, -29)
const RESPAWN := Vector3(3, 0, 1)
const MAP_ORIGIN := Vector2(-256, -256)  # corner of the drain map: 256 px of 2 m
const EMBER := Color("ff9b3d")

var napsalot: Node3D
var marrow: Node3D
var silent: Node3D
var nap_solid: StaticBody3D
var sprout: Node3D
var flowers := {}        # id -> Node3D
var lit: Array = []      # flowers lit so far
var boss_fight: DrowsemanFight
var busy := false        # a scripted beat (waking, mastery, boss, aftermath) owns the scene
var drain_mats: Array[ShaderMaterial] = []


func build() -> void:
	free_roam = true
	env = dream_light(0.014, Vector3(-30, -34, 0))
	_build_field()
	_build_npcs()
	_build_quest_props()
	_build_brothers()
	_build_ui()
	boss_fight = DrowsemanFight.new()
	boss_fight.town = self
	add_child(boss_fight)
	camera.fov = 50
	move_camera(Vector3(34, 24, 34), Vector3(-30, 6, -40), 0.0)  # where the arrival pan starts
	camera.fov = 62
	camera.make_current()
	DialogueManager.started.connect(_on_dialogue_started)
	DialogueManager.finished.connect(_on_dialogue_finished)


func play() -> void:
	await vista_pan(Vector3(34, 24, 34), Vector3(-30, 6, -40), Vector3(7, 9, 24), Vector3(0, 3, -14))
	DialogueManager.start("SNZ_ARRIVE")
	await DialogueManager.finished
	_camera_home()
	await act_done


## After Act 2: the colour is back, the knight is awake, Marrow's garden is still there.
func settle() -> void:
	for m in drain_mats:
		m.set_shader_parameter("drain_amount", 0.0)
	env.fog_density = 0.0035
	marrow.hide()
	sprout.show()
	visit_at("garden", marker(GARDEN_POS), "Look at Marrow's garden", "VIS_SNZ_MARROW")
	rig_of(napsalot).asleep = false
	rig_of(napsalot).relax(0.0)
	if GameState.flags.get("hollow_keeper_sealed", false):
		napsalot.hide()
		nap_solid.queue_free()
	else:
		visit_at("napsalot", napsalot, "Talk to Sir Napsalot", "VIS_SNZ_NAPSALOT")


# --- interactions -------------------------------------------------------------------------------

func boss_started() -> bool:
	return GameState.flags.get("drowseman_seen", false)


func awake() -> bool:
	return GameState.flags.get("napsalot_gentle", false) or GameState.flags.get("napsalot_grumpy", false)


func prompt_for(id: String) -> String:
	var f := GameState.flags
	if busy:
		return ""
	match id:
		"napsalot":
			if not f.get("napsalot_met", false):
				return "Talk to Sir Napsalot"
			if lit.size() == ORDER.size() and not awake():
				return "Wake Sir Napsalot"
		"sun", "teacup", "bell":
			if f.get("napsalot_met", false) and lit.size() < ORDER.size() and not lit.has(id):
				return "Touch the %s flower" % id.capitalize()
		"marrow":
			if not f.get("marrow_met", false) and not boss_started():
				return "Talk to Marrow"
		"silent":
			if not f.get("silent_sunflower_done", false):
				return "Investigate the silent sunflower"
		"garden":
			if f.get("marrow_met", false) and not f.get("marrow_garden_done", false) and not f.get("marrow_dead", false):
				return "Plant the dream-seed"
	return ""


func interact(id: String) -> void:
	if DialogueManager.is_active() or prompt_for(id) == "":
		return
	match id:
		"napsalot":
			if not GameState.flags.get("napsalot_met", false):
				GameState.flags["napsalot_met"] = true
				_talk(napsalot, "SNZ_NAPSALOT")
			else:
				_wake()
		"sun", "teacup", "bell":
			_touch_flower(id)
		"marrow":
			_talk(marrow, "SNZ_MARROW")
		"silent":
			_talk(silent, "SNZ_SILENT")
		"garden":
			_talk(marrow, "SNZ_GARDEN")


func _talk(npc: Node3D, dialogue_id: String) -> void:
	if npc == marrow:
		turn_toward(marrow, player.global_position, 0.3)
	turn_toward(amoras, npc.global_position, 0.3)
	turn_toward(momoras, npc.global_position, 0.5)
	_frame(player.global_position, npc.global_position)
	DialogueManager.start(dialogue_id)


## Sun, Teacup, Bell. A wrong one puts them all out, except that Momoras's static can pop the Bell early.
func _touch_flower(id: String) -> void:
	var early: bool = id == "bell" and player == momoras_body and not lit.has("bell")
	var next: String = ORDER.filter(func(f): return not lit.has(f))[0]
	if id != next and not early:
		for f in lit:
			_light(f, false)
		lit.clear()
		Fx.sfx("block", -4.0, 0.6)
		Fx.dust(self, FLOWERS[id], 3.0)
		return
	lit.append(id)
	_light(id, true)
	if early and id != next:
		Fx.ring(self, FLOWERS[id], Color("9fd8ff"), 2.4, 0.5, true)
		Fx.sfx("static", -6.0)
	_talk(flowers[id], "SNZ_FLOWER_" + id.to_upper())


func _light(id: String, on: bool) -> void:
	var f: Node3D = flowers[id]
	var mat: ShaderMaterial = f.get_meta("mat")
	mat.set_shader_parameter("glow", 0.7 if on else 0.0)
	(f.get_meta("light") as OmniLight3D).light_energy = 1.6 if on else 0.0
	if on:
		Fx.burst(self, f.position + Vector3(0, 1.6, 0), f.get_meta("color"), 2.0)
		Fx.sfx("chime", -6.0, [1.0, 1.25, 1.5][ORDER.find(id)])


func _wake() -> void:
	busy = true
	_talk(napsalot, "SNZ_WAKE")
	await DialogueManager.finished
	var gentle: bool = GameState.flags.get("napsalot_gentle", false)
	if not gentle:  # the bucket
		var head := rig_of(napsalot).head_position()
		Fx.burst(self, head + Vector3(0, 0.8, 0), Color("7fc4ff"), 6.0)
		Fx.ring(self, NAP_POS, Color("7fc4ff"), 2.8, 0.6)
		Fx.sfx("hit", -2.0, 0.6)
		await get_tree().create_timer(0.6, false).timeout
	_frame(player.global_position, napsalot.global_position)
	DialogueManager.start("SNZ_WAKE_GENTLE" if gentle else "SNZ_WAKE_GRUMPY")
	await DialogueManager.finished
	GameState.flags["ember_of_warmth"] = true
	await _mastery()
	busy = false
	_refresh_optional()


## Napsalot's lesson: each brother lands his awakened move on a straw dummy.
func _mastery() -> void:
	var dummies: Array = []
	for spot in DUMMY_SPOTS:
		var e := Enemy.new()
		e.kind = "Dummy"
		e.position = spot
		e.body = character("Dummy", Vector3.ZERO, 0, e)
		add_child(e)
		Fx.dust(self, spot, 4.0)
		dummies.append(e)
	_frame(player.global_position, napsalot.global_position)
	DialogueManager.start("SNZ_MASTERY")
	await DialogueManager.finished
	fight = Combat.new([amoras_body, momoras_body], dummies)
	fight.hold_attacks = true
	fight.no_loss = true
	add_child(fight)
	var done := {}
	while done.size() < 2:
		await get_tree().physics_frame
		for e in dummies:
			done.merge(e.struck)
		var want := "Amoras" if not done.has("Amoras") else "Momoras"
		var move_name: String = Brother.MOVES[want]["surge"]["name"]
		fight.hint = ("[U]  " + Lang.t(move_name)) if player.who == want else Lang.t("[Q]  Swap to %s for %s") % [Lang.t(want), Lang.t(move_name)]
	fight.finish(true)
	fight = null
	GameState.flags["surge_mastered"] = true
	await get_tree().create_timer(0.8, false).timeout
	for e in dummies:
		Fx.dust(self, e.global_position, 4.0)
		e.queue_free()
	brothers.erase("Dummy")
	_frame(player.global_position, napsalot.global_position)
	DialogueManager.start("SNZ_MASTERY_DONE")
	await DialogueManager.finished
	_next_objective()


func _next_objective() -> void:
	if not GameState.flags.get("surge_mastered", false) or boss_started():
		return
	GameState.set_objective("Face the Drowseman, north of the field." if GameState.flags.get("marrow_met", false)
		else "Talk to Marrow.")


func _on_dialogue_started(_id: String) -> void:
	amoras_body.frozen = true
	momoras_body.frozen = true
	prompt_panel.hide()


func _on_dialogue_finished(id: String) -> void:
	amoras_body.frozen = not free_roam
	momoras_body.frozen = not free_roam
	framing = false
	if free_roam:
		_camera_home()
	if id == "SNZ_MARROW":
		_next_objective()
	_refresh_optional()


func _refresh_optional() -> void:
	var f := GameState.flags
	var lines: Array[String] = []
	if f.get("marrow_met", false) and not busy:
		if not f.get("silent_sunflower_done", false):
			lines.append("· Find the silent sunflower")
		if not f.get("marrow_garden_done", false) and not f.get("marrow_dead", false):
			lines.append("· Plant Marrow's dream-seed")
	var changed := optional_label.text != "\n".join(lines.map(Lang.t))
	optional_label.text = "\n".join(lines.map(Lang.t))
	optional_box.visible = not lines.is_empty()
	if changed and optional_box.visible:
		UiStyle.slide_in(optional_box)


func _process(_delta: float) -> void:
	if not busy and fight == null and awake() and GameState.flags.get("surge_mastered", false) \
			and GameState.flags.get("marrow_met", false) and not GameState.flags.get("drowseman_defeated", false) \
			and player.global_position.z < BOSS_Z and not DialogueManager.is_active():
		_boss()
	update_prompt()


func _boss() -> void:
	busy = true
	optional_box.hide()
	if await boss_fight.run():
		await _aftermath()
		act_done.emit()
	else:
		await _respawn()
		busy = false
		_refresh_optional()


func _respawn() -> void:
	retry_id = "SNZ_RETRY"
	var clear := func():
		boss_fight.clear()
		if not GameState.flags.get("marrow_dead", false):  # he walks home, garden still open
			marrow.position = MARROW_POS
			marrow.rotation_degrees.y = 115
	await respawn(RESPAWN, clear, Vector3(0, 0, 7))


## The Drowseman is down: colour comes back, Napsalot comes over, the road goes to Porcelain.
func _aftermath() -> void:
	GameState.flags["drowseman_defeated"] = true
	GameState.set_objective("")
	cutscene(true)
	_place(amoras_body, ARENA + Vector3(-1.2, 0, 4.3), ARENA)
	_place(momoras_body, ARENA + Vector3(1.2, 0, 4.5), ARENA)
	shot(ARENA + Vector3(6, 4.5, 11), ARENA + Vector3(0, 0.5, 0), 1.5, 9.0)
	var back := create_tween().set_parallel()
	for m in drain_mats:
		back.tween_property(m, "shader_parameter/drain_amount", 0.0, 6.0)
	back.tween_property(env, "fog_density", 0.0035, 6.0)
	Fx.sfx("awaken", -4.0, 0.8)
	await back.finished
	napsalot.position = ARENA + Vector3(5.5, 0, 5.0)
	walk_to(napsalot, ARENA + Vector3(2.9, 0, 2.2), 2.0).tween_callback(turn_toward.bind(napsalot, ARENA, 0.3))
	for b in [amoras_body, momoras_body]:
		b.visual.mood("sad")
	shot(ARENA + Vector3(-2.6, 2.0, 7.6), ARENA + Vector3(0.4, 1.2, 2.0), 0.8, 12.0)
	await get_tree().create_timer(2.2, false).timeout
	for id in ["SNZ_AFTER", "SNZ_AFTER_GENTLE" if GameState.flags.get("napsalot_gentle", false) else "SNZ_AFTER_GRUMPY",
			"SNZ_PORCELAIN"]:
		DialogueManager.start(id)
		await DialogueManager.finished
	GameState.flags["napsalot_joined"] = true
	await get_tree().create_timer(1.5, false).timeout


# --- staging ------------------------------------------------------------------------------------

## Cut to a camera position looking at `target`, creeping closer over `seconds`.
func shot(from: Vector3, target: Vector3, creep: float, seconds: float) -> void:
	if camera_back:
		camera_back.kill()
	camera.fov = 50
	camera.make_current()
	move_camera(from, target, 0.0)
	move_camera(from.move_toward(target, creep), target, seconds)


func _on_cue(beat: String) -> void:
	match beat:
		"napsalot_wakes":
			rig_of(napsalot).asleep = false
			rig_of(napsalot).relax(3.0)
			Fx.dust(self, NAP_POS, 5.0)
			turn_toward(napsalot, player.global_position, 1.0)
		"give_ember":
			_give_ember()
		"thundervein":
			momoras_body.charged = true
			momoras_body.trail_color = Color("9fd0ff")
			momoras_body.visual.set_weapon_glow(Color("4d9dff"), 1.0)
			Fx.ring(self, momoras_body.global_position, Color("4d9dff"), 3.0, 0.6, true)
			Fx.burst(self, momoras_body.global_position + Vector3(0, 1.6, 0), Color("9fd0ff"), 4.0)
			Fx.sfx("thunderclap", -8.0, 1.3)
		"plant_seed":
			sprout.show()
			sprout.scale = Vector3.ONE * 0.05
			create_tween().tween_property(sprout, "scale", Vector3.ONE, 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			Fx.burst(self, GARDEN_POS + Vector3(0, 0.4, 0), Color("a8f0c6"), 2.0)
			Fx.sfx("chime", -6.0, 1.3)
		"marrow_runs", "marrow_struck", "marrow_still":
			boss_fight.cue(beat)


## The warmth he kept floats over to Amoras.
func _give_ember() -> void:
	var k := MeshKit.new()
	k.ball(Vector3.ONE * 0.14, Vector3.ZERO, EMBER, Vector3.ZERO, 1.0)
	var ember := Node3D.new()
	k.build(MeshKit.toon(), ember)
	var glow := OmniLight3D.new()
	glow.light_color = EMBER
	glow.light_energy = 1.8
	glow.omni_range = 4.0
	ember.add_child(glow)
	var from := NAP_POS + Vector3(0, 2.6, 0.8)
	ember.position = from
	add_child(ember)
	Fx.sfx("chime", -4.0, 0.8)
	var to := amoras_body.global_position + Vector3(0, 1.1, 0)
	var t := create_tween()
	t.tween_method(func(q: float): ember.position = from.lerp(to, q) + Vector3.UP * sin(q * PI) * 1.2, 0.0, 1.0, 1.7)
	t.tween_callback(func(): Fx.burst(self, to, EMBER, 2.0))
	t.tween_callback(ember.queue_free)


# --- building -----------------------------------------------------------------------------------

## Vivid south-west, drained north and east (the Drowseman's half), on the same drain shader as Emberfall.
func _build_field() -> void:
	var image := Image.create(256, 256, false, Image.FORMAT_L8)
	for x in 256:
		for z in 256:
			var p := MAP_ORIGIN + Vector2(x + 0.5, z + 0.5) * 2.0
			var edge := sin(p.y * 0.45) * 2.0 + sin(p.x * 0.7) * 1.5
			var v := maxf(smoothstep(4.0, 9.0, p.x + edge), smoothstep(16.0, 22.0, -p.y + edge))
			v *= 1.0 - smoothstep(110.0, 180.0, p.length())  # the far hills still have their colour
			image.set_pixel(x, z, Color(v, v, v))
	var map := ImageTexture.create_from_image(image)
	var ground_mat := ground_material(Color("b0a654"), Color("8a9a4a"))
	var path_mat := ground_material(Color("cfa67c"), Color("b98e68"), 0.6)
	drain_mats = [_foliage(), ground_mat, path_mat]
	for m in drain_mats:
		m.set_shader_parameter("drain_map", map)
		m.set_shader_parameter("map_origin", MAP_ORIGIN)
		m.set_shader_parameter("map_size", 512.0)
		m.set_shader_parameter("drain_amount", 1.0)  # must exist before it can be tweened
	var lift := func(x: float, z: float) -> float:
		return smoothstep(34.0, 66.0, Vector2(x, z - clampf(z, -34.0, 6.0)).length()) * hills(x, z)
	land = lift
	ground(lift, ground_mat)
	solid(WorldBoundaryShape3D.new(), Vector3.ZERO)
	# The road: in from the south, through the field, past the arena and on toward Porcelain.
	Vista.path(self, [Vector3(2, 0, 70), Vector3(-2, 0, 36), Vector3(0, 0, 17), Vector3(0.6, 0, 9), Vector3(0, 0, 1),
		Vector3(-0.4, 0, -8), Vector3(0, 0, -16), Vector3(0.5, 0, -24), Vector3(0, 0, -36), Vector3(-3, 0, -50),
		Vector3(5, 0, -80), Vector3(-6, 0, -130), Vector3(10, 0, -200)], 3.4, path_mat, lift)
	# Giant sunflowers in rows all around; the walkable middle stays clear, and so does the camera's side (south).
	var clear := func(p: Vector3) -> bool:
		return (absf(p.x) < 25.0 and p.z > -43.0 and p.z < 16.0) or (p.z >= 14.0 and p.z < 42.0 and absf(p.x) < 27.0) \
			or (p.z >= 16.0 and absf(p.x) < 4.0) or (p.z < -40.0 and absf(p.x) < 5.0)
	sunflowers(Rect2(-60, -84, 120, 142), clear, Vector3(0, 0, -8), 57, lift, 0.3)
	far_field(240.0, 5.5, func(p: Vector3) -> int:
		return 0 if (p.x > -60.0 and p.x < 60.0 and p.z > -84.0 and p.z < 58.0) or absf(p.x) < 8.0 else 1, 79, lift)
	var i := 0
	for spot in [Vector3(-19, 0, -13), Vector3(19, 0, -14), Vector3(-19, 0, -34), Vector3(19, 0, -30), Vector3(19, 0, -2)]:
		sunflowers(Rect2(spot.x - 2, spot.z - 2, 4, 4), func(_p: Vector3) -> bool: return false, Vector3(0, 0, spot.z), 60 + i)
		i += 1
	grass(Rect2(-34, -56, 68, 84), 6000, func(p: Vector3) -> bool: return absf(p.x) < 1.9, 41, Color("93a04a"), lift)
	_approach()
	_dead_ground()
	Vista.horizon(self, 11)
	Vista.shafts(self, Vector3(-10, 0, 0), Vector2(18, 14), 7)
	Vista.birds(self, Vector3(0, 32, -30), 46.0)
	Vista.critters(self, Vector3(-4, 0, 0), Vector2(18, 14), 28)
	Vista.critters(self, Vector3(0, 0, -30), Vector2(16, 10), 14, 8, Color("9a78ff"))  # violet ones over the grey
	Vista.lanterns(self, [Vector3(-16, 3.5, 9), Vector3(-19, 4.5, -4), Vector3(17, 4, 10), Vector3(21, 3.5, -20), Vector3(-22, 5, -24)])
	Fx.motes(self, Vector3(0, 2.2, 0), Vector3(20, 2.2, 14), Color("ffe0a0"), 60)
	Fx.motes(self, Vector3(0, 2.2, -28), Vector3(13, 2.2, 12), Color("e6d0ff"), 35)
	Fx.motes(self, Vector3(0, 7.0, -10), Vector3(36, 5.0, 32), Color("ffd98a"), 60)
	for wall in [[Vector3(-23.5, 2, -13), Vector3(1, 4, 62)], [Vector3(23.5, 2, -13), Vector3(1, 4, 62)],
			[Vector3(0, 2, 17.5), Vector3(48, 4, 1)], [Vector3(0, 2, -42), Vector3(48, 4, 1)]]:
		var box := BoxShape3D.new()
		box.size = wall[1]
		solid(box, wall[0])
	Vista.hedge(self, [Vector3(-24, 0, -43), Vector3(-24, 0, -13), Vector3(-24, 0, 18), Vector3(-5, 0, 19)], 9)
	Vista.hedge(self, [Vector3(5, 0, 19), Vector3(24, 0, 18), Vector3(24, 0, -13), Vector3(24, 0, -43), Vector3(5, 0, -43)], 10)
	Vista.hedge(self, [Vector3(-24, 0, -43), Vector3(-5, 0, -43)], 12)


## The drained half isn't empty: grey stones and broken stalks, low enough to fight over.
func _dead_ground() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var k := MeshKit.new()
	k.ball(Vector3(0.34, 0.2, 0.28), Vector3(0, 0.05, 0), Color("77716e"), Vector3(0, 0, 8), 0.0, 8)
	k.ball(Vector3(0.18, 0.12, 0.2), Vector3(0.4, 0.04, 0.15), Color("8a8480"), Vector3.ZERO, 0.0, 7)
	k.limb(Vector3(-0.3, 0, 0), Vector3(-0.42, 0.62, 0.1), 0.045, 0.03, Color("6d6660"), 0.0, 5)
	k.limb(Vector3(-0.42, 0.62, 0.1), Vector3(-0.1, 0.5, 0.2), 0.03, 0.02, Color("6d6660"), 0.0, 5)
	var spots: Array[Transform3D] = []
	for i in 260:
		var p := Vector3(rng.randf_range(-22, 23), 0, rng.randf_range(-41, 15))
		if (p.x < 7.0 and p.z > -18.0) or absf(p.x) < 2.5:
			continue
		spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.5, 1.3)), p))
	scatter(k.to_mesh(), spots, set_material()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The long way to the Drowseman: flowers taller than houses down both sides and a great root arch over the road.
func _approach() -> void:
	var giants: Array[Transform3D] = []
	for spot in [Vector3(-6.5, 0, -16), Vector3(6.5, 0, -16.5), Vector3(-9, 0, -21), Vector3(9, 0, -20.5),
			Vector3(-13, 0, -25), Vector3(13.5, 0, -24), Vector3(-15, 0, -40), Vector3(15, 0, -39), Vector3(-7, 0, -46), Vector3(7, 0, -47)]:
		giants.append(Transform3D(Basis(Vector3.UP, atan2(-spot.x, 4.0)).scaled(Vector3.ONE * 2.1), spot))
	scatter(_flower_mesh(true), giants, _foliage())
	var k := MeshKit.new()
	var bark := Color("6b4a36")
	var last := Vector3(-8, 0, -16.5)
	for i in range(1, 13):
		var a := PI * i / 12.0
		var p := Vector3(-8.0 * cos(a), 8.0 * sin(a), -16.5 + sin(i * 2.1) * 0.5)
		k.limb(last, p, 0.55 - 0.25 * sin(a), 0.55 - 0.25 * sin(a + PI / 12.0), bark, 0.0, 8)
		if i % 2 == 0 and i < 12:
			k.limb(p, p + Vector3(sin(i) * 0.9, 1.1, cos(i) * 0.6), 0.14, 0.02, bark, 0.0, 5)
			k.ball(Vector3.ONE * 0.16, p + Vector3(0, -0.8, 0), Color("b48cff"), Vector3.ZERO, 0.8, 8)
			k.limb(p, p + Vector3(0, -0.7, 0), 0.015, 0.015, bark, 0.0, 4)
		last = p
	k.build(set_material(), self)


func _build_npcs() -> void:
	napsalot = character("Sir Napsalot", NAP_POS, 0)
	rig_of(napsalot).pose("doze")
	rig_of(napsalot).asleep = true
	interactables["napsalot"] = napsalot
	var body := CylinderShape3D.new()
	body.radius = 0.9
	body.height = 3.0
	nap_solid = solid(body, NAP_POS + Vector3(0, 1.5, 0))
	marrow = character("Marrow", MARROW_POS, 115)
	interactables["marrow"] = marrow


func _build_brothers() -> void:
	build_brothers(START, START + Vector3(1.6, 0, 0.9))
	stall(Vector3(4.6, 0, 10.0))
	for b in [amoras_body, momoras_body]:
		b.awakened = true
	# What they carried out of Emberfall: their weapons, still faintly lit.
	amoras_body.visual.give_weapon(CharacterLooks.sword(), 0.15, 1.0)
	momoras_body.visual.give_weapon(CharacterLooks.spear(), 0.9, 1.6)
	amoras_body.trail_color = Color("ff8a2a")
	momoras_body.trail_color = Color("4d9dff")
	amoras_body.visual.set_weapon_glow(Color("ff8a2a"), 0.3)
	momoras_body.visual.set_weapon_glow(Color("4d9dff"), 0.3)


func _build_quest_props() -> void:
	for id in FLOWERS:
		_build_flower(id)
	# Marrow's shed and garden plot.
	var k := MeshKit.new()
	var wood := Color("8a5a38")
	k.box(Vector3(3.0, 1.9, 2.4), Vector3(-13.5, 0.95, 3.5), wood)
	for x in 7:
		k.box(Vector3(0.05, 1.9, 0.06), Vector3(-14.9 + x * 0.47, 0.95, 4.72), wood.darkened(0.25))
	k.prism(Vector3(3.6, 1.1, 2.9), Vector3(-13.5, 2.45, 3.5), Color("a3453a"))
	k.box(Vector3(0.8, 1.3, 0.06), Vector3(-13.0, 0.65, 4.73), Color("4a3226"))
	k.box(Vector3(2.6, 0.12, 2.0), GARDEN_POS + Vector3(0, 0.06, 0), Color("6b4a30"))
	for i in 4:
		k.box(Vector3(2.4, 0.08, 0.18), GARDEN_POS + Vector3(0, 0.14, -0.7 + i * 0.47), Color("52361f"))
	k.build(set_material(), self)
	var shed := BoxShape3D.new()
	shed.size = Vector3(3.0, 2.0, 2.4)
	solid(shed, Vector3(-13.5, 1.0, 3.5))
	var plot := Node3D.new()
	plot.position = GARDEN_POS
	add_child(plot)
	interactables["garden"] = plot
	sprout = Node3D.new()
	sprout.position = GARDEN_POS + Vector3(0, 0.12, 0)
	add_child(sprout)
	var s := MeshKit.new()
	s.limb(Vector3.ZERO, Vector3(0, 0.55, 0), 0.04, 0.025, Color("6fae4a"))
	for side in [-1, 1]:
		s.ball(Vector3(0.18, 0.03, 0.09), Vector3(side * 0.15, 0.36, 0), Color("8fd060"), Vector3(0, 0, side * 24))
	s.ball(Vector3.ONE * 0.1, Vector3(0, 0.62, 0), Color("a8f0c6"), Vector3.ZERO, 0.8)
	s.build(MeshKit.toon(), sprout)
	sprout.hide()
	# The silent sunflower: neither yellow nor grey.
	silent = Node3D.new()
	silent.position = SILENT_POS
	add_child(silent)
	var f := MeshKit.new()
	var pale := Color("cfe4ff")
	f.limb(Vector3.ZERO, Vector3(0, 1.55, 0), 0.07, 0.05, Color("7f9aa0"))
	for i in 14:
		var a := TAU * i / 14.0
		f.ball(Vector3(0.09, 0.3, 0.035), Vector3(sin(a) * 0.45, 1.65 + cos(a) * 0.45, 0.02), pale, Vector3(0, 0, -rad_to_deg(a)), 0.45)
	f.ball(Vector3(0.28, 0.28, 0.1), Vector3(0, 1.65, 0.06), Color("4a5a80"))
	f.build(MeshKit.toon(), silent)
	var hum := Fx.particles(Color("9fd0ff"), 8, 0.8, 0.05)
	hum.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	hum.emission_sphere_radius = 0.6
	hum.position.y = 1.65
	silent.add_child(hum)
	interactables["silent"] = silent


## Three waist-to-head-high flowers, each with its own head: a sun, a teacup, a bell.
func _build_flower(id: String) -> void:
	var color: Color = {"sun": Color("ffd84d"), "teacup": Color("f4b8c8"), "bell": Color("7fc4ff")}[id]
	var k := MeshKit.new()
	var stem := Color("5f8f3a")
	k.limb(Vector3.ZERO, Vector3(0, 1.3, 0), 0.08, 0.06, stem)
	for side in [-1, 1]:
		k.ball(Vector3(0.32, 0.05, 0.14), Vector3(side * 0.3, 0.55, 0), stem.lightened(0.1), Vector3(0, 0, side * 22))
	match id:
		"sun":
			k.ball(Vector3(0.42, 0.42, 0.16), Vector3(0, 1.65, 0), color)
			for i in 10:
				var a := TAU * i / 10.0
				var out := Vector3(sin(a), cos(a), 0)
				k.cone(Vector3(0, 1.65, 0) + out * 0.4, Vector3(0, 1.65, 0) + out * 0.75, 0.1, Color("ff9f1c"))
			for side in [-1, 1]:
				k.box(Vector3(0.12, 0.022, 0.02), Vector3(side * 0.13, 1.72, 0.16), Color("5a3116"))
		"teacup":
			k.tube(0.45, 0.28, 0.42, Vector3(0, 1.55, 0), color)
			k.tube(0.4, 0.4, 0.02, Vector3(0, 1.77, 0), Color("8a5a38"))
			k.torus(0.12, 0.2, Vector3(0.52, 1.55, 0), color.darkened(0.1), Vector3(90, 0, 0))
			k.tube(0.55, 0.55, 0.05, Vector3(0, 1.32, 0), color.lightened(0.2))
		"bell":
			k.tube(0.14, 0.46, 0.6, Vector3(0, 1.6, 0), color)
			k.ball(Vector3.ONE * 0.16, Vector3(0, 1.93, 0), color)
			k.ball(Vector3.ONE * 0.13, Vector3(0, 1.24, 0), Color("ffd27a"))
	var node := Node3D.new()
	node.position = FLOWERS[id]
	add_child(node)
	var mat := MeshKit.toon()
	mat.set_shader_parameter("glow_color", color)
	mat.set_shader_parameter("glow_tint", 1.0)
	mat.set_shader_parameter("glow", 0.0)
	k.build(mat, node)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 0.0
	light.omni_range = 4.0
	light.position = Vector3(0, 1.7, 0.5)
	node.add_child(light)
	node.set_meta("mat", mat)
	node.set_meta("light", light)
	node.set_meta("color", color)
	flowers[id] = node
	interactables[id] = node
