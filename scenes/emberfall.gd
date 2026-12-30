extends FreeRoamScene
## M3/M4 — Emberfall, the first free-roam scene. You control one brother (Q / Tab swaps), the other is AI.
## CS-S06 plays on arrival. Then: Auntie at the bell tower (CS-S07 briefing + weapons, then the kettle quest
## CS-S08), Pip (sun drawing, CS-S09), Tallow at the gate (CS-S10: Talk, or Fight = a real spar, M4).
## After Tallow the gate opens; past it, in the sunflowers, the Pallid ambush (CS-S11, M4). Losing there fades
## and puts you back by the bell tower (no game over). Then the Greywether, Pip and the Awakening
## (CS-S12, CS-S13) run in scenes/greywether_sequence.gd; play() returns when they're over.

const START := Vector3(0, 0, 16.5)
const AUNTIE_POS := Vector3(2.4, 0, 2.7)       # at the bell tower's door
const PIP_START := Vector3(-8, 0, 8)
const PIP_HOME := Vector3(-4.5, 0, 9.5)
const PIP_FIELD := Vector3(-9, 0, 17)          # "the field": toward where the brothers came from
const KETTLE_POS := Vector3(0.9, 0, -2.3)      # behind the tower, seen from the entrance
const TALLOW_POS := Vector3(0, 0, -18.6)
const TALLOW_ASIDE := Vector3(3.4, 0, -17.6)    # where she stands once the gate is open
const AMBUSH_Z := -30.0                         # walking past this (north of the gate) starts CS-S11
const PALLID_SPOTS := [Vector3(-6, 0, -40), Vector3(6, 0, -41), Vector3(0, 0, -43)]  # each in a clump of flowers
const RESPAWN := Vector3(0, 0, 6)               # by the bell tower
const CLEARING := Vector3(0, 0, -36)            # the ambush happens in this clearing in the sunflowers
const FENCE_RADIUS := 21.0
const GATE_HALF_WIDTH := 2.2

var tallow_body: Enemy
var pallid: Array = []
var fight_pending := false
var ambush_running := false
var latch_scripted := false
var gate_open := false
var gate_doors: Array[Node3D] = []
var gate_block: StaticBody3D
var auntie_solid: StaticBody3D
var greywether: GreywetherSequence
var pip: Node3D
var auntie: Node3D
var tallow: Node3D
var kettle: Node3D
var drawing: Node3D
var drawing_light: OmniLight3D
var drawing_mat: ShaderMaterial
var petals: MeshInstance3D   # what Pip brings back from the field
var antenna_mat: ShaderMaterial
var flicker: Tween           # Auntie's light while she cries


func build() -> void:
	free_roam = true
	env = dream_light(0.011, Vector3(-30, 34, 0))
	greywether = GreywetherSequence.new()  # made first: the ground and flowers use its drain map
	greywether.town = self
	add_child(greywether)
	greywether.make_drainable(_foliage())
	var lift := func(x: float, z: float) -> float:  # flat around the village and the meadow, hills beyond
		return smoothstep(52.0, 80.0, Vector2(x, z - clampf(z, -62.0, 0.0)).length()) * hills(x, z)
	land = lift
	ground(lift, greywether.make_drainable(ground_material(Color("a29750"), Color("7c8f49"))))
	solid(WorldBoundaryShape3D.new(), Vector3.ZERO)
	Village.build(self)
	gate_doors = Village.hedge_and_gate(self, FENCE_RADIUS, GATE_HALF_WIDTH)
	var block := BoxShape3D.new()
	block.size = Vector3(GATE_HALF_WIDTH * 2 + 1.0, 3, 1)
	gate_block = solid(block, Vector3(0, 1.5, gate_doors[0].position.z))
	_sunflower_path(lift)
	_landscape(lift)
	Fx.motes(self, Vector3(0, 2.5, 3), Vector3(14, 2.5, 14), Color("ffe0a0"), 45)
	Fx.motes(self, Vector3(0, 2.0, -38), Vector3(11, 2.0, 12), Color("ffe0a0"), 40)

	_build_npcs()
	_build_props()
	_build_player()
	_build_ui()
	camera.fov = 50
	move_camera(Vector3(-46, 26, 52), Vector3(30, 8, -60), 0.0)  # where the arrival pan starts
	camera.fov = 62
	camera.make_current()
	DialogueManager.started.connect(_on_dialogue_started)
	DialogueManager.finished.connect(_on_dialogue_finished)


## Runs after the fade-in: arrival cutscene, then free roam until the slice is over.
func play() -> void:
	Fx.sfx("bell", -6.0)
	place_title("Emberfall")
	await vista_pan(Vector3(-46, 26, 52), Vector3(30, 8, -60), Vector3(6, 13, 42), Vector3(0, 12, 0))
	DialogueManager.start("CS-S06")
	await DialogueManager.finished
	while not GameState.flags.get("ambush_done", false):
		await DialogueManager.finished
	await greywether.run()


## After Act 1: the gate stands open, Pip is still where he went grey. Once the Bell has rung nobody is left at home.
func settle() -> void:
	gate_open = true
	gate_block.queue_free()
	for i in gate_doors.size():
		gate_doors[i].rotation_degrees.y = [-100.0, 100.0][i]
	drawing.hide()
	petals.hide()
	kettle.hide()
	pip.position = GreywetherSequence.PIP_SPOT
	pip.rotation_degrees.y = 0.0
	rig_of(pip).stance = "idle"
	rig_of(pip).skin.set_shader_parameter("grey_below", 100.0)
	visit_at("pip", pip, "Stand with Pip", "VIS_EMB_PIP")
	tallow_body.position = TALLOW_ASIDE
	if GameState.flags.get("hollow_keeper_sealed", false):
		auntie.hide()
		auntie_solid.queue_free()
		tallow_body.hide()
		tallow_body.position.y = -20.0  # a hidden body still blocks the way
		return
	visit_at("auntie", auntie, "Talk to Auntie Antenna", "VIS_EMB_AUNTIE")
	visit_at("tallow", tallow, "Talk to Tallow", "VIS_EMB_TALLOW")


# --- interactions -------------------------------------------------------------------------------


## What the [E] prompt says for an interactable right now, or "" if there's nothing to do there.
func prompt_for(id: String) -> String:
	var f := GameState.flags
	match id:
		"auntie":
			if not f.get("auntie_briefed", false) or not f.get("kettle_asked", false):
				return "Talk to Auntie Antenna"
			if f.get("kettle_carried", false) and not f.get("kettle_found", false):
				return "Give Auntie her kettle"
		"pip":
			if not f.get("sun_drawing", false):
				return "Talk to Pip"
		"kettle":
			if f.get("kettle_asked", false) and not f.get("kettle_carried", false):
				return "Pick up the kettle"
		"tallow":
			if f.get("auntie_briefed", false) and not tallow_done():
				return "Talk to Tallow"
	return ""


func interact(id: String) -> void:
	if DialogueManager.is_active() or prompt_for(id) == "":
		return
	var f := GameState.flags
	match id:
		"auntie":
			if not f.get("auntie_briefed", false):
				_talk(auntie, "CS-S07")
			elif not f.get("kettle_asked", false):
				_talk(auntie, "CS-S08")
			else:
				_talk(auntie, "CS-S08_RETURN")
		"pip":
			_talk(pip, "CS-S09")
		"tallow":
			_talk(tallow, "CS-S10")
		"kettle":
			f["kettle_carried"] = true
			Fx.sfx("kettle")
			_hold(kettle, amoras, Vector3(-0.04, -0.06, 0.08))
			kettle.get_node("Sparkle").hide()
			Fx.sfx("chime", -6.0)
			_refresh_optional()


func _talk(npc: Node3D, dialogue_id: String) -> void:
	turn_toward(npc, player.global_position, 0.3)
	turn_toward(amoras, npc.global_position, 0.3)
	turn_toward(momoras, npc.global_position, 0.5)
	_frame(player.global_position, npc.global_position, 1.1, 0.0 if npc == tallow else 1.1)  # her broom would hide her face
	DialogueManager.start(dialogue_id)


func _on_dialogue_started(id: String) -> void:
	amoras_body.frozen = true
	momoras_body.frozen = true
	prompt_panel.hide()
	if not free_roam or framing:
		return
	if id == "CS-S06":
		_frame(player.global_position, player.global_position + Vector3(-1.3, 0, -1.4), 3.6)
	elif id != "CS-S11":  # that one has its own shot (cue pallid_emerge)
		_frame(amoras_body.global_position, momoras_body.global_position)


func _on_dialogue_finished(_id: String) -> void:
	amoras_body.frozen = not free_roam  # free_roam is off while a cutscene goes on after its dialogue
	momoras_body.frozen = not free_roam
	_refresh_optional()
	framing = false
	if free_roam:
		_camera_home()
	if fight_pending:
		fight_pending = false
		_tallow_spar()
	elif tallow_done() and not gate_open and fight == null:
		_open_gate()


func tallow_done() -> bool:
	var f := GameState.flags
	return f.get("tallow_talked", false) or f.get("tallow_respect", false) or f.get("tallow_pity", false)


func _process(_delta: float) -> void:
	if flicker == null or not flicker.is_running():  # Auntie's tuning light, slowly pulsing
		antenna_mat.set_shader_parameter("glow", 0.75 + 0.3 * sin(Time.get_ticks_msec() / 420.0))
	if gate_open and fight == null and not ambush_running and not GameState.flags.get("ambush_done", false) \
			and player.global_position.z < AMBUSH_Z and not DialogueManager.is_active():
		_ambush()
	update_prompt()


func _on_cue(beat: String) -> void:
	match beat:
		"pip_runs_up":
			pip.show()
			var spot := player.global_position + Vector3(-1.3, 0, -1.4)
			walk_to(pip, spot, 1.4).tween_callback(turn_toward.bind(pip, player.global_position, 0.3))
			turn_toward(amoras, spot, 0.6)
		"face_auntie":
			turn_toward(amoras, auntie.global_position, 0.3)
		"give_weapons":
			_give_weapons()
		"give_kettle":
			_hold(kettle, auntie, Vector3(-0.06, 0.02, 0.1))
			Fx.sfx("chime", -6.0)
		"static_tears":
			# Auntie "cries in static": her antenna light stutters.
			if flicker:
				flicker.kill()
			flicker = create_tween().set_loops(12)
			flicker.tween_property(antenna_mat, "shader_parameter/glow", 0.05, 0.06)
			flicker.tween_property(antenna_mat, "shader_parameter/glow", 2.6, 0.06)
			Fx.sfx("static", -10.0, 0.8)
			_close_up(auntie, 2.0, 2.2)
		"hold_drawing":
			_hold(drawing, amoras, Vector3(-0.05, 0.1, 0.06))
			rig_of(amoras).pose("read", 7.0)
		"pip_runs_off":
			walk_to(pip, PIP_FIELD, 1.8)
		"drawing_glows":
			var glow := create_tween().set_parallel()
			glow.tween_property(drawing_mat, "shader_parameter/glow", 0.5, 2.0)
			glow.tween_property(drawing_light, "light_energy", 1.1, 2.0)
			glow.tween_property(rig_of(amoras).skin, "shader_parameter/rim", 1.7, 2.5)
			Fx.sfx("chime", -4.0, 0.7)
			_close_up(amoras, 1.7, 2.6)
		"pip_returns":
			var spot := player.global_position + Vector3(-1.2, 0, 0.9)
			walk_to(pip, spot, 1.8).tween_callback(turn_toward.bind(pip, player.global_position, 0.3))
			petals.show()
		"give_back_drawing":
			rig_of(amoras).relax()
			_hold(drawing, pip, Vector3(-0.1, 0.07, 0.05))
			create_tween().tween_property(rig_of(amoras).skin, "shader_parameter/rim", 0.35, 2.5)
		"tallow_fight":
			fight_pending = true  # the spar starts when this dialogue closes
		"pallid_emerge":  # they rise out of the sunflowers
			for e in pallid:
				create_tween().tween_property(e.body, "position:y", 0.0, 1.6).set_trans(Tween.TRANS_SINE)
				Fx.dust(self, e.position, 5.0, Color(0.6, 0.62, 0.68, 0.5))
			Fx.sfx("drain", -8.0, 1.2)
			for b in [amoras, momoras]:
				turn_toward(b, Vector3(0, 0, -36), 0.4)
			if DialogueManager.is_active():
				var behind := (amoras_body.global_position + momoras_body.global_position) / 2.0
				_glide(behind + Vector3(1.9, 1.75, 4.2), Vector3(0, 0.9, -39), 1.6)


## A scripted walk (the CharacterRig sees itself moving and does the legs).


func _give_weapons() -> void:
	# Plain, dull, not glowing: they belonged to Wren and Sable.
	rig_of(amoras).give_weapon(CharacterLooks.sword(), 0.15, 1.0)
	rig_of(momoras).give_weapon(CharacterLooks.spear(), 0.9, 1.6)
	for b in [amoras, momoras]:  # small pop so the hand-over reads
		var mesh: Node3D = rig_of(b).weapon.get_child(0)
		mesh.scale = Vector3.ONE * 0.01
		create_tween().tween_property(mesh, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Fx.sfx("parry", -10.0, 0.7)


# --- building the village -------------------------------------------------------------------------


func _build_player() -> void:
	build_brothers(START, START + Vector3(1.6, 0, 0.9))
	stall(Vector3(3.6, 0, 11.8))


func _build_npcs() -> void:
	pip = character("Pip", PIP_START, 90)
	interactables["pip"] = pip
	var k := MeshKit.new()
	for i in 6:
		k.ball(Vector3(0.05, 0.02, 0.035), Vector3(sin(i * 2.1) * 0.05, 0.02 + i * 0.012, cos(i * 2.1) * 0.05),
			[Color("ff9fbf"), Color("ffd84d")][i % 2], Vector3(i * 31, i * 57, 0), 0.0, 7)
	petals = k.build(rig_of(pip).skin, rig_of(pip).j["fore_r"])  # his own material, so they go grey with him
	petals.position.y = -0.2
	petals.hide()
	pip.hide()  # runs up during CS-S06

	auntie = character("Auntie Antenna", AUNTIE_POS, 20)
	interactables["auntie"] = auntie
	antenna_mat = rig_of(auntie).j["head"].get_node("Bulb").material_override
	var auntie_block := CylinderShape3D.new()
	auntie_block.radius = 0.6
	auntie_block.height = 2.0
	auntie_solid = solid(auntie_block, AUNTIE_POS + Vector3(0, 1, 0))

	tallow_body = Enemy.new()  # stands still until the spar
	tallow_body.kind = "Tallow"
	tallow_body.position = TALLOW_POS
	tallow = character("Tallow", Vector3.ZERO, 0, tallow_body)
	tallow_body.body = tallow
	interactables["tallow"] = tallow
	var flame_light := OmniLight3D.new()
	flame_light.light_color = Color("ff9b3d")
	flame_light.omni_range = 3.0
	flame_light.position.y = 0.75
	rig_of(tallow).j["head"].add_child(flame_light)
	add_child(tallow_body)


func _build_props() -> void:
	# Auntie's kettle: hidden until she says it's gone, then it sits behind the tower with a little sparkle.
	kettle = Node3D.new()
	kettle.position = KETTLE_POS
	add_child(kettle)
	var copper := Color("c97b3d")
	var k := MeshKit.new()
	k.ball(Vector3(0.19, 0.15, 0.19), Vector3(0, 0.15, 0), copper)
	k.tube(0.13, 0.15, 0.04, Vector3(0, 0.02, 0), copper.darkened(0.3))
	k.ball(Vector3(0.1, 0.045, 0.1), Vector3(0, 0.28, 0), copper.lightened(0.15))
	k.ball(Vector3.ONE * 0.025, Vector3(0, 0.335, 0), Color("4a3226"))
	k.limb(Vector3(0.15, 0.13, 0), Vector3(0.3, 0.27, 0), 0.045, 0.025, copper)
	for i in 6:  # handle
		var a := lerpf(-1.35, 1.35, i / 6.0)
		var b := lerpf(-1.35, 1.35, (i + 1) / 6.0)
		k.limb(Vector3(sin(a) * 0.15, 0.24 + cos(a) * 0.17, 0), Vector3(sin(b) * 0.15, 0.24 + cos(b) * 0.17, 0), 0.016, 0.016, Color("4a3226"))
	k.build(MeshKit.toon(0.6), kettle)
	var sparkle := OmniLight3D.new()
	sparkle.name = "Sparkle"
	sparkle.light_color = Color("ffd9a0")
	sparkle.light_energy = 1.2
	sparkle.omni_range = 1.8
	sparkle.position.y = 0.6
	kettle.add_child(sparkle)
	var glint := Fx.particles(Color("ffe6b0"), 6, 1.2, 0.08)
	glint.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	glint.emission_sphere_radius = 0.3
	sparkle.add_child(glint)
	interactables["kettle"] = kettle
	kettle.hide()

	# Pip's sun drawing: crayon on paper. Glows when Amoras holds it, goes grey with Pip.
	drawing = Node3D.new()
	var d := MeshKit.new()
	var crayon := Color("ffc52e")
	d.box(Vector3(0.36, 0.28, 0.008), Vector3.ZERO, Color("f3e6c8"), Vector3.ZERO, 0.1)
	d.ball(Vector3(0.075, 0.075, 0.008), Vector3(0, 0.025, 0.006), crayon, Vector3.ZERO, 0.6, 16)
	for i in 9:
		var a := TAU * i / 9.0
		d.box(Vector3(0.014, 0.036, 0.006), Vector3(sin(a) * 0.103, 0.025 + cos(a) * 0.103, 0.006), crayon, Vector3(0, 0, -rad_to_deg(a)), 0.6)
	for side in [-1, 1]:
		d.ball(Vector3(0.009, 0.013, 0.006), Vector3(side * 0.024, 0.042, 0.013), Color("5a3116"), Vector3.ZERO, 0.0, 6)
	for i in 5:
		var a := lerpf(-1.0, 1.0, i / 4.0)
		d.ball(Vector3(0.008, 0.007, 0.006), Vector3(a * 0.032, 0.002 + a * a * 0.014, 0.013), Color("5a3116"), Vector3.ZERO, 0.0, 6)
	for i in 8:
		d.box(Vector3(0.008, 0.03, 0.006), Vector3(-0.15 + i * 0.043, -0.112, 0.005), Color("6a9a45"), Vector3(0, 0, 12 if i % 2 else -10))
	drawing_mat = MeshKit.toon(0.0)
	drawing_mat.set_shader_parameter("glow", 0.0)
	d.build(drawing_mat, drawing)
	drawing_light = OmniLight3D.new()
	drawing_light.light_color = Color("ffcf70")
	drawing_light.light_energy = 0.0
	drawing_light.omni_range = 2.5
	drawing_light.position.z = 0.15
	drawing.add_child(drawing_light)
	rig_of(pip).grip.add_child(drawing)
	drawing.position = Vector3(-0.1, 0.07, 0.05)
	rig_of(pip).stance = "carry"


## Side-quest hints under the objective.
func _refresh_optional() -> void:
	var f := GameState.flags
	var lines: Array[String] = []
	if not f.get("sun_drawing", false):
		lines.append("· Talk to Pip")
	if f.get("auntie_briefed", false) and not f.get("kettle_asked", false):
		lines.append("· Talk to Auntie again")
	elif f.get("kettle_asked", false) and not f.get("kettle_found", false):
		lines.append("· Bring Auntie her kettle" if f.get("kettle_carried", false) else "· Find Auntie's kettle (behind the tower)")
	if f.get("kettle_asked", false) and not f.get("kettle_carried", false):
		kettle.show()
	var changed := optional_label.text != "\n".join(lines.map(Lang.t))
	optional_label.text = "\n".join(lines.map(Lang.t))
	# Pip appears in CS-S06; no hints before that, and none once the Greywether is here.
	optional_box.visible = not lines.is_empty() and pip.visible and not f.get("greywether_seen", false)
	if changed and optional_box.visible:
		UiStyle.slide_in(optional_box)


# --- M4: the spar, the gate, the ambush -----------------------------------------------------------------


func _tallow_spar() -> void:
	fight = Combat.new([amoras_body, momoras_body], [tallow_body])
	add_child(fight)
	var won: bool = await fight.ended
	fight = null
	await get_tree().create_timer(1.2, false).timeout
	tallow_body.reset()  # she pulls them up either way
	amoras_body.revive()
	momoras_body.revive()
	turn_toward(tallow, player.global_position, 0.3)
	DialogueManager.start("CS-S10_WIN" if won else "CS-S10_LOSE")  # gate opens when it closes


func _open_gate() -> void:
	gate_open = true
	Fx.sfx("block", -4.0, 0.5)
	gate_block.queue_free()
	for i in gate_doors.size():
		create_tween().tween_property(gate_doors[i], "rotation_degrees:y", [-100.0, 100.0][i], 1.2) \
			.set_trans(Tween.TRANS_SINE)
	walk_to(tallow_body, TALLOW_ASIDE, 1.0).tween_callback(turn_toward.bind(tallow, Vector3(0, 0, -10), 0.3))


## Everything round the village and the meadow: sunflowers to the horizon (drained to the north, where the
## Greywether comes from), light, birds. The south side stays low near the village: the camera is there.
func _landscape(lift: Callable) -> void:
	var inside := PackedVector2Array(Village.BOUNDARY)
	var taken := func(p: Vector3) -> bool:
		return Geometry2D.is_point_in_polygon(Vector2(p.x * 0.92, p.z * 0.92), inside) \
			or (absf(p.x) < 18.0 and p.z < -18.0 and p.z > -62.0) or (absf(p.x) < 34.0 and p.z > 0.0 and p.z < 50.0) \
			or (p.z > 0.0 and absf(p.x - p.z * 0.02) < 5.0)
	sunflowers(Rect2(-58, -76, 116, 134), func(p: Vector3) -> bool:
		if taken.call(p):
			return true
		for house in [Vector2(-47, -6), Vector2(-45, 24), Vector2(-24, 48), Vector2(18, 50), Vector2(44, 30), Vector2(48, 2), Vector2(40, -24), Vector2(-40, -26)]:
			if Vector2(p.x, p.z).distance_to(house) < 6.0:
				return true
		return false, Vector3.ZERO, 31, lift)
	far_field(240.0, 5.5, func(p: Vector3) -> int:
		if p.x > -58.0 and p.x < 58.0 and p.z > -76.0 and p.z < 58.0:
			return 0
		return 2 if p.z < -95.0 + sin(p.x * 0.07) * 14.0 else 1, 73, lift)
	Vista.horizon(self)
	Vista.shafts(self, Vector3(-4, 0, 6), Vector2(34, 26), 10)
	Vista.shafts(self, Vector3(0, 0, -44), Vector2(16, 10), 4, 8)
	Vista.birds(self, Vector3(0, 34, 0), 40.0)
	Vista.critters(self, Vector3(0, 0, 6), Vector2(26, 24), 36)
	Fx.motes(self, Vector3(0, 6.0, 8), Vector3(34, 5.0, 28), Color("ffd98a"), 70)


## Past the gate: a meadow walled by tall sunflowers, with a few clumps the Pallid hide in.
## The meadow is wide open toward the gate because the camera sits behind you (south): flowers there would hide
## the fight.
func _sunflower_path(lift: Callable) -> void:
	sunflowers(Rect2(-18, -62, 36, 38), func(p: Vector3) -> bool:
		return p.z > -24.5 or absf(p.x) < 2.2 or (absf(p.x) < 11.0 and p.z > CLEARING.z - 9.5),
		CLEARING, 23)
	grass(Rect2(-40, -60, 80, 108), 7000, func(p: Vector3) -> bool:
		return Vector2(p.x, p.z).length() < 8.0 or absf(p.x) < 2.2, 9, Color("8d9a48"), lift)
	for spot in PALLID_SPOTS:
		sunflowers(Rect2(spot.x - 2, spot.z - 2, 4, 4), func(p: Vector3) -> bool: return p.distance_to(spot) < 1.0 or absf(p.x) < 1.5,  # the path stays open
			CLEARING, int(spot.x * 7 - spot.z))
	Vista.path(self, [Vector3(0, 0, -28), Vector3(0.5, 0, -36), Vector3(-0.4, 0, -46), Vector3(0, 0, -56)], 3.6,  # out of the gate
		greywether.make_drainable(ground_material(Color("cfa67c"), Color("b98e68"), 0.6)), lift)
	for x in [-13.5, 13.5]:
		var side := BoxShape3D.new()
		side.size = Vector3(1, 4, 33)
		solid(side, Vector3(x, 2, -37.5))
	var back := BoxShape3D.new()
	back.size = Vector3(28, 4, 1)
	solid(back, Vector3(0, 2, -53))


func _spawn_pallid() -> void:
	for spot in PALLID_SPOTS:
		var e := Enemy.new()
		e.kind = "Pallid"
		e.position = spot
		var look := character("Pallid", Vector3.ZERO, 0, e)
		look.position.y = -2.0       # still under the flowers
		e.body = look
		add_child(e)
		pallid.append(e)


func _ambush() -> void:
	ambush_running = true
	_spawn_pallid()
	if not GameState.flags.get("pallid_seen", false):
		DialogueManager.start("CS-S11")  # its first node cues pallid_emerge
		await DialogueManager.finished
		GameState.flags["pallid_seen"] = true
	else:
		_on_cue("pallid_emerge")
	while pallid[0].body.position.y < -0.01:  # the fight starts once they're all the way up
		await get_tree().process_frame
	fight = Combat.new([amoras_body, momoras_body], pallid)
	add_child(fight)
	_ring_clearing(true)
	if not GameState.flags.get("latch_taught", false):
		_scripted_latch()
	var won: bool = await fight.ended
	fight = null
	_ring_clearing(false)
	latch_scripted = false
	if won:
		await get_tree().create_timer(1.5, false).timeout
		amoras_body.revive()
		momoras_body.revive()
		DialogueManager.start("CS-S11_AFTER")  # sets ambush_done + objective "Snooze Fields."
	else:
		await _respawn()
	ambush_running = false


## CS-S11: early in the first ambush one Pallid jumps on Momoras; Amoras has to throw it off.
## The Pallid hold their attacks until then, so it always plays out the same way.
func _scripted_latch() -> void:
	fight.hold_attacks = true
	await get_tree().create_timer(1.5, false).timeout
	while fight and (DialogueManager.is_active() or _idle_pallid().is_empty()):
		await get_tree().process_frame
	if fight == null:
		return
	if momoras_body.is_out() or amoras_body.is_out() or momoras_body.state == Brother.S.LATCHED:
		fight.hold_attacks = false
		return
	_idle_pallid()[0].leap_at(momoras_body)
	await get_tree().create_timer(0.5, false).timeout
	if fight:
		fight.hold_attacks = false
	if fight == null or momoras_body.state != Brother.S.LATCHED:
		return
	latch_scripted = true
	momoras_body.mash_rate = 0.0  # this time he waits for his brother
	DialogueManager.start("CS-S11_LATCH")
	await DialogueManager.finished
	if fight:
		fight.hint = "[I]  Clinch: throw it off Momoras!"
	if not amoras_body.freed_partner.is_connected(_on_freed):
		amoras_body.freed_partner.connect(_on_freed)


## Keeps the ambush fight in the meadow (the flowers would hide the camera).
func _ring_clearing(on: bool) -> void:
	ring_arena(on, CLEARING)


func _idle_pallid() -> Array:
	return pallid.filter(func(e): return e.state in [Enemy.S.IDLE, Enemy.S.APPROACH, Enemy.S.RECOVER])


func _on_freed() -> void:
	momoras_body.mash_rate = 0.12
	if fight:
		fight.hint = ""
	if latch_scripted:
		latch_scripted = false
		GameState.flags["latch_taught"] = true
		DialogueManager.start("CS-S11_FREED")


## Both brothers down in the ambush: fade out, wake up by the bell tower, Pallid reset. No game over.
func _respawn() -> void:
	momoras_body.mash_rate = 0.12
	retry_id = "CS-S11_RETRY"
	var clear := func():
		for e in pallid:
			e.queue_free()
		pallid.clear()
	await respawn(RESPAWN, clear, Vector3(0, 0, 7))  # in from the village entrance
