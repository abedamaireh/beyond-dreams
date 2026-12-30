extends FreeRoamScene
## Act 4 — The Bell (village 4, docs/THE_BELL.md). The garrison yard under the bell tower.
##   Auntie (first keeper) -> sit with Momoras by the tower (the courage choice, Ember of Courage) -> walk north:
##   the Hollow Keeper (scenes/keeper_fight.gd) -> Auntie shuts it in from the wrong side of the door.
## Any time before the fight: mend and ring the warning bell, talk to whoever came. play() returns after the door.

signal act_done

const START := Vector3(0, 0, 12)
const AUNTIE_POS := Vector3(-3, 0, -8)
const TOWER := Vector3(12, 0, -18)
const STAIRS := Vector3(7.6, 0, -15)
const WARNING_POS := Vector3(-11, 0, -3)
const DOOR := Vector3(0, 0, -40)
const ARENA := Vector3(0, 0, -28)
const BOSS_Z := -21.0  # walking north of this, with the Ember, starts the fight
# id -> [character, spot]
const ALLIES := {
	"tallow": ["Tallow", Vector3(6, 0, -2)],
	"napsalot": ["Sir Napsalot", Vector3(-10, 0, -15)],
	"juniper": ["Juniper", Vector3(3, 0, -10)],
	"chip": ["Chipped", Vector3(4.6, 0, -9)],
}

var auntie: Node3D
var allies := {}            # id -> Node3D (chip only if he joined)
var talked := {}            # ally id -> true once heard
var keeper_fight: KeeperFight
var busy := false           # a scripted beat or the fight script owns the scene
var doors: Array[Node3D] = []
var door_wall: StaticBody3D
var warning_rope: Node3D
var warning_bell: Node3D
var great_bell: Node3D     # the one in the tower


func build() -> void:
	free_roam = true
	retry_id = "BEL_RETRY"
	env = dream_light(0.016, Vector3(-26, 42, 0))
	_build_land()
	_build_garrison()
	_build_people()
	build_brothers(START, START + Vector3(1.6, 0, 0.9))
	stall(Vector3(4.8, 0, 8.5))
	arm_awakened()
	_build_ui()
	keeper_fight = KeeperFight.new()
	keeper_fight.town = self
	add_child(keeper_fight)
	camera.fov = 62
	move_camera(Vector3(-24, 18, 26), Vector3(6, 6, -30), 0.0)
	camera.make_current()
	DialogueManager.started.connect(_on_dialogue_started)
	DialogueManager.finished.connect(_on_dialogue_finished)


func play() -> void:
	await vista_pan(Vector3(-24, 18, 26), Vector3(6, 6, -30), Vector3(5, 7, 24), Vector3(2, 4, -20))
	await _say("BEL_ARRIVE")
	_camera_home()
	_refresh_optional()
	await act_done


## After Act 4: everyone has gone on. The door is shut and she is behind it.
func settle() -> void:
	auntie.hide()
	for id in allies:
		allies[id].hide()
	visit_at("door", marker(DOOR + Vector3(0, 0, 2.0)), "Knock on the door", "VIS_BEL_DOOR")


# --- interactions -------------------------------------------------------------------------------

func prompt_for(id: String) -> String:
	var f := GameState.flags
	if busy:
		return ""
	match id:
		"auntie":
			if not f.get("auntie_confessed", false):
				return "Talk to Auntie Antenna"
		"tower":
			if f.get("auntie_confessed", false) and not f.get("ember_of_courage", false):
				return "Sit with Momoras"
		"warning":
			if not f.get("bell_rung", false) and not f.get("keeper_seen", false):
				return "Tie the cut rope and ring the warning bell"
		_:
			if allies.has(id) and not talked.has(id) and not f.get("keeper_seen", false):
				return "Talk to " + ("Chip" if id == "chip" else str(ALLIES[id][0]))
	return ""


func interact(id: String) -> void:
	if DialogueManager.is_active() or prompt_for(id) == "":
		return
	match id:
		"auntie":
			GameState.flags["auntie_confessed"] = true
			_talk(auntie, "BEL_AUNTIE")
		"tower":
			_courage()
		"warning":
			_ring_warning()
		_:
			talked[id] = true
			_talk(allies[id], _ally_line(id))


func _ally_line(id: String) -> String:
	var f := GameState.flags
	match id:
		"tallow":
			return "BEL_TALLOW_RESPECT" if f.get("tallow_respect", false) else ("BEL_TALLOW_PITY" if f.get("tallow_pity", false) else "BEL_TALLOW")
		"napsalot":
			return "BEL_NAP_GRUMPY" if f.get("napsalot_grumpy", false) else "BEL_NAP_GENTLE"
		"juniper":
			return "BEL_JUNIPER"
	return "BEL_CHIP"


func _talk(npc: Node3D, dialogue_id: String) -> void:
	turn_toward(amoras, npc.global_position, 0.3)
	turn_toward(momoras, npc.global_position, 0.5)
	turn_toward(npc, player.global_position, 0.3)
	_frame(player.global_position, npc.global_position, 1.1, 0.4)
	DialogueManager.start(dialogue_id)


func _ring_warning() -> void:
	busy = true
	GameState.flags["bell_rung"] = true
	warning_rope.show()
	shot(WARNING_POS + Vector3(4.0, 2.2, 4.5), WARNING_POS + Vector3(0, 2.0, 0), 0.5, 8.0)
	var swing := create_tween()
	for a in [28.0, -22.0, 14.0, -8.0, 0.0]:
		swing.tween_property(warning_bell, "rotation_degrees:z", a, 0.3).set_trans(Tween.TRANS_SINE)
	Fx.sfx("chime", -2.0, 0.45)
	Fx.ring(self, WARNING_POS, Color("ffd9a0"), 14.0, 1.4)
	await _say("BEL_WARNING")
	busy = false
	_camera_home()
	_refresh_optional()


## Momoras on the tower step, and how Amoras stands beside him. He chooses; the Ember follows.
func _courage() -> void:
	busy = true
	var a := amoras_body
	var m := momoras_body
	if not a.controlled:
		m.give_control_to(a)
	cutscene(true)
	_place(m, STAIRS, STAIRS + Vector3(-3, 0, 2))
	_place(a, STAIRS + Vector3(-1.1, 0, 0.9), STAIRS)
	m.visual.pose("sit")
	m.visual.mood("sad")
	shot(STAIRS + Vector3(-3.4, 1.6, -2.0), STAIRS + Vector3(-0.4, 0.9, 0.4), 0.6, 14.0)
	await _say("BEL_COURAGE")
	await _say("BEL_CHOICE")
	var f := GameState.flags
	await _say("BEL_CHOSE" if f.get("grumble_chose", false) else ("BEL_COMFORTED" if f.get("grumble_comforted", false) else "BEL_PUSHED"))
	m.visual.relax()
	m.visual.mood("")
	await _ring_tower()
	f["ember_of_courage"] = true
	for i in 3:
		Fx.ring(self, STAIRS, Color("9fd0ff"), 3.0 + i * 2.0, 0.9)
	Fx.sfx("awaken", -6.0, 1.2)
	await _say("BEL_EMBER")
	cutscene(false)
	busy = false
	_refresh_optional()


## Somebody finally rings it. No dialogue box, so Skip has to be told.
func _ring_tower() -> void:
	await get_tree().process_frame  # or a skip of the line before would swallow the ring
	DialogueManager.cutscene(true)
	shot(TOWER + Vector3(-13.0, 3.0, 13.0), TOWER + Vector3(0, 12.6, 0), 1.5, 3.0)
	var swing := create_tween()
	for a in [30.0, -26.0, 18.0, -10.0, 0.0]:
		swing.tween_property(great_bell, "rotation_degrees:z", a, 0.45).set_trans(Tween.TRANS_SINE)
	Fx.sfx("chime", 0.0, 0.25)
	for i in 3:
		Fx.ring(self, TOWER + Vector3(0, 12.6, 0), Color("ffd9a0"), 9.0 + i * 6.0, 1.6)
		await DialogueManager.beat(0.8)
	DialogueManager.cutscene(false)


# --- the fight and the door ----------------------------------------------------------------------

func _boss() -> void:
	busy = true
	optional_box.hide()
	if await keeper_fight.run():
		await _seal()
		act_done.emit()
	else:
		await respawn(Vector3(0, 0, -17), func():
			keeper_fight.clear()
			auntie.position = AUNTIE_POS)
		busy = false
		_refresh_optional()


## It can't be killed. She holds it in the yard and shuts the brothers out on the far side.
func _seal() -> void:
	GameState.set_objective("")
	cutscene(true)
	DialogueManager.cutscene(true)
	var a := amoras_body
	var m := momoras_body
	var keeper := keeper_fight.boss
	var xs := [-1.7, -0.6, 0.6, 1.7]  # they fit through the gate side by side
	var others: Array = allies.values()
	for i in others.size():
		others[i].position = DOOR + Vector3(xs[i], 0, 2.0)
		turn_toward(others[i], DOOR + Vector3(xs[i], 0, -4), 0.1)
	_place(a, DOOR + Vector3(-1.0, 0, 4.0), DOOR)
	_place(m, DOOR + Vector3(1.0, 0, 4.2), DOOR)
	keeper.go(Enemy.S.IDLE)
	keeper.global_position = DOOR + Vector3(0, 0, 11.0)
	keeper.body.rotation.y = PI
	auntie.position = DOOR + Vector3(0, 0, 6.0)
	turn_toward(auntie, DOOR, 0.1)
	door_wall.get_child(0).set_deferred("disabled", true)
	_swing_doors(true, 1.4)
	shot(DOOR + Vector3(6.5, 3.2, 10.0), DOOR + Vector3(0, 1.8, 2.0), 1.0, 12.0)
	await _say("BEL_DOOR")
	turn_toward(a.body, DOOR + Vector3(0, 0, -4), 0.2)
	turn_toward(m.body, DOOR + Vector3(0, 0, -4), 0.2)
	walk_to(a, DOOR + Vector3(-1.0, 0, -4.0), 2.0)
	walk_to(m, DOOR + Vector3(1.0, 0, -4.4), 2.0)
	walk_to(auntie, DOOR + Vector3(0, 0, 1.2), 2.0)
	for i in others.size():
		walk_to(others[i], DOOR + Vector3(xs[i] * 1.4, 0, -6.5), 2.0)
	walk_to(keeper, DOOR + Vector3(0, 0, 4.4), 2.6)
	await DialogueManager.beat(2.1)
	turn_toward(auntie, keeper.global_position, 0.3)
	shot(DOOR + Vector3(3.0, 2.0, -8.0), DOOR + Vector3(0, 1.8, 0), 0.8, 6.0)
	await DialogueManager.beat(0.6)
	_swing_doors(false, 1.0)
	await DialogueManager.beat(1.1)
	Fx.sfx("block", 0.0, 0.4)
	Fx.dust(self, DOOR, 5.0)
	keeper.body.hide()
	auntie.hide()
	GameState.flags["auntie_dead"] = true
	GameState.flags["hollow_keeper_sealed"] = true
	await DialogueManager.beat(1.4)
	Fx.sfx("chime", -4.0, 0.35)  # once, from the other side
	turn_toward(a.body, DOOR, 0.6)
	turn_toward(m.body, DOOR, 0.6)
	a.visual.mood("sad")
	m.visual.mood("sad")
	await DialogueManager.beat(1.6)
	shot(DOOR + Vector3(4.0, 1.8, -8.5), DOOR + Vector3(0, 1.3, -3.0), 0.5, 10.0)
	await _say("BEL_AFTER")
	await DialogueManager.beat(1.0)
	DialogueManager.cutscene(false)


func _swing_doors(open: bool, seconds: float) -> void:
	for i in doors.size():
		var to := (105.0 if i == 0 else -105.0) if open else 0.0
		create_tween().tween_property(doors[i], "rotation_degrees:y", to, seconds).set_trans(Tween.TRANS_SINE)
	Fx.sfx("drain", -8.0, 1.6)


# --- every frame ---------------------------------------------------------------------------------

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
	var want: bool = not f.get("bell_rung", false) and not f.get("keeper_seen", false)
	var line := Lang.t("· Ring the garrison warning bell") if want else ""
	var changed := optional_label.text != line
	optional_label.text = line
	optional_box.visible = want
	if changed and want:
		UiStyle.slide_in(optional_box)


func _process(_delta: float) -> void:
	if busy or fight != null or DialogueManager.is_active() or not free_roam:
		prompt_panel.hide()
		return
	update_prompt()
	var f := GameState.flags
	if f.get("ember_of_courage", false) and not f.get("hollow_keeper_sealed", false) and player.global_position.z < BOSS_Z:
		_boss()


# --- the set ---------------------------------------------------------------------------------------

func _build_land() -> void:
	var ground_mat := ground_material(Color("9a8a5c"), Color("8a7460"))
	var path_mat := ground_material(Color("c4b09a"), Color("ae9a86"), 0.6)
	var lift := func(x: float, z: float) -> float:
		return smoothstep(30.0, 52.0, absf(x)) * (9.0 + hills(x, z) * 2.0) + smoothstep(78.0, 110.0, -z) * hills(x, z)
	land = lift
	ground(lift, ground_mat)
	solid(WorldBoundaryShape3D.new(), Vector3.ZERO)
	Vista.path(self, [Vector3(0, 0, 40), Vector3(1.5, 0, 16), Vector3(-1, 0, 2), Vector3(0, 0, -14), Vector3(0, 0, -40),
		Vector3(1, 0, -56), Vector3(-7, 0, -90), Vector3(5, 0, -150)], 3.2, path_mat, lift)
	grass(Rect2(-30, -60, 60, 90), 3600, func(p: Vector3) -> bool:
		return absf(p.x) < 2.4 or Vector2(p.x - ARENA.x, p.z - ARENA.z).length() < 12.0, 61, Color("8a8a58"), lift)
	far_field(230.0, 6.5, func(p: Vector3) -> int:
		if absf(p.x) < 44.0 and p.z > -90.0 and p.z < 46.0:
			return 0
		return 1 if p.z > -60.0 else 2, 91, lift)  # north, past the door, the colour is going
	Vista.horizon(self, 31)
	Vista.birds(self, Vector3(12, 26, -18), 14.0)
	Vista.lanterns(self, [Vector3(-15, 4, 6), Vector3(15, 4, 2), Vector3(-15, 4.5, -28), Vector3(15, 5, -34)])
	Fx.motes(self, Vector3(0, 2.4, -12), Vector3(16, 2.4, 26), Color("ffd98a"), 60)


func _build_garrison() -> void:
	var k := MeshKit.new()
	var stone := Color("8d7f84")
	var dark := stone.darkened(0.18)
	var rng := RandomNumberGenerator.new()
	rng.seed = 71
	# walls: [centre, size]
	for w in [[Vector3(-17, 1.8, -11), Vector3(1.2, 3.6, 58)], [Vector3(17, 1.8, -11), Vector3(1.2, 3.6, 58)],
			[Vector3(-10.2, 2.2, -40), Vector3(14.8, 4.4, 1.6)], [Vector3(10.2, 2.2, -40), Vector3(14.8, 4.4, 1.6)],
			[Vector3(-11, 1.3, 18), Vector3(12, 2.6, 1.2)], [Vector3(11, 1.3, 18), Vector3(12, 2.6, 1.2)]]:
		var at: Vector3 = w[0]
		var size: Vector3 = w[1]
		k.box(size, at, stone)
		var along_x := size.x > size.z
		var length := size.x if along_x else size.z
		for i in int(length / 1.8):  # battlements
			var off := -length / 2.0 + 0.9 + i * 1.8
			k.box(Vector3(0.9, 0.6, 0.9), at + Vector3(off if along_x else 0.0, size.y / 2.0 + 0.3, 0.0 if along_x else off), dark)
		for i in int(length / 2.0):  # odd stones, so it isn't one flat slab
			var off := rng.randf_range(-length / 2.0, length / 2.0)
			var face := Vector3(off, 0, size.z / 2.0) if along_x else Vector3(-signf(at.x) * size.x / 2.0, 0, off)
			k.box(Vector3(0.7, 0.35, 0.1) if along_x else Vector3(0.1, 0.35, 0.7),
				at + face + Vector3(0, rng.randf_range(-size.y / 2.0 + 0.3, size.y / 2.0 - 0.3), 0), dark.lightened(rng.randf() * 0.2))
		var box := BoxShape3D.new()
		box.size = size + Vector3(0, 3, 0)
		solid(box, at)
	for side in [-1, 1]:  # gate pillars and the lintel
		k.box(Vector3(1.4, 5.6, 2.2), DOOR + Vector3(side * 2.7, 2.8, 0), dark)
		k.prism(Vector3(1.8, 1.0, 2.6), DOOR + Vector3(side * 2.7, 6.1, 0), Color("6a4a5c"))
	k.box(Vector3(6.8, 0.8, 1.8), DOOR + Vector3(0, 4.9, 0), dark)
	# the bell tower
	k.tube(2.5, 3.0, 11.0, TOWER + Vector3(0, 5.5, 0), stone, Vector3.ZERO, 0.0, 16)
	for y in [0.4, 5.0, 11.0]:
		k.torus(2.45, 2.9, TOWER + Vector3(0, y, 0), dark)
	for i in 4:
		var a := TAU * i / 4.0 + PI / 4.0
		k.tube(0.25, 0.25, 3.4, TOWER + Vector3(sin(a) * 2.1, 12.8, cos(a) * 2.1), dark)
	great_bell = Node3D.new()
	great_bell.position = TOWER + Vector3(0, 13.85, 0)
	add_child(great_bell)
	var g := MeshKit.new()
	g.tube(0.55, 1.35, 1.9, Vector3(0, -0.95, 0), Color("b48c4a"), Vector3.ZERO, 0.0, 18)
	g.ball(Vector3.ONE * 0.3, Vector3(0, -1.95, 0), Color("7a5c34"))
	g.build(set_material(), great_bell)
	k.tube(0.0, 3.4, 3.6, TOWER + Vector3(0, 16.3, 0), Color("6a4a5c"), Vector3.ZERO, 0.0, 16)
	for i in 3:  # steps up to its door
		k.box(Vector3(1.0, 0.22 * (3 - i), 2.4), STAIRS + Vector3(1.0 + i * 0.6, 0.11 * (3 - i), 0), dark.lightened(0.1))
	var trunk := CylinderShape3D.new()
	trunk.radius = 3.0
	trunk.height = 6.0
	solid(trunk, TOWER + Vector3(0, 3, 0))
	# a fire by Auntie, weapon racks, sacks
	var fire := AUNTIE_POS + Vector3(-1.5, 0, 0.3)
	k.tube(0.5, 0.34, 0.5, fire + Vector3(0, 0.25, 0), Color("4a4248"))
	for i in 5:
		k.cone(fire + Vector3(sin(i * 1.3) * 0.2, 0.45, cos(i * 1.3) * 0.2), fire + Vector3(sin(i * 1.3) * 0.08, 0.95 + 0.12 * (i % 3), 0),
			0.16, Color("ffa04a"), 1.0)
	for spot in [Vector3(-15.6, 0, -8), Vector3(15.6, 0, -4), Vector3(-15.6, 0, -24)]:
		k.box(Vector3(0.2, 0.12, 2.4), spot + Vector3(0, 1.3, 0), Color("6b4a34"))
		for i in 5:
			k.limb(spot + Vector3(0, 0, -0.9 + i * 0.45), spot + Vector3(0, 2.0, -0.9 + i * 0.45), 0.04, 0.03, Color("7a5c44"))
			k.cone(spot + Vector3(0, 2.0, -0.9 + i * 0.45), spot + Vector3(0, 2.3, -0.9 + i * 0.45), 0.07, Color("9aa0a8"))
	for i in 9:
		k.ball(Vector3(0.45, 0.3, 0.35), Vector3(13.6 + rng.randf() * 1.6, 0.28, 8.0 + rng.randf() * 3.0), Color("b09a72"), Vector3(0, rng.randf() * 180, 0))
	# the warning bell's post
	k.box(Vector3(0.24, 3.2, 0.24), WARNING_POS + Vector3(-0.9, 1.6, 0), Color("6b4a34"))
	k.box(Vector3(1.6, 0.2, 0.2), WARNING_POS + Vector3(-0.2, 3.1, 0), Color("6b4a34"))
	k.build(set_material(), self)
	var post := CylinderShape3D.new()
	post.radius = 0.4
	post.height = 4.0
	solid(post, WARNING_POS + Vector3(-0.9, 2, 0))

	warning_bell = Node3D.new()
	warning_bell.position = WARNING_POS + Vector3(0, 3.0, 0)
	add_child(warning_bell)
	var b := MeshKit.new()
	b.tube(0.18, 0.46, 0.62, Vector3(0, -0.4, 0), Color("b48c4a"), Vector3.ZERO, 0.0, 16)
	b.limb(Vector3(0, -0.72, 0), Vector3(0.02, -1.05, 0), 0.025, 0.025, Color("c8b08a"))  # what's left of the rope
	b.build(MeshKit.toon(), warning_bell)
	var rope := MeshKit.new()
	rope.limb(Vector3(0.02, -1.0, 0), Vector3(0.06, -2.2, 0.05), 0.025, 0.025, Color("c8b08a"))
	warning_rope = Node3D.new()
	warning_bell.add_child(warning_rope)
	rope.build(MeshKit.toon(), warning_rope)
	warning_rope.hide()
	var mark := Node3D.new()
	mark.position = WARNING_POS + Vector3(0, 0, 0.6)
	add_child(mark)
	interactables["warning"] = mark

	for side in [-1, 1]:  # two leaves, hinged at the pillars
		var hinge := Node3D.new()
		hinge.position = DOOR + Vector3(side * 2.0, 0, 0)
		add_child(hinge)
		var leaf := MeshKit.new()
		var mid := Vector3(-side * 1.0, 2.2, 0)
		leaf.box(Vector3(2.0, 4.4, 0.3), mid, Color("6b4a34"))
		for y in [-1.5, 0.0, 1.5]:
			leaf.box(Vector3(2.02, 0.18, 0.36), mid + Vector3(0, y, 0), Color("4a4248"))
		leaf.build(set_material(), hinge)
		doors.append(hinge)
	var gap := BoxShape3D.new()
	gap.size = Vector3(4.2, 7.0, 0.8)
	door_wall = solid(gap, DOOR + Vector3(0, 2.5, 0))
	for side in [-1, 1]:  # nobody wanders past the garrison
		var edge := BoxShape3D.new()
		edge.size = Vector3(1, 6, 8)
		solid(edge, Vector3(side * 2.8, 3, 21))
	var back := BoxShape3D.new()
	back.size = Vector3(6, 6, 1)
	solid(back, Vector3(0, 3, 24))


func _build_people() -> void:
	auntie = character("Auntie Antenna", AUNTIE_POS, 25)
	interactables["auntie"] = auntie
	for id in ALLIES:
		if id == "chip" and not GameState.flags.get("chip_joined", false):
			continue
		var spot: Vector3 = ALLIES[id][1]
		var node := character(ALLIES[id][0], spot, rad_to_deg(atan2(START.x - spot.x, START.z - spot.z)))
		allies[id] = node
		interactables[id] = node
	if allies.has("chip"):
		brothers["Chip"] = allies["chip"]  # his lines are under this name
	var tower := Node3D.new()
	tower.position = STAIRS
	add_child(tower)
	interactables["tower"] = tower
