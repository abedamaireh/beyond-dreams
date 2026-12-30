class_name Enemy
extends CharacterBody3D
## Someone the brothers fight (M4). Kinds:
##   Tallow: broom, red + yellow telegraphs, sometimes blocks (the heavy breaks her guard).
##   Pallid: grey dream-person. Red bite, and a blue leap that latches onto a brother's back.
##   Greywether: a Pallid captain with a long sword. Only awakened moves hurt him; the rest is "Too weak".
##   Drowseman (Act 2 boss): guarded until Hearth Surge breaks it; Thunderclap stuns him. No stagger, no knockdown.
##   Dummy: straw practice target for the mastery beat, never attacks.
##   Chipped (Act 3): little broken-porcelain people, red bite and a blue leap that latches.
##   Porcelain Queen (Act 3 boss): open to every hit until she raises her shield; only Hearth Surge breaks it.
##   Hollow Keeper (Act 4 boss): no stagger; Thunderclap stuns it. Mirror: its reflections, which never attack
##   (scenes/keeper_fight.gd moves them and copies its windups).
##   The Collector (Act 6 boss): like the Keeper; its beam and flower are in scenes/collector_fight.gd.
## Every attack shows a telegraph over the head first:
##   red !    attack   -> block, parry or dodge
##   yellow ? feint    -> don't block early: if you're blocking when she fakes, the real hit breaks your guard
##   blue !!  grab     -> dodge it, or hit it during the windup to interrupt
## Red and yellow windups keep coming when hit; blue ones are interrupted by any hit.
## Set `kind` and `body` (visual with a "Body" child) before adding it. Fights only while `combat` is set.

enum S { IDLE, APPROACH, WINDUP, STRIKE, RECOVER, STAGGER, OPEN, DOWN, LEAP, LATCHED, OUT }

const KINDS := {
	"Tallow": {"hp": 90.0, "speed": 3.4, "guard": 0.3, "height": 1.3, "armor": 20.0, "pay": 15, "attacks": [
		{"color": "red", "dmg": 10.0, "reach": 2.3, "windup": 0.8},
		{"color": "yellow", "dmg": 12.0, "reach": 2.3, "windup": 0.55, "real": 1.2}]},
	"Pallid": {"hp": 32.0, "speed": 3.0, "guard": 0.0, "height": 1.45, "armor": 8.0, "pay": 5, "attacks": [
		{"color": "red", "dmg": 8.0, "reach": 1.7, "windup": 0.7},
		{"color": "blue", "dmg": 0.0, "reach": 5.0, "windup": 0.85, "latch": true}]},
	"Greywether": {"hp": 1000.0, "speed": 2.6, "guard": 0.0, "height": 3.0, "unbeatable": true, "pay": 25, "attacks": [
		{"color": "red", "dmg": 16.0, "reach": 3.4, "windup": 0.95},
		{"color": "yellow", "dmg": 18.0, "reach": 3.4, "windup": 0.6, "real": 1.3}]},
	"Drowseman": {"hp": 420.0, "speed": 2.2, "guard": 0.0, "height": 3.4, "boss": true, "pay": 40, "phases": [0.5], "attacks": [
		{"color": "red", "dmg": 17.0, "reach": 3.5, "windup": 1.0},
		{"color": "yellow", "dmg": 15.0, "reach": 3.5, "windup": 0.6, "real": 1.35}]},
	"Dummy": {"hp": 500.0, "speed": 0.0, "guard": 0.0, "height": 1.9, "attacks": []},
	"Chipped": {"hp": 24.0, "speed": 3.6, "guard": 0.0, "height": 1.0, "armor": 6.0, "pay": 4, "attacks": [
		{"color": "red", "dmg": 6.0, "reach": 1.5, "windup": 0.65},
		{"color": "blue", "dmg": 0.0, "reach": 4.5, "windup": 0.85, "latch": true}]},
	"Porcelain Queen": {"hp": 480.0, "speed": 1.9, "height": 4.8, "guard": 0.0, "boss": true, "pay": 50, "phases": [0.66, 0.33], "attacks": [
		{"color": "red", "dmg": 15.0, "reach": 3.6, "windup": 1.0},
		{"color": "yellow", "dmg": 14.0, "reach": 3.6, "windup": 0.6, "real": 1.35}]},
	"Hollow Keeper": {"hp": 520.0, "speed": 2.0, "guard": 0.0, "height": 3.6, "boss": true, "armor": 40.0, "pay": 50, "phases": [0.66, 0.33], "attacks": [
		{"color": "red", "dmg": 15.0, "reach": 3.6, "windup": 1.0},
		{"color": "yellow", "dmg": 14.0, "reach": 3.6, "windup": 0.6, "real": 1.35}]},
	"The Collector": {"hp": 560.0, "speed": 2.6, "guard": 0.0, "height": 2.4, "boss": true, "armor": 50.0, "pay": 60, "phases": [0.66, 0.33], "attacks": [
		{"color": "red", "dmg": 14.0, "reach": 2.6, "windup": 0.9},
		{"color": "yellow", "dmg": 13.0, "reach": 2.6, "windup": 0.55, "real": 1.25}]},
	"Mirror": {"hp": 20.0, "speed": 2.0, "guard": 0.0, "height": 3.6, "attacks": []},
}
const ARMOR_SHARE := 0.5     # of each hit the armour takes while there is any
## What a blow of theirs sounds like (the rest: "whoosh").
const STRIKES := {"Drowseman": "scythe", "Hollow Keeper": "clang", "Porcelain Queen": "shield_break", "The Collector": "static"}
const GUARDED := 0.25       # share of damage that gets through the boss's guard
const BROKEN_SECONDS := 6.0  # how long Hearth Surge keeps the guard down
const STUN_SECONDS := 3.0
const STUN_REST := 8.0       # Thunderclap can't stun him again this soon
const ICONS := {"red": ["!", Color("ff4d4d")], "yellow": ["?", Color("ffd23f")], "blue": ["!!", Color("4da3ff")]}


## The mark over an enemy's head, in the spec's telegraph colour. The HUD legend uses the same.
static func telegraph(kind: String) -> Array:
	return [ICONS[kind][0], VisualSpec.color("combat.telegraph_" + kind,
		VisualSpec.color("ui.danger", ICONS[kind][1]) if kind == "red" else ICONS[kind][1])]

static var _windups := 0  # every windup gets an id so the AI brother reacts to each one once

var kind := "Pallid"
var body: Node3D
var visual: CharacterRig
var combat: Node:
	set(value):
		combat = value
		if visual:
			visual.stance = "fight" if value else "idle"
			visual.look_toward(null)
var max_hp := 30.0
var hp := 30.0
var max_armor := 0.0   # their shield: soaks part of each hit until it is gone
var armor := 0.0
var paid := false      # their sparks have been handed over
var speed := 3.0
var guard_chance := 0.0  # Tallow blocks some hits (heavies break it)
var state := S.IDLE
var state_time := 0.0
var wait := 0.0
var cooldown := 1.0
var attack: Dictionary = {}
var windup_id := -1
var feinted := false
var feint_caught := false   # target was blocking when we faked: the real hit breaks guard
var target: Node3D
var latched_to: Node3D
var push := Vector3.ZERO
var broken := 0.0      # boss: seconds of guard-broken left
var stun_rest := 0.0   # boss: seconds until it can be stunned again
var struck := {}       # brother name -> true once his awakened move has hit us
var shield := false    # Porcelain Queen: only Hearth Surge gets through, and nothing else opens her
var hp_floor := 0.0    # a boss phase can't be skipped: damage stops here until the fight script lowers it
var finish_by := ""    # this brother's hit on her while Thunderclap-stunned ends it
var shape: CollisionShape3D
var icon: Label3D
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	var k: Dictionary = KINDS[kind]
	collision_layer = 2      # characters (see player.gd)
	collision_mask = 1 | 2 | 4
	max_hp = k["hp"]
	hp = max_hp
	max_armor = k.get("armor", 0.0)
	armor = max_armor
	speed = k["speed"]
	guard_chance = k["guard"]
	shape = CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	shape.shape = capsule
	shape.position.y = 1.0
	add_child(shape)
	if body.get_parent() == null:
		add_child(body)
	visual = body.get_node("Body")
	icon = Label3D.new()
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.no_depth_test = true
	icon.font_size = 72
	icon.outline_size = 14
	icon.pixel_size = 0.01
	icon.position.y = float(k["height"]) + 0.6
	icon.hide()
	add_child(icon)


func _physics_process(delta: float) -> void:
	if state == S.LATCHED:
		_stick()
		return
	if combat == null or combat.paused() or state == S.OUT or state == S.LEAP:
		return
	state_time += delta
	cooldown -= delta
	broken -= delta
	stun_rest -= delta
	var move := Vector3.ZERO
	match state:
		S.IDLE, S.APPROACH:
			move = _approach()
		S.WINDUP:
			move = _windup_tick()
		S.RECOVER, S.STAGGER, S.OPEN, S.DOWN:
			if state_time >= wait:
				go(S.APPROACH)
	if state == S.WINDUP:
		icon.scale = Vector3.ONE * (1.0 + 0.2 * sin(state_time * 20.0))
	if not is_on_floor():
		velocity.y -= gravity * delta
	velocity.x = move.x * speed + push.x
	velocity.z = move.z * speed + push.z
	push = push.move_toward(Vector3.ZERO, 30.0 * delta)
	if move.length() > 0.1:
		body.rotation.y = lerp_angle(body.rotation.y, atan2(move.x, move.z), 0.2)
	move_and_slide()


func _approach() -> Vector3:
	target = _pick_target()
	if target == null:
		return Vector3.ZERO
	var d := _flat(target)
	if cooldown <= 0.0 and combat.may_attack(self):
		var picked := _pick_attack(d)
		if d <= float(picked["reach"]):
			_start_windup(picked)
			return Vector3.ZERO
	var to := _dir_to(target)
	if d > 1.6:
		return to
	return Vector3(-to.z, 0, to.x) * 0.35  # too close: circle a little


func _pick_attack(d: float) -> Dictionary:
	var list: Array = KINDS[kind]["attacks"]
	for a in list:  # a Pallid leaps when it has room and nobody is latched yet
		if a.get("latch", false) and d > 2.4 and not combat.anyone_latched() and randf() < 0.6:
			return a
	var normal := list.filter(func(a): return not a.get("latch", false))
	return normal[randi() % normal.size()]


func _start_windup(a: Dictionary) -> void:
	attack = a
	feinted = false
	feint_caught = false
	_windups += 1
	windup_id = _windups
	go(S.WINDUP)
	var look: Array = telegraph(a["color"])
	icon.text = look[0]
	icon.modulate = look[1]
	icon.show()
	visual.pose("crouch" if a.get("latch", false) else _swing() + "_w", 4.0 / float(a["windup"]))  # rear back
	Fx.sfx("tell", -10.0, {"red": 1.0, "yellow": 1.3, "blue": 0.75}[a["color"]])


func _windup_tick() -> Vector3:
	if target == null or target.is_out():
		go(S.APPROACH)
		return Vector3.ZERO
	_face(target.global_position)
	if attack["color"] == "yellow":
		if not feinted and state_time >= float(attack["windup"]):
			feinted = true  # the fake: a twitch forward, no damage
			feint_caught = target.state == Brother.S.GUARD
			push = _dir_to(target) * 3.0
			visual.play([["feint", 0.12, 40.0], [_swing() + "_w", 9.0, 16.0]])
		if state_time >= float(attack["real"]):
			_strike()
	elif state_time >= float(attack["windup"]):
		if attack.get("latch", false):
			leap_at(target)
		else:
			_strike()
	var d := _flat(target)
	return _dir_to(target) * 0.3 if d > float(attack["reach"]) * 0.8 else Vector3.ZERO


func _strike() -> void:
	icon.hide()
	push = _dir_to(target) * 4.0
	visual.play([[_swing(), 0.35, 45.0]])
	Fx.sfx(STRIKES.get(kind, "whoosh"), -5.0, 0.7 if kind == "Greywether" else 0.95)
	if visual.trail:
		visual.trail.active = true
		create_tween().tween_callback(func(): visual.trail.active = false).set_delay(0.2)
	if kind == "Greywether":  # that sword is heavy
		var ahead := global_position + _dir_to(target) * 2.2
		Fx.ring(get_parent(), ahead, Color("aab2c2"), 2.2, 0.45)
		Fx.dust(get_parent(), ahead, 4.0, Color(0.6, 0.62, 0.68, 0.5))
	if not target.is_out() and _flat(target) <= float(attack["reach"]) + 0.5:
		target.take_hit(self, {"dmg": attack["dmg"], "knock": 4.0, "break_guard": feint_caught})
	if state == S.OPEN:
		return  # parried: stay open
	cooldown = randf_range(1.0, 2.0)
	go(S.RECOVER, 0.6)


## Blue: jump onto the target's back. Also used by the scripted CS-S11 latch.
func leap_at(t: Node3D) -> void:
	target = t
	icon.hide()
	go(S.LEAP)
	visual.pose("leap", 26.0)
	Fx.dust(get_parent(), global_position, 2.0)
	Fx.sfx("whoosh", -3.0, 0.8)
	shape.disabled = true
	var from := global_position
	var tw := create_tween()
	tw.tween_method(func(k: float): global_position = from.lerp(t.global_position, k) + Vector3.UP * sin(k * PI) * 1.6,
		0.0, 1.0, 0.4)
	tw.tween_callback(_land)


func _land() -> void:
	shape.disabled = false
	global_position.y = 0.0
	if target and not target.is_out() and _flat(target) < 1.5 and target.latch_on(self):
		latched_to = target
		shape.disabled = true
		go(S.LATCHED)
		visual.pose("cling", 20.0)
	else:
		Fx.dust(get_parent(), global_position, 2.5)
		cooldown = 1.5
		go(S.RECOVER, 1.0)  # whiffed: open for a moment


func _stick() -> void:
	if latched_to == null or not is_instance_valid(latched_to):
		thrown_off(null, 0.0)
		return
	var b: Node3D = latched_to.body
	global_position = latched_to.global_position - Vector3(sin(b.rotation.y), 0, cos(b.rotation.y)) * 0.35 + Vector3.UP * 0.9
	body.rotation.y = b.rotation.y


func is_latched_to(b: Node3D) -> bool:
	return state == S.LATCHED and latched_to == b


## Off the brother's back: thrown by Amoras (by = Amoras), shaken off (by = the brother), or the brother fell.
func thrown_off(by: Node3D, dmg: float) -> void:
	var b := latched_to
	latched_to = null
	shape.disabled = false
	if b:
		var from: Vector3 = by.global_position if by else b.global_position
		var away := global_position - from
		away.y = 0.0
		away = away.normalized() if away.length() > 0.01 else Vector3.BACK
		global_position = Vector3(b.global_position.x, 0, b.global_position.z) + away * 1.3
		push = away * 9.0
		b.release()
	go(S.DOWN, 1.3)
	if dmg > 0.0:
		_hurt(dmg)


## Brother hits us. hit: dmg, knock, knockdown, break_guard.
func take_hit(attacker: Node3D, hit: Dictionary) -> String:
	if state in [S.OUT, S.LATCHED, S.LEAP]:
		return "miss"
	if KINDS[kind].get("unbeatable", false) and not hit.get("awakened", false):
		hp = maxf(hp - float(hit["dmg"]) * 0.02, 1.0)
		combat.spark(global_position + Vector3(0, 1.2, 0), Color("8f8f96"), 0.5)
		combat.too_weak(global_position + Vector3(0, 2.2, 0))
		Fx.sfx("block", -6.0, 0.6)
		return "weak"
	if hit.get("awakened", false):
		struck[attacker.get("who")] = true
	var away := _flat_dir(attacker.global_position, global_position)
	if KINDS[kind].get("boss", false):
		return _boss_hit(attacker, hit, away)
	if guard_chance > 0.0 and state in [S.IDLE, S.APPROACH, S.RECOVER] and randf() < guard_chance:
		_face(attacker.global_position)
		if not hit.get("break_guard", false):
			push = away * 2.0
			combat.spark(global_position + Vector3(0, 1, 0), Color("bfe0ff"))
			visual.play([["broom_block", 0.25, 36.0]])
			Fx.sfx("block")
			return "blocked"
		go(S.STAGGER, 0.8)  # guard broken
	var dmg: float = float(hit["dmg"]) * (1.5 if state == S.OPEN else 1.0)
	push = away * float(hit.get("knock", 3.0))
	_hurt(dmg, _hit_sound(attacker))
	if state == S.OUT:
		return "out"
	if hit.get("knockdown", false):
		go(S.DOWN, 1.1)
	elif state == S.WINDUP and attack.get("color") == "blue":
		cooldown = 1.0
		go(S.STAGGER, 0.5)  # interrupted
	elif state not in [S.WINDUP, S.OPEN, S.DOWN, S.STAGGER]:
		go(S.STAGGER, 0.3)
	return "hit"


func _boss_hit(attacker: Node3D, hit: Dictionary, away: Vector3) -> String:
	if kind == "Porcelain Queen":
		return _queen_hit(attacker, hit, away)
	if kind in ["Hollow Keeper", "The Collector"]:
		return _keeper_hit(attacker, hit, away)
	if hit.get("awakened", false):
		if attacker.get("who") == "Amoras":
			broken = BROKEN_SECONDS
			combat.too_weak(global_position + Vector3(0, 2.6, 0), "Guard broken!")
		elif stun_rest <= 0.0:
			stun_rest = STUN_REST
			open(STUN_SECONDS)
			combat.too_weak(global_position + Vector3(0, 2.6, 0), "Stunned!")
	var dmg := float(hit["dmg"])
	if state == S.OPEN:
		dmg *= 1.5
	elif broken <= 0.0:
		dmg *= GUARDED
		combat.too_weak(global_position + Vector3(0, 2.2, 0), "Guarded")
		Fx.sfx("block", -6.0, 0.7)
	push = away * 1.0
	_hurt(dmg, _hit_sound(attacker))
	return "out" if state == S.OUT else "hit"


## Shield up: it soaks everything but Hearth Surge. Shield down: full damage, and Thunderclap stuns her.
func _queen_hit(attacker: Node3D, hit: Dictionary, away: Vector3) -> String:
	if shield:
		if not (hit.get("awakened", false) and attacker.get("who") == "Amoras"):
			combat.too_weak(global_position + Vector3(0, 2.4, 0), "Shielded")
			combat.spark(global_position + Vector3(0, 1.4, 0), Color("cfdcff"), 0.6)
			Fx.sfx("block", -5.0, 1.3)
			return "weak"
		shield = false
		open(STUN_SECONDS + 1.0)
		combat.too_weak(global_position + Vector3(0, 2.8, 0), "Shield broken!")
	elif hit.get("awakened", false) and attacker.get("who") == "Momoras" and stun_rest <= 0.0:
		stun_rest = STUN_REST
		open(STUN_SECONDS)
		combat.too_weak(global_position + Vector3(0, 2.8, 0), "Stunned!")
	push = away * 1.0
	var dmg := float(hit["dmg"]) * (1.5 if state == S.OPEN else 1.0)
	if attacker.get("who") == finish_by and attacker.get("controlled") and state == S.OPEN and stun_rest > 0.0:
		hp_floor = 0.0
		dmg = hp
		Fx.hitstop(0.14)
	_hurt(dmg, _hit_sound(attacker))
	return "out" if state == S.OUT else "hit"


## No guard: the trouble is finding the real one. Thunderclap stuns it.
func _keeper_hit(attacker: Node3D, hit: Dictionary, away: Vector3) -> String:
	if hit.get("awakened", false) and attacker.get("who") == "Momoras" and stun_rest <= 0.0:
		stun_rest = STUN_REST
		open(STUN_SECONDS)
		combat.too_weak(global_position + Vector3(0, 2.8, 0), "Stunned!")
	push = away * 1.0
	_hurt(float(hit["dmg"]) * (1.5 if state == S.OPEN else 1.0), _hit_sound(attacker))
	return "out" if state == S.OUT else "hit"


## Parried: stunned and takes extra damage for a moment.
func open(seconds: float) -> void:
	if shield:
		return  # a parry can't get through it
	cooldown = seconds + 0.5
	go(S.OPEN, seconds)


## Steel only when steel landed: fists, elbows and kicks keep the plain thud.
func _hit_sound(attacker: Node3D) -> String:
	if attacker.get("who") == "Momoras":
		return "spear_hit"
	var move = attacker.get("move")
	return "sword_hit" if move is Dictionary and move.get("blade", false) else "hit"


func _hurt(dmg: float, sound := "hit") -> void:
	var soaked := minf(armor, dmg * ARMOR_SHARE)
	if soaked > 0.0:
		armor -= soaked
		dmg -= soaked
		if armor <= 0.0:
			Fx.sfx("shield_break", -7.0, 1.2)
			Fx.burst(get_parent(), global_position + Vector3(0, 1.0, 0), Color("6fc8ff"), 1.5)
	hp = maxf(hp - dmg, hp_floor)
	if combat:
		combat.spark(global_position + Vector3(0, 1, 0), VisualSpec.color("combat.hit_spark", Color("fff1c4")))
	visual.flash()
	Fx.sfx(sound, 0.0, randf_range(0.9, 1.15))
	var t := create_tween()
	t.tween_property(visual, "scale", Vector3(1.15, 0.85, 1.15), 0.06)
	t.tween_property(visual, "scale", Vector3.ONE, 0.12)
	if hp <= 0.0:
		go(S.OUT)
		Fx.sfx("down", -7.0, 1.25)
		pay_out()
		shape.disabled = true
		if kind in ["Pallid", "Drowseman", "Chipped"]:  # they don't die so much as finally rest: sink and fade
			Fx.burst(get_parent(), global_position + Vector3(0, 0.8, 0), Color("c9d0dc"), 2.5)
			var f := create_tween()
			f.tween_property(body, "position:y", -1.6, 1.4).set_delay(0.4)
			f.tween_callback(body.hide)


## The light it was holding on to goes to the brothers, once. A summon has none of its own.
func pay_out() -> void:
	var pay: int = KINDS[kind].get("pay", 0)
	if paid or pay == 0 or has_meta("reserve"):
		return
	paid = true
	get_node("/root/GameState").coins += pay
	var at := global_position + Vector3(0, 1.2, 0)
	Fx.burst(get_parent(), at, Color("ffd166"), 2.5)
	Fx.sfx("coin", -5.0)
	Combat.float_text(get_parent(), at, Lang.t("+%d sparks") % pay, Color("ffd166"))


func has_guard() -> bool:
	return max_armor > 0.0 or kind in ["Porcelain Queen", "Drowseman"]


## How much of its shield or guard is up (0 to 1), and what to say about it.
func guard_state() -> Array:
	if kind == "Porcelain Queen":
		return [1.0, "SHIELDED: only Hearth Surge breaks it"] if shield else [0.0, ""]
	if kind == "Drowseman":
		return [1.0, "GUARDED: Hearth Surge breaks it"] if broken <= 0.0 else [1.0 - broken / BROKEN_SECONDS, "Guard broken!"]
	return [armor / max_armor if max_armor > 0.0 else 0.0, ""]


## Back to standing and full health, out of the fight (Tallow after the spar).
func reset() -> void:
	hp = max_hp
	armor = max_armor
	push = Vector3.ZERO
	shape.disabled = false
	body.position = Vector3.ZERO
	body.show()
	go(S.IDLE)


func is_out() -> bool:
	return state == S.OUT


## Can a brother hit or target us right now?
func is_target() -> bool:
	return state not in [S.OUT, S.LATCHED, S.LEAP]


func is_winding_up_at(b: Node3D) -> bool:
	return state == S.WINDUP and target == b


func time_to_hit() -> float:
	return float(attack.get("real", attack["windup"])) - state_time


func go(s: S, seconds := 0.0) -> void:
	state = s
	state_time = 0.0
	wait = seconds
	if s != S.WINDUP:
		icon.hide()
	var lie := -80.0 if s == S.DOWN else (-20.0 if s == S.OPEN else (-35.0 if s == S.OUT and kind == "Tallow" else 0.0))
	if s != S.WINDUP and s != S.STRIKE:
		create_tween().tween_property(visual, "rotation_degrees:x", lie, 0.15)
	match s:
		S.DOWN, S.OUT:
			visual.pose("down", 16.0)
			Fx.dust(get_parent(), global_position, 2.0)
		S.OPEN: visual.pose("open", 18.0)
		S.STAGGER: visual.play([["hurt", seconds * 0.8, 30.0]])
		S.IDLE, S.APPROACH: visual.relax()


## Which swing this kind uses (a pose in character_poses.gd; "_w" is its windup).
func _swing() -> String:
	return "claw" if kind in ["Pallid", "Chipped"] else "broom"


func _pick_target() -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for b in combat.brothers:
		if b.is_out():
			continue
		var d := _flat(b)
		if b.state == Brother.S.LATCHED:
			d += 6.0  # leave the latched one to whoever is on him
		if d < best_d:
			best_d = d
			best = b
	return best


func _face(pos: Vector3) -> void:
	var d := pos - global_position
	if Vector2(d.x, d.z).length() > 0.01:
		body.rotation.y = atan2(d.x, d.z)


func _flat(n: Node3D) -> float:
	return Vector2(n.global_position.x - global_position.x, n.global_position.z - global_position.z).length()


func _dir_to(n: Node3D) -> Vector3:
	return _flat_dir(global_position, n.global_position)


func _flat_dir(from: Vector3, to: Vector3) -> Vector3:
	var d := to - from
	d.y = 0.0
	return d.normalized() if d.length() > 0.01 else Vector3.FORWARD
