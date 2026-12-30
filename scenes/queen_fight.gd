class_name QueenFight
extends Node
## The Act 3 boss, run for scenes/porcelain.gd. run() returns true if the brothers won.
##   Phase 1: saucers and summoned Chipped.
##   Phase 2 (two thirds): the Porcelain Shield. Only Amoras's Hearth Surge breaks it.
##   Phase 3 (one third): the shatter-wave, which the Lantern-Witch takes for them (once, ever). Then
##   Momoras's Thunderclap stuns the Queen and Amoras finishes her.
## A fallen brother gets up again after a few seconds, so the phase that needs him can't be lost for good.

const SUMMON_EVERY := 10.0
const SAUCER_EVERY := 3.6
const GET_UP := 5.0


## A thrown saucer. It stands in for an attacker: a parry "opens" it, which breaks it.
class Saucer extends Node3D:
	var target: Brother
	var velocity := Vector3.ZERO
	var fight: Combat
	var life := 3.0

	func open(_seconds: float) -> void:
		life = 0.0

	func _process(delta: float) -> void:
		if fight == null or not is_instance_valid(fight) or fight.paused():
			return
		position += velocity * delta
		rotate_y(14.0 * delta)
		life -= delta
		var near := Vector2(target.global_position.x - position.x, target.global_position.z - position.z).length() < 0.55
		if life > 0.0 and near and target.take_hit(self, {"dmg": 8.0, "knock": 4.0}) not in ["dodged", "miss"]:
			life = 0.0
		if life <= 0.0:
			Fx.burst(get_parent(), position, Color("dfe4ff"), 1.5)
			queue_free()


var town: Node          # the Porcelain scene
var boss: Enemy
var minions: Array = []
var saucers: Array = []
var shield_dome: MeshInstance3D
var phase := 1
var summon_wait := 5.0
var saucer_wait := 3.0
var down := {}          # brother -> seconds knocked out
var rested := {}        # minion -> seconds it has been gone
var witnessing := false # the witch's cutscene is playing


func run() -> bool:
	var flags := GameState.flags
	var a: Brother = town.amoras_body
	var m: Brother = town.momoras_body
	_build()
	town.cutscene(true)
	town._place(a, town.ARENA + Vector3(-1.4, 0, 7.0), town.ARENA)
	town._place(m, town.ARENA + Vector3(1.4, 0, 7.2), town.ARENA)
	if not flags.get("lantern_witch_dead", false):
		town.witch.position = town.ARENA + Vector3(-6.0, 0, 6.0)
		town.turn_toward(town.witch, town.ARENA, 0.3)
	town.shot(town.ARENA + Vector3(4.0, 1.4, 9.5), town.ARENA + Vector3(0, 2.6, -2), 1.5, 8.0)
	Fx.sfx("drain", -2.0, 0.8)
	if not flags.get("queen_seen", false):
		flags["queen_seen"] = true
		DialogueManager.start("PRC_BOSS")
		await DialogueManager.finished
		await town.boss_card(boss)
	else:
		await get_tree().create_timer(1.5, false).timeout
		GameState.set_objective("Defeat the Porcelain Queen.")

	AudioManager.play_music("boss_theme")
	var fight := Combat.new([a, m], [boss] + minions)
	town.fight = fight
	town.add_child(fight)
	town.cutscene(false)
	town.ring_arena(true, town.ARENA, 11.0, 10.0)
	var result := [null]
	fight.ended.connect(func(won): result[0] = won)
	while result[0] == null:
		await get_tree().physics_frame
		if result[0] != null or fight.paused() or witnessing:
			continue
		if boss.is_out():  # the summoned ones go with her
			_retire()
			fight.finish(true)
			continue
		var delta := get_physics_process_delta_time()
		_pick_up(delta)
		await _phases()
		if result[0] == null and not fight.paused():
			_attacks(fight, delta)
			fight.hint = _hint()

	town.fight = null
	town.ring_arena(false, town.ARENA)
	_clear_saucers()
	shield_dome.hide()
	if result[0]:
		AudioManager.area_music()
		await get_tree().create_timer(2.0, false).timeout
	return result[0]


func _phases() -> void:
	if phase == 1 and boss.hp <= boss.max_hp * 0.66 + 0.1:
		phase = 2
		boss.hp_floor = boss.max_hp * 0.33
		_raise_shield()
	elif phase == 2 and boss.hp <= boss.max_hp * 0.33 + 0.1:
		var busy_leap := minions.any(func(e): return e.state == Enemy.S.LEAP)
		if busy_leap:
			return  # let it land: a cutscene can't freeze it in mid-air
		phase = 3
		boss.shield = false
		boss.hp_floor = 1.0
		boss.finish_by = "Amoras"
		if not GameState.flags.get("lantern_witch_dead", false):
			await _sacrifice()
		boss.stun_rest = 0.0
		town.amoras_body.surge_wait = 0.0
		town.momoras_body.surge_wait = 0.0
	elif phase == 2 and not boss.shield and boss.state not in [Enemy.S.OPEN, Enemy.S.DOWN]:
		_raise_shield()  # the stagger is over and she's still standing
	shield_dome.visible = boss.shield
	shield_dome.position = boss.global_position + Vector3(0, 1.9, 0)


func _raise_shield() -> void:
	boss.shield = true
	boss.go(Enemy.S.APPROACH)
	boss.visual.play([["surge_w", 0.5, 20.0]])
	Fx.ring(town, boss.global_position, Color("cfdcff"), 4.0, 0.6, true)
	Fx.sfx("block", -2.0, 0.5)


func _attacks(fight: Combat, delta: float) -> void:
	summon_wait -= delta
	saucer_wait -= delta
	var up: Array = [town.amoras_body, town.momoras_body].filter(func(b): return not b.is_out())
	if up.is_empty():
		return
	for e in minions:
		rested[e] = rested.get(e, 0.0) + delta if e.is_out() else 0.0
	if summon_wait <= 0.0:
		summon_wait = SUMMON_EVERY
		var want := 2 if phase == 1 else 1
		for e in minions:
			if want > 0 and e.is_out() and rested[e] > 2.5:
				_summon(e)
				want -= 1
	if saucer_wait <= 0.0:
		saucer_wait = SAUCER_EVERY
		_throw(fight, up.pick_random())


func _summon(e: Enemy) -> void:
	var at := boss.global_position + Vector3(randf_range(-3.5, 3.5), 0, randf_range(1.0, 3.0))
	at = town.ARENA + (at - town.ARENA).limit_length(8.5)
	at.y = 0.0
	e.reset()
	e.global_position = at
	e.cooldown = 1.5
	Fx.burst(town, at + Vector3(0, 0.5, 0), Color("dfe4ff"), 3.0)
	Fx.sfx("block", -6.0, 1.7)


func _park(e: Enemy) -> void:
	if e.state == Enemy.S.LATCHED:
		e.thrown_off(null, 0.0)
	e.state = Enemy.S.OUT
	e.icon.hide()
	e.shape.disabled = true
	e.body.hide()


func _retire() -> void:
	for e in minions:
		if not e.is_out():
			Fx.burst(town, e.global_position + Vector3(0, 0.5, 0), Color("dfe4ff"), 2.0)
		_park(e)
		rested[e] = 0.0
	_clear_saucers()


func _throw(fight: Combat, at: Brother) -> void:
	var from := boss.global_position + Vector3(randf_range(-2.4, 2.4), 1.15, 0)
	var s := Saucer.new()
	s.target = at
	s.fight = fight
	s.position = from
	s.velocity = (at.global_position + Vector3(0, 1.15, 0) - from).normalized() * 8.5
	var k := MeshKit.new()
	k.tube(0.42, 0.3, 0.07, Vector3.ZERO, Color("c4c8dc"))
	k.torus(0.3, 0.37, Vector3(0, 0.04, 0), Color("4a62a8"))
	k.box(Vector3(0.1, 0.09, 0.1), Vector3(0.36, 0, 0), Color("ffb45a"), Vector3.ZERO, 0.8)
	k.build(MeshKit.toon(), s)
	town.add_child(s)
	saucers.append(s)
	Fx.sfx("whoosh", -6.0, 1.4)


## A knocked-out brother stands again after a few seconds, as against the Greywether.
func _pick_up(delta: float) -> void:
	for b in [town.amoras_body, town.momoras_body]:
		down[b] = down.get(b, 0.0) + delta if b.is_out() else 0.0
		if down[b] >= GET_UP:
			down[b] = 0.0
			b.revive()
			b.hp = b.max_hp * 0.5


func _hint() -> String:
	var you: Brother = town.player
	var latched: String = town.latch_hint()
	if latched != "":
		return latched
	if boss.shield:
		return "[U]  Hearth Surge breaks her shield" if you.who == "Amoras" else "[Q]  Swap to Amoras: Hearth Surge breaks her shield"
	if phase == 3:
		if boss.state == Enemy.S.OPEN and boss.stun_rest > 0.0:
			return "Finish it!" if you.who == "Amoras" else "[Q]  Swap to Amoras and finish it!"
		return "[U]  Thunderclap stuns her" if you.who == "Momoras" else "[Q]  Swap to Momoras: Thunderclap stuns her"
	return ""


## The shatter-wave, and the lanterns that get in its way.
func _sacrifice() -> void:
	witnessing = true
	_retire()
	var a: Brother = town.amoras_body
	var m: Brother = town.momoras_body
	var at: Vector3 = town.ARENA + Vector3(0, 0, 4.0)
	town.cutscene(true)
	if not a.controlled:
		m.give_control_to(a)
	town._place(a, at + Vector3(-0.8, 0, 2.2), at + Vector3(0, 0, -6))
	town._place(m, at + Vector3(0.9, 0, 2.4), at + Vector3(0, 0, -6))
	boss.go(Enemy.S.IDLE)
	boss.global_position = at + Vector3(0, 0, -6.5)
	boss.body.rotation.y = 0.0
	boss.visual.pose("surge_w", 4.0)
	shield_dome.hide()
	town.witch.position = at + Vector3(-4.0, 0, 1.0)
	town.shot(at + Vector3(6.6, 2.6, 4.6), at + Vector3(-0.6, 1.3, -1.4), 0.8, 10.0)
	DialogueManager.start("PRC_WITCH_SHIELD")
	await DialogueManager.finished
	await get_tree().create_timer(0.8, false).timeout
	boss.visual.relax(3.0)
	boss.cooldown = 3.0
	a.visual.mood("")
	m.visual.mood("")
	town.cutscene(false)
	witnessing = false


## The beats of the witch's scenes, cued from dialogue.json.
func cue(beat: String) -> void:
	var witch: Node3D = town.witch
	var at: Vector3 = town.ARENA + Vector3(0, 0, 4.0)
	var lanterns: Node3D = witch.get_node("Lanterns")
	match beat:
		"witch_steps":
			town.walk_to(witch, at, 1.2).tween_callback(town.turn_toward.bind(witch, at + Vector3(0, 0, -6), 0.2))
		"shatter_wave":
			town.rig_of(witch).pose("power", 14.0)
			boss.visual.play([["surge", 1.4, 45.0]])
			for i in lanterns.get_child_count():  # every lantern goes out in front of her, as a wall
				var lamp := lanterns.get_child(i) as Node3D
				if lamp is MeshInstance3D:
					create_tween().tween_property(lamp, "global_position",
						at + Vector3(-2.2 + i * 0.88, 1.0 + 0.5 * (i % 2), -1.3), 0.35)
			await DialogueManager.beat(0.5)
			Fx.ring(town, at + Vector3(0, 0, -6), Color("cfdcff"), 9.0, 0.7)
			var k := MeshKit.new()
			for i in 26:
				k.prism(Vector3(0.3, 0.5, 0.06), Vector3(randf_range(-2.6, 2.6), randf_range(0.2, 2.4), randf_range(-0.6, 0.6)),
					Color("c4c8dc"), Vector3(randf() * 360, randf() * 360, 0))
			var wave := Node3D.new()
			wave.position = at + Vector3(0, 0, -5.5)
			town.add_child(wave)
			k.build(MeshKit.toon(), wave)
			var fly := create_tween()
			fly.tween_property(wave, "position:z", at.z - 1.5, 0.3)
			fly.tween_callback(func():
				Fx.burst(town, at + Vector3(0, 1.4, -1.3), Color("ffc070"), 6.0)
				Fx.pop(town, at + Vector3(0, 1.4, -1.3), Color("ffd9a0"), 8.0, 10.0, 0.5)
				Fx.sfx("thunderclap", -3.0, 1.3)
				Fx.hitstop(0.12)
				wave.queue_free()
				var rig: CharacterRig = town.rig_of(witch)
				rig.pose("down", 8.0)
				create_tween().tween_property(rig, "rotation_degrees:x", -80.0, 0.9)
				for lamp in lanterns.get_children():
					if lamp is MeshInstance3D:
						create_tween().tween_property(lamp, "position:y", 0.2, 1.2).set_ease(Tween.EASE_IN)
				town.amoras_body.visual.mood("sad")
				town.momoras_body.visual.mood("sad"))
		"lanterns_out":
			if DialogueManager.skipping:
				town.rig_of(witch)._process(10.0)  # into her last pose before she stops
			town.rig_of(witch).set_process(false)
			for lamp in lanterns.get_children():
				var t := create_tween()
				if lamp is OmniLight3D:
					t.tween_property(lamp, "light_energy", 0.0, 2.6)
				else:
					t.tween_property(lamp, "scale", Vector3.ONE * 0.01, randf_range(1.0, 2.6)).set_delay(randf() * 0.5)


func _build() -> void:
	phase = 1
	summon_wait = 5.0
	saucer_wait = 3.0
	down.clear()
	rested.clear()
	boss = Enemy.new()
	boss.kind = "Porcelain Queen"
	boss.position = town.ARENA + Vector3(0, 0, -3)
	boss.body = town.character("Porcelain Queen", Vector3.ZERO, 0, boss)
	boss.hp_floor = 480.0 * 0.66
	boss.body.scale = Vector3.ONE * 1.25  # she should tower
	town.add_child(boss)
	var fan := Node3D.new()  # her fan of floating saucers
	fan.position = Vector3(0, 3.2, -0.6)
	boss.body.add_child(fan)
	var k := MeshKit.new()
	for i in 9:
		var a := -1.4 + i * 0.35
		var p := Vector3(sin(a) * 1.7, cos(a) * 1.3 - 0.3, -absf(sin(a)) * 0.2)
		k.tube(0.32, 0.24, 0.05, p, Color("c4c8dc"), Vector3(90, 0, 0))
		k.torus(0.22, 0.28, p + Vector3(0, 0, 0.03), Color("4a62a8"), Vector3(90, 0, 0))
	k.build(MeshKit.toon(), fan)
	var bob := fan.create_tween().set_loops()
	bob.tween_property(fan, "position:y", 3.4, 1.4).set_trans(Tween.TRANS_SINE)
	bob.tween_property(fan, "position:y", 3.2, 1.4).set_trans(Tween.TRANS_SINE)
	minions.clear()
	for i in 3:
		var e: Enemy = town.make_chipped(town.ARENA + Vector3(-2 + i * 2, 0, -5))
		e.set_meta("reserve", true)
		_park(e)
		rested[e] = 99.0
		minions.append(e)
	var dome := SphereMesh.new()
	dome.radius = 2.1
	dome.height = 4.2
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(VisualSpec.color("shaders.porcelain_shield", Color(0.72, 0.82, 1.0)), 0.3)
	mat.rim_enabled = true
	shield_dome = MeshInstance3D.new()
	shield_dome.mesh = dome
	shield_dome.material_override = mat
	shield_dome.hide()
	town.add_child(shield_dome)


func _clear_saucers() -> void:
	for s in saucers:
		if is_instance_valid(s):
			s.queue_free()
	saucers.clear()


## For the respawn: she goes back to waiting.
func clear() -> void:
	_clear_saucers()
	for e in minions:
		e.queue_free()
	minions.clear()
	if boss:
		boss.queue_free()
		boss = null
	shield_dome.queue_free()
	town.brothers.erase("Porcelain Queen")
