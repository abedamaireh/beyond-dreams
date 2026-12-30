extends FreeRoamScene
## Act 3 — Porcelain (village 3). A ravine of giant cracked china, half of it drained grey.
##   Juniper (in his cup) -> the plate that is his roof: Momoras pops it (3 Chipped, fight) or Amoras sees the
##   bridge (sneak across; a squeaky saucer wakes one) -> the Ember of Memory and Juniper's question -> the
##   Lantern-Witch -> the Porcelain Queen (scenes/queen_fight.gd). Any time before her: free Chip.
## Afterwards part of the colour comes back and play() returns.

signal act_done

const START := Vector3(0, 0, 11)
const CUP := Vector3(-3.4, 0, -16.6)     # Juniper's cup, under the leaning plate
const PLATE := Vector3(-0.4, 0, -20.4)
const PEDESTAL := Vector3(0, 0, -28)
const SEAT := Vector3(0, 0.62, 0)         # Juniper's seat: on the floor inside his cup
const CHIP_POS := Vector3(-12, 0, -7)
const WITCH_POS := Vector3(4.2, 0, -33)
const BRIDGE_X := 9.0
const BRIDGE_TOP := 1.5
const SQUEAKY := Vector3(9, 0, -28.6)
const BOSS_Z := -39.0                    # walking north of this, with the witch, starts the fight
const ARENA := Vector3(0, 0, -52)
const MAP_ORIGIN := Vector2(-256, -256)
static var WHITE := _china("primary", Color("979ebb"))           # porcelain: kept mid-light, or the dream light washes it out
static var BLUE := _china("accent", Color("37498a"))
const MEMORY := Color("ffb0d0")

var juniper: Node3D
var juniper_marker: Node3D
var witch: Node3D
var chip: Node3D
var ember: Node3D
var plate: Node3D
var bridge: Node3D
var saucer: Node3D                       # the squeaky one
var sleepers: Array[Node3D] = []
var static_fx: CPUParticles3D
var mood := ""                           # Juniper: "happy", "sad", "held" (stopped) or "" (humming)
var queen_fight: QueenFight
var busy := false                        # a scripted beat or a fight script owns the scene
var drain_mats: Array[ShaderMaterial] = []
var heal_mat: ShaderMaterial             # grey china that gets its colour back afterwards
var walls := {}                          # "plate" / "bridge" -> the wall closing that way across the crack
var clock := 0.0


func build() -> void:
	free_roam = true
	retry_id = "PRC_RETRY"
	env = dream_light(0.013, Vector3(-32, 28, 0))
	_build_land()
	_build_china()
	_build_crossing()
	_build_people()
	_build_brothers()
	_build_ui()
	queen_fight = QueenFight.new()
	queen_fight.town = self
	add_child(queen_fight)
	camera.fov = 50
	move_camera(Vector3(-30, 22, 30), Vector3(14, 4, -44), 0.0)
	camera.fov = 62
	camera.make_current()
	DialogueManager.started.connect(_on_dialogue_started)
	DialogueManager.finished.connect(_on_dialogue_finished)


func play() -> void:
	await vista_pan(Vector3(-30, 22, 30), Vector3(14, 4, -44), Vector3(6, 8, 22), Vector3(-1, 2.5, -16))
	DialogueManager.start("PRC_ARRIVE")
	await DialogueManager.finished
	_camera_home()
	await act_done


## After Act 3: part of the colour is back and the way across the crack is open.
func settle() -> void:
	for m in drain_mats:
		m.set_shader_parameter("drain_amount", 0.4)
	heal_mat.set_shader_parameter("grey_below", -2.0)
	env.fog_density = 0.0036
	if GameState.flags.get("juniper_bridge", false):
		walls["bridge"].queue_free()
		bridge.show()
	else:
		_shatter_plate()
	ember.hide()
	witch.hide()
	visit_at("witch", marker(ARENA + Vector3(0, 0, 1.6)), "Where the Lantern-Witch fell", "VIS_PRC_WITCH")
	if GameState.flags.get("hollow_keeper_sealed", false):
		juniper.hide()
	else:
		mood = "happy"
		visit_at("juniper", juniper_marker, "Talk to Juniper", "VIS_PRC_JUNIPER")


# --- interactions -------------------------------------------------------------------------------

func crossed() -> bool:
	return GameState.flags.get("plate_cleared", false) or GameState.flags.get("juniper_bridge", false)


func prompt_for(id: String) -> String:
	var f := GameState.flags
	if busy:
		return ""
	match id:
		"juniper":
			if not f.get("juniper_met", false):
				return "Talk to Juniper"
		"plate":
			if f.get("juniper_met", false) and not f.get("juniper_plate_broken", false) and not f.get("juniper_bridge", false):
				return "Look at the plate in the way"
		"ember":
			if crossed() and not f.get("ember_memory_got", false):
				return "Reach for the Ember of Memory"
		"chip":
			if not f.get("chip_joined", false) and not f.get("queen_seen", false):
				return "Free the one that isn't grey"
		"witch":
			if f.get("ember_memory_got", false) and not f.get("witch_met", false):
				return "Talk to the Lantern-Witch"
	return ""


func interact(id: String) -> void:
	if DialogueManager.is_active() or prompt_for(id) == "":
		return
	match id:
		"juniper":
			GameState.flags["juniper_met"] = true
			_talk(juniper, "PRC_JUNIPER")
		"plate":
			_plate_choice()
		"ember":
			_question()
		"chip":
			_free_chip()
		"witch":
			GameState.flags["witch_met"] = true
			_talk(witch, "PRC_WITCH")


func _talk(npc: Node3D, dialogue_id: String) -> void:
	turn_toward(amoras, npc.global_position, 0.3)
	turn_toward(momoras, npc.global_position, 0.5)
	_frame(player.global_position, npc.global_position, 1.1, 0.4)
	DialogueManager.start(dialogue_id)


func _plate_choice() -> void:
	busy = true
	shot(Vector3(6.5, 4.0, -8), Vector3(-0.8, 2.2, -19), 0.8, 10.0)
	await _say("PRC_ROOF")
	await _say("PRC_PLATE")
	if GameState.flags.get("juniper_plate_broken", false):
		await _say("PRC_PLATE_POP")
		GameState.flags["plate_cleared"] = true
		await _chipped_fight([Vector3(-0.4, 0, -17.6), Vector3(1.2, 0, -18.0), Vector3(2.8, 0, -17.4)], Vector3(2.0, 0, -13.5))
	else:
		await _say("PRC_PLATE_SEE")
	mood = ""
	GameState.set_objective("Reach the Ember of Memory.")
	busy = false
	_camera_home()


## Chipped come out of `spots` and are fought in a ring around `centre`. Losing just stands you up to try again.
func _chipped_fight(spots: Array, centre: Vector3) -> void:
	while true:
		var foes: Array = []
		for spot in spots:
			foes.append(make_chipped(spot))
			Fx.burst(self, spot + Vector3(0, 0.5, 0), Color("dfe4ff"), 2.0)
			Fx.dust(self, spot, 2.0)
		Fx.sfx("block", -4.0, 1.6)
		fight = Combat.new([amoras_body, momoras_body], foes)
		add_child(fight)
		cutscene(false)
		for b in [amoras_body, momoras_body]:  # nobody starts the fight in the ring's posts, or outside them
			var off := Vector2((b.global_position.x - centre.x) / 8.0, (b.global_position.z - centre.z) / 6.5)
			if off.length() > 0.7:
				off = off.limit_length(0.7)
				b.global_position = centre + Vector3(off.x * 8.0, 0, off.y * 6.5)
		ring_arena(true, centre, 8.0, 6.5)
		var result := [null]
		fight.ended.connect(func(won): result[0] = won)
		while result[0] == null:
			await get_tree().physics_frame
			if result[0] == null:
				fight.hint = latch_hint()
		fight = null
		ring_arena(false, centre)
		if result[0]:
			await get_tree().create_timer(1.6, false).timeout
			for e in foes:
				e.queue_free()
			return
		await respawn(centre, func():
			for e in foes:
				e.queue_free())


func make_chipped(spot: Vector3) -> Enemy:
	var e := Enemy.new()
	e.kind = "Chipped"
	e.position = spot
	e.body = character("Chipped", Vector3.ZERO, 0, e)
	add_child(e)
	return e


## The Ember and the question: Juniper's static finds its way over, and stops for one second.
func _question() -> void:
	busy = true
	cutscene(true)
	_place(amoras_body, PEDESTAL + Vector3(0.5, 0, 2.4), PEDESTAL)
	_place(momoras_body, PEDESTAL + Vector3(2.0, 0, 2.6), PEDESTAL)
	_move_juniper(PEDESTAL + Vector3(-1.9, 0, 0.9), 0.0)
	rig_of(juniper).relax()
	turn_toward(juniper, amoras_body.global_position, 0.01)
	shot(PEDESTAL + Vector3(1.6, 2.1, 6.4), PEDESTAL + Vector3(-0.3, 1.1, 0.6), 0.6, 14.0)
	await get_tree().create_timer(1.0, false).timeout
	mood = "held"
	hum(false)
	await get_tree().create_timer(1.0, false).timeout
	await _say("PRC_QUESTION")
	await _say("PRC_ANSWER")
	hum(true)
	mood = ""
	await _say("PRC_TRUTH" if GameState.flags.get("juniper_told_truth", false) else "PRC_KIND")
	await _say("PRC_EMBER")
	_move_juniper(CUP + SEAT, 0.0)
	rig_of(juniper).pose("sit")
	cutscene(false)
	_camera_home()
	busy = false


func _move_juniper(to: Vector3, facing: float) -> void:
	Fx.burst(self, juniper.position + Vector3(0, 0.9, 0), Color("7fd4ff"), 3.0)
	juniper.position = to
	juniper.rotation_degrees.y = facing
	Fx.burst(self, to + Vector3(0, 0.9, 0), Color("7fd4ff"), 3.0)
	Fx.sfx("static", -8.0)


## His static: humming, or (for the question) dead still.
func hum(on: bool) -> void:
	static_fx.speed_scale = 1.0 if on else 0.0
	rig_of(juniper).set_process(on)


func _free_chip() -> void:
	busy = true
	var cup: Node3D = chip.get_meta("cup")
	create_tween().tween_property(cup, "position", CHIP_POS + Vector3(-1.4, 0, -0.4), 0.5).set_trans(Tween.TRANS_BACK)
	Fx.dust(self, CHIP_POS, 2.0)
	Fx.sfx("chime", -6.0, 1.6)
	await get_tree().create_timer(0.6, false).timeout
	turn_toward(amoras, CHIP_POS, 0.3)
	turn_toward(momoras, CHIP_POS, 0.4)
	shot(CHIP_POS + Vector3(1.6, 1.1, 2.6), CHIP_POS + Vector3(0.2, 0.45, 0), 0.4, 8.0)
	await _say("PRC_CHIP")
	_camera_home()
	busy = false


func _on_dialogue_started(_id: String) -> void:
	amoras_body.frozen = true
	momoras_body.frozen = true
	prompt_panel.hide()


func _on_dialogue_finished(_id: String) -> void:
	amoras_body.frozen = not free_roam
	momoras_body.frozen = not free_roam
	framing = false
	if free_roam and not busy:
		_camera_home()
	_refresh_optional()


func _refresh_optional() -> void:
	var f := GameState.flags
	var show_chip: bool = f.get("juniper_met", false) and not f.get("chip_joined", false) and not f.get("queen_seen", false)
	var text := Lang.t("· Find a Chipped that hasn't gone grey") if show_chip else ""
	var changed := optional_label.text != text
	optional_label.text = text
	optional_box.visible = show_chip
	if changed and show_chip:
		UiStyle.slide_in(optional_box)


func _process(delta: float) -> void:
	clock += delta
	_juniper_glow()
	_followers(delta)
	var f := GameState.flags
	if not busy and fight == null and not DialogueManager.is_active():
		if f.get("juniper_bridge", false) and not f.get("squeaked", false) and visiting < 0 and _flat_distance(player.global_position, SQUEAKY) < 1.3:
			_squeak()
		elif f.get("witch_met", false) and not f.get("porcelain_queen_defeated", false) and player.global_position.z < BOSS_Z:
			_boss()
		elif crossed() and player.global_position.z < -24.5 and player.partner.global_position.z > -20.0:
			# The follower can't find the way over the crack by walking straight at us.
			player.partner.global_position = player.global_position + Vector3(1.2, 0.2, 0.8)
	update_prompt()


## Blue when he's happy, dim and flickering when he isn't, humming otherwise.
func _juniper_glow() -> void:
	var glow := 0.55 + 0.12 * sin(clock * 2.0)
	match mood:
		"happy": glow = 0.85 + 0.45 * sin(clock * 7.0)
		"sad": glow = 0.12 + (0.25 if fposmod(clock * 7.3, 1.0) > 0.8 else 0.0)
		"held": glow = 0.55
	rig_of(juniper).skin.set_shader_parameter("glow", glow)
	static_fx.scale_amount_max = 0.6 if mood == "sad" else 1.0


func _squeak() -> void:
	busy = true
	GameState.flags["squeaked"] = true
	Fx.sfx("parry", -4.0, 1.9)
	Fx.ring(self, SQUEAKY, Color("ffe0a0"), 2.6, 0.5)
	var t := create_tween()
	t.tween_property(saucer, "scale", Vector3(1.2, 0.5, 1.2), 0.08)
	t.tween_property(saucer, "scale", Vector3.ONE, 0.25)
	var woken: Node3D = sleepers.pop_back()
	await get_tree().create_timer(0.6, false).timeout
	Fx.burst(self, woken.position + Vector3(0, 0.5, 0), Color("ffb45a"), 2.0)
	woken.hide()
	await _chipped_fight([Vector3(7.4, 0, -30.5)], Vector3(6.0, 0, -31.0))
	busy = false


func _boss() -> void:
	busy = true
	optional_box.hide()
	if await queen_fight.run():
		await _aftermath()
		act_done.emit()
	else:
		await respawn(Vector3(1, 0, -34), func():
			queen_fight.clear()
			if not GameState.flags.get("lantern_witch_dead", false):  # else she stays where she fell
				witch.position = WITCH_POS)
		busy = false
		_refresh_optional()


## The armour cracks into warm light, part of the colour comes back, the witch lets go, Juniper comes along.
func _aftermath() -> void:
	GameState.flags["porcelain_queen_defeated"] = true
	GameState.road_points += 1
	GameState.set_objective("")
	cutscene(true)
	_place(amoras_body, ARENA + Vector3(-1.2, 0, 5.6), ARENA)
	_place(momoras_body, ARENA + Vector3(1.2, 0, 5.8), ARENA)
	var fallen := ARENA + Vector3(0, 0, 1.6)
	shot(ARENA + Vector3(7, 5.0, 12), ARENA + Vector3(0, 1.0, -1), 1.5, 9.0)
	var queen := queen_fight.boss
	queen.global_position = ARENA + Vector3(0, 0, -2.0)
	for i in 5:
		var at := ARENA + Vector3(randf_range(-1.5, 1.5), 0.5 + i * 0.4, -1.6)
		queen.visual.flash()
		Fx.burst(self, at, Color("ffc070"), 4.0)
		Fx.pop(self, at, Color("ffd9a0"), 6.0, 9.0, 0.6)
		Fx.sfx("chime", -6.0, 0.8 + i * 0.15)
		await get_tree().create_timer(0.3, false).timeout
	queen.body.hide()
	var back := create_tween().set_parallel()
	for m in drain_mats:
		back.tween_property(m, "shader_parameter/drain_amount", 0.4, 5.0)  # part of it: the road isn't done
	back.tween_property(heal_mat, "shader_parameter/grey_below", -2.0, 5.0)
	back.tween_property(env, "fog_density", 0.0036, 5.0)
	Fx.ring(self, ARENA, Color("ffc070"), 30.0, 3.0)
	Fx.sfx("awaken", -4.0, 0.8)
	await back.finished
	for b in [amoras_body, momoras_body]:
		b.visual.mood("sad")
	if GameState.flags.get("lantern_witch_dead", false):
		witch.position = fallen
		shot(fallen + Vector3(2.6, 1.7, 3.4), fallen + Vector3(0, 0.3, 0), 0.6, 10.0)
		await _say("PRC_WITCH_LAST")
	_move_juniper(ARENA + Vector3(6.0, 0, 5.0), -90.0)
	rig_of(juniper).relax()
	walk_to(juniper, ARENA + Vector3(3.0, 0, 5.0), 1.6)
	mood = "happy"
	shot(ARENA + Vector3(1.0, 2.2, 10.5), ARENA + Vector3(1.0, 1.0, 4.6), 0.5, 8.0)
	await get_tree().create_timer(1.8, false).timeout
	await _say("PRC_JOIN")
	await get_tree().create_timer(1.0, false).timeout


# --- staging ------------------------------------------------------------------------------------

## Chip scouts ahead at your side; the Lantern-Witch walks behind you once you've met her.
func _followers(delta: float) -> void:
	var f := GameState.flags
	var back := -Vector3(sin(player.body.rotation.y), 0, cos(player.body.rotation.y))
	var side := Vector3(-back.z, 0, back.x)
	if f.get("chip_joined", false):
		_follow(chip, player.global_position - back * 0.6 + side * 1.3, 6.5, delta)
		chip.position.y = height_at(chip.position) + absf(sin(clock * 9.0)) * 0.08
	if f.get("witch_met", false) and not f.get("lantern_witch_dead", false) and not busy and fight == null:
		_follow(witch, player.global_position + back * 2.4 - side * 1.4, 4.5, delta)
		witch.position.y = height_at(witch.position)


func _follow(who: Node3D, to: Vector3, speed: float, delta: float) -> void:
	var d := Vector3(to.x - who.position.x, 0, to.z - who.position.z)
	if d.length() < 0.5:
		return
	if d.length() > 14.0:
		who.position = to
		return
	who.position += d.normalized() * minf(speed * delta, d.length())
	who.rotation.y = lerp_angle(who.rotation.y, atan2(d.x, d.z), 0.15)


## The ground, or the bridge's deck for anyone walking over it.
func height_at(p: Vector3) -> float:
	if absf(p.x - BRIDGE_X) > 1.4 or not GameState.flags.get("juniper_bridge", false):
		return 0.0
	return BRIDGE_TOP * clampf(minf((-16.5 - p.z) / 3.5, (p.z + 27.5) / 3.5), 0.0, 1.0)


## The set's china colours. Held darker than white: the dream light washes pale porcelain out.
static func _china(key: String, fallback: Color) -> Color:
	var c := VisualSpec.pick(VisualSpec.area_spec("porcelain"), key, fallback)
	if c != fallback and c.v > 0.75:
		c.v = 0.75
	return c


func _on_cue(beat: String) -> void:
	match beat:
		"juniper_happy":
			mood = "happy"
		"juniper_sad":
			mood = "sad"
		"storm":
			_storm()
		"lantern":
			_raise_lantern()
		"lantern_away":
			var lamp := rig_of(amoras).grip.get_node_or_null("Lamp")
			if lamp:
				lamp.queue_free()
		"give_memory":
			_give_memory()
		"chip_salute":
			var t := create_tween()
			t.tween_property(chip, "rotation_degrees:z", 24.0, 0.15)
			t.tween_interval(0.4)
			t.tween_property(chip, "rotation_degrees:z", 0.0, 0.15)
		"witch_steps", "shatter_wave", "lanterns_out":
			queen_fight.cue(beat)


## Momoras storms the roof off.
func _storm() -> void:
	shot(Vector3(5.5, 3.6, -9.5), PLATE + Vector3(-1.0, 2.6, 0), 0.6, 4.0)
	momoras_body.visual.play([["thrust_w", 0.5, 20.0], ["thrust", 0.7, 45.0]])
	await DialogueManager.beat(0.55)
	var k := MeshKit.new()
	var p := PLATE + Vector3(0, 14, 0)
	var rng := RandomNumberGenerator.new()
	for i in 6:
		var q := PLATE + Vector3(rng.randf_range(-1.2, 1.2), 14.0 - (i + 1) * 1.9, rng.randf_range(-0.6, 0.6))
		k.limb(p, q, 0.16, 0.12, Color("cfe6ff"), 1.0, 5)
		p = q
	var bolt := k.build(MeshKit.toon(), self)
	Fx.pop(self, PLATE + Vector3(0, 3, 1), Color("9fd0ff"), 9.0, 14.0, 0.3)
	Fx.ring(self, PLATE, Color("9fd0ff"), 6.0, 0.6, true)
	Fx.sfx("thunderclap")
	Fx.hitstop(0.1)
	_shatter_plate()
	mood = "sad"
	await DialogueManager.beat(0.18)
	bolt.queue_free()


func _shatter_plate() -> void:
	plate.hide()
	walls["plate"].queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	for i in 16:
		var k := MeshKit.new()
		k.prism(Vector3(rng.randf_range(0.6, 1.5), rng.randf_range(0.5, 1.3), 0.14), Vector3.ZERO, WHITE if i % 4 else BLUE)
		var piece := Node3D.new()
		piece.position = PLATE + Vector3(rng.randf_range(-2.8, 2.8), rng.randf_range(1.0, 5.0), rng.randf_range(-0.6, 1.2))
		add_child(piece)
		k.build(set_material(), piece)
		var to := Vector3(PLATE.x + rng.randf_range(-6, 6), 0.1, PLATE.z + rng.randf_range(-1.0, 4.0))
		if absf(to.x - CUP.x) < 2.4:
			to.x = CUP.x + 2.6 + rng.randf()
		var t := create_tween().set_parallel()
		t.tween_property(piece, "position:x", to.x, 0.8)
		t.tween_property(piece, "position:z", to.z, 0.8)
		t.tween_property(piece, "position:y", to.y, 0.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.tween_property(piece, "rotation", Vector3(PI / 2, rng.randf() * TAU, rng.randf()), 0.8)


## Amoras lifts a lantern; the bridge he can see becomes one.
func _raise_lantern() -> void:
	var lamp := Node3D.new()
	lamp.name = "Lamp"
	var k := MeshKit.new()
	k.ball(Vector3(0.09, 0.11, 0.09), Vector3(0, -0.14, 0), Color("ffc070"), Vector3.ZERO, 0.85, 10)
	k.torus(0.04, 0.06, Vector3.ZERO, Color("8f632d"), Vector3(90, 0, 0))
	k.build(MeshKit.toon(), lamp)
	rig_of(amoras).grip.add_child(lamp)
	amoras_body.visual.play([["power", 2.4, 10.0]])
	shot(Vector3(3.0, 3.6, -7), Vector3(BRIDGE_X - 1.5, 1.2, -21), 0.8, 6.0)
	walls["bridge"].queue_free()
	for i in 7:
		bridge.visible = i % 2 == 0
		Fx.burst(self, Vector3(BRIDGE_X, 1.6, -17.0 - i * 1.6), Color("ffd27a"), 2.0)
		Fx.sfx("chime", -10.0, 0.8 + i * 0.12)
		await DialogueManager.beat(0.18)
	bridge.visible = true


## The memory lifts off its pedestal and goes to Amoras.
func _give_memory() -> void:
	var from := ember.position
	var to := amoras_body.global_position + Vector3(0, 1.1, 0)
	Fx.sfx("chime", -4.0, 0.8)
	var t := create_tween()
	t.tween_method(func(q: float): ember.position = from.lerp(to, q) + Vector3.UP * sin(q * PI) * 1.2, 0.0, 1.0, 1.7)
	t.tween_callback(func(): Fx.burst(self, to, MEMORY, 2.0))
	t.tween_callback(ember.hide)


# --- building -----------------------------------------------------------------------------------

func _build_brothers() -> void:
	build_brothers(START, START + Vector3(1.6, 0, 0.9))
	stall(Vector3(4.6, 0, 8.0))
	arm_awakened()


## Ground, the winding road, grass, and the ravine around it all. East and north are drained.
func _build_land() -> void:
	var image := Image.create(256, 256, false, Image.FORMAT_L8)
	for x in 256:
		for z in 256:
			var p := MAP_ORIGIN + Vector2(x + 0.5, z + 0.5) * 2.0
			var edge := sin(p.y * 0.4) * 2.5 + sin(p.x * 0.6) * 2.0
			var v := maxf(smoothstep(4.0, 10.0, p.x + edge), smoothstep(31.0, 38.0, -p.y + edge))
			v *= 1.0 - smoothstep(120.0, 190.0, p.length())
			image.set_pixel(x, z, Color(v, v, v))
	var map := ImageTexture.create_from_image(image)
	var ground_mat := ground_material(Color("c8956c"), Color("b47a5e"))
	var path_mat := ground_material(Color("d8bc9a"), Color("c4a484"), 0.6)
	drain_mats = [_foliage(), ground_mat, path_mat]
	for m in drain_mats:
		m.set_shader_parameter("drain_map", map)
		m.set_shader_parameter("map_origin", MAP_ORIGIN)
		m.set_shader_parameter("map_size", 512.0)
		m.set_shader_parameter("drain_amount", 1.0)
	var lift := func(x: float, z: float) -> float:
		return smoothstep(30.0, 52.0, absf(x)) * (9.0 + hills(x, z) * 2.0) + smoothstep(78.0, 110.0, -z) * hills(x, z)
	land = lift
	ground(lift, ground_mat)
	solid(WorldBoundaryShape3D.new(), Vector3.ZERO)
	Vista.path(self, [Vector3(3, 0, 40), Vector3(0, 0, 14), Vector3(3.2, 0, 5), Vector3(-2.6, 0, -3), Vector3(1.8, 0, -10),
		Vector3(0, 0, -15), Vector3(0, 0, -20)], 3.0, path_mat)
	Vista.path(self, [Vector3(0, 0, -24), Vector3(0.6, 0, -30), Vector3(-1.5, 0, -37), Vector3(0, 0, -44), Vector3(0, 0, -52),
		Vector3(2, 0, -66), Vector3(-6, 0, -90), Vector3(8, 0, -150)], 3.0, path_mat, lift)
	grass(Rect2(-26, -68, 52, 86), 3200, func(p: Vector3) -> bool:
		return absf(p.x) < 2.2 or (p.z < -20.0 and p.z > -24.0) or Vector2(p.x - ARENA.x, p.z - ARENA.z).length() < 12.0,
		47, Color("a89a5a"), lift)
	far_field(230.0, 6.5, func(p: Vector3) -> int:
		if absf(p.x) < 44.0 and p.z > -90.0 and p.z < 46.0:
			return 0
		return 2 if p.x > 0.0 else 1, 83, lift)
	Vista.horizon(self, 23)
	Vista.shafts(self, Vector3(-8, 0, -10), Vector2(16, 14), 7)
	Vista.birds(self, Vector3(0, 30, -40), 42.0)
	Vista.critters(self, Vector3(-9, 0, -6), Vector2(12, 14), 22)
	Vista.critters(self, Vector3(9, 0, -38), Vector2(12, 12), 14, 8, Color("9a78ff"))
	Vista.lanterns(self, [Vector3(-17, 4, 6), Vector3(-19, 5, -18), Vector3(18, 3.5, -8), Vector3(-15, 4.5, -44), Vector3(16, 5, -52)])
	Fx.motes(self, Vector3(0, 2.2, -8), Vector3(20, 2.2, 18), Color("ffe0a0"), 55)
	Fx.motes(self, Vector3(0, 2.2, -46), Vector3(14, 2.2, 14), Color("e6d0ff"), 35)
	Fx.motes(self, Vector3(0, 8.0, -20), Vector3(34, 5.0, 36), Color("ffd98a"), 50)
	for wall in [[Vector3(-22.5, 2, -26), Vector3(1, 4, 90)], [Vector3(22.5, 2, -26), Vector3(1, 4, 90)],
			[Vector3(0, 2, 18.5), Vector3(46, 4, 1)], [Vector3(0, 2, -68), Vector3(46, 4, 1)]]:
		var box := BoxShape3D.new()
		box.size = wall[1]
		solid(box, wall[0])
	Vista.hedge(self, [Vector3(-23, 0, -69), Vector3(-23, 0, -26), Vector3(-23, 0, 19), Vector3(-5, 0, 20)], 21)
	Vista.hedge(self, [Vector3(5, 0, 20), Vector3(23, 0, 19), Vector3(23, 0, -26), Vector3(23, 0, -69)], 22)


## The giant china: three meshes (still coloured, drained until the Queen falls, drained for good) plus
## the little Chipped standing about, half of them grey.
func _build_china() -> void:
	var color := MeshKit.new()
	var heal := MeshKit.new()
	var dead := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 57
	var pick := func(p: Vector3) -> MeshKit:
		if p.x > 6.0 or p.z < -36.0:
			return heal if p.z > -110.0 and p.x < 34.0 else dead
		return color
	# cups: [position, radius, height]
	for c in [[Vector3(-15, 0, 4), 3.0, 3.4], [Vector3(15, 0, 6), 2.4, 2.6], [Vector3(16, 0, -17), 3.6, 4.2], [Vector3(-17, 0, -30), 3.2, 3.8],
			[Vector3(17, 0, -42), 2.6, 3.0], [Vector3(-18, 0, -58), 3.4, 4.4], [Vector3(-34, 8, -8), 7.0, 8.0], [Vector3(36, 8, -26), 8.0, 9.5],
			[Vector3(-38, 9, -52), 9.0, 10.0], [Vector3(40, 9, -70), 7.0, 8.0], [Vector3(-22, 0, -92), 10.0, 12.0], [Vector3(26, 0, -118), 13.0, 15.0]]:
		_cup(pick.call(c[0]), c[0], c[1], c[2], rng)
		if absf(c[0].x) < 22.0 and c[0].z > -68.0:
			var body := CylinderShape3D.new()
			body.radius = c[1]
			body.height = 4.0
			solid(body, c[0] + Vector3(0, 2, 0))
	for i in 46:  # saucers and plates lying about, outside the road
		var p := Vector3(rng.randf_range(-21, 21), 0.02, rng.randf_range(-66, 16))
		if absf(p.x) < 5.0 or (p.z < -19.0 and p.z > -25.0):
			continue
		_dish(pick.call(p), p, rng.randf_range(0.4, 1.5), Vector3(rng.randf_range(-7, 7), rng.randf() * 360.0, rng.randf_range(-7, 7)))
	for i in 34:  # stood on edge up the ravine walls
		var side := -1.0 if i % 2 else 1.0
		var x := side * rng.randf_range(27, 46)
		var z := rng.randf_range(-110, 30)
		var p := Vector3(x, smoothstep(30.0, 52.0, absf(x)) * 10.0 + 1.0, z)
		_dish(pick.call(p), p, rng.randf_range(2.5, 6.0), Vector3(rng.randf_range(55, 100), side * -90.0 + rng.randf_range(-30, 30), 0))
	for a in [[Vector3(0, 0, 3), 7.0], [Vector3(0, 0, -36), 8.0], [Vector3(2, 0, -76), 13.0], [Vector3(-44, 6, -30), 16.0]]:
		_arch(pick.call(a[0]), a[0], a[1])
	for i in 26:  # the amphitheatre: broken plates stood in a ring, low on the north side so the view stays open
		var a := TAU * i / 26.0
		var at := ARENA + Vector3(sin(a) * 14.5, 0, cos(a) * 13.0)
		if absf(sin(a)) < 0.35 and cos(a) > 0.0:
			continue  # the way in
		var tall := 1.2 if cos(a) < -0.6 else rng.randf_range(2.0, 3.6)
		_dish(pick.call(at), at + Vector3(0, tall * 0.55, 0), tall, Vector3(90 - rng.randf_range(4, 22), rad_to_deg(a) + 180.0, rng.randf_range(-15, 15)))
	for i in 22:  # its floor
		var p := ARENA + Vector3(rng.randf_range(-10, 10), 0.015 + i * 0.001, rng.randf_range(-9, 9))
		_dish(pick.call(p), p, rng.randf_range(0.8, 2.4), Vector3(0, rng.randf() * 360.0, 0))
	color.build(set_material(), self)
	heal_mat = set_material()
	heal_mat.set_shader_parameter("grey_below", 60.0)
	heal.build(heal_mat, self)
	var dead_mat := set_material()
	dead_mat.set_shader_parameter("grey_below", 200.0)
	dead.build(dead_mat, self)
	_statues(rng)


## A cracked teacup made of staves, so you can see into it. `notch` lowers the staves facing +Z.
func _cup(k: MeshKit, pos: Vector3, radius: float, height: float, rng: RandomNumberGenerator, notch := 1.0) -> void:
	var n := 26
	for i in n:
		var a := TAU * i / n
		var h := height
		if notch < 1.0 and absf(wrapf(a, -PI, PI)) < 0.6:
			h = height * notch
		elif rng.randf() < 0.14:
			h = height * rng.randf_range(0.55, 0.85)  # chipped
		var mid := radius * 0.88
		var lean := rad_to_deg(atan2(radius * 0.24, height))
		k.box(Vector3(TAU * radius / n * 1.06, h, radius * 0.09), pos + Vector3(sin(a) * mid, h / 2.0, cos(a) * mid),
			WHITE if i % 6 else WHITE.darkened(0.12), Vector3(lean, rad_to_deg(a), 0))
		k.box(Vector3(TAU * radius / n * 1.07, height * 0.09, radius * 0.1), pos + Vector3(sin(a) * mid, height * 0.42, cos(a) * mid),
			BLUE, Vector3(lean, rad_to_deg(a), 0))
	k.tube(radius * 0.76, radius * 0.68, height * 0.12, pos + Vector3(0, height * 0.06, 0), WHITE.darkened(0.2), Vector3.ZERO, 0.0, 20)
	k.torus(radius * 0.22, radius * 0.4, pos + Vector3(radius * 1.12, height * 0.55, 0), WHITE, Vector3(90, 0, 0))


func _dish(k: MeshKit, pos: Vector3, radius: float, rot: Vector3) -> void:
	k.at = Transform3D(Basis.from_euler(rot * PI / 180.0), pos)
	k.tube(radius, radius * 0.8, radius * 0.08, Vector3.ZERO, WHITE, Vector3.ZERO, 0.0, 20)
	k.torus(radius * 0.72, radius * 0.82, Vector3(0, radius * 0.04, 0), BLUE)
	k.tube(radius * 0.3, radius * 0.3, radius * 0.09, Vector3(0, radius * 0.004, 0), WHITE.darkened(0.1))
	k.box(Vector3(radius * 0.04, radius * 0.092, radius * 0.9), Vector3(radius * 0.2, 0, radius * 0.45), Color("5a5470"), Vector3(0, 24, 0))
	k.at = Transform3D.IDENTITY


## A porcelain arch over the road, with a blue band at each joint.
func _arch(k: MeshKit, at: Vector3, radius: float) -> void:
	var last := at + Vector3(-radius, -0.5, 0)
	for i in range(1, 15):
		var a := PI * i / 14.0
		var p := at + Vector3(-radius * cos(a), radius * sin(a), sin(i * 1.7) * 0.2)
		k.limb(last, p, radius * 0.085, radius * 0.085, WHITE, 0.0, 9)
		k.ball(Vector3.ONE * radius * 0.098, p, BLUE, Vector3.ZERO, 0.0, 9)
		last = p


## Chipped who've gone still: half white, half drained. Two MultiMeshes.
func _statues(rng: RandomNumberGenerator) -> void:
	var k := MeshKit.new()
	k.ball(Vector3(0.18, 0.2, 0.16), Vector3(0, 0.45, 0), WHITE)
	k.torus(0.14, 0.19, Vector3(0, 0.45, 0), BLUE)
	k.tube(0.22, 0.14, 0.24, Vector3(0, 0.78, 0), WHITE)
	k.torus(0.19, 0.23, Vector3(0, 0.9, 0), BLUE)
	for side in [-1, 1]:
		k.limb(Vector3(side * 0.08, 0.3, 0), Vector3(side * 0.13, 0, 0.04), 0.05, 0.035, WHITE.darkened(0.2), 0.0, 6)
		k.ball(Vector3(0.035, 0.045, 0.02), Vector3(side * 0.07, 0.76, 0.19), Color("3a3448"), Vector3.ZERO, 0.0, 6)
	var mesh := k.to_mesh()
	var live: Array[Transform3D] = []
	var grey: Array[Transform3D] = []
	for i in 70:
		var p := Vector3(rng.randf_range(-21, 21), 0, rng.randf_range(-46, 14))
		if absf(p.x) < 6.0 or (p.z < -18.0 and p.z > -26.0):
			continue
		if i % 3 == 0:  # a huddle round the one that hasn't turned
			var a := rng.randf() * TAU
			p = CHIP_POS + Vector3(sin(a), 0, -absf(cos(a))) * rng.randf_range(2.4, 3.8)  # behind, out of the close-up
		var yaw := atan2(-p.x, -16.0 - p.z) + rng.randf_range(-0.6, 0.6)
		(grey if i % 2 else live).append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * rng.randf_range(0.8, 1.25)), p))
	scatter(mesh, live, set_material())
	var grey_mat := set_material()
	grey_mat.set_shader_parameter("grey_below", 60.0)
	scatter(mesh, grey, grey_mat)


## The crack across the ravine, the plate standing in the only way over, the bridge nobody sees, the sleepers.
func _build_crossing() -> void:
	var k := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	for i in 40:
		var x := -23.0 + i * 1.18
		var w := 2.9 + sin(i * 1.3) * 0.5
		k.box(Vector3(1.3, 0.02, w), Vector3(x, 0.03, -22.0 + sin(i * 0.7) * 0.35), Color("2a2036"), Vector3(0, rng.randf_range(-8, 8), 0))
		for side in [-1.0, 1.0]:
			if absf(x) > 3.0 and absf(x - BRIDGE_X) > 2.2:
				k.cone(Vector3(x, 0, -22.0 + side * (w / 2.0 + 0.1)), Vector3(x + rng.randf_range(-0.3, 0.3), rng.randf_range(0.3, 0.8), -22.0 + side * w / 2.0),
					0.35, Color("8a5a48"))
	k.build(set_material(), self)
	# Walls only characters feel (layer 4): the crack, and the sides of the two ways over it.
	for z in [-20.4, -23.6]:
		for span in [[-23.0, -2.4], [2.4, BRIDGE_X - 1.4], [BRIDGE_X + 1.4, 23.0]]:
			_wall(Vector3((span[0] + span[1]) / 2.0, 2, z), Vector3(span[1] - span[0], 4, 0.4))
	for x in [-2.4, 2.4]:
		_wall(Vector3(x, 2, -22), Vector3(0.4, 4, 3.6))
	for x in [BRIDGE_X - 1.4, BRIDGE_X + 1.4]:
		_wall(Vector3(x, 2, -22), Vector3(0.3, 4, 11.0))
	walls["plate"] = _wall(Vector3(0, 2, -20.4), Vector3(4.6, 4, 0.5))
	walls["bridge"] = _wall(Vector3(BRIDGE_X, 2, -16.5), Vector3(2.6, 4, 0.4))

	plate = Node3D.new()
	plate.position = PLATE + Vector3(0, 2.6, 0.9)
	plate.rotation_degrees.x = 122.0  # leaning back off its foot, over Juniper's cup
	add_child(plate)
	var p := MeshKit.new()
	_dish(p, Vector3.ZERO, 4.3, Vector3.ZERO)
	p.build(set_material(), plate)
	var marker := Node3D.new()
	marker.position = PLATE + Vector3(0.6, 0, 1.6)
	add_child(marker)
	interactables["plate"] = marker

	bridge = Node3D.new()
	add_child(bridge)
	var b := MeshKit.new()
	var shimmer := VisualSpec.color("shaders.dream_bridge", Color("c8904a"))
	for i in 23:
		var z := -16.7 - i * 0.48
		var y := BRIDGE_TOP * clampf(minf((-16.5 - z) / 3.5, (z + 27.5) / 3.5), 0.0, 1.0)
		b.box(Vector3(2.3, 0.08, 0.34), Vector3(BRIDGE_X, y, z), shimmer if i % 2 else VisualSpec.color("shaders.dream_bridge", Color("b8608a")), Vector3.ZERO, 0.18)
		if i % 3 == 0:
			for side in [-1.0, 1.0]:
				b.limb(Vector3(BRIDGE_X + side * 1.15, y, z), Vector3(BRIDGE_X + side * 1.15, y + 0.8, z), 0.035, 0.035, shimmer, 0.3, 6)
				b.ball(Vector3.ONE * 0.08, Vector3(BRIDGE_X + side * 1.15, y + 0.85, z), Color("ffc070"), Vector3.ZERO, 0.8, 8)
	b.build(MeshKit.toon(), bridge)
	bridge.hide()
	# What you actually walk on: a ramp up, a deck, a ramp down.
	var rise := atan2(BRIDGE_TOP, 3.5)
	var length := Vector2(3.5, BRIDGE_TOP).length()
	for part in [[-18.25, BRIDGE_TOP / 2.0, rise, length], [-22.0, BRIDGE_TOP, 0.0, 4.0], [-25.75, BRIDGE_TOP / 2.0, -rise, length]]:
		var box := BoxShape3D.new()
		box.size = Vector3(2.5, 0.2, part[3])
		var deck := solid(box, Vector3(BRIDGE_X, part[1] - 0.1, part[0]))
		deck.rotation.x = part[2]
		deck.collision_layer = 4  # characters only, and only reachable once the wall at its foot is gone

	for spot in [Vector3(7.9, 0, -21.3), Vector3(10.4, 0, -22.6), Vector3(12.0, 0, -21.6), Vector3(8.8, 0, -23.0)]:
		var sleeper := character("Chipped", spot, rng.randf_range(-180, 180))
		rig_of(sleeper).pose("doze")
		sleepers.append(sleeper)
	saucer = Node3D.new()
	saucer.position = SQUEAKY + Vector3(0, 0.06, 0)
	add_child(saucer)
	var s := MeshKit.new()
	_dish(s, Vector3.ZERO, 0.8, Vector3.ZERO)
	s.ball(Vector3(0.14, 0.07, 0.14), Vector3(0, 0.08, 0), Color("ffc070"), Vector3.ZERO, 0.4)
	s.build(set_material(), saucer)


func _wall(pos: Vector3, size: Vector3) -> StaticBody3D:
	var box := BoxShape3D.new()
	box.size = size
	var body := solid(box, pos)
	body.collision_layer = 4
	return body


func _build_people() -> void:
	# Juniper in his cup, a notch in the rim toward you.
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var k := MeshKit.new()
	_cup(k, CUP, 2.0, 1.7, rng, 0.62)
	k.tube(1.72, 1.66, 0.08, CUP + Vector3(0, 0.6, 0), Color("6d7aa8"), Vector3.ZERO, 0.0, 24)  # what he sits on
	k.build(set_material(), self)
	var cup_body := CylinderShape3D.new()
	cup_body.radius = 2.0
	cup_body.height = 3.0
	solid(cup_body, CUP + Vector3(0, 1.5, 0))
	juniper = character("Juniper", CUP + SEAT, 0)
	rig_of(juniper).pose("sit")
	static_fx = Fx.particles(Color("8fdcff"), 90, 0.35, 0.11)
	static_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	static_fx.emission_sphere_radius = 0.62
	static_fx.position.y = 1.05
	juniper.add_child(static_fx)
	var glow := OmniLight3D.new()
	glow.light_color = Color("5fc4ff")
	glow.light_energy = 1.1
	glow.omni_range = 4.0
	glow.position = Vector3(0, 1.3, 0.6)
	juniper.add_child(glow)
	juniper_marker = Node3D.new()
	juniper_marker.position = CUP + Vector3(0.4, 0, 2.3)
	add_child(juniper_marker)
	interactables["juniper"] = juniper_marker

	# The pedestal and the memory on it.
	var p := MeshKit.new()
	p.tube(0.75, 0.9, 0.2, PEDESTAL + Vector3(0, 0.1, 0), WHITE, Vector3.ZERO, 0.0, 16)
	p.tube(0.22, 0.34, 0.9, PEDESTAL + Vector3(0, 0.6, 0), WHITE.darkened(0.1), Vector3.ZERO, 0.0, 12)
	_dish(p, PEDESTAL + Vector3(0, 1.1, 0), 0.55, Vector3.ZERO)
	p.build(set_material(), self)
	var stand := CylinderShape3D.new()
	stand.radius = 0.6
	stand.height = 3.0
	solid(stand, PEDESTAL + Vector3(0, 1.5, 0))
	ember = Node3D.new()
	ember.position = PEDESTAL + Vector3(0, 1.55, 0)
	add_child(ember)
	var e := MeshKit.new()
	e.ball(Vector3(0.16, 0.2, 0.16), Vector3.ZERO, MEMORY, Vector3.ZERO, 1.0)
	e.build(MeshKit.toon(), ember)
	var light := OmniLight3D.new()
	light.light_color = MEMORY
	light.light_energy = 1.6
	light.omni_range = 4.5
	ember.add_child(light)
	interactables["ember"] = ember

	# Chip, under an upturned cup.
	chip = Node3D.new()
	chip.position = CHIP_POS
	add_child(chip)
	var c := MeshKit.new()
	var cream := Color("e0b878")
	c.ball(Vector3(0.2, 0.17, 0.2), Vector3(0, 0.26, 0), cream)
	c.torus(0.14, 0.2, Vector3(0, 0.34, 0), Color("c8603a"))
	for side in [-1.0, 1.0]:
		c.ball(Vector3(0.045, 0.055, 0.02), Vector3(side * 0.07, 0.28, 0.19), Color("241a18"), Vector3.ZERO, 0.0, 8)
		for i in 2:
			c.limb(Vector3(side * 0.13, 0.2, -0.06 + i * 0.16), Vector3(side * 0.27, 0.0, -0.1 + i * 0.26), 0.035, 0.02, cream.darkened(0.3), 0.0, 6)
	c.build(MeshKit.toon(), chip)
	var lid := Node3D.new()
	lid.position = CHIP_POS + Vector3(-0.8, 0, -0.25)
	add_child(lid)
	var l := MeshKit.new()
	_cup(l, Vector3.ZERO, 0.55, 0.7, rng)
	var lid_mesh := l.build(set_material(), lid)
	lid_mesh.rotation_degrees.z = -38.0
	chip.set_meta("cup", lid)
	interactables["chip"] = chip

	witch = character("Lantern-Witch", WITCH_POS, 0)
	interactables["witch"] = witch
	var orbit := Node3D.new()  # her floating dream-lanterns
	orbit.name = "Lanterns"
	witch.add_child(orbit)
	var lamp := MeshKit.new()
	lamp.ball(Vector3(0.11, 0.14, 0.11), Vector3.ZERO, Color("ffc070"), Vector3.ZERO, 0.85, 10)
	lamp.tube(0.06, 0.08, 0.04, Vector3(0, 0.15, 0), Color("8f432d"))
	var mesh := lamp.to_mesh()
	var mat := MeshKit.toon(0.05)
	for i in 6:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		var a := TAU * i / 6.0
		mi.position = Vector3(sin(a) * 0.95, 1.5 + 0.28 * (i % 3), cos(a) * 0.95)
		orbit.add_child(mi)
	var warm := OmniLight3D.new()
	warm.light_color = Color("ffb860")
	warm.light_energy = 1.2
	warm.omni_range = 5.0
	warm.position.y = 2.0
	orbit.add_child(warm)
	create_tween().set_loops().tween_property(orbit, "rotation:y", TAU, 7.0).as_relative()
