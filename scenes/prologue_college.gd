extends PrologueScene
## CS-S01: the brothers walk down a grey college hallway after a lecture. Walk-and-talk camera that drifts
## toward whoever is speaking.

const LENGTH := 84.0
const WALK_FROM := 32.0
const WALK_TO := -32.0
const WALK_SECONDS := 75.0

var walkers: Node3D
var lamps: Array[OmniLight3D] = []
var cam_offset := Vector3(0.6, 1.75, -3.4)
var cam_goal := cam_offset
var aim := Vector3(0, 1.3, 0)
var aim_goal := aim


func build() -> void:
	dream = false
	dialogue_ids = ["CS-S01"]
	var env := set_environment(Color("8d98a6"), Color("b9c6d8"), 0.5)
	env.fog_enabled = true
	env.fog_light_color = Color("8d98a6")
	env.fog_density = 0.028
	env.adjustment_saturation = 0.62
	env.adjustment_contrast = 1.1
	_hallway()
	_clutter()
	Vista.shafts(self, Vector3(-0.2, 0, 0), Vector2(0.6, 38), 22, 4, Color(0.85, 0.9, 1.0, 0.07), 2.6, Vector3(-0.9, 1.0, 0.0))
	Fx.motes(self, Vector3(-1.0, 1.6, 8), Vector3(1.6, 1.3, 26), Color(0.85, 0.9, 1.0, 0.5), 70).scale_amount_max = 0.4
	walkers = Node3D.new()
	walkers.position.z = WALK_FROM
	add_child(walkers)
	character("Amoras", Vector3(0.5, 0, 0), 180, walkers)
	character("Momoras", Vector3(-0.5, 0, 0.15), 180, walkers)
	create_tween().tween_property(walkers, "position:z", WALK_TO, WALK_SECONDS)
	for i in 3:  # the ceiling lights nearest to them, carried along (84 real ones would be too slow)
		lamps.append(omni(Vector3.ZERO, Color("dce8ff"), 0.9, 6.5, i == 1))


func _hallway() -> void:
	var tile := [Color("8b929c"), Color("7d848f")]
	var k := MeshKit.new()
	for z in int(LENGTH / 2):  # floor tiles
		for x in 5:
			k.box(Vector3(0.99, 0.04, 1.98), Vector3(x - 2.0, -0.02, z * 2.0 - LENGTH / 2 + 1), tile[(x + z) % 2])
	k.box(Vector3(5.2, 0.05, LENGTH), Vector3(0, -0.06, 0), Color("6b7078"))
	k.box(Vector3(5.2, 0.1, LENGTH), Vector3(0, 3.25, 0), Color("a9aeb5"))
	for end in [-1, 1]:
		k.box(Vector3(5.2, 3.3, 0.1), Vector3(0, 1.6, end * LENGTH / 2), Color("8f959d"))
	for z in range(-20, 21):
		k.box(Vector3(1.5, 0.05, 0.55), Vector3(0, 3.19, z * 2.0), Color("e6efff") if z % 2 else Color("9aa2ad"), Vector3.ZERO, 0.75 if z % 2 else 0.0)
	var wall := Color("9aa1ab")
	var low := Color("6f7986")
	for side in [-1, 1]:
		k.box(Vector3(0.1, 1.15, LENGTH), Vector3(side * 2.55, 0.55, 0), low)
		k.box(Vector3(0.12, 0.05, LENGTH), Vector3(side * 2.54, 1.15, 0), Color("59616c"))
		k.box(Vector3(0.14, 0.12, LENGTH), Vector3(side * 2.5, 0.06, 0), Color("4c535d"))
	k.box(Vector3(0.1, 2.15, LENGTH), Vector3(2.55, 2.2, 0), wall)
	k.build(set_material(), self)

	# Each 12 m stretch: lockers, a classroom door, windows on the left, something on the wall.
	for s in 7:
		var c := MeshKit.new()
		c.at = Transform3D(Basis.IDENTITY, Vector3(0, 0, (s - 3) * 12.0))
		_windows(c)
		for i in 6:
			_locker(c, Vector3(2.3, 0, -5.4 + i * 0.62), Color("62728a") if i != 4 else Color("6e7f77"))
		_door(c, Vector3(2.49, 0, 0.4), "%d" % s)
		match s % 3:
			0:  # vending machine
				c.box(Vector3(0.75, 1.95, 1.0), Vector3(2.12, 0.98, 3.2), Color("39465c"))
				c.box(Vector3(0.02, 1.2, 0.62), Vector3(1.735, 1.15, 3.1), Color("bcd6ff"), Vector3.ZERO, 0.6)
				for row in 4:
					for col in 4:
						c.tube(0.035, 0.035, 0.13, Vector3(1.72, 0.72 + row * 0.28, 2.86 + col * 0.16),
							[Color("b25a50"), Color("5f8f76"), Color("c2a45a"), Color("5a78a8")][(row + col) % 4], Vector3.ZERO, 0.15, 6)
				c.box(Vector3(0.03, 0.16, 0.6), Vector3(1.735, 0.34, 3.1), Color("20262f"))
				c.box(Vector3(0.03, 0.35, 0.14), Vector3(1.735, 1.3, 3.58), Color("8fa3bf"))
			1:  # notice board
				c.box(Vector3(0.05, 1.0, 1.7), Vector3(2.48, 1.85, 3.2), Color("7a6a55"))
				for n in 7:
					c.box(Vector3(0.02, 0.24, 0.18), Vector3(2.445, 1.6 + (n % 2) * 0.42, 2.55 + n * 0.21),
						[Color("d7dbe0"), Color("b9c7b2"), Color("cdbf9a"), Color("b4bfd1")][n % 4], Vector3((n % 3 - 1) * 6, 0, 0))
			2:  # bench and bin
				c.box(Vector3(0.45, 0.06, 1.7), Vector3(2.2, 0.45, 3.3), Color("7a6a55"))
				for z in [2.6, 4.0]:
					c.box(Vector3(0.4, 0.45, 0.06), Vector3(2.2, 0.22, z), Color("4c535d"))
				c.tube(0.19, 0.16, 0.6, Vector3(2.2, 0.3, 4.7), Color("565f6b"))
		c.build(set_material(), self)


## Everything a corridor collects: pipes and vents overhead, posters, clocks, extinguishers, scuffed tiles,
## bags by the wall, and the town outside the windows.
func _clutter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var k := MeshKit.new()
	for side in [-1.9, -1.65, 2.0]:
		k.tube(0.06, 0.06, LENGTH, Vector3(side, 3.08, 0), Color("7b828c"), Vector3(90, 0, 0), 0.0, 8)
	for i in 120:  # scuffs and stray paper on the floor
		var p := Vector3(rng.randf_range(-2.3, 2.3), 0.006, rng.randf_range(-LENGTH / 2, LENGTH / 2))
		if i % 6:
			k.box(Vector3(rng.randf_range(0.05, 0.3), 0.002, 0.015), p, Color("666d78"), Vector3(0, rng.randf() * 180, 0))
		else:
			k.box(Vector3(0.21, 0.004, 0.29), p, Color("cfd3da"), Vector3(0, rng.randf() * 180, 0))
	for n in 14:
		var z := -39.0 + n * 6.0
		k.box(Vector3(0.6, 0.03, 0.6), Vector3(1.3, 3.19, z + 1.0), Color("6d737d"))  # vent
		for slat in 5:
			k.box(Vector3(0.5, 0.01, 0.03), Vector3(1.3, 3.17, z + 0.8 + slat * 0.1), Color("474d56"))
		k.box(Vector3(2.0, 0.06, 0.04), Vector3(1.0, 2.9, z + 2.0), Color("8b929c"))
		for poster in 2:  # posters and notices on the right wall, above the lockers
			k.box(Vector3(0.015, 0.62, 0.46), Vector3(2.49, 2.55, z + poster * 0.6 - 2.2),
				[Color("aab4c4"), Color("b9ad98"), Color("93a89a"), Color("c4b6bc")][(n + poster) % 4], Vector3((n % 3 - 1) * 3, 0, 0))
			for line in 4:
				k.box(Vector3(0.005, 0.025, 0.32 - line * 0.03), Vector3(2.48, 2.7 - line * 0.09, z + poster * 0.6 - 2.2), Color("4f5763"))
		match n % 4:
			0:  # extinguisher
				k.tube(0.09, 0.09, 0.45, Vector3(2.4, 1.45, z), Color("9c3f38"), Vector3.ZERO, 0.0, 10)
				k.limb(Vector3(2.4, 1.68, z), Vector3(2.35, 1.82, z + 0.1), 0.02, 0.015, Color("22262c"))
			1:  # clock
				k.tube(0.24, 0.24, 0.06, Vector3(2.47, 2.55, z), Color("d9dde4"), Vector3(0, 0, 90), 0.1, 20)
				k.box(Vector3(0.01, 0.16, 0.02), Vector3(2.43, 2.62, z), Color("22262c"))
				k.box(Vector3(0.01, 0.02, 0.11), Vector3(2.43, 2.55, z + 0.05), Color("22262c"))
			2:  # backpacks against the wall
				for b in 2:
					var at := Vector3(2.25, 0.22, z + b * 0.55)
					k.ball(Vector3(0.18, 0.26, 0.2), at, [Color("4a5568"), Color("6a4f4a")][b], Vector3(0, 0, -12), 0.0, 10)
					k.ball(Vector3(0.1, 0.12, 0.14), at + Vector3(-0.13, -0.05, 0), Color("39414f"), Vector3.ZERO, 0.0, 8)
			3:  # wet floor sign
				for lean in [-14.0, 14.0]:
					k.box(Vector3(0.34, 0.6, 0.025), Vector3(1.95, 0.3, z + lean * 0.006), Color("c2a84e"), Vector3(lean, 0, 0))
	for i in 90:  # the town beyond the windows
		var z := -42.0 + i * 0.95
		var h := rng.randf_range(0.25, 0.9)
		k.box(Vector3(0.006, h, rng.randf_range(0.5, 0.9)), Vector3(-2.585, 1.15 + h / 2, z), Color("8d9bb0").darkened(rng.randf() * 0.14))
		if i % 3 == 0:
			k.box(Vector3(0.004, 0.06, 0.08), Vector3(-2.58, 1.2 + h * 0.5, z), Color("e8d9a8"), Vector3.ZERO, 0.4)
	k.build(set_material(), self)


## The left wall: tall windows with a flat grey afternoon behind them.
func _windows(c: MeshKit) -> void:
	var wall := Color("9aa1ab")
	c.box(Vector3(0.1, 0.5, 12), Vector3(-2.55, 3.0, 0), wall)
	for i in 3:
		var z := -4.0 + i * 4.0
		c.box(Vector3(0.1, 1.7, 1.2), Vector3(-2.55, 1.95, z - 2.0), wall)
		c.box(Vector3(0.02, 1.6, 2.8), Vector3(-2.6, 1.95, z), Color("c9d6e6"), Vector3.ZERO, 0.42)
		for bar in [-1.4, 0.0, 1.4]:
			c.box(Vector3(0.09, 1.6, 0.06), Vector3(-2.52, 1.95, z + bar), Color("5d6672"))
		c.box(Vector3(0.09, 0.06, 2.8), Vector3(-2.52, 2.2, z), Color("5d6672"))
		c.box(Vector3(0.24, 0.05, 2.9), Vector3(-2.44, 1.15, z), Color("7a838f"))
		c.box(Vector3(0.14, 0.55, 1.6), Vector3(-2.44, 0.5, z), Color("8a929d"))  # radiator
		for r in 8:
			c.box(Vector3(0.05, 0.5, 0.07), Vector3(-2.36, 0.5, z - 0.7 + r * 0.2), Color("9aa2ad"))


func _locker(c: MeshKit, pos: Vector3, color: Color) -> void:
	c.box(Vector3(0.42, 1.9, 0.6), pos + Vector3(0, 1.0, 0), color)
	c.box(Vector3(0.02, 1.8, 0.54), pos + Vector3(-0.215, 1.0, 0), color.lightened(0.08))
	for v in 3:
		c.box(Vector3(0.015, 0.015, 0.3), pos + Vector3(-0.23, 1.62 + v * 0.06, 0), color.darkened(0.4))
	c.box(Vector3(0.03, 0.14, 0.03), pos + Vector3(-0.235, 1.05, 0.19), Color("c3cbd6"))


func _door(c: MeshKit, pos: Vector3, _number: String) -> void:
	c.box(Vector3(0.1, 2.4, 1.3), pos + Vector3(0, 1.2, 0), Color("4f5763"))
	c.box(Vector3(0.08, 2.25, 1.1), pos + Vector3(-0.03, 1.13, 0), Color("6e6258"))
	c.box(Vector3(0.02, 0.75, 0.22), pos + Vector3(-0.08, 1.6, 0.22), Color("c9d6e6"), Vector3.ZERO, 0.3)
	c.ball(Vector3.ONE * 0.045, pos + Vector3(-0.11, 1.05, -0.42), Color("b8bfc9"))
	c.box(Vector3(0.03, 0.16, 0.34), pos + Vector3(-0.06, 2.55, 0), Color("39465c"))


func _on_line_started(speaker: String) -> void:
	super(speaker)
	var side: float = {"Amoras": 1.0, "Momoras": -1.0}.get(speaker, 0.0)
	var close := randf() < 0.6
	cam_goal = Vector3(side * 0.9, 1.6, -2.5) if close else Vector3(-side * 0.7, 1.75, -3.5)
	aim_goal = Vector3(side * 0.32, 1.45 if speaker == "Momoras" else 1.28, 0) if close else Vector3(0, 1.3, 0)


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var k := 1.0 - exp(-2.0 * delta)
	cam_offset = cam_offset.lerp(cam_goal, k)
	aim = aim.lerp(aim_goal, k)
	var sway := Vector3(sin(t * 0.9) * 0.025, sin(t * 1.7) * 0.015, 0)  # someone is holding this camera
	camera.look_at_from_position(walkers.position + cam_offset + sway, walkers.position + aim)
	for i in 3:
		lamps[i].position = Vector3(0, 2.8, snappedf(walkers.position.z, 4.0) + (i - 1) * 4.0 + 2.0)
