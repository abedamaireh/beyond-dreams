class_name Brother
extends "res://player.gd"
## A brother who can fight (M4). Amoras: Muay Thai + dull sword, 120 HP, holds a block.
## Momoras: speed + plain spear, 80 HP, parries (tight timing, opens the enemy).
## The one you control reads the fight keys; the other is AI (follows outside a fight, fights inside one).
## Q / Tab swaps. States are an enum + a timer: each is only a timer and a pose (see CLAUDE.md).

signal swapped(to: Brother)
signal freed_partner  # Amoras threw a latched enemy off Momoras
signal clinched(enemy: Node3D)  # Amoras got hold of an enemy (starts The Pull, CS-S13)

enum S { FREE, ATTACK, GUARD, PARRY, DODGE, STAGGER, LATCHED, KO }

const HP := {"Amoras": 120.0, "Momoras": 80.0}
const MOVES := {
	"Amoras": {
		"light": {"name": "Jab", "pose": "jab", "dmg": 7.0, "reach": 1.9, "arc": 90.0, "windup": 0.1, "recover": 0.2, "lunge": 3.0, "knock": 2.0},
		"light2": {"name": "Cross", "pose": "cross", "blade": true, "dmg": 9.0, "reach": 1.9, "arc": 90.0, "windup": 0.12, "recover": 0.25, "lunge": 4.0, "knock": 3.0},
		"heavy": {"name": "Elbow", "pose": "elbow", "dmg": 15.0, "reach": 1.8, "arc": 80.0, "windup": 0.35, "recover": 0.35, "lunge": 5.0, "knock": 6.0, "break_guard": true},
		"special": {"name": "Round kick", "pose": "kick", "dmg": 11.0, "reach": 2.2, "arc": 240.0, "windup": 0.25, "recover": 0.4, "knock": 5.0, "knockdown": true, "spin": true},
		"grab": {"name": "Clinch", "pose": "grab", "dmg": 12.0, "reach": 1.8, "arc": 100.0, "windup": 0.15, "recover": 0.45, "knock": 9.0, "knockdown": true},
		"surge": {"name": "Hearth Surge", "pose": "surge", "blade": true, "dmg": 30.0, "reach": 5.0, "arc": 360.0, "windup": 0.35, "recover": 0.45, "knock": 8.0, "break_guard": true, "spin": true, "awakened": Color("ff8a2a")},
	},
	"Momoras": {
		"light": {"name": "Spear jab", "pose": "spear", "blade": true, "dmg": 6.0, "reach": 3.0, "arc": 40.0, "windup": 0.1, "recover": 0.22, "lunge": 2.0, "knock": 2.0, "thrust": true},
		"heavy": {"name": "Charged thrust", "pose": "thrust", "blade": true, "dmg": 17.0, "reach": 3.4, "arc": 40.0, "windup": 0.45, "recover": 0.35, "lunge": 9.0, "knock": 8.0, "break_guard": true, "thrust": true},
		"special": {"name": "Spear sweep", "pose": "sweep", "blade": true, "dmg": 9.0, "reach": 2.9, "arc": 220.0, "windup": 0.25, "recover": 0.4, "knock": 5.0, "knockdown": true, "spin": true},
		"surge": {"name": "Thunderclap", "pose": "thrust", "blade": true, "dmg": 35.0, "reach": 6.0, "arc": 70.0, "windup": 0.2, "recover": 0.4, "lunge": 16.0, "knock": 8.0, "break_guard": true, "thrust": true, "awakened": Color("9fd0ff")},
	},
}
const BUFFER := 0.28       # a press this close to the end of the current move still counts
const ALLY_DAMAGE := 0.7   # the AI brother hits softer, so the player's hits matter
const LATCH_DPS := 4.0     # what a latched enemy does per second
const PARRY_WINDOW := 0.25
const DODGE_IFRAMES := 0.3
const SURGE_COOLDOWN := 3.0
const SHIELD := {"Amoras": 40.0, "Momoras": 30.0}
const SHIELD_SHARE := 0.5   # of each hit the shield takes while there is any
const CALM_SECONDS := 4.5   # without hitting or being hit before a brother starts to mend
const MEND_SECONDS := 9.0   # from nothing to full
const SWAP_SAFE := 0.6      # nothing can hit the brother you just swapped to
const SWAP_REST := 2.5      # until a swap protects again: mashing it must not make them untouchable

var who := "Amoras"
var partner: Brother
var combat: Node:          # the running Combat, or null outside a fight
	set(value):
		combat = value
		if visual:
			visual.stance = "fight" if value else "idle"
			visual.relax()
var max_hp := 120.0
var hp := 120.0:
	set(value):
		if value < hp:
			calm = 0.0
		hp = value
var max_shield := 40.0
var shield := 40.0
var calm := 0.0            # seconds since the last blow, given or taken
var mending := false
var safe_for := 0.0        # after a swap
var safe_rest := 0.0
var state := S.FREE
var state_time := 0.0
var stagger_time := 0.0
var move: Dictionary = {}
var move_hit := false
var awakened := false      # unlocks the "surge" move: Hearth Surge / Thunderclap (CS-S13)
var surge_wait := 0.0
var charged := false       # Thundervein: the spear carries static, +25% damage
var drowsy := 0.0          # seconds of sleep gas still on us: half speed
var trail_color := Color("dfe8f2")  # of the weapon's swing; fire or static once awakened
var next_light := "light"
var combo_time := 0.0
var buffered := ""         # the press waiting for the current move to end
var buffered_for := 0.0
var latcher: Node3D        # the enemy on our back
var mash := 0.0
var mash_rate := 0.0       # AI only: how fast it shakes a latched enemy off by itself (0 = waits to be freed)
var ai_cooldown := 0.0
var ai_guard := 0.0
var ai_dodge_in := -1.0
var ai_parry_in := -1.0
var reacted := -1          # windup id we already reacted to
var visual: CharacterRig   # the "Body" node inside `body`: poses, lunges and spins happen on it
var in_air := false


func _ready() -> void:
	super()
	apply_upgrades(true)
	get_node("/root/GameState").stats_changed.connect(apply_upgrades)
	mash_rate = 0.45 if who == "Amoras" else 0.12
	visual = body.get_node("Body")


## Maximum health and shield with what the kettle sold. `mend`: and full of both.
func apply_upgrades(mend := false) -> void:
	var bought: Dictionary = get_node("/root/GameState").upgrades
	var more_hp: float = HP[who] + 10.0 * bought["health"] - max_hp
	var more_shield: float = SHIELD[who] + 10.0 * bought["shield"] - max_shield
	max_hp += more_hp
	max_shield += more_shield
	hp = max_hp if mend else minf(hp + maxf(more_hp, 0.0), max_hp)
	shield = max_shield if mend else minf(shield + maxf(more_shield, 0.0), max_shield)


## In co-op Momoras is played on the second controller. He stays `controlled = false`: camera and prompts are player 1's.
func is_player2() -> bool:
	return Pad.coop() and who == "Momoras" and not controlled


func is_human() -> bool:
	return controlled or is_player2()


func move_dir() -> Vector3:
	if is_player2() and partner:
		return from_camera(Pad.walk(true), partner.arm)
	return super()


## In a fight the jump button on a controller is the clinch / dash.
func wants_jump() -> bool:
	if combat and Pad.using and not is_player2():
		return controlled and Input.is_physical_key_pressed(KEY_SPACE)
	return (Pad.jump_held(true) and combat == null) if is_player2() else super()


func _unhandled_input(event: InputEvent) -> void:
	if frozen or not (is_player2() if Pad.is_p2(event) else controlled):
		return
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_MIDDLE \
			or (combat == null and event.button_mask & MOUSE_BUTTON_MASK_RIGHT)):
		look(Pad.turned(event.relative * 0.006))
		return
	for z in [["zoom_in", -0.12], ["zoom_out", 0.12]]:
		if event.is_action_pressed(z[0]) and controlled:
			Pad.zoom_by(z[1])
			get_viewport().set_input_as_handled()
			return
	for a in Pad.DEFAULTS["keys"]:
		if event.is_action_pressed("fight_" + a):
			if event is InputEventJoypadMotion and _trigger_held(event):
				return
			if a == "swap" or combat != null:
				get_viewport().set_input_as_handled()
			do_action(a)
			return


## A trigger sends an event for every small movement: only the first one past the threshold is a press.
static var _pulled := {}
static func _trigger_held(event: InputEventJoypadMotion) -> bool:
	var key := "%d %d" % [event.device, event.axis]
	if _pulled.get(key, false):
		return true
	_pulled[key] = true
	return false


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadMotion and event.axis_value < 0.35:
		_pulled.erase("%d %d" % [event.device, event.axis])


func _physics_process(delta: float) -> void:
	if not frozen:
		_tick(delta)
	super(delta)
	if controlled:
		_frame_fight(delta)


## Keeps the fight on screen: turns towards an enemy the camera can't see unless the player is steering it, and in
## co-op moves to the middle of the brothers and back as they spread out.
func _frame_fight(delta: float) -> void:
	var middle := Vector3.ZERO
	if Pad.coop() and partner and not frozen:
		middle = ((partner.global_position - global_position) * 0.5).limit_length(5.0)
	middle.y = 0.0
	arm.position = arm.position.lerp(Vector3(0, 1.6, 0) + middle, minf(delta * 4.0, 1.0))
	arm.spring_length = lerpf(arm.spring_length, cam_distance * Pad.zoom + middle.length() * 0.9, minf(delta * 4.0, 1.0))
	if combat == null or frozen or combat.paused() or Time.get_ticks_msec() - looked_at < 1500:
		return
	var foe := nearest_enemy(14.0)
	if foe == null or _flat(foe) < 1.2:
		return
	var to := _flat_dir(global_position, foe.global_position)
	var off := wrapf(atan2(-to.x, -to.z) - arm.rotation.y, -PI, PI)
	if absf(off) > deg_to_rad(50):
		arm.rotation.y = wrapf(arm.rotation.y + signf(off) * (absf(off) - deg_to_rad(50)) * minf(delta * 2.5, 1.0), -PI, PI)


func _process(_delta: float) -> void:
	var jumping := not is_on_floor() and absf(velocity.y) > 1.0 and state == S.FREE
	if jumping and not in_air:
		visual.pose("jump", 14.0)
	elif in_air and not jumping:
		if visual.posed == "jump":
			visual.relax(14.0)
		if is_on_floor():
			Fx.dust(get_parent(), position, 1.6)
			Fx.sfx("footstep", 3.0, 0.8)
	in_air = jumping


func can_move() -> bool:
	return super() and (state == S.FREE or state == S.GUARD)


func speed_scale() -> float:
	if drowsy > 0.0:
		return 0.5
	if state == S.GUARD:
		return 0.35
	if not controlled and combat == null and partner and _flat(partner) > 4.0:
		return 1.3  # catch up
	return 1.0


func is_out() -> bool:
	return state == S.KO


# --- actions ------------------------------------------------------------------------------------

## One press of a fight key (from input, the AI, or a test).
func do_action(a: String) -> void:
	if frozen or state == S.KO:
		return
	if state == S.LATCHED:  # every key press shakes the enemy on your back
		mash += 0.12
		if mash >= 1.0:
			break_free()
		return
	if a == "swap":
		if Pad.coop():
			return
		if partner and not partner.is_out():
			give_control_to(partner)
			_tag(partner)
		return
	if combat == null:
		return  # fight keys do nothing outside a fight
	if a == "heal":
		_use_dreamflower()
		return
	if state == S.GUARD and a == "dodge":
		go(S.FREE)
	if state != S.FREE:
		if is_human() and state in [S.ATTACK, S.DODGE, S.PARRY, S.STAGGER]:
			buffered = a
			buffered_for = BUFFER
		return
	match a:
		"light":
			_attack(next_light)
		"heavy", "special":
			_attack(a)
		"surge":
			if awakened and surge_wait <= 0.0:
				surge_wait = SURGE_COOLDOWN
				_attack("surge")
		"grab":
			if who == "Amoras":
				_attack("grab")
			else:
				_dash()  # Momoras has no grab: he can't pull anything off Amoras
		"guard":
			go(S.GUARD if who == "Amoras" else S.PARRY)
			_pose_guard()
		"dodge":
			_dodge()


## The swap you asked for: a streak from one brother to the other, his element flares, the camera punches in, and for
## a moment nothing can hit him. (Control also changes hands without this: a latch, a knockout, player 2 leaving.)
func _tag(to: Brother) -> void:
	var color := Color("ff8a2a") if to.who == "Amoras" else Color("7fa8ff")
	var world := get_parent()
	var chest := Vector3(0, 1.0, 0)
	if safe_rest <= 0.0:
		to.safe_for = SWAP_SAFE
		safe_rest = SWAP_REST
		to.safe_rest = SWAP_REST
	Fx.sfx("swap", -5.0, 0.9 if to.who == "Amoras" else 1.15)
	Fx.afterimage(world, visual, Color(color, 0.45))
	var gap := to.global_position - global_position
	if gap.length() > 0.8:
		Fx.pierce(world, global_position + chest, gap.normalized(), gap.length(), Color(color, 0.7), 0.07)
	Fx.ring(world, to.global_position, color, 1.7, 0.35, to.who == "Momoras")
	Fx.burst(world, to.global_position + chest, color, 1.6)
	Fx.pop(world, to.global_position + chest, color, 2.5, 5.0, 0.3)
	to.visual.flash()
	if to.state == S.FREE:
		to.visual.play([["dash", 0.2, 34.0]])
		if to.combat:
			to.push = to.forward() * 4.0
	to.arm.spring_length = to.cam_distance * Pad.zoom * 0.74  # _frame_fight eases it back out
	Pad.rumble(false, 0.2, 0.2, 0.08)


## A flask from the kettle: half the health back, for whoever is standing.
func _drink_tea() -> void:
	var state_of_things: Node = get_node("/root/GameState")
	if state_of_things.tea <= 0 or (hp >= max_hp and partner.hp >= partner.max_hp):
		return
	state_of_things.tea -= 1
	for b in [self, partner]:
		if not b.is_out():
			b.hp = minf(b.hp + b.max_hp * 0.5, b.max_hp)
			Fx.burst(get_parent(), b.global_position + Vector3(0, 1.0, 0), Color("ffcf8a"), 2.5)
			Fx.ring(get_parent(), b.global_position, Color("ffcf8a"), 1.5, 0.6)
	Fx.sfx("heal", -4.0)


## Marrow's Healing Dreamflower: one use, both brothers back to full.
func _use_dreamflower() -> void:
	var flags: Dictionary = get_node("/root/GameState").flags
	if not flags.get("dreamflower", false):
		_drink_tea()
		return
	flags["dreamflower"] = false
	flags["dreamflower_used"] = true
	for b in [self, partner]:
		if b.is_out():
			b.revive()
		b.hp = b.max_hp
		Fx.burst(get_parent(), b.global_position + Vector3(0, 1.0, 0), Color("a8f0c6"), 3.0)
		Fx.ring(get_parent(), b.global_position, Color("a8f0c6"), 1.8, 0.7)
	Fx.sfx("chime", -2.0, 1.2)


func give_control_to(to: Brother) -> void:
	controlled = false
	ai_move = Vector3.ZERO
	if state == S.GUARD:
		go(S.FREE)
		_pose_guard(false)
	to.controlled = true
	if to.arm and arm:
		to.arm.rotation = arm.rotation
	to.ai_move = Vector3.ZERO
	to.cam.make_current()
	swapped.emit(to)


func _attack(key: String) -> void:
	move = MOVES[who][key]
	calm = 0.0
	move_hit = false
	go(S.ATTACK)
	if key == "light" and MOVES[who].has("light2"):
		next_light = "light2"
		combo_time = 0.7
	else:
		next_light = "light"
	var target := nearest_enemy(float(move["reach"]) + 2.0)
	if key == "grab" and partner and partner.state == S.LATCHED and _flat(partner) < 2.6:
		target = partner
	if target:
		_face(target.global_position)
	_pose_attack()


func _strike() -> void:
	if move.has("lunge"):
		push = forward() * float(move["lunge"])
	if move["name"] == "Clinch":
		_grab()
		return
	_strike_fx()
	var hit := {"dmg": float(move["dmg"]) * (1.0 if is_human() else ALLY_DAMAGE), "knock": move["knock"],
		"knockdown": move.get("knockdown", false), "break_guard": move.get("break_guard", false),
		"awakened": move.has("awakened")}
	if charged:
		hit["dmg"] *= 1.25
	var landed := false
	for e in enemies():
		if _in_arc(e, float(move["reach"]), float(move["arc"])):
			landed = e.take_hit(self, hit) in ["hit", "out"] or landed
	if landed and (hit["break_guard"] or hit["knockdown"]):  # heavy: the world stops for a blink
		Fx.hitstop(0.07 if move.has("awakened") else 0.045)
		if is_human():
			partner_cam_shake(1.0)
			Pad.rumble(is_player2(), 0.3, 0.5, 0.12)
	elif landed and is_human():
		Pad.rumble(is_player2(), 0.25, 0.0, 0.07)


## What a swing looks and sounds like, hit or miss.
func _strike_fx() -> void:
	var at := global_position + Vector3(0, 1.1, 0)
	var world := get_parent()
	if who == "Amoras":
		Fx.sfx("sword" if move.get("blade", false) else "whoosh", -4.0, randf_range(0.92, 1.1))
	else:
		Fx.sfx("spear", -4.0, randf_range(0.92, 1.1))
	if move.get("thrust", false):
		Fx.pierce(world, at + forward() * 0.6, forward(), float(move["reach"]) - 0.4, VisualSpec.color("combat.thunderclap", move["awakened"]) if move.has("awakened") else Color(0.8, 0.88, 1.0, 0.7),
			0.14 if move.has("awakened") else 0.04)
	elif move["name"] == "Round kick":
		Fx.dust(world, global_position, 3.0)
	if not move.has("awakened"):
		return
	var color := VisualSpec.color("combat.hearth_surge" if who == "Amoras" else "combat.thunderclap", move["awakened"])
	if who == "Amoras":  # Hearth Surge: fire rolls out along the ground
		Fx.ring(world, global_position, color, float(move["reach"]) + 0.8, 0.6)
		Fx.ring(world, global_position, VisualSpec.color("combat.hearth_surge", Color("ffd27a")), float(move["reach"]) * 0.6, 0.45)
		Fx.burst(world, global_position + Vector3(0, 0.5, 0), color, 5.0)
		Fx.sfx("awaken", -3.0, 1.15)
	else:                # Thunderclap: gone, and then the noise
		Fx.ring(world, global_position + forward() * 2.5, color, 3.4, 0.4, true)
		Fx.burst(world, at + forward() * 1.5, color, 4.0)
		_afterimages(5, 0.05)
		Fx.sfx("thunderclap")
	Fx.pop(world, at + forward(), color, 5.0, 9.0)
	_shake(1.6)


## See-through copies left behind while moving fast.
func _afterimages(count: int, every: float) -> void:
	var t := create_tween()
	for i in count:
		t.tween_callback(func(): Fx.afterimage(get_parent(), visual, VisualSpec.color("shaders.afterimage", Color(0.45, 0.68, 1.0, 0.4))))
		t.tween_interval(every)


## Clinch: throws an enemy off Momoras's back if he's latched, otherwise throws the enemy in front.
func _grab() -> void:
	if partner and partner.state == S.LATCHED and _flat(partner) < 2.6:
		partner.latcher.thrown_off(self, float(move["dmg"]))
		Fx.sfx("latch_throw")
		visual.play([["throw", 0.35, 30.0]])
		Fx.hitstop()
		freed_partner.emit()
		return
	for e in enemies():
		if _in_arc(e, float(move["reach"]), float(move["arc"])):
			e.take_hit(self, {"dmg": move["dmg"], "knock": move["knock"], "knockdown": true, "break_guard": true})
			visual.play([["throw", 0.35, 30.0]])
			Fx.hitstop()
			clinched.emit(e)
			return


func _dodge() -> void:
	go(S.DODGE)
	var dir := move_dir().limit_length(1.0)
	if dir.length() < 0.2:
		dir = -forward()  # no direction held: lean / phase back
	push = dir * (6.0 if who == "Amoras" else 10.0)
	Fx.sfx("whoosh", -6.0, 1.2)
	Fx.dust(get_parent(), global_position, 1.5)
	visual.play([["lean", 0.28, 26.0]])
	if who == "Momoras":  # Phase: flicker out
		_afterimages(3, 0.06)
		var t := create_tween()
		t.tween_property(visual, "scale", Vector3(0.6, 1.1, 0.6), 0.08)
		t.tween_property(visual, "scale", Vector3.ONE, 0.2)


func _dash() -> void:
	go(S.DODGE)
	state_time = DODGE_IFRAMES  # a dash moves you but gives no invulnerability
	var dir := move_dir().limit_length(1.0)
	push = (dir if dir.length() > 0.2 else forward()) * 14.0
	if dir.length() > 0.2:
		body.rotation.y = atan2(dir.x, dir.z)
	visual.play([["dash", 0.26, 40.0]])
	_afterimages(4, 0.05)
	Fx.sfx("static", -8.0, 1.4)
	Fx.dust(get_parent(), global_position, 2.0)


# --- getting hit ----------------------------------------------------------------------------------

## hit: dmg, knock, break_guard. Returns what happened: dodged / parried / blocked / hit / miss.
func take_hit(attacker: Node3D, hit: Dictionary) -> String:
	if state == S.KO:
		return "miss"
	if safe_for > 0.0 or (state == S.DODGE and state_time < DODGE_IFRAMES):
		_spark(VisualSpec.color("combat.hit_spark", Color.WHITE))
		return "dodged"
	if state == S.PARRY and state_time < PARRY_WINDOW:
		attacker.open(1.4)
		_spark(Color("9cc3ff"))
		Fx.ring(get_parent(), global_position, Color("9cc3ff"), 1.8, 0.3, true)
		Fx.sfx("parry")
		Fx.hitstop(0.06)
		return "parried"
	var away := _flat_dir(attacker.global_position, global_position)
	if state == S.GUARD:
		if not hit.get("break_guard", false):
			push = away * 2.0
			_spark(Color("bfe0ff"))
			Fx.sfx("block")
			return "blocked"
		_stagger(0.7)  # guard broken
	hurt(float(hit["dmg"]))
	if state != S.KO:
		push = away * float(hit.get("knock", 3.0))
		_stagger(0.3)
	return "hit"


func hurt(dmg: float) -> void:
	# No hard walls: every lost try in this area takes 15% off what hits you, down to 55%.
	dmg *= 1.0 - 0.15 * mini(get_node("/root/GameState").retries, 3)
	var taken := minf(shield, dmg * SHIELD_SHARE)
	if taken > 0.0:
		shield -= taken
		dmg -= taken
		_spark(Color("6fc8ff"))
		if shield <= 0.0:
			Fx.sfx("shield_break", -5.0)
			Fx.ring(get_parent(), global_position, Color("6fc8ff"), 1.4, 0.3)
	hp = maxf(hp - dmg, 0.0)
	_squash()
	visual.flash()
	_spark(Color("ff8a5c"))
	Fx.sfx("hit", -2.0, 0.85)
	if is_human():
		partner_cam_shake(0.8)
		Pad.rumble(is_player2(), 0.4, 0.8, 0.2)
	if hp <= 0.0:
		_knock_out()


## Quiet damage over time (a latched Pallid, the Greywether's aura): no flinch, no stagger.
func drain(dmg: float) -> void:
	if state == S.KO:
		return
	hp = maxf(hp - dmg, 0.0)
	if hp <= 0.0:
		_knock_out()


## A Pallid landing on our back. False if we dodged it or can't be latched.
func latch_on(enemy: Node3D) -> bool:
	if state == S.KO or state == S.LATCHED or safe_for > 0.0 or (state == S.DODGE and state_time < DODGE_IFRAMES):
		return false
	latcher = enemy
	mash = 0.0
	go(S.LATCHED)
	visual.pose("latched", 16.0)
	Fx.sfx("latch")
	# Momoras loses control and needs Amoras to pull it off. Amoras stays in your hands: he breaks out himself.
	if controlled and who == "Momoras" and partner and not partner.is_out() and not Pad.coop():
		give_control_to(partner)
	return true


func break_free() -> void:
	if latcher:
		latcher.thrown_off(self, 4.0)


## Called by the enemy when it comes off our back.
func release() -> void:
	latcher = null
	mash = 0.0
	if state == S.LATCHED:
		go(S.FREE)
		visual.relax()


func revive() -> void:
	hp = max_hp
	shield = max_shield
	safe_for = 0.0
	safe_rest = 0.0
	latcher = null
	go(S.FREE)
	visual.relax()
	visual.rotation = Vector3.ZERO
	visual.position = Vector3.ZERO
	visual.scale = Vector3.ONE


func _knock_out() -> void:
	go(S.KO)
	Fx.sfx("down", -3.0, 0.9)
	if latcher:
		latcher.thrown_off(null, 0.0)
	visual.pose("down", 12.0)
	create_tween().tween_property(visual, "rotation_degrees:x", -85.0, 0.4)
	Fx.dust(get_parent(), global_position, 2.5)
	if controlled and partner and not partner.is_out() and not Pad.coop():
		give_control_to(partner)


func _stagger(seconds: float) -> void:
	stagger_time = seconds
	go(S.STAGGER)
	visual.play([["hurt", seconds * 0.7, 30.0]])


# --- state ticking --------------------------------------------------------------------------------

func _tick(delta: float) -> void:
	state_time += delta
	combo_time -= delta
	surge_wait -= delta
	safe_for -= delta
	safe_rest -= delta
	_mend(delta)
	drowsy -= delta
	if combo_time <= 0.0:
		next_light = "light"
	if not is_human():
		_ai(delta)
	elif is_player2() and combat == null and partner and _flat(partner) > 16.0:
		global_position = partner.global_position + Vector3(1.2, 0, 0.6)  # stay on the shared screen
	if buffered != "":
		buffered_for -= delta
		if state == S.FREE or buffered_for <= 0.0:
			var a := buffered
			buffered = ""
			if state == S.FREE and combat:
				do_action(a)
	match state:
		S.ATTACK:
			if not move_hit and state_time >= float(move["windup"]):
				move_hit = true
				_strike()
			if state_time >= float(move["windup"]) + float(move["recover"]):
				go(S.FREE)
		S.GUARD:
			var held := Pad.guard_held() if controlled else ai_guard > 0.0
			if not held or combat == null:
				go(S.FREE)
				_pose_guard(false)
		S.PARRY:
			if state_time >= PARRY_WINDOW + 0.3:  # missed parries leave you open for a moment
				go(S.FREE)
				_pose_guard(false)
		S.DODGE:
			if state_time >= 0.4:
				go(S.FREE)
		S.STAGGER:
			if state_time >= stagger_time:
				go(S.FREE)
		S.LATCHED:
			if latcher == null or not is_instance_valid(latcher):
				release()
			else:
				var before := int(state_time - delta)
				if int(state_time) != before:  # one flinch per second
					_squash()
					_spark(Color("ff8a5c"))
				drain(LATCH_DPS * delta)
				if state == S.KO:
					return
				if not is_human():
					mash += mash_rate * delta
					if mash >= 1.0:
						break_free()


## Left in peace, he gets his breath back.
func _mend(delta: float) -> void:
	calm += delta
	var was := mending
	mending = calm >= CALM_SECONDS and state not in [S.KO, S.LATCHED] and (hp < max_hp or shield < max_shield)
	if not mending:
		return
	if not was and controlled:
		Fx.sfx("heal", -14.0)
	hp = minf(hp + max_hp / MEND_SECONDS * delta, max_hp)
	shield = minf(shield + max_shield / MEND_SECONDS * delta, max_shield)


func go(s: S) -> void:
	state = s
	state_time = 0.0


# --- AI (the brother you're not controlling) ------------------------------------------------------

func _ai(delta: float) -> void:
	ai_move = Vector3.ZERO
	if combat == null:
		_ai_follow()
		return
	ai_guard -= delta
	ai_cooldown -= delta
	if state == S.KO or state == S.LATCHED:
		return
	if ai_dodge_in >= 0.0:
		ai_dodge_in -= delta
		if ai_dodge_in < 0.0:
			do_action("dodge")
	if ai_parry_in >= 0.0:
		ai_parry_in -= delta
		if ai_parry_in < 0.0:
			do_action("guard")
	# Only Amoras can pull an enemy off his brother.
	if who == "Amoras" and partner.state == S.LATCHED:
		if _flat(partner) > 1.6:
			ai_move = _flat_dir(global_position, partner.global_position)
		elif state == S.FREE:
			do_action("grab")
		return
	_ai_react()
	var t := nearest_enemy(60.0)
	if t == null:
		return
	var d := _flat(t)
	var reach: float = MOVES[who]["light"]["reach"]
	if d > reach * 0.85:
		ai_move = _flat_dir(global_position, t.global_position)
	elif d < 1.0:
		ai_move = -_flat_dir(global_position, t.global_position) * 0.5
	elif state == S.FREE and ai_cooldown <= 0.0:
		_face(t.global_position)
		var r := randf()
		do_action("light" if r < 0.65 else ("heavy" if r < 0.85 else "special"))
		ai_cooldown = randf_range(0.9, 1.6)


## React once to each enemy windup aimed at us: Amoras blocks red, Momoras dodges or parries; both dodge blue.
## Yellow (feint): don't block, just wait.
func _ai_react() -> void:
	for e in enemies():
		if not e.is_winding_up_at(self) or e.windup_id == reacted:
			continue
		reacted = e.windup_id
		var color: String = e.attack["color"]
		var until_hit: float = e.time_to_hit()
		var r := randf()
		if color == "red":
			if who == "Amoras" and r < 0.65:
				ai_guard = until_hit + 0.4
				do_action("guard")
			elif who == "Momoras" and r < 0.35:
				ai_parry_in = maxf(until_hit - 0.12, 0.0)
			elif who == "Momoras" and r < 0.7:
				ai_dodge_in = maxf(until_hit - 0.1, 0.0)
		elif color == "blue" and r < 0.6:
			ai_dodge_in = maxf(until_hit - 0.1, 0.0)
		return


## shortcut: walks straight at the partner (no pathfinding) and teleports behind them if it falls far behind;
## use a NavigationAgent3D if levels get mazy.
func _ai_follow() -> void:
	if partner == null:
		return
	var to := partner.global_position - global_position
	to.y = 0.0
	var gap := to.length() - 1.7
	if gap > 12.0:
		global_position = partner.global_position - to.normalized() * 1.7
	elif gap > 0.3:
		ai_move = to.normalized() * clampf(gap, 0.4, 1.0)


# --- helpers --------------------------------------------------------------------------------------

func enemies() -> Array:
	if combat == null:
		return []
	return combat.enemies.filter(func(e): return e.is_target())


func nearest_enemy(max_dist: float) -> Node3D:
	var best: Node3D = null
	for e in enemies():
		var d := _flat(e)
		if d < max_dist:
			max_dist = d
			best = e
	return best


func forward() -> Vector3:
	return Vector3(sin(body.rotation.y), 0, cos(body.rotation.y))


func _face(pos: Vector3) -> void:
	var d := pos - global_position
	if Vector2(d.x, d.z).length() > 0.01:
		body.rotation.y = atan2(d.x, d.z)


func _in_arc(e: Node3D, reach: float, arc: float) -> bool:
	var d := e.global_position - global_position
	d.y = 0.0
	if d.length() > reach + 0.4:
		return false
	return d.length() < 0.7 or rad_to_deg(forward().angle_to(d)) <= arc / 2.0


func _flat(n: Node3D) -> float:
	return Vector2(n.global_position.x - global_position.x, n.global_position.z - global_position.z).length()


func _flat_dir(from: Vector3, to: Vector3) -> Vector3:
	var d := to - from
	d.y = 0.0
	return d.normalized() if d.length() > 0.01 else forward()


func _spark(color: Color) -> void:
	if combat:
		combat.spark(global_position + Vector3(0, 1.1, 0), color)


func _squash() -> void:
	var t := create_tween()
	t.tween_property(visual, "scale", Vector3(1.15, 0.85, 1.15), 0.06)
	t.tween_property(visual, "scale", Vector3.ONE, 0.12)


## Player 2 has no camera of his own: his hits shake the shared one.
func partner_cam_shake(power: float) -> void:
	(self if controlled else partner)._shake(power)


func _shake(power := 1.0) -> void:
	var t := create_tween()
	for x in [0.12, -0.1, 0.06, 0.0]:
		t.tween_property(cam, "h_offset", x * power, 0.03)
		t.parallel().tween_property(cam, "v_offset", -x * power * 0.6, 0.03)


# --- poses (tweens only: no rigs) -----------------------------------------------------------------

func _pose_attack() -> void:
	var windup := float(move["windup"])
	var t := create_tween()
	if move.get("spin", false):
		t.tween_property(visual, "rotation:y", TAU, windup + 0.15).from(0.0)
		t.tween_callback(func(): visual.rotation.y = 0.0)
	else:
		t.tween_property(visual, "position:z", -0.12, windup)
		t.tween_property(visual, "position:z", 0.35, 0.07)
		t.tween_property(visual, "position:z", 0.0, float(move["recover"]))
	var p: String = move["pose"]
	visual.play([[p + "_w", windup, 5.0 / windup], [p, float(move["recover"]) * 0.7, 42.0]])
	if visual.trail and move.get("blade", false):
		visual.trail.color = move.get("awakened", trail_color)
		var w := create_tween()
		w.tween_interval(windup * (0.2 if move.get("spin", false) else 0.8))
		w.tween_callback(func(): visual.trail.active = true)
		w.tween_interval(windup * 0.3 + 0.16)
		w.tween_callback(func(): visual.trail.active = false)


func _pose_guard(on := true) -> void:
	if on:
		visual.pose("guard" if who == "Amoras" else "parry", 34.0)
	else:
		visual.relax(14.0)
