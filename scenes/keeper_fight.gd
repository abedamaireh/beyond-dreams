class_name KeeperFight
extends Node
## The Act 4 boss, run for scenes/bell.gd. run() returns true if the brothers held it long enough to shut it in.
##   Phase 1: the Hollow Keeper alone.
##   Phase 2 (two thirds): two reflections copy its windups and it trades places with them after each swing.
##   Phase 3 (one third): three reflections.
## The tell works on mute, by shape and colour: the real one's mark is upright in an amber diamond and its clapper is
## lit; a reflection's is upside down, cyan, inside a double-ringed inverted triangle. Only the real one makes a sound.
## A fallen brother gets up again after a few seconds.

const GET_UP := 5.0
const REMAKE := 6.0  # seconds until a shattered reflection is back
const UPSIDE_DOWN := {"red": "¡", "yellow": "¿"}
const REAL_FRAME := Color("ffb01f")
const FALSE_FRAME := Color("35e0ff")

var town: Node          # the Bell scene
var boss: Enemy
var mirrors: Array = []
var phase := 1
var down := {}          # brother -> seconds knocked out
var gone := {}          # mirror -> seconds since it shattered
var last_state := -1    # the boss's, to see windups start and end
var last_windup := -1


func run() -> bool:
	var flags := GameState.flags
	var a: Brother = town.amoras_body
	var m: Brother = town.momoras_body
	_build()
	town.cutscene(true)
	town._place(a, town.ARENA + Vector3(-1.4, 0, 6.0), town.ARENA)
	town._place(m, town.ARENA + Vector3(1.4, 0, 6.2), town.ARENA)
	town.auntie.position = town.ARENA + Vector3(-7.0, 0, 7.0)
	town.turn_toward(town.auntie, town.ARENA, 0.3)
	town.shot(town.ARENA + Vector3(4.2, 1.6, 8.5), town.ARENA + Vector3(0, 2.2, -3), 1.2, 8.0)
	Fx.sfx("chime", -2.0, 0.35)
	if not flags.get("keeper_seen", false):
		flags["keeper_seen"] = true
		DialogueManager.start("BEL_KEEPER")
		await DialogueManager.finished
		await town.boss_card(boss)
	else:
		await get_tree().create_timer(1.5, false).timeout
		GameState.set_objective("Stop the Hollow Keeper.")

	AudioManager.play_music("boss_theme")
	var fight := Combat.new([a, m], [boss] + mirrors)
	town.fight = fight
	town.add_child(fight)
	town.cutscene(false)
	town.ring_arena(true, town.ARENA, 11.0, 9.5)
	var result := [null]
	fight.ended.connect(func(won): result[0] = won)
	while result[0] == null:
		await get_tree().physics_frame
		if result[0] != null or fight.paused():
			continue
		if phase == 3 and boss.hp <= boss.hp_floor + 0.1:  # worn down: now it can be shut in
			_retire()
			fight.finish(true)
			continue
		var delta := get_physics_process_delta_time()
		_pick_up(delta)
		_phases()
		_reflect(delta)
		fight.hint = _hint()

	town.fight = null
	town.ring_arena(false, town.ARENA)
	_retire()
	if result[0]:
		AudioManager.area_music()
		await get_tree().create_timer(1.4, false).timeout
	return result[0]


func _phases() -> void:
	if phase < 3 and boss.hp <= boss.hp_floor + 0.1:
		phase += 1
		boss.hp_floor = boss.max_hp * 0.33 if phase == 2 else 1.0
		town.amoras_body.surge_wait = 0.0
		town.momoras_body.surge_wait = 0.0
		for e in mirrors:
			gone[e] = REMAKE  # the new set comes at once
		Fx.ring(town, boss.global_position, Color("aebbcc"), 8.0, 0.8)
		Fx.sfx("drain", -2.0, 1.3)


## Keeps the right number of reflections standing, has them copy the windup, and shuffles the real one among them.
func _reflect(delta: float) -> void:
	var want: int = [0, 2, 3][phase - 1]
	var standing := 0
	for e in mirrors:
		e.cooldown = 999.0  # they never attack
		if e.state == Enemy.S.OUT:
			if e.body.visible:  # just shattered
				Fx.burst(town, e.global_position + Vector3(0, 2.0, 0), Color("cfe2f0"), 3.0)
				Fx.sfx("block", -5.0, 2.0)
				_park(e)
			gone[e] = gone.get(e, 0.0) + delta
		else:
			standing += 1
	for e in mirrors:
		if standing < want and e.state == Enemy.S.OUT and gone[e] >= REMAKE:
			_summon(e)
			standing += 1

	var live: Array = mirrors.filter(func(e): return e.is_target())
	if boss.state == Enemy.S.WINDUP and boss.windup_id != last_windup:
		last_windup = boss.windup_id
		for e in live:
			e.visual.pose("broom_w", 4.0 / float(boss.attack["windup"]))
			e.body.rotation.y = boss.body.rotation.y
	elif boss.state != Enemy.S.WINDUP and last_state == Enemy.S.WINDUP:
		for e in live:
			e.icon.hide()
			e.visual.play([["broom", 0.3, 40.0]])
	elif last_state == Enemy.S.RECOVER and boss.state == Enemy.S.APPROACH and not live.is_empty():
		_trade(live.pick_random())
	if boss.state == Enemy.S.WINDUP:  # every frame: one getting up again mid-windup must not lose its mark
		for e in live:
			if e.state in [Enemy.S.IDLE, Enemy.S.APPROACH]:
				e.icon.text = UPSIDE_DOWN[boss.attack["color"]]
				e.icon.modulate = FALSE_FRAME
				e.icon.show()
	last_state = boss.state


func _trade(e: Enemy) -> void:
	var at := boss.global_position
	boss.global_position = e.global_position
	e.global_position = at
	for p in [boss.global_position, at]:
		Fx.burst(town, p + Vector3(0, 2.0, 0), Color("aebbcc"), 2.0)
	Fx.sfx("whoosh", -6.0, 0.8)


func _summon(e: Enemy) -> void:
	var at := boss.global_position + Vector3(randf_range(-4.5, 4.5), 0, randf_range(-1.5, 3.0))
	at = town.ARENA + (at - town.ARENA).limit_length(8.0)
	at.y = 0.0
	e.reset()
	e.global_position = at
	gone[e] = 0.0
	Fx.burst(town, at + Vector3(0, 2.0, 0), Color("cfe2f0"), 3.0)


func _park(e: Enemy) -> void:
	e.state = Enemy.S.OUT
	e.icon.hide()
	e.shape.disabled = true
	e.body.hide()


func _retire() -> void:
	for e in mirrors:
		if e.state != Enemy.S.OUT:
			Fx.burst(town, e.global_position + Vector3(0, 2.0, 0), Color("cfe2f0"), 2.0)
		_park(e)


func _pick_up(delta: float) -> void:
	for b in [town.amoras_body, town.momoras_body]:
		down[b] = down.get(b, 0.0) + delta if b.is_out() else 0.0
		if down[b] >= GET_UP:
			down[b] = 0.0
			b.revive()
			b.hp = b.max_hp * 0.5


func _hint() -> String:
	if phase > 1 and boss.state == Enemy.S.WINDUP:
		return "The real mark sits in an amber diamond"
	var you: Brother = town.player
	if boss.state != Enemy.S.OPEN and boss.stun_rest <= 0.0 and you.who == "Momoras" and you.surge_wait <= 0.0:
		return "[U]  Thunderclap stuns it"
	return ""


func _build() -> void:
	phase = 1
	down.clear()
	gone.clear()
	last_state = -1
	last_windup = -1
	mirrors.clear()
	for i in 3:  # made first: the last "Hollow Keeper" built is the one that talks
		var e := _make("Mirror", town.ARENA + Vector3(-3 + i * 3, 0, -3))
		e.set_meta("no_bar", true)
		e.visual.get_node("hips/torso/head/Clapper").hide()
		_frame_mark(e, false)
		mirrors.append(e)
		_park(e)
		gone[e] = 0.0
	boss = _make("Hollow Keeper", town.ARENA + Vector3(0, 0, -3))
	boss.hp_floor = boss.max_hp * 0.66
	_frame_mark(boss, true)


func _make(kind: String, at: Vector3) -> Enemy:
	var e := Enemy.new()
	e.kind = kind
	e.position = at
	e.body = town.character("Hollow Keeper", Vector3.ZERO, 0, e)
	town.add_child(e)
	e.body.scale = Vector3.ONE * 1.1
	return e


## A shape behind the mark: child of the icon, so it shows and hides with it.
func _frame_mark(e: Enemy, real: bool) -> void:
	var img := Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var p := Vector2(x - 63.5, y - 63.5) / 64.0
			# distance outward from the centre in the shape's own measure: 1 = its edge
			var d := absf(p.x) + absf(p.y) if real else maxf(-p.y * 2.0, p.y + absf(p.x) * 1.732) / 0.9
			var colour := Color(0, 0, 0, 0)
			if d < 1.0:
				var ring := d > 0.82 if real else (d > 0.86 or (d > 0.6 and d < 0.7))
				colour = (REAL_FRAME if real else FALSE_FRAME) if ring else Color(0.05, 0.04, 0.08, 0.75)
			img.set_pixel(x, y, colour)
	var frame := Sprite3D.new()
	frame.texture = ImageTexture.create_from_image(img)
	frame.pixel_size = 0.011
	frame.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	frame.no_depth_test = true
	# The real mark draws over every reflection's, so bunched-up Keepers can't cover it.
	frame.render_priority = 3 if real else -2
	e.icon.render_priority = 5 if real else 0
	e.icon.outline_render_priority = 4 if real else -1
	e.icon.add_child(frame)


## For the respawn: it goes back to waiting.
func clear() -> void:
	for e in mirrors:
		e.queue_free()
	mirrors.clear()
	if boss:
		boss.queue_free()
		boss = null
	town.brothers.erase("Hollow Keeper")
