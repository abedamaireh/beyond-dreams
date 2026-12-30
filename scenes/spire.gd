extends FreeRoamScene
## Act 6 — The Spire (docs/THE_SPIRE.md). Act 5 is not playable: the Old Kettler's confession is on the way up.
##   climb (three landings) -> the fire -> the battle at the door -> the top: the Collector, his fight
##   (scenes/collector_fight.gd), the Three Roads -> the dream half of the ending. scenes/ending.gd follows.
## Everything but the fight is staged with puppets; the two fighting brothers only appear in the top room.

signal act_done

const TOWER := Vector3(0, 0, -30)
const FIRE := Vector3(0, 0, 4)
const ROOM := Vector3.ZERO      # the top room replaces the courtyard, on the same ground
const ROOM_RADIUS := 13.0
const LANDINGS := [30, 62, 94]  # stair numbers
const STAIR_TURN := 0.11        # radians per step
const STAIR_RISE := 0.19

var below: Array = []       # the courtyard and the tower, hidden at the top
var room: Node3D
var room_mat: ShaderMaterial
var cast := {}              # name -> puppet
var collector_fight: CollectorFight
var bonfire: Node3D
var broom: Node3D


func build() -> void:
	retry_id = "ACT6_RETRY"
	env = dream_light(0.005, Vector3(-30, 36, 0))  # thin, or the black stone turns pink
	var first := get_child_count()
	_build_courtyard()
	below = get_children().slice(first)
	_build_room()
	build_brothers(ROOM + Vector3(-1.0, 0, 6), ROOM + Vector3(1.0, 0, 6.2))
	arm_awakened()
	_hide_brothers(true)
	_build_cast()
	_build_ui()
	collector_fight = CollectorFight.new()
	collector_fight.town = self
	add_child(collector_fight)
	free_roam = false
	move_camera(Vector3(16, 3, 8), Vector3(0, 16, -30), 0.0)
	camera.make_current()
	DialogueManager.started.connect(_on_dialogue_started)
	DialogueManager.finished.connect(_on_dialogue_finished)


func play() -> void:
	await _climb()
	await _fire()
	await _battle()
	await _top()
	await _boss()
	await _roads()
	act_done.emit()


# --- the climb ------------------------------------------------------------------------------------

## A point on the spiral stair; i counts steps from the bottom.
func _stair(i: float, out := 7.0) -> Vector3:
	var a := i * STAIR_TURN
	return TOWER + Vector3(sin(a) * out, i * STAIR_RISE + 0.2, cos(a) * out)


func _climbers_at(i: float) -> void:
	var order := ["Amoras", "Momoras", "Old Kettler"]
	for n in 3:
		var at := i - n * 2.6
		var who: Node3D = cast[order[n]]
		who.position = _stair(maxf(at, 0.0))
		who.rotation.y = at * STAIR_TURN + PI / 2.0  # facing up the stair


func _stair_shot(i: float, creep := 0.6, seconds := 12.0) -> void:
	var focus := _stair(i - 3.0, 6.5) + Vector3(0, 1.0, 0)
	shot(_stair(i + 6.0, 13.5) + Vector3(0, 1.6, 0), focus, creep, seconds)


func _climb() -> void:
	for who in ["Amoras", "Momoras", "Old Kettler"]:
		cast[who].show()
	_climbers_at(5.0)
	shot(Vector3(19, 2.5, 6), Vector3(0, 17, -30), 2.0, 9.0)  # looking all the way up
	await _say("ACT6_TITLE")
	await _say("ACT6_BASE")
	var from := 5.0
	for n in 3:
		await _walk_stairs(from, LANDINGS[n])
		from = LANDINGS[n]
		_on_landing(from)
		var middle: Vector3 = cast["Momoras"].position
		var out := Vector3(middle.x - TOWER.x, 0, middle.z - TOWER.z).normalized()
		shot(middle + out * 7.5 + Vector3(0, 1.8, 0), middle + Vector3(0, 0.7, 0), 0.6, 12.0)  # side on: all three show
		if n == 2:
			omni(_stair(from, 8.5) + Vector3(0, 0.6, 0), Color("ff9a4a"), 2.0, 7.0)
		turn_toward(cast["Old Kettler"], cast["Momoras"].position, 0.3)
		turn_toward(cast["Momoras"], cast["Old Kettler"].position, 0.3)
		await _say("ACT6_LANDING%d" % (n + 1))


## On a landing all three stand on the slab itself, or the last one is hidden under it.
func _on_landing(i: float) -> void:
	var order := ["Amoras", "Momoras", "Old Kettler"]
	for n in 3:
		var at := i - n * 1.9
		var who: Node3D = cast[order[n]]
		who.position = _stair(at, 7.6)
		who.position.y = _stair(i - 1.0).y - 0.19
		who.rotation.y = at * STAIR_TURN + PI / 2.0


func _on_cue(beat: String) -> void:
	if beat == "momoras_sits":
		rig_of(cast["Momoras"]).pose("sit")  # the rig lowers its own hips


## No dialogue box while they walk, so Skip has to be told.
func _walk_stairs(from: float, to: float) -> void:
	await get_tree().process_frame
	DialogueManager.cutscene(true)
	_stair_shot(from, 0.0, 0.1)
	var walk := create_tween()
	walk.tween_method(func(i: float):
		_climbers_at(i)
		_camera_step(1.0, Vector3.ZERO, _stair(i + 6.0, 13.5) + Vector3(0, 1.6, 0), Vector3.ZERO, _stair(i - 3.0, 6.5) + Vector3(0, 1.0, 0)),
		from, to, 3.0)
	await DialogueManager.beat(3.0)
	if walk.is_valid():
		walk.custom_step(10.0)
	DialogueManager.cutscene(false)


# --- the fire -------------------------------------------------------------------------------------

func _fire() -> void:
	await _black(true)
	GameState.set_objective("")
	for who in cast:
		cast[who].hide()
	var f := GameState.flags
	var circle: Array = ["Momoras", "Amoras", "Tallow", "Wren", "Old Kettler"]
	if f.get("napsalot_gentle", false):
		circle.append("Sir Napsalot")
	if f.get("juniper_told_truth", false):
		circle.append("Juniper")
	if f.get("chip_joined", false):
		circle.append("Chip")
	for i in circle.size():
		var a := TAU * i / circle.size() + 0.25
		var who: Node3D = cast[circle[i]]
		who.show()
		_stand(who, FIRE + Vector3(sin(a) * 3.0, 0, cos(a) * 3.0), FIRE)
	_stand(cast["Momoras"], FIRE + Vector3(0.9, 0, -2.2), FIRE + Vector3(-0.5, 0, 3))
	bonfire.show()
	shot(FIRE + Vector3(-4.6, 2.4, 5.4), FIRE + Vector3(0.2, 1.0, -0.8), 1.4, 30.0)
	await _black(false)
	await _say("ACT6_FIRE")


# --- the battle -----------------------------------------------------------------------------------

func _battle() -> void:
	await _black(true)
	var f := GameState.flags
	var grumpy: bool = f.get("napsalot_grumpy", false)
	var truth: bool = f.get("juniper_told_truth", false)
	bonfire.hide()
	for who in cast:
		cast[who].hide()
	rig_of(cast["Momoras"]).relax()
	var line := {"Amoras": Vector3(-1.2, 0, -4), "Momoras": Vector3(1.2, 0, -4), "Tallow": Vector3(2.8, 0, -3.2),
		"Wren": Vector3(-4.2, 0, -13), "Old Kettler": Vector3(3.6, 0, -9), "Juniper": Vector3(-3, 0, -7), "Sir Napsalot": Vector3(6.5, 0, 0)}
	for who in line:
		var shown: bool = who != "Juniper" or truth or f.get("juniper_protected", false)
		shown = shown and (who != "Sir Napsalot" or grumpy or f.get("napsalot_gentle", false))
		cast[who].visible = shown
		_stand(cast[who], line[who], line[who] + Vector3(0, 0, 8))
	var foes: Array[Node3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 61
	for i in 11:  # the Pallid, two Nightmares, and the Drowners
		var kind: String = "Greywether" if i < 2 else ("Chipped" if i > 7 else "Pallid")
		var at := Vector3(-7.5 + i * 1.4 + rng.randf_range(-0.4, 0.4), 0, 9.0 + rng.randf() * 4.0)
		var foe := character(kind, at, 180)
		foe.scale = Vector3.ONE * (0.75 if i < 2 else 1.0)
		foes.append(foe)
		walk_to(foe, Vector3(at.x * 0.8, 0, rng.randf_range(-0.5, 2.5)), 3.5)
	shot(Vector3(11, 5.5, 9), Vector3(0, 1.2, -5), 2.0, 8.0)
	await _black(false)
	Fx.sfx("drain", -4.0, 0.9)
	await _wait(1.8)
	var old: Node3D = cast["Wren"]
	shot(old.position + Vector3(1.3, 1.7, 2.9), old.position + Vector3(0, 1.15, 0), 0.4, 20.0)  # her reveal, close
	await _say("ACT6_WREN")

	# Tallow.
	var momo: Node3D = cast["Momoras"]
	var tallow: Node3D = cast["Tallow"]
	shot(momo.position + Vector3(-3.6, 1.8, 3.4), momo.position + Vector3(0.6, 1.0, 0), 0.6, 8.0)
	for i in 3:
		var pallid := foes[3 + i]
		rig_of(pallid).pose("cling")
		create_tween().tween_property(pallid, "position", momo.position + Vector3(-0.7 + i * 0.7, 0.3, 0.6), 0.4)
	Fx.sfx("whoosh", -2.0, 0.8)
	await _wait(0.8)
	walk_to(tallow, momo.position + Vector3(0.7, 0, 0.9), 0.3)
	await _wait(0.3)
	rig_of(tallow).play([["broom", 0.3, 40.0]])
	_fall(foes[3], momo.position + Vector3(-2.6, 0, 1.8))
	_fall(foes[4], momo.position + Vector3(-1.2, 0, 2.8))
	await _wait(0.5)
	Fx.burst(self, tallow.position + Vector3(0, 0.9, 0), Color("c9d0dc"), 2.0)
	Fx.sfx("sword_hit", -2.0, 0.7)
	_fall(tallow, tallow.position)
	rig_of(momo).mood("sad")
	turn_toward(momo, tallow.position, 0.4)
	await _say("ACT6_TALLOW_FALLS")

	# Her broom.
	if rig_of(tallow).weapon:
		rig_of(tallow).weapon.hide()
	CharacterLooks.broom().build(MeshKit.toon(), broom)
	broom.reparent(rig_of(momo).grip, false)
	broom.position = Vector3(0, -0.2, 0)
	rig_of(momo).stance = "carry"
	rig_of(momo).mood("angry")
	Fx.ring(self, momo.position, Color("4d9dff"), 3.0, 0.5, true)
	shot(momo.position + Vector3(1.6, 1.7, 3.4), momo.position + Vector3(0, 1.5, 0), 0.5, 6.0)
	await _say("ACT6_CHARGE")
	walk_to(momo, Vector3(0.8, 0, -1.0), 0.8)
	walk_to(cast["Amoras"], Vector3(-1.0, 0, -1.2), 0.8)
	for i in [5, 6, 7]:
		_fall(foes[i], foes[i].position + Vector3(0, 0, 2.0))
	Fx.burst(self, Vector3(0, 1.0, 1.0), Color("ffb864"), 4.0)
	await _wait(1.0)

	# The gate.
	var nap: Node3D = cast["Sir Napsalot"]
	if nap.visible:
		shot(nap.position + Vector3(-4.5, 3.0, 5.5), nap.position + Vector3(0, 2.0, 0), 0.6, 8.0)
		if grumpy:
			rig_of(nap).pose("doze")
			await _wait(0.6)
			_fall(nap, nap.position)
			await _say("ACT6_NAP_GRUMPY")
		else:
			turn_toward(cast["Amoras"], nap.position, 0.3)
			await _say("ACT6_NAP_GENTLE")

	# Wren shuts the inner door from the inside.
	var wren: Node3D = cast["Wren"]
	var door := TOWER + Vector3(0, 0, 6.4)
	_stand(wren, door + Vector3(0, 0, 0.8), door + Vector3(0, 0, 8))
	shot(door + Vector3(3.4, 2.0, 6.0), door + Vector3(0, 1.4, 0), 0.6, 8.0)
	await _say("ACT6_WREN_DOOR")
	walk_to(wren, door + Vector3(0, 0, -0.9), 0.8)
	await _wait(0.9)
	for side in [-1, 1]:
		create_tween().tween_property(below_door(side), "rotation_degrees:y", 0.0, 0.5)
	await _wait(0.6)
	wren.hide()
	Fx.sfx("block", 0.0, 0.4)
	Fx.dust(self, door, 4.0)
	await _wait(0.8)

	# The Old Kettler.
	var kettler: Node3D = cast["Old Kettler"]
	shot(kettler.position + Vector3(-2.6, 1.3, 3.0), kettler.position + Vector3(0, 0.6, 0), 0.4, 10.0)
	rig_of(kettler).pose("sit")
	_stand(momo, kettler.position + Vector3(-1.2, 0, 0.3), kettler.position)
	await _say("ACT6_KETTLER_FALLS")
	_fall(kettler, kettler.position)
	await _wait(1.0)

	var juniper: Node3D = cast["Juniper"]
	if juniper.visible:
		shot(juniper.position + Vector3(2.6, 1.3, 3.0), juniper.position + Vector3(0, 0.9, 0), 0.5, 10.0)
		for i in 3:
			Fx.ring(self, juniper.position, Color("6fd4ff"), 1.5 + i, 0.6, true)
		if truth:
			rig_of(juniper).pose("guard")
			await _say("ACT6_JUNIPER_STAYS")
		else:
			await _say("ACT6_JUNIPER_FADE")
			Fx.sfx("drain", -4.0, 1.6)
			create_tween().tween_property(juniper, "scale", Vector3(1.0, 0.01, 1.0), 1.2)
			await _wait(1.2)
			juniper.hide()

	# Up the last stair.
	shot(TOWER + Vector3(2, 2.0, 15), TOWER + Vector3(0, 7, 6), 1.0, 4.0)
	for who in ["Amoras", "Momoras"]:
		walk_to(cast[who], door + Vector3(0.8 if who == "Momoras" else -0.8, 0, 0.5), 2.0)
	await _wait(2.2)
	await _black(true)
	for foe in foes:
		foe.queue_free()


# --- the top --------------------------------------------------------------------------------------

func _top() -> void:
	for node in below:
		if node is Node3D:
			node.hide()
	for who in cast:
		cast[who].hide()
	room.show()
	for who in ["Amoras", "Momoras"]:
		var puppet: Node3D = cast[who]
		puppet.show()
		_stand(puppet, ROOM + Vector3(-1.0 if who == "Amoras" else 1.0, 0, 3.0), ROOM + Vector3(0, 0, -5))
		brothers[who] = puppet
		rig_of(puppet).mood("")
	var him: Node3D = cast["The Collector"]
	him.show()
	brothers["The Collector"] = him
	_stand(him, ROOM + Vector3(0, 0, -5), ROOM)
	shot(ROOM + Vector3(3.6, 2.6, 8.0), ROOM + Vector3(0, 1.4, -2), 1.5, 25.0)
	await _black(false)
	await _say("ACT6_COLLECTOR")


func _boss() -> void:
	await _black(true)
	for who in ["Amoras", "Momoras", "The Collector"]:
		cast[who].hide()
	_hide_brothers(false)
	brothers["Amoras"] = amoras_body.body
	brothers["Momoras"] = momoras_body.body
	_place(amoras_body, ROOM + Vector3(-1.0, 0, 6), ROOM)
	_place(momoras_body, ROOM + Vector3(1.0, 0, 6.2), ROOM)
	_black(false)
	while not await collector_fight.run():
		await respawn(ROOM + Vector3(-0.8, 0, 6), collector_fight.clear)


## Phase 2 takes the colour out of the room.
func drain_room(on: bool) -> void:
	create_tween().tween_method(func(h: float): room_mat.set_shader_parameter("grey_below", h),
		-1.0 if on else 9.0, 9.0 if on else -1.0, 1.6)
	if on:
		Fx.sfx("drain", -4.0, 0.7)


func coat_off(rig: CharacterRig) -> void:
	Fx.burst(self, rig.global_position + Vector3(0, 1.6, 0), Color("8d6f5c"), 3.0)
	rig.get_node("hips/torso/Coat").hide()
	for panel in rig.skirt:
		panel[0].hide()


# --- the three roads ------------------------------------------------------------------------------

## Pour needs every kindness: a gentle wake, the truth, the choice left to him, and Tallow talked to or beaten.
static func pour_open() -> bool:
	var f := GameState.flags
	return f.get("napsalot_gentle", false) and f.get("juniper_told_truth", false) and f.get("grumble_chose", false) \
		and (f.get("tallow_talked", false) or f.get("tallow_respect", false))


func _roads() -> void:
	cutscene(true)
	DialogueManager.cutscene(false)
	GameState.set_objective("")
	await _black(true)
	var him := collector_fight.boss
	var a := amoras_body
	var m := momoras_body
	_place(a, ROOM + Vector3(-1.0, 0, 2), ROOM + Vector3(0, 0, -5))
	_place(m, ROOM + Vector3(1.0, 0, 2.2), ROOM + Vector3(0, 0, -5))
	him.global_position = ROOM + Vector3(0, 0, -2)
	him.body.rotation.y = 0.0
	him.body.position = Vector3.ZERO
	him.visual.rotation = Vector3.ZERO
	him.visual.pose("sit")
	him.visual.position.y = -0.7  # on his knees, holding it
	var roads := _build_roads()
	create_tween().tween_property(env, "fog_density", 0.017, 1.5)  # the script has them in fog
	shot(ROOM + Vector3(0, 6.5, 10.0), ROOM + Vector3(0, 0.6, -5), 1.5, 20.0)
	await _black(false)
	AudioManager.play_music("finale_theme", 3.0)
	await _say("ACT6_ROADS")
	await _say("ACT6_CHOICE_OPEN" if pour_open() else "ACT6_CHOICE_LOCKED")
	roads.queue_free()
	create_tween().tween_property(env, "fog_density", 0.004, 2.0)
	var f := GameState.flags
	if f.get("ending_wake", false):
		await _wake(him)
	elif f.get("ending_keep", false):
		await _keep(him)
	else:
		await _pour(him)


## Three lit ways across the floor, fanning out into the fog: dawn, gold and cold.
func _build_roads() -> Node3D:
	var node := Node3D.new()
	node.position = ROOM + Vector3(0, 0, -3)
	add_child(node)
	var k := MeshKit.new()
	var colors := [Color("ff8a78"), Color("f2a300"), Color("2f7cf0")]  # dawn, gold, cold
	for i in 3:
		var yaw := deg_to_rad((i - 1) * -38.0)
		var dir := Vector3(sin(yaw), 0, -cos(yaw))
		for n in 9:
			k.box(Vector3(1.5 - n * 0.07, 0.03, 0.8), dir * (1.0 + n * 1.0) + Vector3(0, 0.03, 0), colors[i], Vector3(0, -rad_to_deg(yaw), 0), 0.15)
	k.build(MeshKit.toon(), node)
	Fx.motes(node, Vector3(0, 0.8, -5), Vector3(7, 0.8, 4), Color("fff2dc"), 60)
	return node


func _wake(him: Enemy) -> void:
	var a := amoras_body
	walk_to(a, ROOM + Vector3(0, 0, -4), 1.5)
	shot(ROOM + Vector3(5.5, 3.0, 7.0), ROOM + Vector3(0, 3.0, -9), 1.0, 14.0)
	await _wait(1.5)
	var morrow := _morrow()
	create_tween().tween_property(morrow, "position:y", 0.0, 2.5).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(env, "adjustment_saturation", 1.6, 2.5)
	create_tween().tween_property(env, "ambient_light_energy", 1.0, 2.5)
	Fx.sfx("awaken", -2.0, 0.6)
	for i in 4:
		Fx.ring(self, ROOM + Vector3(0, 0, -8), Color("ffd9c2"), 5.0 + i * 4.0, 2.0)
	var back := _pallid_return()
	await _wait(2.5)
	for who in back:
		_unmask(who)
	_fade_away(him)
	await _say("ACT6_WAKE")
	exit_fade = Color.WHITE


func _keep(him: Enemy) -> void:
	var a := amoras_body
	walk_to(a, ROOM + Vector3(0, 0, -0.9), 1.0)
	shot(ROOM + Vector3(3.6, 2.2, 4.0), ROOM + Vector3(0, 1.0, -1.5), 0.8, 14.0)
	await _wait(1.0)
	var jar := him.visual.grip.get_child(0) as Node3D  # it changes hands
	jar.reparent(a.visual.grip, false)
	a.visual.stance = "carry"
	_fade_away(him)
	Fx.sfx("chime", -4.0, 0.4)
	create_tween().tween_property(env, "ambient_light_color", Color("ffc04a"), 3.0)
	create_tween().tween_property(env, "fog_light_color", Color("e0a030"), 3.0)
	await _wait(2.0)
	turn_toward(momoras_body.body, a.global_position, 0.4)
	await _say("ACT6_KEEP")


func _pour(him: Enemy) -> void:
	var a := amoras_body
	var m := momoras_body
	walk_to(a, ROOM + Vector3(-1.0, 0, -1.4), 1.0)
	walk_to(m, ROOM + Vector3(1.0, 0, -1.4), 1.0)
	shot(ROOM + Vector3(4.0, 2.6, 4.6), ROOM + Vector3(0, 0.8, -2), 0.8, 16.0)
	await _wait(1.2)
	for b in [a, m]:
		turn_toward(b.body, him.global_position, 0.3)
		b.visual.pose("pull")
	var pour := Fx.particles(Color("ffc04a"), 70, 1.0, 0.09)
	pour.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	pour.emission_sphere_radius = 0.2
	pour.gravity = Vector3(0, -6, 0)
	pour.initial_velocity_max = 0.6
	pour.position = ROOM + Vector3(0, 1.1, -1.4)
	add_child(pour)
	Fx.sfx("drain", -2.0, 0.6)
	await _wait(1.4)
	create_tween().tween_property(env, "adjustment_saturation", 0.55, 3.0)
	create_tween().tween_property(env, "ambient_light_color", Color("9fb8e0"), 3.0)
	create_tween().tween_property(env, "fog_light_color", Color("93a4c0"), 3.0)
	var back := _pallid_return()
	await _wait(1.8)
	for who in back:
		_unmask(who)
		rig_of(who).pose("guard")  # arms round themselves: it is cold
	pour.emitting = false
	for b in [a, m]:
		b.visual.relax()
	await _say("ACT6_POUR")
	await _wait(1.0)


## The Pallid come up to see.
func _pallid_return() -> Array[Node3D]:
	var list: Array[Node3D] = []
	for i in 4:
		var who := character("Pallid", ROOM + Vector3(-7.0 + i * 4.6, -2.0, -8), 0)
		create_tween().tween_property(who, "position:y", 0.0, 1.6)
		list.append(who)
	return list


## The kettle mask falls off and there was a person under it.
func _unmask(who: Node3D) -> void:
	var head: Node3D = who.get_node("Body/hips/torso/head")
	Fx.burst(self, head.global_position, Color("c9d0dc"), 1.5)
	for part in head.get_children():
		part.visible = false
	var k := MeshKit.new()
	k.ball(Vector3(0.17, 0.19, 0.17), Vector3(0, 0.18, 0), CharacterLooks.SKIN)
	k.ball(Vector3(0.18, 0.13, 0.18), Vector3(0, 0.27, -0.03), Color("4a3226"))
	for side in [-1, 1]:
		k.ball(Vector3.ONE * 0.025, Vector3(side * 0.065, 0.2, 0.16), CharacterLooks.INK)
	k.build(MeshKit.toon(), head)


func _fade_away(him: Enemy) -> void:
	Fx.burst(self, him.global_position + Vector3(0, 1.2, 0), Color("ffd27a"), 4.0)
	create_tween().tween_property(him.body, "scale", Vector3(0.01, 1.4, 0.01), 1.6).set_trans(Tween.TRANS_SINE)


## A salamander of dawn fog, the size of the room. A prop, not a character: nothing but Morrow's lines.
func _morrow() -> Node3D:
	var node := Node3D.new()
	node.position = ROOM + Vector3(0, -9, -12)
	add_child(node)
	var k := MeshKit.new()
	var skin := Color("f7b9a0")
	var belly := Color("ffe3c8")
	k.ball(Vector3(2.4, 1.7, 3.0), Vector3(0, 1.6, -3), skin, Vector3.ZERO, 0.25, 22)
	k.ball(Vector3(2.0, 1.4, 1.8), Vector3(0, 3.6, 0), skin, Vector3.ZERO, 0.25, 22)
	k.ball(Vector3(1.6, 0.8, 1.4), Vector3(0, 3.1, 0.7), belly, Vector3.ZERO, 0.25, 18)
	for side in [-1, 1]:
		k.ball(Vector3.ONE * 0.55, Vector3(side * 1.3, 4.6, 0.6), skin, Vector3.ZERO, 0.25)
		k.ball(Vector3.ONE * 0.28, Vector3(side * 1.3, 4.65, 1.05), Color("3a2a3a"))
		k.ball(Vector3.ONE * 0.08, Vector3(side * 1.22, 4.75, 1.3), Color.WHITE, Vector3.ZERO, 1.0)
		for i in 3:  # gills
			k.limb(Vector3(side * 1.8, 3.6 + i * 0.4, -0.4), Vector3(side * (3.2 - i * 0.2), 3.9 + i * 0.8, -1.0), 0.28, 0.08, Color("ff8a7a"), 0.5)
		k.limb(Vector3(side * 1.6, 2.0, -0.5), Vector3(side * 3.0, 0.2, 1.4), 0.6, 0.35, skin, 0.2)
	k.limb(Vector3(0, 1.4, -5.4), Vector3(3.5, 0.8, -7.5), 1.0, 0.2, skin, 0.25)
	k.build(MeshKit.toon(), node)
	Fx.motes(node, Vector3(0, 2.5, -1), Vector3(5, 3, 4), Color("ffd9c2"), 90)
	rig_of(amoras_body.body).look_toward(node)
	return node


# --- staging --------------------------------------------------------------------------------------

func _stand(who: Node3D, at: Vector3, facing: Vector3) -> void:
	who.position = at
	who.rotation = Vector3(0, atan2(facing.x - at.x, facing.z - at.z), 0)


func _fall(who: Node3D, at: Vector3) -> void:
	rig_of(who).pose("down", 16.0)
	var t := create_tween().set_parallel()
	t.tween_property(who, "rotation:x", -PI / 2.0, 0.45).set_ease(Tween.EASE_IN)
	t.tween_property(who, "position", at + Vector3(0, 0.2, 0), 0.45)
	t.chain().tween_callback(func(): Fx.dust(self, at, 2.0))


func _wait(seconds: float) -> void:
	await get_tree().process_frame  # or a skip of the line before would swallow the beat
	DialogueManager.cutscene(true)
	await DialogueManager.beat(seconds)
	DialogueManager.cutscene(false)


func _black(on: bool) -> void:
	await create_tween().tween_property(fader, "color:a", 1.0 if on else 0.0, 0.6).finished


func _hide_brothers(on: bool) -> void:
	for b in [amoras_body, momoras_body]:
		b.visible = not on
		b.frozen = on


func _on_dialogue_started(_id: String) -> void:
	amoras_body.frozen = true
	momoras_body.frozen = true
	prompt_panel.hide()


func _on_dialogue_finished(_id: String) -> void:
	amoras_body.frozen = not free_roam
	momoras_body.frozen = not free_roam


# --- the sets -------------------------------------------------------------------------------------

func below_door(side: int) -> Node3D:
	return get_node("Door%d" % (side + 1))


func _build_courtyard() -> void:
	var ground_mat := ground_material(Color("6a5670"), Color("574660"))
	var lift := func(x: float, z: float) -> float:
		return smoothstep(30.0, 60.0, absf(x)) * (8.0 + hills(x, z) * 2.0) + smoothstep(55.0, 100.0, -z) * hills(x, z)
	ground(lift, ground_mat)
	solid(WorldBoundaryShape3D.new(), Vector3.ZERO)  # the only solid thing down here
	Vista.horizon(self, 61, Vector3(-190, 120, -440), false)  # no far-off Spire: we are under it

	var k := MeshKit.new()
	var stone := Color("1d1730")
	var dark := stone.darkened(0.25)
	k.tube(5.2, 6.2, 34.0, TOWER + Vector3(0, 17, 0), stone, Vector3.ZERO, 0.0, 24)
	for y in [0.5, 8.0, 16.0, 24.0, 34.0]:
		k.torus(5.6 - y * 0.02, 6.6 - y * 0.02, TOWER + Vector3(0, y, 0), dark)
	k.tube(0.0, 6.0, 10.0, TOWER + Vector3(0, 39, 0), dark, Vector3.ZERO, 0.0, 24)
	k.box(Vector3(2.4, 3.0, 0.3), TOWER + Vector3(0, 30, 5.35), Color("ffc978"), Vector3.ZERO, 0.85)  # one warm window
	k.box(Vector3(0.18, 3.0, 0.35), TOWER + Vector3(0, 30, 5.4), dark)
	k.box(Vector3(3.6, 4.6, 0.4), TOWER + Vector3(0, 2.3, 6.0), Color("15101c"))                      # the doorway
	for i in range(6, 112):  # the stair
		var a := i * STAIR_TURN
		k.box(Vector3(2.4, 0.22, 0.9), _stair(i, 6.6) + Vector3(0, -0.3, 0), stone.lightened(0.16 if i % 2 else 0.1), Vector3(0, rad_to_deg(a) + 90, 0))
	for i in LANDINGS:
		var a: float = i * STAIR_TURN
		k.box(Vector3(3.4, 0.25, 4.6), _stair(i - 1.0, 7.2) + Vector3(0, -0.32, 0), stone.lightened(0.2), Vector3(0, rad_to_deg(a) + 90, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 66
	for i in 30:  # fallen stone round the yard
		var at := Vector3(rng.randf_range(-22, 22), 0, rng.randf_range(-22, 18))
		if absf(at.x) < 8.0:
			at.x += signf(at.x + 0.1) * 8.0
		k.box(Vector3(rng.randf_range(0.5, 2.2), rng.randf_range(0.4, 2.6), rng.randf_range(0.5, 1.6)), at, stone.lightened(rng.randf() * 0.2),
			Vector3(rng.randf_range(-12, 12), rng.randf() * 180, rng.randf_range(-12, 12)))
	k.build(set_material(), self)

	for side in [-1, 1]:  # the inner door, standing open until Wren shuts it
		var hinge := Node3D.new()
		hinge.name = "Door%d" % (side + 1)
		hinge.position = TOWER + Vector3(side * 1.8, 0, 6.35)
		hinge.rotation_degrees.y = side * 105.0
		add_child(hinge)
		var leaf := MeshKit.new()
		leaf.box(Vector3(1.8, 4.4, 0.25), Vector3(-side * 0.9, 2.2, 0), Color("5a3f30"))
		for y in [0.9, 2.4, 3.8]:
			leaf.box(Vector3(1.82, 0.18, 0.3), Vector3(-side * 0.9, y, 0), Color("332c36"))
		leaf.build(set_material(), hinge)

	bonfire = Node3D.new()
	bonfire.position = FIRE
	add_child(bonfire)
	var logs := MeshKit.new()
	for i in 6:
		var a := TAU * i / 6.0
		logs.limb(Vector3(sin(a) * 0.6, 0.08, cos(a) * 0.6), Vector3(sin(a) * 0.05, 0.4, cos(a) * 0.05), 0.09, 0.07, Color("4a3226"))
	for i in 7:
		logs.cone(Vector3(sin(i * 2.1) * 0.22, 0.15, cos(i * 2.1) * 0.22), Vector3(sin(i * 2.1) * 0.07, 0.8 + 0.16 * (i % 3), cos(i * 2.1) * 0.07),
			0.2, Color("ffa04a"), 1.0)
	logs.build(MeshKit.toon(), bonfire)
	var glow := omni(Vector3.ZERO, Color("ff9a4a"), 2.4, 9.0)
	glow.reparent(bonfire, false)
	glow.position.y = 1.2
	bonfire.hide()
	Fx.motes(self, Vector3(0, 3, -8), Vector3(16, 3, 22), Color("c9b4ff"), 50)


## The top: one round room with a warm window and nothing outside it but fog.
func _build_room() -> void:
	room = Node3D.new()
	add_child(room)
	room_mat = MeshKit.toon(0.05)
	var k := MeshKit.new()
	var stone := Color("4b3d58")
	k.tube(ROOM_RADIUS, ROOM_RADIUS, 0.1, ROOM + Vector3(0, -0.04, 0), Color("6a5670"), Vector3.ZERO, 0.0, 40)
	for r in [3.0, 8.0, 12.0]:
		k.torus(r - 0.12, r, ROOM + Vector3(0, 0.0, 0), Color("8a7090"))
	for i in 16:  # a sleeping sun laid into the floor
		var a := TAU * i / 16.0
		var ray := Vector3(sin(a), 0, cos(a))
		var wide := Vector3(cos(a), 0, -sin(a)) * (0.62 if i % 2 == 0 else 0.4)
		var foot := ROOM + ray * 3.15 + Vector3(0, 0.022, 0)
		k.quad(foot - wide, foot + wide, ROOM + ray * (7.7 if i % 2 == 0 else 5.8) + Vector3(0, 0.022, 0), foot - wide,
			Color("b08a5e") if i % 2 == 0 else Color("8a6a78"))
	for i in 24:
		var a := TAU * i / 24.0
		var out := Vector3(sin(a), 0, cos(a))
		var window := i == 12  # due north
		var front := absf(wrapf(a, -PI, PI)) < 1.2  # low on the camera's side
		var tall := 1.2 if front else 6.5
		k.box(Vector3(3.6, tall, 0.8), ROOM + out * (ROOM_RADIUS + 0.4) + Vector3(0, tall / 2.0, 0), stone.lightened(0.04 * (i % 3)), Vector3(0, rad_to_deg(a), 0))
		if window:
			k.box(Vector3(2.6, 3.6, 0.1), ROOM + out * (ROOM_RADIUS - 0.05) + Vector3(0, 3.0, 0), Color("ffc978"), Vector3.ZERO, 0.8)
			k.box(Vector3(0.16, 3.6, 0.14), ROOM + out * (ROOM_RADIUS - 0.08) + Vector3(0, 3.0, 0), stone.darkened(0.3))
		elif not front:
			_jar_shelves(k, out, i)
		if not front:  # a pillar at every joint, and a ledge around the top
			var b := a + TAU / 48.0
			k.tube(0.2, 0.26, tall, ROOM + Vector3(sin(b), 0, cos(b)) * (ROOM_RADIUS - 0.05) + Vector3(0, tall / 2.0, 0), stone.lightened(0.14), Vector3.ZERO, 0.0, 8)
			k.box(Vector3(3.6, 0.3, 0.5), ROOM + out * (ROOM_RADIUS - 0.1) + Vector3(0, tall, 0), Color("9a7a52"), Vector3(0, rad_to_deg(a), 0))
		var box := BoxShape3D.new()
		box.size = Vector3(3.8, 8.0, 0.8)
		var wall := solid(box, ROOM + out * (ROOM_RADIUS + 0.3) + Vector3(0, 4.0, 0))
		wall.rotation.y = a
	k.build(room_mat, room)
	var warm := omni(ROOM + Vector3(0, 3.0, -11.0), Color("ffc978"), 2.0, 14.0)
	warm.reparent(room)
	room.hide()


## What he has been keeping: shelf after shelf of jars, each with somebody's warmth in it. Some have gone out.
func _jar_shelves(k: MeshKit, out: Vector3, i: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = i * 31 + 5
	var side := Vector3(out.z, 0, -out.x)
	var turn := Vector3(0, rad_to_deg(atan2(out.x, out.z)), 0)
	var glows := [Color("e08a2c"), Color("e6a83c"), Color("d9603c"), Color("d97a6a"), Color("5a9ad9")]
	for level in 4:
		var at := ROOM + out * (ROOM_RADIUS - 0.3) + Vector3(0, 0.9 + level * 1.3, 0)
		k.box(Vector3(2.8, 0.09, 0.55), at, Color("6e4c3a"), turn)
		for n in 4:
			if rng.randf() < 0.12:
				continue
			var size := rng.randf_range(0.8, 1.2)
			var jar := at + side * ((n - 1.5) * 0.64 + rng.randf_range(-0.06, 0.06)) - out * 0.05 + Vector3(0, 0.05, 0)
			var lit := rng.randf() < 0.72
			k.tube(0.19 * size, 0.21 * size, 0.5 * size, jar + Vector3(0, 0.25 * size, 0),
				glows[rng.randi() % glows.size()] if lit else Color("6f6a7c"), Vector3.ZERO, 0.22 if lit else 0.0, 8)
			k.tube(0.14 * size, 0.19 * size, 0.08, jar + Vector3(0, 0.53 * size, 0), Color("8d8296"), Vector3.ZERO, 0.0, 8)
			k.tube(0.16 * size, 0.16 * size, 0.09, jar + Vector3(0, 0.6 * size, 0), Color("8a6242"), Vector3.ZERO, 0.0, 8)


func _build_cast() -> void:
	for who in ["Amoras", "Momoras", "Old Kettler", "Wren", "Tallow", "Sir Napsalot", "Juniper", "Chipped", "The Collector"]:
		var puppet := character(who, Vector3.ZERO, 0)
		puppet.hide()
		cast["Chip" if who == "Chipped" else who] = puppet
	brothers["Old Friend"] = cast["Wren"]  # her first line is under this name
	brothers["Chip"] = cast["Chip"]
	for who in ["Amoras", "Momoras"]:
		brothers[who] = cast[who]
	rig_of(cast["Amoras"]).give_weapon(CharacterLooks.sword(), 0.15, 1.0)
	rig_of(cast["Momoras"]).give_weapon(CharacterLooks.spear(), 0.9, 1.6)
	broom = Node3D.new()
	add_child(broom)
