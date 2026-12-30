class_name Village
extends RefCounted
## Builds Emberfall's scenery for emberfall.gd: roads, the tall bell tower, teapot and bedframe houses, lamps,
## the props, villagers, the hedge round the village and the gate.
## Each building is one MeshKit mesh plus an invisible collider (town.solid).

const LIVE_HOUSES := [Color("e8877c"), Color("7cc7b6"), Color("eebd62"), Color("ae93e0")]
# Walkable edge of the village, clockwise from the east side of the gate (x, z).
const BOUNDARY := [Vector2(16, -22), Vector2(33, -14), Vector2(36, 8), Vector2(31, 30), Vector2(12, 37),
	Vector2(-12, 37), Vector2(-31, 30), Vector2(-36, 8), Vector2(-33, -14), Vector2(-16, -22)]
const GREY_HOUSE := Color("9a978f")
const WOOD := Color("7a5a40")
const WINDOW := Color("ffcf86")
const TALL := 11.0  # extra height of the bell tower, so it is seen from everywhere


static func build(town: PrologueScene) -> void:
	_paths(town)
	_bell_tower(town)
	var angles := [45, 90, 135, 225, 270, 315]  # 0 = entrance (south), 180 = gate (north)
	for i in angles.size():
		var a := deg_to_rad(angles[i])
		var pos := Vector3(sin(a), 0, cos(a)) * 12.0
		var dying := i in [1, 4]
		var color: Color = GREY_HOUSE if dying else LIVE_HOUSES[i % LIVE_HOUSES.size()]
		if i % 2 == 0:
			_teapot_house(town, pos, angles[i] + 180, color, (i - 2.5) * 2.0, dying)
		else:
			_bedframe_house(town, pos, angles[i] + 180, color, (2.5 - i) * 1.6, dying)
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		_lamp(town, Vector3(sin(a), 0, cos(a)) * 7.5, i)
	# The wider village: houses along the paths, and more rooftops beyond the hedge.
	var i := 0
	for spot in [Vector2(-24, -8), Vector2(-28, 10), Vector2(-21, 25), Vector2(-8, 30), Vector2(11, 29), Vector2(23, 22),
			Vector2(29, 7), Vector2(25, -10), Vector2(-15, 19), Vector2(16, 17),
			Vector2(-47, -6), Vector2(-45, 24), Vector2(-24, 48), Vector2(18, 50), Vector2(44, 30), Vector2(48, 2), Vector2(40, -24), Vector2(-40, -26)]:
		var pos := Vector3(spot.x, 0, spot.y)
		var facing := rad_to_deg(atan2(-pos.x, -pos.z))
		var dying := i % 7 == 3
		var color: Color = GREY_HOUSE if dying else LIVE_HOUSES[i % LIVE_HOUSES.size()]
		if i % 2:
			_teapot_house(town, pos, facing, color, sin(i * 2.3) * 4.0, dying)
		else:
			_bedframe_house(town, pos, facing, color, sin(i * 1.7) * 3.5, dying)
		i += 1
	i = 1
	for spot in [Vector2(-18, 3), Vector2(19, 9), Vector2(-4, 24), Vector2(5, 34), Vector2(-27, -2), Vector2(27, -2), Vector2(-4, -15), Vector2(4, 22)]:
		_lamp(town, Vector3(spot.x, 0, spot.y), i, false)  # no light: the ground can only take a few
		i += 1
	_props(town)
	_signpost(town, Vector3(5.6, 0, 11), 80.0)
	_signpost(town, Vector3(-3.6, 0, -13), -65.0)
	_signpost(town, Vector3(-11, 0, 3.6), 10.0)
	Vista.villagers(town, [[Vector3(-20, 0, 6), Vector3(-9, 0, 13)], [Vector3(18, 0, 6), Vector3(21, 0, 15)],
		[Vector3(-19, 0, -10), Vector3(-16, 0, 4)], [Vector3(6, 0, 25), Vector3(17, 0, 24)],
		[Vector3(19, 0, -8), Vector3(14, 0, 8)], [Vector3(-14, 0, 27), Vector3(-3, 0, 21)]])
	var bulbs: Array = []
	for n in 14:
		bulbs.append(Vector3(sin(n * 2.4) * (10.0 + n * 1.3), 4.0 + (n % 4), cos(n * 2.4) * (10.0 + n * 1.3)))
	Vista.lanterns(town, bulbs)


## Winding roads out from the bell tower.
static func _paths(town: PrologueScene) -> void:
	var mat: Material = town.greywether.make_drainable(town.ground_material(Color("cfa67c"), Color("b98e68"), 0.6))
	var roads := [
		[Vector3(0, 0, 2), Vector3(1.2, 0, 12), Vector3(-0.8, 0, 22), Vector3(2, 0, 34), Vector3(-3, 0, 52), Vector3(4, 0, 80), Vector3(-8, 0, 130)],
		[Vector3(0, 0, -2), Vector3(0.3, 0, -11), Vector3(0, 0, -21), Vector3(0, 0, -30)],
		[Vector3(2, 0, 1), Vector3(11, 0, 6), Vector3(19, 0, 12), Vector3(26, 0, 14), Vector3(36, 0, 8), Vector3(60, 0, 14), Vector3(100, 0, -6)],
		[Vector3(-2, 0, 1), Vector3(-10, 0, -3), Vector3(-19, 0, -1), Vector3(-25, 0, 6), Vector3(-36, 0, 10), Vector3(-62, 0, 2), Vector3(-105, 0, 22)],
		[Vector3(-0.5, 0, 14), Vector3(-9, 0, 20), Vector3(-15, 0, 26), Vector3(-25, 0, 22)],
		[Vector3(0.5, 0, 18), Vector3(9, 0, 23), Vector3(18, 0, 26), Vector3(26, 0, 17)],
	]
	for i in roads.size():
		Vista.path(town, roads[i], 3.6 if i < 4 else 2.4, mat, town.land)
	# A small round square at the tower's foot.
	var ring: Array = []
	for i in 17:
		ring.append(Vector3(sin(TAU * i / 16.0) * 5.0, 0.004, cos(TAU * i / 16.0) * 5.0))
	Vista.path(town, ring, 4.4, mat, town.land)
	_cobbles(town, roads)


## A well, market stalls, benches and crates: things a village has lying about.
static func _props(town: PrologueScene) -> void:
	var k := MeshKit.new()
	var wood := WOOD
	var well := Vector3(-13, 0, 9)
	k.tube(1.1, 1.2, 0.9, well + Vector3(0, 0.45, 0), Color("b8a595"), Vector3.ZERO, 0.0, 16)
	k.tube(0.85, 0.85, 0.05, well + Vector3(0, 0.88, 0), Color("4a6a80"))
	for side in [-1.0, 1.0]:
		k.box(Vector3(0.16, 2.2, 0.16), well + Vector3(side * 1.0, 1.4, 0), wood)
	k.prism(Vector3(2.8, 0.8, 1.8), well + Vector3(0, 2.8, 0), Color("b0583c"))
	k.tube(0.16, 0.13, 0.28, well + Vector3(0.2, 1.7, 0), wood.darkened(0.2))
	for stall in [[Vector3(12, 0, 12), Color("e8877c")], [Vector3(-18, 0, 14), Color("7cc7b6")], [Vector3(21, 0, -1), Color("eebd62")]]:
		var at: Vector3 = stall[0]
		k.box(Vector3(2.4, 0.14, 1.1), at + Vector3(0, 0.9, 0), wood)
		for x in [-1.15, 1.15]:
			for z in [-0.5, 0.5]:
				k.box(Vector3(0.12, 2.3, 0.12), at + Vector3(x, 1.15, z), wood.darkened(0.15))
		for s in 6:
			k.box(Vector3(0.45, 0.06, 1.5), at + Vector3(-1.12 + s * 0.45, 2.4, 0), stall[1] if s % 2 else Color("f6ead6"), Vector3(14, 0, 0))
		for f in 14:
			k.ball(Vector3.ONE * 0.13, at + Vector3(-0.95 + (f % 7) * 0.3, 1.06, -0.2 + (f / 7) * 0.32),
				[Color("ff9f1c"), Color("d95a4a"), Color("a8c060")][f % 3], Vector3.ZERO, 0.0, 7)
		k.box(Vector3(0.6, 0.55, 0.6), at + Vector3(1.75, 0.28, 0.2), wood.lightened(0.1), Vector3(0, 18, 0))
		k.box(Vector3(0.45, 0.4, 0.45), at + Vector3(1.8, 0.76, 0.2), wood, Vector3(0, -12, 0))
	for bench in [[Vector3(-6, 0, 12.5), 30.0], [Vector3(7, 0, 12), -35.0], [Vector3(-7.5, 0, -6), 130.0], [Vector3(24, 0, 17), -100.0]]:
		var b := Basis(Vector3.UP, deg_to_rad(bench[1]))
		var at: Vector3 = bench[0]
		k.box(Vector3(1.7, 0.1, 0.5), at + Vector3(0, 0.45, 0), wood.lightened(0.12), Vector3(0, bench[1], 0))
		k.box(Vector3(1.7, 0.4, 0.08), at + b * Vector3(0, 0.82, -0.26), wood.lightened(0.06), Vector3(0, bench[1], 0))
		for x in [-0.7, 0.7]:
			k.box(Vector3(0.1, 0.45, 0.44), at + b * Vector3(x, 0.22, 0), wood.darkened(0.2), Vector3(0, bench[1], 0))
	# Strings of little lights across the roads.
	for span in [[Vector3(-4, 6.0, 22), Vector3(5, 6.0, 22)], [Vector3(14, 3.6, 6), Vector3(14, 3.6, 14)], [Vector3(-14, 3.6, -6), Vector3(-12, 3.6, 2)]]:
		var a: Vector3 = span[0]
		var z: Vector3 = span[1]
		for end in [a, z]:
			k.limb(Vector3(end.x, 0, end.z), end, 0.09, 0.06, wood)
		for n in 9:
			var p := a.lerp(z, n / 8.0) + Vector3.DOWN * sin(n / 8.0 * PI) * 0.55
			k.ball(Vector3.ONE * 0.1, p, [Color("ffd27a"), Color("ff9fbf"), Color("9fe0c8")][n % 3], Vector3.ZERO, 0.8, 7)
	k.build(town.set_material(), town)
	var block := CylinderShape3D.new()
	block.radius = 1.2
	block.height = 2.0
	town.solid(block, well + Vector3(0, 1, 0))


static func _cobbles(town: PrologueScene, roads: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var k := MeshKit.new()
	k.ball(Vector3(0.24, 0.035, 0.19), Vector3.ZERO, Color("c2a184"), Vector3.ZERO, 0.0, 7)
	var spots: Array[Transform3D] = []
	for road: Array in roads:
		for i in road.size() - 1:
			var a: Vector3 = road[i]
			var b: Vector3 = road[i + 1]
			for s in int(minf((b - a).length(), 40.0) * 1.6):
				var side := (b - a).normalized().cross(Vector3.UP) * rng.randf_range(-1.3, 1.3)
				var p := a.lerp(b, rng.randf()) + side
				if Vector2(p.x, p.z).length() < 60.0:
					spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.6, 1.3)), Vector3(p.x, 0.045, p.z)))
	town.scatter(k.to_mesh(), spots, town.set_material()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _bell_tower(town: PrologueScene) -> void:
	var k := MeshKit.new()
	var stone := Color("cdb39a")
	var dark := Color("a98d76")
	k.box(Vector3(3.5, 0.5, 3.5), Vector3(0, 0.25, 0), dark)
	k.box(Vector3(3, 9, 3), Vector3(0, 4.5, 0), stone)
	for y in 15:  # corner stones
		for x in [-1.5, 1.5]:
			for z in [-1.5, 1.5]:
				k.box(Vector3(0.5 if y % 2 else 0.34, 0.5, 0.34 if y % 2 else 0.5), Vector3(x * 0.95, 0.9 + y * 0.56, z * 0.95), dark.lightened(0.1 * (y % 3)))
	for i in 22:  # odd stones in the walls
		var side := i % 4
		var b := Basis(Vector3.UP, side * PI / 2)
		k.box(Vector3(0.5, 0.26, 0.06), b * Vector3(sin(i * 2.7) * 0.85, 1.2 + fposmod(i * 1.37, 7.2), 1.5), stone.darkened(0.08 + 0.05 * (i % 3)), Vector3(0, side * 90, 0))
	k.box(Vector3(1.3, 2.1, 0.12), Vector3(0, 1.25, 1.5), dark)
	k.box(Vector3(1.05, 1.9, 0.12), Vector3(0, 1.15, 1.54), Color("6b4a35"))
	for x in [-0.33, 0.0, 0.33]:
		k.box(Vector3(0.03, 1.85, 0.02), Vector3(x, 1.15, 1.61), Color("553a2a"))
	k.ball(Vector3.ONE * 0.06, Vector3(0.36, 1.1, 1.63), Color("c79a45"))
	for side in 4:
		var b := Basis(Vector3.UP, side * PI / 2)
		for y in [3.6, 6.6]:
			k.box(Vector3(0.62, 1.0, 0.1), b * Vector3(0, y, 1.48), dark, Vector3(0, side * 90, 0))
			k.box(Vector3(0.42, 0.8, 0.12), b * Vector3(0, y, 1.5), WINDOW, Vector3(0, side * 90, 0), 0.6)
			k.box(Vector3(0.04, 0.8, 0.14), b * Vector3(0, y, 1.5), dark, Vector3(0, side * 90, 0))
	k.box(Vector3(3.3, 0.3, 3.3), Vector3(0, 9.05, 0), dark)
	k.box(Vector3(2.7, TALL, 2.7), Vector3(0, 9.0 + TALL / 2, 0), stone.lightened(0.04))  # the long neck
	for side in 4:
		var b := Basis(Vector3.UP, side * PI / 2)
		for y in [11.6, 15.0, 18.2]:
			k.box(Vector3(0.55, 1.2, 0.1), b * Vector3(0, y, 1.34), dark, Vector3(0, side * 90, 0))
			k.box(Vector3(0.36, 1.0, 0.12), b * Vector3(0, y, 1.36), WINDOW, Vector3(0, side * 90, 0), 0.6)
		k.tube(0.85, 0.85, 0.1, b * Vector3(0, 9.0 + TALL - 1.0, 1.36), Color("f3e6c8"), Vector3(90, side * 90, 0), 0.3, 24)  # clock faces
		k.box(Vector3(0.07, 0.6, 0.03), b * Vector3(0, 9.0 + TALL - 0.75, 1.43), Color("4a3226"), Vector3(0, side * 90, 0))
		k.box(Vector3(0.45, 0.07, 0.03), b * Vector3(0.18, 9.0 + TALL - 1.0, 1.43), Color("4a3226"), Vector3(0, side * 90, 0))
	k.box(Vector3(3.7, 0.35, 3.7), Vector3(0, 9.15 + TALL, 0), dark)
	for x in [-1.4, 1.4]:
		for z in [-1.4, 1.4]:
			k.box(Vector3(0.4, 2.6, 0.4), Vector3(x, 10.55 + TALL, z), stone)
	k.box(Vector3(3.8, 0.35, 3.8), Vector3(0, 11.95 + TALL, 0), dark)
	k.limb(Vector3(-1.4, 11.55 + TALL, 0), Vector3(1.4, 11.55 + TALL, 0), 0.09, 0.09, WOOD)
	k.add(_cone_mesh(2.9, 2.9, 4), Transform3D(Basis(Vector3.UP, PI / 4), Vector3(0, 13.5 + TALL, 0)), Color("b0583c"))
	k.add(_cone_mesh(3.1, 0.5, 4), Transform3D(Basis(Vector3.UP, PI / 4), Vector3(0, 12.35 + TALL, 0)), Color("8f432d"))
	k.ball(Vector3.ONE * 0.16, Vector3(0, 15.05 + TALL, 0), Color("c79a45"))
	k.build(town.set_material(), town)

	var b := MeshKit.new()  # the bell hangs by itself so it can swing a little
	var bronze := Color("b98a3e")
	b.tube(0.28, 0.5, 0.55, Vector3(0, -0.55, 0), bronze, Vector3.ZERO, 0.0, 18)
	b.tube(0.5, 0.8, 0.45, Vector3(0, -1.05, 0), bronze, Vector3.ZERO, 0.0, 18)
	b.torus(0.7, 0.88, Vector3(0, -1.28, 0), bronze.darkened(0.2))
	b.ball(Vector3(0.3, 0.2, 0.3), Vector3(0, -0.28, 0), bronze)
	b.torus(0.46, 0.55, Vector3(0, -0.82, 0), bronze.lightened(0.2))
	b.limb(Vector3(0, -0.4, 0), Vector3(0, -1.42, 0), 0.03, 0.09, Color("5a4632"))
	var bell := b.build(MeshKit.toon(0.5), town)
	bell.position = Vector3(0, 11.5 + TALL, 0)
	var swing := bell.create_tween().set_loops()
	swing.tween_property(bell, "rotation_degrees:z", 5.0, 2.2).set_trans(Tween.TRANS_SINE)
	swing.tween_property(bell, "rotation_degrees:z", -5.0, 2.2).set_trans(Tween.TRANS_SINE)

	var block := BoxShape3D.new()
	block.size = Vector3(3, 10 + TALL, 3)
	town.solid(block, Vector3(0, (10 + TALL) / 2, 0))


static func _teapot_house(town: PrologueScene, pos: Vector3, facing: float, color: Color, lean: float, dying: bool) -> void:
	var k := MeshKit.new()
	var trim := color.darkened(0.22)
	k.tube(2.0, 2.2, 0.35, Vector3(0, 0.17, 0), Color("a98d76"), Vector3.ZERO, 0.0, 20)
	k.ball(Vector3(2.35, 1.95, 2.35), Vector3(0, 1.95, 0), color, Vector3.ZERO, 0.0, 28)
	k.torus(2.22, 2.46, Vector3(0, 1.9, 0), trim)
	for i in 10:  # painted dots around the belly
		var a := TAU * (i + 0.5) / 10.0
		k.ball(Vector3(0.16, 0.16, 0.06), Vector3(sin(a) * 2.28, 2.45, cos(a) * 2.28), color.lightened(0.45), Vector3(-12, rad_to_deg(a), 0), 0.0, 8)
	k.tube(1.05, 1.55, 0.5, Vector3(0, 3.75, 0), trim, Vector3.ZERO, 0.0, 22)          # lid = roof
	k.ball(Vector3(1.15, 0.5, 1.15), Vector3(0, 3.98, 0), color.lightened(0.1), Vector3.ZERO, 0.0, 20)
	k.ball(Vector3.ONE * 0.28, Vector3(0, 4.6, 0), trim)
	k.limb(Vector3(1.9, 1.5, 0), Vector3(2.9, 2.5, 0), 0.5, 0.3, color)                    # spout
	k.limb(Vector3(2.9, 2.5, 0), Vector3(3.35, 3.2, 0), 0.3, 0.24, color)
	k.torus(0.2, 0.32, Vector3(3.38, 3.26, 0), trim, Vector3(0, 0, -30))
	for i in 8:                                                                               # handle
		var a := lerpf(-1.3, 1.3, i / 7.0)
		var b := lerpf(-1.3, 1.3, (i + 1) / 7.0)
		if i < 7:
			k.limb(Vector3(-2.05 - cos(a) * 1.1, 2.1 + sin(a) * 1.05, 0), Vector3(-2.05 - cos(b) * 1.1, 2.1 + sin(b) * 1.05, 0), 0.17, 0.17, trim)
	k.tube(0.2, 0.24, 1.1, Vector3(-0.9, 4.3, -0.7), Color("8f6a58"))                        # chimney
	k.tube(0.28, 0.28, 0.14, Vector3(-0.9, 4.85, -0.7), Color("6f4f42"))
	_door(k, Vector3(0, 0.3, 2.12), Color("6b4a35"))
	for x in [-1.15, 1.15]:
		_round_window(k, Vector3(x, 2.15, 1.98), x * 26, dying)
	k.box(Vector3(1.5, 0.08, 0.7), Vector3(0, 2.15, 2.5), trim, Vector3(18, 0, 0))            # awning
	_pots(k, Vector3(-1.0, 0, 2.7), dying)
	_house(town, k, pos, facing, lean)
	var block := CylinderShape3D.new()
	block.radius = 2.3
	block.height = 4.0
	town.solid(block, pos + Vector3(0, 2, 0))
	if not dying:
		_smoke(town, pos + Basis(Vector3.UP, deg_to_rad(facing)) * Vector3(-0.9, 5.1, -0.7))


static func _bedframe_house(town: PrologueScene, pos: Vector3, facing: float, color: Color, lean: float, dying: bool) -> void:
	var k := MeshKit.new()
	k.box(Vector3(3.5, 0.35, 4.3), Vector3(0, 0.25, 0), WOOD.darkened(0.2))
	k.box(Vector3(3.3, 2.1, 4.0), Vector3(0, 1.45, 0), Color("e6d3ba") if not dying else Color("b5b1a8"))
	for x in [-1.1, 1.1]:  # beams
		k.box(Vector3(0.12, 2.1, 0.05), Vector3(x * 1.35, 1.45, 2.01), WOOD)
	k.box(Vector3(3.3, 0.12, 0.05), Vector3(0, 2.05, 2.01), WOOD)
	for side in [-1.0, 1.0]:  # side walls: beams and a window
		for z in [-1.0, 1.0]:
			k.box(Vector3(0.05, 2.1, 0.12), Vector3(side * 1.66, 1.45, z), WOOD)
		k.box(Vector3(0.05, 0.12, 4.0), Vector3(side * 1.66, 2.05, 0), WOOD)
		k.box(Vector3(0.08, 0.85, 0.85), Vector3(side * 1.67, 1.45, 0), WOOD)
		k.box(Vector3(0.1, 0.66, 0.66), Vector3(side * 1.68, 1.45, 0), WINDOW if not dying else Color("4e5158"), Vector3.ZERO, 0.0 if dying else 0.62)
		k.box(Vector3(0.12, 0.05, 0.66), Vector3(side * 1.68, 1.45, 0), WOOD)
		k.box(Vector3(0.12, 0.66, 0.05), Vector3(side * 1.68, 1.45, 0), WOOD)
	for x in [-1.75, 1.75]:
		for z in [-2.15, 2.15]:  # bedposts
			k.tube(0.13, 0.16, 4.5 if z < 0 else 3.7, Vector3(x, 2.25 if z < 0 else 1.85, z), WOOD)
			for y in [0.7, 1.9, 3.1]:
				k.torus(0.12, 0.22, Vector3(x, y, z), WOOD.darkened(0.15))
			k.ball(Vector3.ONE * 0.22, Vector3(x, 4.65 if z < 0 else 3.85, z), WOOD.lightened(0.12))
	k.box(Vector3(3.5, 1.9, 0.16), Vector3(0, 3.35, -2.15), WOOD)                            # headboard
	k.tube(1.75, 1.75, 0.16, Vector3(0, 4.2, -2.15), WOOD, Vector3(90, 0, 0), 0.0, 24)
	k.tube(1.35, 1.35, 0.2, Vector3(0, 4.2, -2.15), color.darkened(0.15), Vector3(90, 0, 0), 0.0, 24)
	k.ball(Vector3(2.05, 0.5, 2.5), Vector3(0, 2.6, 0.1), Color("efe6d8") if not dying else Color("bdb9b0"), Vector3.ZERO, 0.0, 20)  # mattress
	for x in 5:  # patchwork quilt = roof
		for z in 5:
			var p := Vector3((x - 2) * 0.82, 0, (z - 2) * 0.82 + 0.75)
			var drop := pow(absf(p.x) / 1.9, 2) * 0.42 + pow(maxf(p.z - 0.9, 0.0) / 1.6, 2) * 0.4
			k.box(Vector3(0.84, 0.16, 0.84), Vector3(p.x, 3.12 - drop, p.z), [color, color.lightened(0.28), color.darkened(0.14)][(x * 2 + z * 3) % 3],
				Vector3(maxf(p.z - 0.9, 0.0) * 18, 0, -p.x * 13))
	k.ball(Vector3(1.15, 0.36, 0.55), Vector3(0, 3.35, -1.5), Color("faf4ea") if not dying else Color("c5c1b8"), Vector3(-14, 0, 0))   # pillow
	k.box(Vector3(0.45, 1.3, 0.45), Vector3(1.05, 4.0, -1.2), Color("8f6a58"))                # chimney
	k.box(Vector3(0.6, 0.14, 0.6), Vector3(1.05, 4.68, -1.2), Color("6f4f42"))
	_door(k, Vector3(0, 0.35, 2.02), Color("6b4a35"))
	for x in [-1.05, 1.05]:
		k.box(Vector3(0.72, 0.72, 0.08), Vector3(x, 1.5, 2.02), WOOD)
		k.box(Vector3(0.56, 0.56, 0.1), Vector3(x, 1.5, 2.03), WINDOW if not dying else Color("4e5158"), Vector3.ZERO, 0.0 if dying else 0.62)
		k.box(Vector3(0.05, 0.56, 0.12), Vector3(x, 1.5, 2.03), WOOD)
		k.box(Vector3(0.56, 0.05, 0.12), Vector3(x, 1.5, 2.03), WOOD)
	_pots(k, Vector3(1.05, 0, 2.6), dying)
	_house(town, k, pos, facing, lean)
	var block := BoxShape3D.new()
	block.size = Vector3(3.6, 4, 4.4)
	town.solid(block, pos + Vector3(0, 2, 0)).rotation_degrees.y = facing
	if not dying:
		_smoke(town, pos + Basis(Vector3.UP, deg_to_rad(facing)) * Vector3(1.05, 4.9, -1.2))


## Turned to face the plaza and leaning a little: the village is crooked.
static func _house(town: PrologueScene, k: MeshKit, pos: Vector3, facing: float, lean: float) -> void:
	var mi := k.build(town.set_material(), town)
	mi.position = pos
	mi.rotation_degrees = Vector3(0, facing, lean)


static func _door(k: MeshKit, at: Vector3, color: Color) -> void:
	k.box(Vector3(1.12, 1.75, 0.1), at + Vector3(0, 0.87, 0), color.darkened(0.25))
	k.box(Vector3(0.94, 1.62, 0.14), at + Vector3(0, 0.82, 0.01), color)
	for x in [-0.2, 0.2]:
		k.box(Vector3(0.025, 1.55, 0.02), at + Vector3(x, 0.82, 0.09), color.darkened(0.2))
	k.ball(Vector3.ONE * 0.055, at + Vector3(0.34, 0.8, 0.11), Color("c79a45"))
	k.box(Vector3(1.3, 0.12, 0.45), at + Vector3(0, -0.1, 0.25), Color("a98d76"))


static func _round_window(k: MeshKit, at: Vector3, yaw: float, dying: bool) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	k.tube(0.4, 0.4, 0.12, at, WOOD, Vector3(90, yaw, 0), 0.0, 18)
	k.tube(0.31, 0.31, 0.16, at, WINDOW if not dying else Color("4e5158"), Vector3(90, yaw, 0), 0.0 if dying else 0.62, 18)
	k.box(Vector3(0.05, 0.6, 0.03), at + b * Vector3(0, 0, 0.09), WOOD, Vector3(0, yaw, 0))
	k.box(Vector3(0.6, 0.05, 0.03), at + b * Vector3(0, 0, 0.09), WOOD, Vector3(0, yaw, 0))


static func _pots(k: MeshKit, at: Vector3, dying: bool) -> void:
	for i in 2:
		var p := at + Vector3(i * 0.42 - 0.2, 0, 0.1 * i)
		k.tube(0.16, 0.12, 0.26, p + Vector3(0, 0.13, 0), Color("b5654a"))
		for f in 4:
			var a := f * 1.7 + i
			var tip := p + Vector3(sin(a) * 0.12, 0.48 + 0.05 * (f % 2), cos(a) * 0.12)
			k.limb(p + Vector3(0, 0.24, 0), tip, 0.014, 0.012, Color("6a8a45") if not dying else Color("7d7a72"), 0.0, 5)
			k.ball(Vector3(0.07, 0.05, 0.07), tip, [Color("ff8fa8"), Color("ffd45a")][i] if not dying else Color("98948c"), Vector3.ZERO, 0.0, 7)


## A crooked lamp post with a warm pool of light under it.
static func _lamp(town: PrologueScene, pos: Vector3, i: int, lit := true) -> void:
	var k := MeshKit.new()
	var iron := Color("4f4038")
	var kink := Vector3(0.14 if i % 2 else -0.12, 1.5, 0.08)
	var top := Vector3(-0.05 if i % 2 else 0.1, 2.65, 0)
	k.tube(0.16, 0.22, 0.22, Vector3(0, 0.11, 0), iron)
	k.limb(Vector3.ZERO, kink, 0.08, 0.065, iron)
	k.limb(kink, top, 0.065, 0.055, iron)
	k.tube(0.1, 0.17, 0.06, top + Vector3(0, 0.02, 0), iron)
	k.tube(0.2, 0.13, 0.36, top + Vector3(0, 0.23, 0), Color("f5a94a"), Vector3.ZERO, 0.32, 8)
	k.tube(0.03, 0.27, 0.2, top + Vector3(0, 0.5, 0), iron, Vector3.ZERO, 0.0, 8)
	k.ball(Vector3.ONE * 0.05, top + Vector3(0, 0.63, 0), iron)
	var mi := k.build(town.set_material(), town)
	mi.position = pos
	mi.rotation_degrees.z = 3.0 if i % 2 else -3.5
	if lit:
		town.omni(pos + top + Vector3(0, 0.1, 0), Color("ffb866"), 1.5, 6.5)


## A crooked post with two arrow boards pointing different ways (no lettering).
static func _signpost(town: PrologueScene, pos: Vector3, yaw: float) -> void:
	var k := MeshKit.new()
	k.tube(0.07, 0.11, 2.1, Vector3(0, 1.05, 0), WOOD.darkened(0.2), Vector3.ZERO, 0.0, 8)
	k.ball(Vector3.ONE * 0.13, Vector3(0, 2.14, 0), Color("b0583c"))
	for board in [[1.82, 1.0, Color("e8c48a")], [1.42, -1.0, Color("c98f62")]]:
		var y: float = board[0]
		var s: float = board[1]
		k.box(Vector3(0.8, 0.28, 0.07), Vector3(s * 0.4, y, 0), board[2])
		for z in [-0.036, 0.036]:
			k.quad(Vector3(s * 0.8, y + 0.2, z), Vector3(s * 1.08, y, z), Vector3(s * 0.8, y - 0.2, z), Vector3(s * 0.8, y, z), board[2])
	var mi := k.build(town.set_material(), town)
	mi.position = pos
	mi.rotation_degrees = Vector3(0, yaw, 3.0)


static func _smoke(town: PrologueScene, pos: Vector3) -> void:
	var p := Fx.particles(Color(1.0, 0.93, 0.87, 0.34), 9, 4.5, 0.9, false)
	p.gravity = Vector3(0.12, 0.22, 0)
	p.direction = Vector3.UP
	p.spread = 12.0
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.4
	p.position = pos
	town.add_child(p)


## The village's edge (roots, rocks and flowering grass, far wider than the old fence) and the north gate, which
## sits `radius` from the tower. Returns the gate's two doors (hinged at the posts).
static func hedge_and_gate(town: PrologueScene, radius: float, half_width: float) -> Array[Node3D]:
	var gate_z := -sqrt(radius * radius - half_width * half_width)
	var points: Array = [Vector3(half_width, 0, gate_z)]
	for p in BOUNDARY:
		points.append(Vector3(p.x, 0, p.y))
	points.append(Vector3(-half_width, 0, gate_z))
	Vista.hedge(town, points)
	var body := StaticBody3D.new()
	body.collision_layer = 4  # characters bump into it, the camera looks over it
	town.add_child(body)
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(a.distance_to(b) + 0.6, 3.0, 1.2)
		cs.shape = box
		cs.position = (a + b) / 2.0 + Vector3(0, 1.5, 0)
		cs.rotation.y = atan2(-(b.z - a.z), b.x - a.x)
		body.add_child(cs)
	var k := MeshKit.new()
	var wood := Color("6b4a35")
	for x in [-half_width, half_width]:
		k.box(Vector3(0.45, 3.7, 0.45), Vector3(x, 1.85, gate_z), wood)
		k.box(Vector3(0.6, 0.2, 0.6), Vector3(x, 0.1, gate_z), wood.darkened(0.2))
		k.limb(Vector3(x, 2.9, gate_z), Vector3(x * 0.6, 3.5, gate_z), 0.09, 0.09, wood)
		k.tube(0.12, 0.09, 0.24, Vector3(x, 3.05, gate_z + 0.42), Color("f5a94a"), Vector3.ZERO, 0.32, 8)
		k.box(Vector3(0.05, 0.05, 0.4), Vector3(x, 3.25, gate_z + 0.3), wood)
	k.box(Vector3(half_width * 2 + 1.2, 0.4, 0.55), Vector3(0, 3.65, gate_z), wood, Vector3(0, 0, 1.5))
	k.add(_cone_mesh(0.9, 0.6, 4), Transform3D(Basis(Vector3.UP, PI / 4).scaled(Vector3(half_width * 1.1, 1, 0.8)), Vector3(0, 4.15, gate_z)), Color("b0583c"))
	k.build(town.set_material(), town)
	town.omni(Vector3(0, 2.8, gate_z + 0.9), Color("ffb866"), 1.2, 5.0)
	var doors: Array[Node3D] = []
	for side in [-1, 1]:
		var d := MeshKit.new()
		for i in 5:
			d.box(Vector3(half_width / 5 - 0.03, 2.3 + 0.12 * sin(i * 1.4), 0.1), Vector3(-side * half_width * (i + 0.5) / 5, 1.22, 0), Color("8a6a48").darkened(0.07 * (i % 2)))
		for y in [0.6, 1.9]:
			d.box(Vector3(half_width - 0.1, 0.16, 0.16), Vector3(-side * half_width / 2, y, 0), wood)
		var hinge := d.build(town.set_material(), town)
		hinge.position = Vector3(side * half_width, 0, gate_z)
		doors.append(hinge)
	return doors


static func _cone_mesh(radius: float, height: float, sides: int) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = sides
	m.rings = 0
	return m
