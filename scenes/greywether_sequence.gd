class_name GreywetherSequence
extends Node3D
## CS-S12 + CS-S13, in Emberfall's sunflower meadow. Emberfall awaits run() after the Pallid ambush:
##   walk to the far edge -> he appears -> survive (can't be beaten, can't be lost) -> Pip -> he goes grey
##   -> the Awakening: [U] special, then Amoras's clinch = The Pull -> he flees -> aftermath.
## The story beats run here in code, not as timed dialogue nodes, so skipping lines can't break them.
## Also owns the drain map: a small texture over the meadow where he paints away the colour as he walks.

const TRIGGER_Z := -46.0          # far edge of the meadow: Snooze Fields is past it
const PIP_SPOT := Vector3(-4, 0, -29.5)
const AURA := 3.2                 # standing this close drains you, so keep moving
const AURA_DPS := 2.5
const GET_UP_SECONDS := 4.0       # a brother who falls gets back up by himself
const MAP_ORIGIN := Vector2(-32, -64)
const MAP_SIZE := 64              # metres and texels
static var FIRE := VisualSpec.color("shaders.ignition", VisualSpec.color("weapons.hearthblade.glow", Color("ff8a2a")))
static var STATIC_BLUE := VisualSpec.color("shaders.static", VisualSpec.color("weapons.quiet_spear.glow", Color("4d9dff")))

var town: Node3D                  # the Emberfall scene
var survive_seconds := 90.0       # "Two minutes" — Pip comes before they're up
var stage := ""                   # "", appears, survive, pip, awakening, pull, after, done
var foe: Enemy
var map_image := Image.create(MAP_SIZE, MAP_SIZE, false, Image.FORMAT_L8)
var map_texture := ImageTexture.create_from_image(map_image)
var paint_wait := 0.0
var power := 0.0                  # Amoras's blade: 0 = plain steel, 1 = awakened; tweened, settles low
var power_blue := 0.0             # the same for Momoras's spear
var fire_light: OmniLight3D
var blue_light: OmniLight3D
var aura_wait := 0.0
var embers: CPUParticles3D
var sparks: Array[MeshInstance3D] = []   # static crawling along the spear
var ghost: Node3D                 # Momoras's afterimage


func run() -> void:
	while town.player.global_position.z > TRIGGER_Z or DialogueManager.is_active():
		await get_tree().process_frame
	await _appears()
	await _survive()
	await _pip()
	await _awakening()
	await _the_pull()
	await _aftermath()
	stage = "done"


# --- CS-S12: he appears, survive ------------------------------------------------------------------

func _appears() -> void:
	stage = "appears"
	_cutscene(true)
	town.optional_box.hide()
	_build_foe(Vector3(0, 0, -60))
	_walk(town.amoras_body, town.amoras, Vector3(-1.9, 0, -37.0), 1.6, foe.position)
	_walk(town.momoras_body, town.momoras, Vector3(1.9, 0, -36.7), 1.6, foe.position)
	# A slow reveal: from the ground, up past the brothers, to him.
	Fx.sfx("drain", -4.0, 0.6)
	AudioManager.play_music("boss_theme")
	_shot(Vector3(0.2, 0.4, -39.5), Vector3(0, 0.4, -50), 0.0, 0.0)
	town.move_camera(Vector3(0.2, 1.5, -32.3), Vector3(0, 1.9, -46), 5.5)
	await _walk(foe, foe.body, Vector3(0, 0, -42), 5.0, town.amoras_body.position).finished
	DialogueManager.start("CS-S12")
	await DialogueManager.finished
	_cutscene(false)


func _survive() -> void:
	stage = "survive"
	town.amoras_body.revive()
	town.momoras_body.revive()
	var fight := Combat.new([town.amoras_body, town.momoras_body], [foe])
	fight.no_loss = true
	town.fight = fight
	town.add_child(fight)
	town._ring_clearing(true)
	var bros := [town.amoras_body, town.momoras_body]
	var down := {bros[0]: 0.0, bros[1]: 0.0}
	var left := survive_seconds
	while left > 0.0:
		await get_tree().physics_frame
		if fight.paused():
			continue
		var delta := get_physics_process_delta_time()
		left -= delta
		var shown := ceili(left)
		fight.hint = "Survive   %d:%02d" % [floori(shown / 60.0), shown % 60]
		for b in bros:
			if not b.is_out():
				down[b] = 0.0
				if foe._flat(b) < AURA:
					b.drain(AURA_DPS * delta * (1.0 if b.controlled else 0.5))  # the AI brother can't keep away
			else:
				down[b] += delta
				if down[b] >= GET_UP_SECONDS:
					down[b] = 0.0
					b.revive()
		if bros.all(func(b): return b.is_out()):
			await _both_down(fight)
	fight.hint = ""


## Both fell: fade, back on their feet on the far side of the meadow, the clock goes on. No game over.
func _both_down(fight: Combat) -> void:
	fight.suspended = true
	await create_tween().tween_property(town.fader, "color:a", 1.0, 0.7).finished
	var z := -31.0 if foe.global_position.z < town.CLEARING.z else -41.0
	town.amoras_body.global_position = Vector3(-1, 0, z)
	town.momoras_body.global_position = Vector3(1, 0, z)
	town.amoras_body.revive()
	town.momoras_body.revive()
	foe.cooldown = 2.0
	foe.go(Enemy.S.APPROACH)
	await create_tween().tween_property(town.fader, "color:a", 0.0, 0.7).finished
	fight.suspended = false


# --- Pip --------------------------------------------------------------------------------------------

func _pip() -> void:
	stage = "pip"
	GameState.set_objective("")
	_cutscene(true)
	foe.go(Enemy.S.IDLE)
	_place(town.amoras_body, Vector3(4.0, 0, -36.0), PIP_SPOT)
	_place(town.momoras_body, Vector3(5.4, 0, -36.8), PIP_SPOT)
	foe.global_position = Vector3(1.0, 0, -35.0)
	_face(foe.body, town.amoras_body.global_position)

	var pip: Node3D = town.pip
	town.interactables.erase("pip")
	pip.show()
	town.petals.show()
	town._hold(town.drawing, pip, Vector3(-0.1, 0.07, 0.05))
	pip.position = Vector3(-2.0, 0, -24.0)
	town.walk_to(pip, PIP_SPOT, 1.8).tween_callback(town.turn_toward.bind(pip, foe.global_position, 0.3))
	_shot(Vector3(-2.6, 1.3, -33.2), PIP_SPOT + Vector3(0, 0.7, 0), 0.8, 8.0)
	await _wait(1.9)
	DialogueManager.start("CS-S12_PIP")
	await DialogueManager.finished

	# He turns away from the brothers, toward the only colour left in the field.
	_shot(Vector3(-5.6, 1.2, -26.6), Vector3(0.6, 1.5, -35), 0.6, 6.0)
	town.turn_toward(foe.body, PIP_SPOT, 1.2)
	var boy: CharacterRig = pip.get_node("Body")
	boy.look_toward(foe.body)
	boy.mood("sad")
	await _wait(1.5)
	var reach := func(k: float): _drain_at(foe.global_position.lerp(PIP_SPOT, k), 1.8, 0.5)
	create_tween().tween_method(reach, 0.0, 1.0, 1.6)
	await _walk(foe, foe.body, Vector3(-0.8, 0, -33.0), 1.6, PIP_SPOT).finished

	# Sweater, face, hair, then the drawing.
	_shot(Vector3(-3.7, 0.95, -32.4), PIP_SPOT + Vector3(0.1, 0.55, 0), 0.5, 9.0)
	Fx.sfx("drain")
	var flakes := Fx.particles(Color(1.0, 0.8, 0.5, 0.9), 30, 1.4, 0.06)  # his colour, pulled toward the Greywether
	flakes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flakes.emission_box_extents = Vector3(0.25, 0.5, 0.2)
	flakes.gravity = (foe.global_position - PIP_SPOT).normalized() * 2.5 + Vector3(0, 0.6, 0)
	flakes.position = PIP_SPOT + Vector3(0, 0.6, 0)
	town.add_child(flakes)
	await create_tween().tween_method(func(h: float): boy.skin.set_shader_parameter("grey_below", h), -0.1, 1.5, 3.0).finished
	flakes.emitting = false
	boy.set_process(false)  # he stops breathing with the last of it
	var paper: ShaderMaterial = town.drawing_mat
	var low: float = town.drawing.global_position.y - 0.2
	var fade := create_tween().set_parallel()
	fade.tween_property(town.drawing_light, "light_energy", 0.0, 0.8)
	fade.tween_property(paper, "shader_parameter/glow", 0.0, 0.8)
	fade.tween_method(func(h: float): paper.set_shader_parameter("grey_below", h), low, low + 0.6, 1.2)
	await fade.finished
	paper.set_shader_parameter("grey_below", 100.0)  # wherever it goes now
	create_tween().tween_callback(flakes.queue_free).set_delay(2.0)

	# The drawing slips out of his hand and lands on the path.
	var drawing: Node3D = town.drawing
	drawing.reparent(town)
	var fall := create_tween().set_parallel()
	fall.tween_property(drawing, "position", PIP_SPOT + Vector3(0.7, 0.06, -0.7), 1.4).set_trans(Tween.TRANS_SINE)
	fall.tween_property(drawing, "rotation", Vector3(-PI / 2, 0.5, 0), 1.4)
	await fall.finished
	await _wait(1.8)  # silence


# --- CS-S13: the Awakening ---------------------------------------------------------------------------

func _awakening() -> void:
	stage = "awakening"
	_shot(Vector3(2.9, 1.5, -31.6), Vector3(4.6, 1.15, -36.3), 0.6, 9.0)
	await _wait(0.8)
	DialogueManager.start("CS-S13")
	await DialogueManager.finished
	await _wait(0.9)  # nothing at all, and then:
	_ignite()
	var a_at: Vector3 = town.amoras_body.global_position
	var m_at: Vector3 = town.momoras_body.global_position
	var fire: CharacterRig = town.amoras_body.visual
	var still: CharacterRig = town.momoras_body.visual
	fire.mood("angry")
	fire.pose("power", 20.0)
	_shot(a_at + Vector3(-1.5, 0.55, 2.3), a_at + Vector3(0, 1.35, 0), 0.5, 2.0)
	create_tween().tween_property(self, "power", 1.0, 0.18)
	Fx.sfx("ignite")
	_big_moment(a_at, FIRE, false)
	_flare(fire_light, 4.0)
	await _wait(1.8)
	still.mood("angry")
	still.pose("fight", 14.0)
	_shot(m_at + Vector3(1.7, 0.9, 2.4), m_at + Vector3(0, 1.45, 0), 0.5, 2.0)
	create_tween().tween_property(self, "power_blue", 1.0, 0.18)
	Fx.sfx("hum")
	_big_moment(m_at, STATIC_BLUE, true)
	_flare(blue_light, 4.0)
	ghost.show()
	await _wait(1.9)
	fire.relax()
	still.relax()

	# Your turn: land a special, then Amoras grabs him. He keeps his distance and nobody can fall here.
	var amoras: Brother = town.amoras_body
	amoras.awakened = true
	town.momoras_body.awakened = true
	if not amoras.controlled:
		town.momoras_body.give_control_to(amoras)
	_cutscene(false)
	var fight: Combat = town.fight
	fight.hold_attacks = true
	var before := foe.hp
	while foe.hp > before - 10.0:  # only an awakened move takes this much
		fight.hint = "[U]  " + Brother.MOVES[town.player.who]["surge"]["name"]
		await get_tree().physics_frame
	foe.open(9999.0)
	var grabbed := [false]
	amoras.clinched.connect(func(_e): grabbed[0] = true, CONNECT_ONE_SHOT)
	while not grabbed[0]:
		fight.hint = "[I]  Clinch: The Pull" if amoras.controlled else "[Q]  Swap to Amoras"
		await get_tree().physics_frame


## First combo: Amoras drags him in, Momoras goes through him like lightning. He flees into the fog.
func _the_pull() -> void:
	stage = "pull"
	town.fight.finish(true)
	town.fight = null
	town._ring_clearing(false)
	_cutscene(true)
	var amoras: Brother = town.amoras_body
	var momoras: Brother = town.momoras_body
	for b in [amoras, momoras]:
		b.revive()
	foe.go(Enemy.S.IDLE)
	foe.global_position = Vector3(0.8, 0, -36)
	_place(amoras, Vector3(-2.2, 0, -35.8), foe.global_position)
	_place(momoras, Vector3(7.0, 0, -33.5), foe.global_position)
	_face(foe.body, amoras.global_position)
	_shot(Vector3(0.8, 1.9, -29.2), Vector3(0.6, 1.3, -36), 0.8, 2.0)
	await _wait(0.5)

	# The Pull
	create_tween().tween_property(amoras, "position:x", -1.0, 0.15)
	amoras.visual.play([["grab", 0.25, 34.0], ["pull", 1.6, 18.0]])
	momoras.visual.pose("thrust_w", 12.0)
	foe.visual.play([["hurt", 0.4, 16.0], ["open", 1.0, 14.0]])
	create_tween().tween_property(foe, "position", Vector3(-0.1, 0, -35.9), 0.35).set_delay(0.2)
	Fx.burst(town, Vector3(-0.5, 1.1, -35.8), FIRE, 3.0)
	Fx.sfx("whoosh", 0.0, 0.7)
	await _wait(0.75)

	# ...and the skewer
	momoras.visual.pose("thrust", 45.0)
	momoras._afterimages(5, 0.025)
	await create_tween().tween_property(momoras, "position", Vector3(1.4, 0, -35.5), 0.12).finished
	Fx.pierce(town, Vector3(3.0, 1.35, -35.2), Vector3(-1, 0.02, -0.15).normalized(), 7.0, STATIC_BLUE, 0.16)
	Fx.burst(town, Vector3(0.1, 1.4, -35.8), FIRE, 4.0)
	_big_moment(Vector3(0.1, 0, -35.8), STATIC_BLUE, true)
	Fx.sfx("thunderclap")
	Fx.hitstop(0.09)
	_flare(fire_light, 6.0)
	_flare(blue_light, 6.0)
	foe.visual.flash()
	foe.visual.pose("hurt", 34.0)
	await create_tween().tween_property(foe, "position", Vector3(0.0, 0, -38.0), 0.5) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).finished
	await _wait(0.9)

	# He staggers, and goes back into the fog.
	for b in [amoras, momoras, foe]:
		b.visual.relax(5.0)
	var clear: float = town.env.fog_density
	create_tween().tween_property(town.env, "fog_density", 0.09, 3.0)
	await _walk(foe, foe.body, Vector3(0, 0, -62), 4.0, Vector3(0, 0, -80)).finished
	foe.queue_free()
	foe = null
	await create_tween().tween_property(town.env, "fog_density", clear, 2.0).finished


func _aftermath() -> void:
	stage = "after"
	AudioManager.play_music("emberfall_snooze_theme", 3.0)
	create_tween().tween_property(self, "power", 0.3, 3.0)  # the powers settle to a faint glow
	create_tween().tween_property(self, "power_blue", 0.3, 3.0)
	for who in [town.amoras_body, town.momoras_body]:
		who.visual.mood("sad")
	for l in [fire_light, blue_light]:
		create_tween().tween_property(l, "light_energy", 0.4, 3.0)
	ghost.queue_free()
	ghost = null
	_place(town.amoras_body, Vector3(-2.3, 0, -31.2), PIP_SPOT)
	_place(town.momoras_body, Vector3(-0.9, 0, -31.9), PIP_SPOT)
	_shot(Vector3(-5.6, 1.7, -27.3), Vector3(-2.2, 0.9, -31.2), 0.5, 30.0)
	await _wait(1.5)
	DialogueManager.start("CS-S13_AFTER")  # sets pip_gone + awakened
	await DialogueManager.finished

	# Amoras picks up the grey drawing and puts it in his jacket pocket.
	var amoras: Brother = town.amoras_body
	var drawing: Node3D = town.drawing
	await _walk(amoras, town.amoras, PIP_SPOT + Vector3(1.2, 0, -1.2), 0.7, PIP_SPOT).finished
	amoras.visual.pose("kneel", 6.0)
	await _wait(0.9)
	drawing.reparent(amoras.visual.grip)
	var lift := create_tween().set_parallel()
	lift.tween_property(drawing, "position", Vector3(-0.05, 0.1, 0.06), 0.7)
	lift.tween_property(drawing, "rotation", Vector3(0, PI, 0), 0.7)  # the sun toward him
	amoras.visual.pose("read", 4.0)
	var at := amoras.global_position
	_shot(at + Vector3(-1.5, 1.45, 1.9), at + Vector3(0.1, 1.15, 0), 0.4, 5.0)
	await lift.finished
	await _wait(1.6)  # he looks at it
	amoras.visual.pose("pocket", 5.0)
	var pocket := create_tween()
	pocket.tween_property(drawing, "scale", Vector3.ONE * 0.05, 0.5).set_delay(0.35)
	await pocket.finished
	drawing.hide()
	amoras.visual.relax(4.0)
	await _wait(1.5)
	DialogueManager.cutscene(false)  # the story goes on in Emberfall's hands


# --- the drain ------------------------------------------------------------------------------------------

## Lets the Greywether drain a ground or foliage material (shaders/drain.gdshaderinc).
func make_drainable(mat: ShaderMaterial) -> ShaderMaterial:
	mat.set_shader_parameter("drain_map", map_texture)
	mat.set_shader_parameter("map_origin", MAP_ORIGIN)
	mat.set_shader_parameter("map_size", float(MAP_SIZE))
	mat.set_shader_parameter("blight_z", -52.0)  # beyond the meadow, where he comes from
	return mat


## Takes some colour out of the ground and flowers around `pos`. It never comes back.
func _drain_at(pos: Vector3, radius: float, amount: float) -> void:
	var c := Vector2(pos.x, pos.z) - MAP_ORIGIN
	for x in range(maxi(int(c.x - radius), 0), mini(int(c.x + radius) + 2, MAP_SIZE)):
		for y in range(maxi(int(c.y - radius), 0), mini(int(c.y + radius) + 2, MAP_SIZE)):
			var near := 1.0 - c.distance_to(Vector2(x + 0.5, y + 0.5)) / radius
			if near > 0.0:
				var v := minf(map_image.get_pixel(x, y).r + near * amount, 1.0)
				map_image.set_pixel(x, y, Color(v, v, v))
	map_texture.update(map_image)


func _process(delta: float) -> void:
	if foe:
		paint_wait -= delta
		if paint_wait <= 0.0:
			paint_wait = 0.1
			_drain_at(foe.global_position, 4.5, 0.12)
		aura_wait -= delta
		if aura_wait <= 0.0:  # how close is too close
			aura_wait = 0.9
			Fx.ring(town, foe.global_position, Color(0.55, 0.6, 0.72, 0.5), AURA, 1.3)
	if fire_light == null:
		return
	var flicker := randf_range(0.85, 1.1)
	town.amoras_body.visual.set_weapon_glow(FIRE, power * flicker)
	town.momoras_body.visual.set_weapon_glow(STATIC_BLUE, power_blue * flicker)
	embers.scale_amount_max = power
	for s in sparks:
		s.visible = randf() < 0.5 * power_blue
		s.position = Vector3(randf_range(-0.07, 0.07), randf_range(-0.6, 1.7), randf_range(-0.07, 0.07))
		s.rotation = Vector3(randf_range(-0.6, 0.6), randf() * TAU, randf_range(-0.6, 0.6))
	if ghost and ghost.visible:  # flickers a step behind him
		var m: Brother = town.momoras_body
		Fx.sync_ghost(ghost, m.visual, -m.forward() * randf_range(0.22, 0.34), randf_range(0.04, 0.2))


# --- building --------------------------------------------------------------------------------------------

## Tall, in a coat patched together from colours he took, with a long grey sword and motes drawn into him.
func _build_foe(pos: Vector3) -> void:
	foe = Enemy.new()
	foe.kind = "Greywether"
	foe.position = pos
	foe.body = town.character("Greywether", Vector3.ZERO, 0, foe)
	(foe.body.get_node("Body") as CharacterRig).skin.set_shader_parameter("rim_color", Color("b9c8e0"))
	var motes := Fx.particles(Color(0.75, 0.77, 0.85, 0.8), 50, 1.6, 0.09)
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	motes.emission_sphere_radius = AURA
	motes.radial_accel_min = -3.0
	motes.radial_accel_max = -2.0
	motes.position.y = 1.2
	foe.body.add_child(motes)
	town.add_child(foe)


## The plain weapons wake up: fire along Amoras's sword, static along Momoras's spear.
func _ignite() -> void:
	var sword: Node3D = town.amoras_body.visual.weapon
	var spear: Node3D = town.momoras_body.visual.weapon
	town.amoras_body.trail_color = VisualSpec.color("shaders.ignition_trail", VisualSpec.color("weapons.hearthblade.particles", FIRE))
	town.momoras_body.trail_color = VisualSpec.color("weapons.quiet_spear.particles", STATIC_BLUE)
	ghost = Fx.make_ghost(town.momoras_body.visual, STATIC_BLUE)
	town.add_child(ghost)
	ghost.hide()

	fire_light = _light(sword, Vector3(0, 0.6, 0.25), FIRE)
	embers = Fx.particles(VisualSpec.color("weapons.hearthblade.particles", Color("ffb04a")), 34, 0.8, 0.09)
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(0.04, 0.42, 0.06)
	embers.gravity = Vector3(0, 2.2, 0)
	embers.position.y = 0.6
	sword.add_child(embers)

	blue_light = _light(spear, Vector3(0, 1.2, 0.2), STATIC_BLUE)
	var bolt := BoxMesh.new()
	bolt.size = Vector3(0.014, 0.28, 0.014)
	for i in 7:
		var s := MeshInstance3D.new()
		s.mesh = bolt
		s.material_override = Fx._unlit(Color.WHITE if i % 2 else STATIC_BLUE)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spear.add_child(s)
		sparks.append(s)


## Ring, sparks, a flash of light, a shake: the beats everyone should remember.
func _big_moment(at: Vector3, color: Color, lightning: bool) -> void:
	Fx.burst(town, at + Vector3(0, 1.2, 0), color, 5.0)
	Fx.ring(town, at, color, 4.5, 0.7, lightning)
	Fx.pop(town, at + Vector3(0, 1.4, 0.6), color, 7.0, 14.0, 0.9)
	Fx.sfx("static" if lightning else "awaken")
	var shake := create_tween()
	for x in [0.22, -0.18, 0.1, -0.05, 0.0]:
		shake.tween_property(town.camera, "h_offset", x, 0.045)


func _light(parent: Node3D, pos: Vector3, color: Color) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = 0.0
	l.omni_range = 4.5
	l.position = pos
	parent.add_child(l)
	return l


## A light jumps to `peak`, then settles.
func _flare(l: OmniLight3D, peak: float) -> void:
	var t := create_tween()
	t.tween_property(l, "light_energy", peak, 0.12)
	t.tween_property(l, "light_energy", 1.2, 1.2)


# --- staging ---------------------------------------------------------------------------------------------

## On: letterbox, nobody moves, the fight waits, scene camera. Off: back to the player.
func _cutscene(on: bool) -> void:
	DialogueManager.cutscene(on)
	town.free_roam = not on
	town.letterbox.emit(on)
	town.amoras_body.frozen = on
	town.momoras_body.frozen = on
	if town.fight:
		town.fight.suspended = on
	if not on:
		town.player.cam.make_current()


## Cut to a camera position looking at `target`, creeping `creep` metres closer over `seconds`.
func _shot(from: Vector3, target: Vector3, creep: float, seconds: float) -> void:
	if town.camera_back:
		town.camera_back.kill()
	town.camera.fov = 50
	town.camera.make_current()
	town.move_camera(from, target, 0.0)
	if seconds > 0.0:
		town.move_camera(from.move_toward(target, creep), target, seconds)


func _place(b: Brother, pos: Vector3, look_at_pos: Vector3) -> void:
	b.revive()
	b.global_position = pos
	_face(b.body, look_at_pos)


func _face(look: Node3D, pos: Vector3) -> void:
	var d := pos - look.global_position
	look.rotation.y = atan2(d.x, d.z)


## Scripted walk for a physics body: moves the body, turns only its visual (turning the body would swing the camera).
func _walk(who: Node3D, look: Node3D, to: Vector3, seconds: float, then_face: Vector3) -> Tween:
	_face(look, to)
	var t := create_tween()
	t.tween_property(who, "position", to, seconds)
	t.tween_callback(func(): town.turn_toward(look, then_face, 0.3))
	return t


## A pause in the choreography; Skip cuts it to a single frame.
func _wait(seconds: float) -> void:
	var left := seconds
	while true:
		await get_tree().process_frame
		left -= 0.0 if get_tree().paused else get_process_delta_time()
		if left <= 0.0 or DialogueManager.skipping:
			return
