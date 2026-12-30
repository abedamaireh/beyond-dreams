class_name CharacterRig
extends Node3D
## Every character's visual: body parts on nested Node3D joints, moved by code (no skeletons, no animation files).
## CharacterRig.make("Amoras") builds one; the shapes are in character_looks.gd, the poses in character_poses.gd.
## It animates itself: it watches how fast its parent moves and walks or runs, breathes, blinks, sways its coat.
## Others only say what happens: pose("guard"), play([...]), speak(), look_toward(node), flash().
## Faces +Z. The character's right hand is on -X. Angles are degrees: limbs swing forward with a negative x.

const JOINTS := ["torso", "head", "arm_l", "fore_l", "arm_r", "fore_r", "leg_l", "shin_l", "leg_r", "shin_r"]

var kind := ""
var size: Dictionary           # proportions, from CharacterLooks.SIZES
var j := {}                    # joint name -> Node3D
var kits := {}                 # joint name -> MeshKit, only while building
var meshes: Array[MeshInstance3D] = []   # every body part (afterimages copy these)
var skin: ShaderMaterial       # the whole body: flash, grey_below, glow
var angles := {}               # joint name -> current angles
var stance := "idle"           # what to fall back to: "idle", "carry", "fight"
var posed := ""                # the pose on top of the stance, "" = none
var pose_speed := 12.0
var queue: Array = []          # poses still to play: [name, seconds, speed]
var queue_wait := 0.0
var aim := Vector3(120, 0, 0)  # where the weapon points, seen from the body: x 0 = up, 90 = ahead
var weapon: Node3D             # in the right hand; its blade runs along +Y
var weapon_mat: ShaderMaterial
var trail: WeaponTrail
var grip: Node3D               # left hand, kept upright: things carried go in here
var eyes: Node3D
var brows: Node3D
var mouth: Node3D
var strands: Array[Node3D] = []  # Momoras's floating hair
var skirt: Array = []            # coat panels: [joint, angle around the body]
var real_parts: Array[Node3D] = []   # hidden under a hat in the dream
var dream_parts: Array[Node3D] = []  # the glowing bits they only have in the dream
var talk_time := 0.0
var look_node: Node3D
var speed := 0.0               # how fast we're moving, smoothed (m/s)
var gait := 0.0                # where in the step we are
var last_step := 0
var last_pos := Vector3.INF
var time := 0.0
var blink := 2.0
var asleep := false


static func make(who: String) -> CharacterRig:
	var rig := CharacterRig.new()
	rig.name = "Body"
	rig.kind = who
	rig._build()
	return rig


func _build() -> void:
	size = CharacterLooks.SIZES[kind]
	skin = MeshKit.toon()
	time = randf() * 10.0
	var leg: float = size["leg"]
	_joint("hips", self, Vector3(0, leg, 0))
	_joint("torso", j["hips"], Vector3.ZERO)
	_joint("head", j["torso"], Vector3(0, size["torso"] + size["neck"], 0)).scale = Vector3.ONE * size.get("big", 1.0)
	for side in [["l", 1.0], ["r", -1.0]]:
		_joint("arm_" + side[0], j["torso"], Vector3(side[1] * size["shoulder"], size["torso"] * 0.87, 0))
		_joint("fore_" + side[0], j["arm_" + side[0]], Vector3(0, -size["arm"] * 0.5, 0))
		_joint("leg_" + side[0], j["hips"], Vector3(side[1] * size["hip"], 0, 0))
		_joint("shin_" + side[0], j["leg_" + side[0]], Vector3(0, -leg * 0.5, 0))
	grip = Node3D.new()
	grip.position.y = -size["arm"] * 0.5
	j["fore_l"].add_child(grip)
	CharacterLooks.dress(self)
	in_dream(true)
	var spec := VisualSpec.character_spec(kind)
	for mesh in find_children("*", "MeshInstance3D", true, false):  # skin, lamps, collars, jars
		var mat := mesh.material_override as ShaderMaterial
		if mat == null:
			continue
		if spec.has("rim"):
			mat.set_shader_parameter("rim_color", VisualSpec.pick(spec, "rim", Color(1.0, 0.86, 0.68)))
		if spec.has("emission"):  # the glowing parts
			mat.set_shader_parameter("glow_color", VisualSpec.pick(spec, "emission", Color.WHITE))
			mat.set_shader_parameter("glow_tint", 1.0)
		VisualSpec.set_drain_color(mat, Color("99c2ff"))
	if kind != "Dummy":  # an ink line round everyone, so they stand off the background
		var ink := ShaderMaterial.new()
		ink.shader = preload("res://shaders/outline.gdshader")
		skin.next_pass = ink
	for n in kits:
		if not kits[n].is_empty():
			meshes.append(kits[n].build(skin, j[n]))
	kits.clear()
	for n in JOINTS:
		angles[n] = CharacterPoses.of(self, stance).get(n, Vector3.ZERO)
	aim = CharacterPoses.of(self, stance).get("aim", aim)


## Awake they lose the glow, the cape and the hat.
func in_dream(on: bool) -> void:
	for part in dream_parts:
		part.visible = on
	for part in real_parts:
		part.visible = not on


## The same person in the outfit picked now: a fresh rig that takes over the stance, the weapon and its glow.
func redressed() -> CharacterRig:
	var rig := CharacterRig.make(kind)
	rig.transform = transform
	rig.stance = stance
	rig.look_node = look_node
	if weapon:
		if kind == "Amoras":
			rig.give_weapon(CharacterLooks.sword(), 0.15, 1.0)
		else:
			rig.give_weapon(CharacterLooks.spear(), 0.9, 1.6)
		for part in ["glow", "glow_tint", "glow_color"]:
			var value: Variant = weapon_mat.get_shader_parameter(part)
			if value != null:
				rig.weapon_mat.set_shader_parameter(part, value)
	for held in grip.get_children():
		held.reparent(rig.grip, false)
	return rig


func _joint(joint_name: String, parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = joint_name
	n.position = pos
	parent.add_child(n)
	j[joint_name] = n
	kits[joint_name] = MeshKit.new()
	return n


## Puts a weapon in the right hand. base/tip: the blade's ends along +Y, for the swing trail.
func give_weapon(kit: MeshKit, base: float, tip: float) -> void:
	weapon = Node3D.new()
	weapon.name = "Weapon"
	weapon.position.y = -size["arm"] * 0.5
	j["fore_r"].add_child(weapon)
	weapon_mat = MeshKit.toon(0.5)
	weapon_mat.set_shader_parameter("glow", 0.0)
	meshes.append(kit.build(weapon_mat, weapon))
	trail = WeaponTrail.new()
	trail.blade = weapon
	trail.low = Vector3(0, base, 0)
	trail.high = Vector3(0, tip, 0)
	add_child(trail)


# --- what others ask for --------------------------------------------------------------------------

## Move into a pose and stay there. snap: 8 is soft, 40 a strike.
func pose(pose_name: String, snap := 12.0) -> void:
	queue.clear()
	posed = pose_name
	pose_speed = snap


func relax(snap := 9.0) -> void:
	pose("", snap)


## Poses one after another: [[name, seconds to stay, snap], ...], then back to the stance.
func play(steps: Array) -> void:
	queue = steps.duplicate()
	queue.append(["", 0.0, 9.0])
	_next_pose()


func _next_pose() -> void:
	var step: Array = queue.pop_front()
	posed = step[0]
	queue_wait = step[1]
	pose_speed = step[2]


## Mouth, a nod and a small gesture for about as long as the line takes.
func speak(seconds: float) -> void:
	talk_time = clampf(seconds, 0.4, 4.0)
	if posed == "" and stance == "idle":
		play([[["talk_a", "talk_b", "talk_c"].pick_random(), minf(talk_time, 1.4), 7.0]])


func look_toward(node: Node3D) -> void:
	look_node = node


func flash() -> void:
	create_tween().tween_method(func(v: float): skin.set_shader_parameter("flash", v), 0.85, 0.0, 0.14)


## How the weapon glows: 0 = dull steel, 1 = awakened.
func set_weapon_glow(color: Color, amount: float) -> void:
	weapon_mat.set_shader_parameter("glow_color", color)
	weapon_mat.set_shader_parameter("glow_tint", 1.0)
	weapon_mat.set_shader_parameter("glow", amount)


## "angry", "sad" or "": the brows do the acting.
func mood(how: String) -> void:
	if brows == null:
		return
	var tilt: float = {"angry": 18.0, "sad": -18.0}.get(how, 0.0)
	for b in brows.get_children():
		create_tween().tween_property(b, "rotation_degrees:z", signf(b.position.x) * tilt, 0.25)


func head_position() -> Vector3:
	return (j["head"] as Node3D).global_position + Vector3(0, size["head"], 0)


# --- animation --------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	time += delta
	_measure_speed(delta)
	if not queue.is_empty():
		queue_wait -= delta
		if queue_wait <= 0.0:
			_next_pose()

	var rest: Dictionary = CharacterPoses.of(self, stance)
	var on_top: Dictionary = CharacterPoses.of(self, posed) if posed != "" else {}
	var k := 1.0 - exp(-pose_speed * delta)
	for n in JOINTS:
		var goal: Vector3 = on_top[n] if on_top.has(n) else _walk_angle(n, rest)
		if n == "head" and not on_top.has(n):
			goal = _look_angle(goal)
		angles[n] = (angles[n] as Vector3).lerp(goal, k)
		(j[n] as Node3D).rotation_degrees = angles[n]
	aim = aim.lerp(on_top.get("aim", rest.get("aim", Vector3(120, 0, 0))), k)
	_plant_feet()
	_point_hands()
	_sway(delta)
	_face(delta)


## Watches the parent (the character's root), not us: our own position is used for lunges.
func _measure_speed(delta: float) -> void:
	var pos: Vector3 = get_parent_node_3d().global_position
	if last_pos == Vector3.INF:
		last_pos = pos
	var d := Vector2(pos.x - last_pos.x, pos.z - last_pos.z).length() / delta
	last_pos = pos
	if d > 25.0:
		d = 0.0  # teleported
	speed = lerpf(speed, d, 1.0 - exp(-10.0 * delta))
	if speed < 0.15:
		gait = 0.0
		return
	gait += PI * speed * delta / maxf(2.0 * float(size["leg"]) * sin(deg_to_rad(_swing())), 0.2)
	var step := floori(gait / PI - 0.5)
	if step != last_step:
		last_step = step
		if speed > 0.8:
			_footstep()


## How far the legs swing: small for a walk, wide for a run.
func _swing() -> float:
	return clampf(12.0 + speed * 6.5, 12.0, 42.0)


func _footstep() -> void:
	var root := get_parent_node_3d()
	var cam := get_viewport().get_camera_3d()
	var far := cam.global_position.distance_to(root.global_position) if cam else 0.0
	if far > 22.0:
		return
	if speed > 2.5:
		Fx.dust(root.get_tree().current_scene if root.get_tree().current_scene else root.get_parent(), root.global_position, 0.6)
	Fx.sfx("footstep", -far * 0.8, randf_range(0.9, 1.1))


## The stance with walking, breathing and idling added.
func _walk_angle(n: String, rest: Dictionary) -> Vector3:
	var a: Vector3 = rest.get(n, Vector3.ZERO)
	if speed > 0.15:
		var run := clampf(speed / 5.0, 0.0, 1.0)
		var swing := _swing()
		match n:
			"leg_l": return Vector3(-sin(gait) * swing, 0, 0)
			"leg_r": return Vector3(sin(gait) * swing, 0, 0)
			"shin_l": return Vector3(6.0 + maxf(cos(gait), 0.0) * (25.0 + 50.0 * run), 0, 0)
			"shin_r": return Vector3(6.0 + maxf(-cos(gait), 0.0) * (25.0 + 50.0 * run), 0, 0)
			"arm_l": a.x += sin(gait) * swing * float(rest.get("arm_swing", 0.9))
			"arm_r": a.x -= sin(gait) * swing * (0.25 if weapon else float(rest.get("arm_swing", 0.9)))
			"fore_l", "fore_r": a.x -= 30.0 * run
			"torso": a += Vector3(13.0 * run, sin(gait) * 6.0 * run, 0)
			"head": a.x -= 8.0 * run
		return a
	var breath := sin(time * 1.9)
	match n:
		"torso": a += Vector3(breath * 1.2, sin(time * 0.6) * 1.5, sin(time * 0.45))
		"arm_l": a.z += 1.5 + breath * 1.5
		"arm_r": a.z -= 1.5 + breath * 1.5
		"head": a += Vector3(breath * 0.8, sin(time * 0.37) * 4.0, sin(time * 0.5) * 1.5)
	return a


## Turns the head to whoever is talking, and nods along while talking.
func _look_angle(a: Vector3) -> Vector3:
	if is_instance_valid(look_node) and look_node.is_inside_tree():
		var their := look_node.get_node_or_null("Body") as CharacterRig
		var eye := their.head_position() if their else look_node.global_position
		var to := global_transform.affine_inverse() * eye - Vector3(0, size["leg"] + size["torso"] + size["head"], 0)
		var yaw := rad_to_deg(atan2(to.x, to.z))
		if absf(yaw) < 115.0:
			var pitch := -rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length()))
			var torso: Vector3 = angles["torso"]
			a = Vector3(clampf(pitch, -30, 30) - torso.x * 0.7, clampf(yaw, -62, 62) - torso.y, a.z)
	if talk_time > 0.0:
		a.x += sin(time * 8.0) * 5.0
	return a


## Hips drop until the lower foot touches the ground, so bent knees crouch by themselves.
func _plant_feet() -> void:
	var reach := 0.0
	for s in ["l", "r"]:
		var up: Vector3 = angles["leg_" + s]
		var low: Vector3 = angles["shin_" + s]
		reach = maxf(reach, (cos(deg_to_rad(up.x)) + cos(deg_to_rad(up.x + low.x))) * cos(deg_to_rad(up.z)))
	(j["hips"] as Node3D).position.y = reach * float(size["leg"]) * 0.5


## The weapon points where `aim` says whatever the arm does; the left hand's load stays upright.
func _point_hands() -> void:
	var torso: Basis = j["torso"].basis
	if weapon:
		var arm: Basis = torso * j["arm_r"].basis * j["fore_r"].basis
		weapon.basis = arm.inverse() * Basis.from_euler(aim * PI / 180.0)
	grip.basis = (torso * j["arm_l"].basis * j["fore_l"].basis).inverse()


func _sway(delta: float) -> void:
	var l: float = angles["leg_l"].x
	var r: float = angles["leg_r"].x
	var run := clampf(speed / 5.0, 0.0, 1.0)
	for s in skirt:
		var node: Node3D = s[0]
		var around: float = s[1]
		var front := cos(around)   # 1 = front panel, -1 = back
		var goal := Vector3(sin(time * 1.3 + around) * 1.5, 0, 0)
		if front > 0.5:
			goal.x += minf(minf(l, r), 0.0) * 0.8
		elif front < -0.5:
			goal.x += maxf(maxf(l, r), 0.0) * 0.6 + run * 16.0
		else:
			goal.x += run * 14.0
		goal.z = sin(around) * (2.0 + run * 5.0 + absf(sin(gait)) * run * 4.0)
		node.rotation_degrees = node.rotation_degrees.lerp(goal, 1.0 - exp(-9.0 * delta))
	for i in strands.size():  # static: each strand floats on its own and twitches now and then
		var t := time * (1.1 + i * 0.13) + i * 2.0
		var twitch := randf_range(-7.0, 7.0) if randf() < 0.06 else 0.0
		var rest: Vector3 = strands[i].get_meta("rest")
		strands[i].rotation_degrees.x = rest.x + sin(t) * 7.0 + twitch - run * 12.0
		strands[i].rotation_degrees.z = rest.z + cos(t * 0.8) * 6.0 + twitch


func _face(delta: float) -> void:
	talk_time -= delta
	blink -= delta
	if blink < 0.0:
		blink = randf_range(1.8, 4.5)
	if eyes:
		eyes.scale.y = 0.12 if asleep or blink < 0.11 else 1.0
	if mouth:
		var open := 0.3 + absf(sin(time * 13.0)) * 1.1 if talk_time > 0.0 else 0.3
		mouth.scale.y = lerpf(mouth.scale.y, open, 0.4)
