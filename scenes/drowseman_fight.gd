class_name DrowsemanFight
extends Node
## The Act 2 boss, run for scenes/snooze_fields.gd. run() returns true if the brothers won.
## Guarded until Hearth Surge breaks it; Thunderclap stuns him (both in combat/enemy.gd).
## Here: the sleep-gas clouds, the roots, and Marrow's death at half health (once, ever).

const GAS_EVERY := 8.0
const GAS_SECONDS := 5.0
const GAS_RADIUS := 2.4
const GAS_DPS := 3.0
const ROOT_EVERY := 11.0
const ROOT_WARNING := 1.1
const ROOT_RADIUS := 1.3


## Roots holding a brother. They use the latch: mash out, and only Amoras's clinch can cut Momoras free.
class Roots extends Node3D:
	var held: Brother
	var linger := 0.8  # seconds it stays up after closing on nothing

	func thrown_off(_by: Node3D, _dmg: float) -> void:
		held.release()
		queue_free()

	func _process(delta: float) -> void:
		if held.latcher != self:  # missed, fell over, or was stood up again
			linger -= delta
			if linger <= 0.0:
				queue_free()


var town: Node          # the Snooze Fields scene
var boss: Enemy
var gas: Array = []     # [node, seconds left]
var hazards: Array[Node] = []
var gas_wait := 4.0
var root_wait := 7.0
var falling := false    # Marrow's death is playing


func run() -> bool:
	var flags := GameState.flags
	var a: Brother = town.amoras_body
	var m: Brother = town.momoras_body
	_build_boss()
	town.cutscene(true)
	town._place(a, town.ARENA + Vector3(-1.4, 0, 6.0), town.ARENA)
	town._place(m, town.ARENA + Vector3(1.4, 0, 6.2), town.ARENA)
	_marrow_stands_by()
	town.shot(town.ARENA + Vector3(3.5, 0.8, 9.0), town.ARENA + Vector3(0, 2.4, -1), 1.5, 7.0)
	Fx.sfx("drain", -2.0, 0.55)
	if not flags.get("drowseman_seen", false):
		flags["drowseman_seen"] = true
		DialogueManager.start("SNZ_BOSS")
		await DialogueManager.finished
		await town.boss_card(boss)
	else:
		await get_tree().create_timer(1.5, false).timeout
		GameState.set_objective("Defeat the Drowseman.")
	town.cutscene(false)

	AudioManager.play_music("boss_theme")
	var fight := Combat.new([a, m], [boss])
	town.fight = fight
	town.add_child(fight)
	town.ring_arena(true, town.ARENA, 11.0, 10.0)
	var result := [null]
	fight.ended.connect(func(won): result[0] = won)
	while result[0] == null:
		await get_tree().physics_frame
		if result[0] != null or fight.paused() or falling:
			continue
		var delta := get_physics_process_delta_time()
		if boss.hp <= boss.max_hp * 0.5 and not flags.get("marrow_dead", false):
			await _marrow_falls()
			continue
		_hazards(delta)
		fight.hint = _hint()

	town.fight = null
	town.ring_arena(false, town.ARENA)
	_clear_hazards()
	if result[0]:  # on a loss the boss theme carries into the retry
		AudioManager.area_music()
		await get_tree().create_timer(2.0, false).timeout
	return result[0]


func _hint() -> String:
	var you: Brother = town.player
	if you.partner.state == Brother.S.LATCHED and you.who == "Amoras":
		return "[I]  Clinch: cut Momoras loose!"
	if boss.state == Enemy.S.OPEN:
		return "Stunned! Hit him now."
	if boss.broken > 0.0:
		return "Guard broken!"
	return "[U] Hearth Surge breaks his guard" if you.who == "Amoras" \
		else "[U] Thunderclap stuns him   ·   [Q] Amoras can break his guard"


# --- hazards ------------------------------------------------------------------------------------

func _hazards(delta: float) -> void:
	gas_wait -= delta
	root_wait -= delta
	var up: Array = [town.amoras_body, town.momoras_body].filter(func(b): return not b.is_out())
	if up.is_empty():
		return
	if gas_wait <= 0.0:
		gas_wait = GAS_EVERY
		_gas_cloud(up.pick_random().global_position)
	if root_wait <= 0.0:
		root_wait = ROOT_EVERY
		_root(town.player)
	for cloud in gas.duplicate():
		cloud[1] -= delta
		if cloud[1] <= 0.0:
			cloud[0].emitting = false
			get_tree().create_timer(1.5, false).timeout.connect(cloud[0].queue_free)
			gas.erase(cloud)
			continue
		for b in up:
			var at: Vector3 = cloud[0].position
			if Vector2(b.global_position.x - at.x, b.global_position.z - at.z).length() < GAS_RADIUS:
				b.drowsy = 0.2
				b.drain(GAS_DPS * delta * (1.0 if b.controlled else 0.4))  # the AI brother can't step out


func _gas_cloud(at: Vector3) -> void:
	var p := Fx.particles(Color(0.68, 0.55, 0.92, 0.4), 40, 1.4, 0.9, false)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = GAS_RADIUS * 0.8
	p.gravity = Vector3(0, 0.2, 0)
	p.position = Vector3(at.x, 0.6, at.z)
	town.add_child(p)
	gas.append([p, GAS_SECONDS])
	Fx.ring(town, Vector3(at.x, 0, at.z), Color("b48cff"), GAS_RADIUS, 0.8)
	Fx.sfx("gas", -8.0)


## A warning ring on the ground, then roots: move off the spot (or dodge) before they close.
func _root(b: Brother) -> void:
	var at := Vector3(b.global_position.x, 0, b.global_position.z)
	Fx.ring(town, at, Color("c98a4a"), ROOT_RADIUS * 1.4, ROOT_WARNING)
	Fx.sfx("tell", -8.0, 0.6)
	var timer := get_tree().create_timer(ROOT_WARNING, false)
	await timer.timeout
	if boss == null or town.fight == null or town.fight.paused():
		return
	var roots := Roots.new()
	roots.position = at
	var k := MeshKit.new()
	for i in 7:
		var angle := TAU * i / 7.0
		var out := Vector3(sin(angle), 0, cos(angle))
		var mid := out * 0.55 + Vector3(0, 0.55, 0)
		k.limb(out * 0.75, mid, 0.1, 0.07, Color("5a3f30"))
		k.limb(mid, out.rotated(Vector3.UP, 0.8) * 0.3 + Vector3(0, 1.05, 0), 0.07, 0.02, Color("6b4a36"))
	k.build(MeshKit.toon(), roots)
	Fx.dust(town, at, 3.0)
	var near := Vector2(b.global_position.x - at.x, b.global_position.z - at.z).length() < ROOT_RADIUS
	town.add_child(roots)
	roots.held = b
	hazards.append(roots)
	if near:
		b.latch_on(roots)


func _clear_hazards() -> void:
	for cloud in gas:
		cloud[0].queue_free()
	gas.clear()
	for r in hazards:
		if is_instance_valid(r):
			r.queue_free()
	hazards.clear()


# --- Marrow -------------------------------------------------------------------------------------

func _marrow_stands_by() -> void:
	var marrow: Node3D = town.marrow
	if GameState.flags.get("marrow_dead", false):
		return  # he stays where he fell
	marrow.position = town.ARENA + Vector3(-6.5, 0, 5.5)
	town.turn_toward(marrow, town.ARENA, 0.3)


## Half health: the scythe comes for Amoras, and Marrow gets there first.
func _marrow_falls() -> void:
	falling = true
	_clear_hazards()
	var a: Brother = town.amoras_body
	var m: Brother = town.momoras_body
	var at: Vector3 = town.ARENA + Vector3(0, 0, 3.0)
	town.cutscene(true)
	if not a.controlled:
		m.give_control_to(a)
	town._place(a, at, at + Vector3(0, 0, -3))
	town._place(m, at + Vector3(4.0, 0, 1.5), at)
	boss.go(Enemy.S.IDLE)
	boss.global_position = at + Vector3(0, 0, -3.4)
	boss.body.rotation.y = 0.0
	boss.visual.pose("broom_w", 5.0)  # the scythe goes up
	town.marrow.position = at + Vector3(-4.0, 0, -0.4)
	town.shot(at + Vector3(5.2, 2.0, 4.4), at + Vector3(-0.6, 1.4, -1.2), 0.8, 9.0)
	DialogueManager.start("SNZ_MARROW_FALL")
	await DialogueManager.finished
	await get_tree().create_timer(0.8, false).timeout
	boss.visual.relax(3.0)
	boss.cooldown = 3.0
	town.cutscene(false)
	falling = false


## The three beats of that cutscene, cued from dialogue.json.
func cue(beat: String) -> void:
	var marrow: Node3D = town.marrow
	var a: Brother = town.amoras_body
	match beat:
		"marrow_runs":
			town.walk_to(marrow, a.global_position + Vector3(0, 0, -0.7), 0.9)
		"marrow_struck":
			create_tween().tween_property(a, "position", a.position + Vector3(1.5, 0, 0.6), 0.2)
			a.visual.play([["hurt", 0.5, 30.0]])
			boss.visual.play([["broom", 1.2, 45.0]])
			Fx.sfx("scythe", 0.0, 0.8)
			Fx.sfx("hit", 0.0, 0.7)
			Fx.burst(town, marrow.position + Vector3(0, 1.1, 0), Color("ffd9a0"), 4.0)
			Fx.hitstop(0.12)
			var rig: CharacterRig = town.rig_of(marrow)
			rig.pose("down", 8.0)
			create_tween().tween_property(rig, "rotation_degrees:x", -85.0, 0.7)
		"marrow_still":
			if DialogueManager.skipping:
				town.rig_of(marrow)._process(10.0)  # into his last pose before he stops
			town.rig_of(marrow).set_process(false)  # no more breathing
			a.visual.mood("sad")
			town.momoras_body.visual.mood("sad")


# --- him ----------------------------------------------------------------------------------------

func _build_boss() -> void:
	boss = Enemy.new()
	boss.kind = "Drowseman"
	boss.position = town.ARENA + Vector3(0, 0, -3)
	boss.body = town.character("Drowseman", Vector3.ZERO, 0, boss)
	var motes := Fx.particles(Color(0.7, 0.55, 0.95, 0.7), 30, 1.8, 0.12)
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = 1.4
	motes.position.y = 2.2
	boss.body.add_child(motes)
	town.add_child(boss)


## For the respawn: he goes back to sleep until they return.
func clear() -> void:
	_clear_hazards()
	if boss:
		boss.queue_free()
		boss = null
	town.brothers.erase("Drowseman")
	gas_wait = 4.0
	root_wait = 7.0
