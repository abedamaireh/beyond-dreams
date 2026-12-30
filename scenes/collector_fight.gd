class_name CollectorFight
extends Node
## The Act 6 boss, run for scenes/spire.gd. run() returns true when the Collector is worn down.
##   Phase 1: he swings the jar, fires a beam from it, then steps somewhere else.
##   Phase 2 (two thirds): the room drains and the beam goes for the little flower. Stand in the line to take it.
##   Phase 3 (one third): coat off, no beam, no tricks. Just a thin man with a jar.
## Losing (both down, or the flower out) is the scene's respawn. A fallen brother gets up after a few seconds.

const GET_UP := 5.0
const BEAM_EVERY := 4.5
const AIM := 1.2     # seconds from the line appearing to the beam
const LOCK := 0.75   # the aim stops following here: move out of it (or into it) after this
const WIDTH := 0.9
const DAMAGE := 14.0
const FLOWER_HITS := 3

var town: Node         # the Spire scene
var boss: Enemy
var phase := 1
var down := {}         # brother -> seconds knocked out
var beam_wait := BEAM_EVERY
var aiming := -1.0     # seconds into the current beam, or -1
var aim_at := Vector3.ZERO
var line: MeshInstance3D
var flower: Node3D
var flower_light: OmniLight3D
var flower_hp := FLOWER_HITS


func run() -> bool:
	var a: Brother = town.amoras_body
	var m: Brother = town.momoras_body
	_build()
	if GameState.retries == 0:
		town.cutscene(true)
		await town.boss_card(boss)
	town.cutscene(false)
	AudioManager.play_music("boss_theme")
	GameState.set_objective("Stop the Collector.")
	var fight := Combat.new([a, m], [boss])
	town.fight = fight
	town.add_child(fight)
	var result := [null]
	fight.ended.connect(func(won): result[0] = won)
	while result[0] == null:
		await get_tree().physics_frame
		if result[0] != null or fight.paused():
			continue
		if phase == 3 and boss.hp <= boss.hp_floor + 0.1:
			fight.finish(true)
			continue
		var delta := get_physics_process_delta_time()
		_pick_up(delta)
		_phases()
		_beam(delta)
		if phase == 2 and flower_hp <= 0:
			fight.finish(false)
			continue
		fight.hint = _hint()

	town.fight = null
	_end_beam()
	if result[0]:
		AudioManager.play_music("beyond_dreams_theme", 3.0)
		await get_tree().create_timer(1.2, false).timeout
	return result[0]


func _phases() -> void:
	if phase >= 3 or boss.hp > boss.hp_floor + 0.1:
		return
	phase += 1
	_end_beam()
	beam_wait = 2.5
	town.amoras_body.surge_wait = 0.0
	town.momoras_body.surge_wait = 0.0
	Fx.ring(town, boss.global_position, Color("ffc04a"), 8.0, 0.8)
	if phase == 2:
		boss.hp_floor = boss.max_hp * 0.33
		town.drain_room(true)
		flower.show()
		flower_hp = FLOWER_HITS + mini(GameState.retries, 2)
		_flower_glow()
	else:
		boss.hp_floor = 1.0
		boss.speed = 1.6
		town.drain_room(false)
		town.coat_off(boss.visual)
		DialogueManager.start("ACT6_TIRED")


func _beam(delta: float) -> void:
	if phase == 3:
		return
	if aiming < 0.0:
		beam_wait -= delta
		if beam_wait > 0.0 or boss.state not in [Enemy.S.IDLE, Enemy.S.APPROACH]:
			return
		aiming = 0.0
		boss.go(Enemy.S.RECOVER, AIM + 0.3)  # he stands still to pour it out
		line.show()
		Fx.sfx("tell", -8.0, 0.55)
	if boss.state in [Enemy.S.OPEN, Enemy.S.DOWN]:  # stunned out of it
		_end_beam()
		return
	aiming += delta
	if aiming < LOCK:
		aim_at = flower.global_position if phase == 2 else town.player.global_position
	var from := boss.global_position
	var to := Vector3(aim_at.x, 0, aim_at.z)
	if phase == 1:  # on past whoever it was aimed at
		to = from + (to - from).normalized() * 16.0
	boss.body.rotation.y = atan2(to.x - from.x, to.z - from.z)
	_draw_line(from, to, 0.08 if aiming < LOCK else 0.3)
	if aiming >= AIM:
		_fire(from, to)


func _fire(from: Vector3, to: Vector3) -> void:
	var dir := (to - from).normalized()
	var length := from.distance_to(to)
	var caught: Array = []
	for b in [town.amoras_body, town.momoras_body]:
		var along: float = (b.global_position - from).dot(dir)
		if not b.is_out() and along > 0.0 and along < length + 0.5 \
				and b.global_position.distance_to(from + dir * along) < WIDTH:
			caught.append([along, b])
	caught.sort_custom(func(x, y): return x[0] < y[0])
	var stopped := false
	for c in caught:  # nearest first; a dodge lets it carry on
		if c[1].take_hit(boss, {"dmg": DAMAGE, "knock": 3.0}) != "dodged":
			stopped = true
			length = c[0]
			break
	Fx.pierce(town, from + Vector3(0, 1.3, 0), dir, length, Color("ffc04a"), 0.3)
	Fx.sfx("whoosh", -2.0, 0.5)
	if phase == 2 and not stopped:
		flower_hp -= 1
		_flower_glow()
		Fx.burst(town, flower.global_position + Vector3(0, 0.6, 0), Color("b8c4ff"), 2.0)
	_end_beam()
	beam_wait = BEAM_EVERY
	if phase == 1 and boss.state != Enemy.S.OPEN:
		_step_away()


## Polite about it: he is simply somewhere else.
func _step_away() -> void:
	var at := Vector3.ZERO
	for i in 12:
		var a := randf() * TAU
		at = town.ROOM + Vector3(sin(a), 0, cos(a)) * randf_range(3.0, 8.0)
		if at.distance_to(town.player.global_position) > 4.0:
			break
	for p in [boss.global_position, at]:
		Fx.burst(town, p + Vector3(0, 1.4, 0), Color("ffd27a"), 2.0)
	boss.global_position = at
	Fx.sfx("whoosh", -6.0, 0.8)


func _draw_line(from: Vector3, to: Vector3, width: float) -> void:
	var mid := (from + to) / 2.0 + Vector3(0, 0.06, 0)
	var length := maxf(from.distance_to(to), 0.1)
	(line.mesh as BoxMesh).size = Vector3(width, 0.04, length)
	line.global_position = mid
	line.rotation.y = atan2(to.x - from.x, to.z - from.z)


func _end_beam() -> void:
	aiming = -1.0
	line.hide()


func _flower_glow() -> void:
	flower_light.light_energy = 0.5 * flower_hp
	flower.scale = Vector3.ONE * (0.55 + 0.15 * flower_hp)


func _pick_up(delta: float) -> void:
	for b in [town.amoras_body, town.momoras_body]:
		down[b] = down.get(b, 0.0) + delta if b.is_out() else 0.0
		if down[b] >= GET_UP:
			down[b] = 0.0
			b.revive()
			b.hp = b.max_hp * 0.5


func _hint() -> String:
	if phase == 2:
		return "Stand between him and the flower" if aiming >= 0.0 else Lang.t("Protect the flower (%d)") % flower_hp
	var you: Brother = town.player
	if boss.state != Enemy.S.OPEN and boss.stun_rest <= 0.0 and you.who == "Momoras" and you.surge_wait <= 0.0:
		return "[U]  Thunderclap stuns him"
	return ""


func _build() -> void:
	phase = 1
	down.clear()
	beam_wait = BEAM_EVERY
	aiming = -1.0
	boss = Enemy.new()
	boss.kind = "The Collector"
	boss.position = town.ROOM + Vector3(0, 0, -5)
	boss.body = town.character("The Collector", Vector3.ZERO, 0, boss)
	town.add_child(boss)
	boss.hp_floor = boss.max_hp * 0.66

	line = MeshInstance3D.new()
	line.mesh = BoxMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ff8a2a")
	line.material_override = mat
	line.hide()
	town.add_child(line)

	flower = Node3D.new()
	flower.position = town.ROOM + Vector3(0, 0, 1)
	var k := MeshKit.new()
	k.limb(Vector3.ZERO, Vector3(0.04, 0.6, 0), 0.04, 0.03, Color("6f8a4a"))
	for i in 7:
		var a := TAU * i / 7.0
		k.ball(Vector3(0.14, 0.05, 0.09), Vector3(0.04 + sin(a) * 0.15, 0.62, cos(a) * 0.15), Color("ffd84d"), Vector3(0, rad_to_deg(a), 0), 0.6)
	k.ball(Vector3.ONE * 0.09, Vector3(0.04, 0.66, 0), Color("fff2b0"), Vector3.ZERO, 1.0)
	k.build(MeshKit.toon(), flower)
	town.add_child(flower)
	flower_light = town.omni(Vector3.ZERO, Color("ffd98a"), 1.5, 6.0)
	flower_light.reparent(flower, false)
	flower_light.position.y = 0.9
	flower.hide()


## For the respawn.
func clear() -> void:
	for node in [boss, line, flower]:
		node.queue_free()
	boss = null
	town.drain_room(false)
	town.brothers.erase("The Collector")
