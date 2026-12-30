class_name Vista
extends RefCounted
## Scenery that makes a set feel like part of a huge world: far landmarks, natural hedges, winding paths, light
## shafts, birds, lanterns, villagers. Nothing here collides.
## Far things are unshaded and ignore fog (the fog would erase them at 300 m), with the haze baked into their colours.

const HAZE := Color("f3bd9e")
static var haze_color := HAZE


## The horizon: hills all round, the dark Spire to the north, teapot mountains, dream trees, giant sunflowers,
## floating islands and the sleeping sun. Each group is one mesh.
static func horizon(set_: PrologueScene, seed := 7, sun_at := Vector3(-190, 120, -440), far_spire := true) -> void:
	var spec := VisualSpec.area_spec(set_.area_name())  # the haze is baked in, so it has to follow the sky here
	haze_color = VisualSpec.pick(spec, "horizon_haze", VisualSpec.pick(spec, "sky_horizon", HAZE))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var hills := MeshKit.new()  # hides where the ground ends
	for ring in [[455.0, 64, 0.74, 34.0, 66.0], [345.0, 44, 0.5, 14.0, 34.0]]:
		for i in ring[1]:
			var a: float = TAU * (i + rng.randf() * 0.7) / ring[1]
			var r: float = ring[0] + rng.randf_range(-18, 18)
			hills.ball(Vector3(rng.randf_range(45, 80), rng.randf_range(ring[3], ring[4]), 40),
				Vector3(sin(a) * r, -4, cos(a) * r), _far(Color("9a7a86").lerp(Color("8c8a62"), rng.randf()), ring[2]),
				Vector3(0, rad_to_deg(a), 0), 0.0, 16)
	_still(set_, hills)

	var spire := MeshKit.new()  # where the road ends, far to the north
	var dark := _far(Color("3b2a55"), 0.3)
	var at := Vector3(70, 0, -430)
	spire.tube(3.0, 24.0, 190.0, at + Vector3(0, 95, 0), dark, Vector3.ZERO, 0.0, 10)
	spire.cone(at + Vector3(0, 185, 0), at + Vector3(0, 250, 0), 5.0, dark)
	for side in [-1, 1]:
		spire.cone(at + Vector3(side * 18, 0, 6), at + Vector3(side * 26, 100 + side * 14, 6), 9.0, dark)
		spire.cone(at + Vector3(side * 8, 110, 0), at + Vector3(side * 30, 148, 0), 4.0, dark)
	for i in 5:
		spire.torus(9.0 + i, 11.0 + i, at + Vector3(0, 40 + i * 31, 0), _far(Color("6a4a86"), 0.35))
	spire.ball(Vector3.ONE * 5.0, at + Vector3(0, 254, 0), _far(Color("b48cff"), 0.1))
	if far_spire:
		_still(set_, spire)

	for spot in [[Vector3(-300, 0, -250), 1.25, Color("b26a70")], [Vector3(350, 0, -110), 1.0, Color("6f9490")],
			[Vector3(-370, 0, 130), 0.9, Color("a2805c")], [Vector3(250, 0, 300), 1.1, Color("8c6f9c")]]:
		_teapot_mountain(set_, spot[0], spot[1], _far(spot[2], 0.42))

	var trees := MeshKit.new()
	for i in 38:
		var a := rng.randf() * TAU
		var r := rng.randf_range(150, 330)
		var p := Vector3(sin(a) * r, 0, cos(a) * r)
		var tall := rng.randf_range(18, 46)
		var haze := remap(r, 150, 330, 0.3, 0.6)
		if i % 3 == 0:
			_giant_sunflower(trees, p, tall, haze, atan2(-p.x, -p.z))
		else:
			_dream_tree(trees, p, tall, haze, rng)
	_still(set_, trees)

	for i in 7:
		var a := TAU * (i + rng.randf() * 0.5) / 7.0
		var r := rng.randf_range(150, 290)
		var island := _island(set_, rng.randf_range(8, 18), remap(r, 150, 290, 0.25, 0.55), rng)
		island.position = Vector3(sin(a) * r, rng.randf_range(42, 92), cos(a) * r)
		var bob := island.create_tween().set_loops()
		bob.tween_property(island, "position:y", island.position.y + 3.0, rng.randf_range(5, 8)).set_trans(Tween.TRANS_SINE)
		bob.tween_property(island, "position:y", island.position.y, rng.randf_range(5, 8)).set_trans(Tween.TRANS_SINE)
	if sun_at != Vector3.INF:
		sleeping_sun(set_, sun_at, 7.0)


## "It has a sun. It's just not awake." A pale sun with closed eyes, low in the sky.
static func sleeping_sun(set_: Node3D, pos: Vector3, size: float) -> Node3D:
	var k := MeshKit.new()
	var face := Color("ffe9c4")
	var line := Color("cf8a68")
	k.ball(Vector3(5, 5, 1.2), Vector3.ZERO, face, Vector3.ZERO, 0.0, 32)
	for i in 16:  # soft rays, every other one shorter
		var a := TAU * i / 16.0
		var out := Vector3(sin(a), cos(a), 0)
		k.cone(out * 5.3 + Vector3(0, 0, -0.5), out * (7.6 if i % 2 else 6.7) + Vector3(0, 0, -0.5), 0.7, Color("ffd79c"))
	for side in [-1, 1]:
		for i in 7:  # closed eyelid: a smile-shaped arc with lashes
			var a := lerpf(-1.0, 1.0, i / 6.0)
			var p := Vector3(side * 1.75 + a * 0.85, 0.55 - (1.0 - a * a) * 0.38, 1.28)
			k.ball(Vector3(0.18, 0.1, 0.08), p, line, Vector3(0, 0, a * 38))
			if i % 2 == 0:
				k.cone(p, p + Vector3(a * 0.25, -0.42, 0), 0.07, line)
		k.ball(Vector3(0.62, 0.34, 0.06), Vector3(side * 2.75, -0.75, 1.02), Color("ffbf9c"))
	for i in 5:
		var a := lerpf(-1.0, 1.0, i / 4.0)
		k.ball(Vector3(0.16, 0.1, 0.08), Vector3(a * 0.5, -1.35 - (1.0 - a * a) * 0.2, 1.22), line)
	var sun := _still(set_, k)
	sun.position = pos
	sun.rotation.y = atan2(-pos.x, -pos.z)
	var breathe := sun.create_tween().set_loops()  # asleep, slowly breathing
	sun.scale = Vector3.ONE * size
	breathe.tween_property(sun, "scale", Vector3.ONE * size * 1.025, 3.0).set_trans(Tween.TRANS_SINE)
	breathe.tween_property(sun, "scale", Vector3.ONE * size, 3.0).set_trans(Tween.TRANS_SINE)
	return sun


## Soft slanting beams of light: faint see-through ribbons (the web renderer has no volumetric fog).
static func shafts(set_: Node3D, centre: Vector3, spread: Vector2, count: int, seed := 3, color := Color(1.0, 0.88, 0.62, 0.11), height := 16.0,
		slant := Vector3(-0.32, 1.0, -0.12)) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var none := Color(color, 0.0)
	for i in count:
		var foot := centre + Vector3(rng.randf_range(-spread.x, spread.x), 0, rng.randf_range(-spread.y, spread.y))
		var lean := slant * height * rng.randf_range(0.8, 1.2)
		var w := Vector3(rng.randf_range(0.04, 0.11) * height, 0, 0)
		var mid := foot + lean * 0.45
		for side in [-1.0, 1.0]:  # faint edges, a brighter middle line, nothing at either end
			for v in [[foot, none], [mid, color], [mid + w * side, none], [mid, color], [foot + lean, none], [mid + w * side, none]]:
				st.set_color(v[1])
				st.add_vertex(v[0])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_.add_child(mi)


## A winding path through the points (x/z), following height(x, z).
static func path(set_: Node3D, points: Array, width: float, mat: Material, height := Callable()) -> void:
	var line: Array[Vector3] = []
	for i in points.size() - 1:
		var a: Vector3 = points[maxi(i - 1, 0)]
		var d: Vector3 = points[mini(i + 2, points.size() - 1)]
		var steps := maxi(int((points[i + 1] - points[i]).length() / 1.2), 1)
		for s in steps:
			line.append((points[i] as Vector3).cubic_interpolate(points[i + 1], a, d, float(s) / steps))
	line.append(points[-1])
	if set_ is PrologueScene:
		set_.roads.append(points)
	(mat as ShaderMaterial).set_shader_parameter("path", true)
	width *= 1.22  # its edges fray away
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in line.size():
		var dir := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var side := dir.cross(Vector3.UP) * width * 0.5 * (1.0 + sin(i * 0.7) * 0.09)
		var across := 0
		for p in [line[i] - side, line[i] + side]:
			var far := clampf((Vector2(p.x, p.z).length() - 90.0) * 0.012, 0.0, 1.0)  # the far ground mesh is coarse
			p.y = (height.call(p.x, p.z) if height.is_valid() else 0.0) + PrologueScene.far_hills(p.x, p.z) + 0.03 + far
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0.0 if across == 0 else 1.0, float(i) / (line.size() - 1)))
			across += 1
			st.add_vertex(p)
	for i in line.size() - 1:
		for v in [0, 2, 1, 1, 2, 3]:  # clockwise from above, or it faces down and nobody sees it
			st.add_index(i * 2 + v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_.add_child(mi)


## A natural boundary along a line of points: giant roots arching through mossy rocks and tall flowering grass.
static func hedge(set_: PrologueScene, points: Array, seed := 5) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var k := MeshKit.new()
	var wood := Color("8a6248")
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var n := maxi(int((b - a).length() / 2.6), 1)
		for s in n:
			var p := a.lerp(b, (s + 0.5) / n)
			var along := (b - a).normalized()
			var top := p + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.6, 1.25), rng.randf_range(-0.3, 0.3))
			var bark := wood.darkened(rng.randf() * 0.22)
			k.limb(p - along * 1.7, top, 0.34, 0.2, bark, 0.0, 6)
			k.limb(top, p + along * 1.7, 0.2, 0.12, bark, 0.0, 6)
			k.limb(top, top + Vector3(rng.randf_range(-0.5, 0.5), 0.55, rng.randf_range(-0.5, 0.5)), 0.09, 0.02, bark, 0.0, 5)
			k.ball(Vector3(0.6, 0.45, 0.55) * rng.randf_range(0.7, 1.3), p + Vector3(rng.randf_range(-0.4, 0.4), 0.1, rng.randf_range(-0.4, 0.4)),
				Color("8d8272").lerp(Color("7c8f49"), rng.randf()), Vector3(0, rng.randf() * 180, 0), 0.0, 8)
			for f in 5:  # leaves and blooms
				var q := p + along * rng.randf_range(-1.2, 1.2) + Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(0.35, 1.1), rng.randf_range(-0.4, 0.4))
				k.ball(Vector3(0.34, 0.2, 0.3), q, Color("6f8a3c").lightened(rng.randf() * 0.18), Vector3(rng.randf() * 40, rng.randf() * 360, 0), 0.0, 6)
				if f == 0:
					k.ball(Vector3.ONE * 0.11, q + Vector3(0, 0.22, 0), [Color("ff9fbf"), Color("ffd84d"), Color("fff0d0")][rng.randi() % 3], Vector3.ZERO, 0.15, 6)
	k.build(set_.set_material(), set_)


## A flock of dream birds circling slowly, far overhead.
static func birds(set_: Node3D, centre: Vector3, radius: float, count := 9) -> void:
	var flock := Node3D.new()
	flock.position = centre
	set_.add_child(flock)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(radius)
	var k := MeshKit.new()
	for i in count:
		var p := Vector3(radius + rng.randf_range(-6, 6), rng.randf_range(-3, 3), rng.randf_range(-9, 9))
		for side in [-1.0, 1.0]:
			k.quad(p, p + Vector3(0, 0.05, 0.5), p + Vector3(side * 1.3, 0.55, -0.1), p + Vector3(side * 0.5, 0.2, -0.25), Color("6a4a58"))
	k.build(set_.call("set_material"), flock).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flock.create_tween().set_loops().tween_property(flock, "rotation:y", TAU, 70.0).from(0.0)


## Glowing dream moths that wander round their own spot. One MultiMesh, moved by the shader: one draw call.
static func critters(set_: Node3D, centre: Vector3, spread: Vector2, count: int, seed := 4, color := Color("ffbe30")) -> void:
	var k := MeshKit.new()
	for side in [-1.0, 1.0]:
		k.quad(Vector3.ZERO, Vector3(side * 0.09, 0.04, -0.05), Vector3(side * 0.11, 0.03, 0.02), Vector3(side * 0.05, 0.0, 0.06), color)
	k.ball(Vector3(0.05, 0.05, 0.08), Vector3.ZERO, color.lightened(0.5), Vector3.ZERO, 0.0, 6)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = k.to_mesh()
	mm.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in count:
		var p := centre + Vector3(rng.randf_range(-spread.x, spread.x), rng.randf_range(0.6, 3.2), rng.randf_range(-spread.y, spread.y))
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/critter.gdshader")
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 2.0
	set_.add_child(mi)


## Paper lanterns drifting at head height and above.
static func lanterns(set_: Node3D, spots: Array) -> void:
	var k := MeshKit.new()
	k.ball(Vector3(0.22, 0.28, 0.22), Vector3.ZERO, Color("f0963c"), Vector3.ZERO, 0.28, 12)
	k.tube(0.1, 0.13, 0.07, Vector3(0, -0.28, 0), Color("8f432d"), Vector3.ZERO, 0.0, 8)
	k.tube(0.13, 0.1, 0.05, Vector3(0, 0.27, 0), Color("8f432d"), Vector3.ZERO, 0.0, 8)
	var mesh := k.to_mesh()
	var mat := MeshKit.toon(0.05)
	for i in spots.size():
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.position = spots[i]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		set_.add_child(mi)
		var t := mi.create_tween().set_loops()
		t.tween_property(mi, "position", spots[i] + Vector3(0.3, 0.45, 0.2), 2.6 + (i % 4) * 0.4).set_trans(Tween.TRANS_SINE)
		t.tween_property(mi, "position", spots[i], 2.6 + (i % 4) * 0.4).set_trans(Tween.TRANS_SINE)


## Dream villagers: one mesh each (no rig), strolling back and forth along their own line. They don't talk.
static func villagers(set_: Node3D, walks: Array) -> void:
	var cloth := [Color("c96a6a"), Color("5f9c94"), Color("d9a14e"), Color("8c78b8"), Color("7f9a58"), Color("c4809c")]
	for i in walks.size():
		var k := MeshKit.new()
		var c: Color = cloth[i % cloth.size()]
		k.tube(0.16, 0.36, 0.85, Vector3(0, 0.55, 0), c, Vector3.ZERO, 0.0, 10)
		k.ball(Vector3(0.24, 0.2, 0.2), Vector3(0, 0.98, 0), c.lightened(0.15), Vector3.ZERO, 0.0, 10)
		k.ball(Vector3.ONE * 0.23, Vector3(0, 1.34, 0), Color("ffd9b8"), Vector3.ZERO, 0.0, 10)
		for side in [-1.0, 1.0]:
			k.limb(Vector3(side * 0.2, 1.0, 0), Vector3(side * 0.34, 0.6, 0.05), 0.07, 0.055, c.darkened(0.1), 0.0, 6)
			k.ball(Vector3(0.1, 0.07, 0.15), Vector3(side * 0.13, 0.08, 0.04), Color("5a4438"), Vector3.ZERO, 0.0, 6)
			k.ball(Vector3(0.022, 0.035, 0.015), Vector3(side * 0.08, 1.37, 0.215), Color("4a3226"), Vector3.ZERO, 0.0, 6)
		if i % 2:  # a tall nightcap, or a wide sun hat
			k.cone(Vector3(0, 1.5, 0), Vector3(0.12, 2.05, -0.12), 0.2, c.darkened(0.2))
			k.ball(Vector3.ONE * 0.07, Vector3(0.12, 2.05, -0.12), Color("fff0d0"), Vector3.ZERO, 0.0, 6)
		else:
			k.tube(0.4, 0.42, 0.05, Vector3(0, 1.52, 0), Color("e0b96a"), Vector3.ZERO, 0.0, 12)
			k.tube(0.16, 0.22, 0.18, Vector3(0, 1.62, 0), Color("e0b96a"), Vector3.ZERO, 0.0, 10)
		var root := Node3D.new()
		var from: Vector3 = walks[i][0]
		var to: Vector3 = walks[i][1]
		root.position = from
		set_.add_child(root)
		var body := k.build(MeshKit.toon(0.3), root)
		var seconds := from.distance_to(to) / 1.1
		var yaw := atan2(to.x - from.x, to.z - from.z)
		body.rotation.y = yaw
		var walk := root.create_tween().set_loops()
		walk.tween_property(root, "position", to, seconds)
		walk.tween_property(body, "rotation:y", yaw + PI, 0.6)
		walk.tween_interval(1.0 + i % 3)
		walk.tween_property(root, "position", from, seconds)
		walk.tween_property(body, "rotation:y", yaw, 0.6)
		var hop := body.create_tween().set_loops()  # a bouncy step
		hop.tween_property(body, "position:y", 0.07, 0.3).set_trans(Tween.TRANS_SINE)
		hop.tween_property(body, "position:y", 0.0, 0.3).set_trans(Tween.TRANS_SINE)


# --- far pieces ---------------------------------------------------------------------------------------

static func _far(c: Color, haze: float) -> Color:
	return c.lerp(haze_color, haze)


static func _still(set_: Node3D, k: MeshKit) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.disable_fog = true
	var mi := k.build(mat, set_)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _teapot_mountain(set_: Node3D, at: Vector3, size: float, c: Color) -> void:
	var k := MeshKit.new()
	var light := c.lightened(0.14)
	var dark := c.darkened(0.14)
	k.ball(Vector3(80, 66, 80), Vector3(0, 34, 0), c, Vector3.ZERO, 0.0, 24)
	k.torus(74, 84, Vector3(0, 30, 0), light)
	k.tube(28, 46, 16, Vector3(0, 100, 0), dark, Vector3.ZERO, 0.0, 20)
	k.ball(Vector3(30, 14, 30), Vector3(0, 108, 0), light, Vector3.ZERO, 0.0, 18)
	k.ball(Vector3.ONE * 9, Vector3(0, 126, 0), dark)
	k.limb(Vector3(62, 36, 0), Vector3(112, 84, 0), 17, 9, c)
	k.limb(Vector3(112, 84, 0), Vector3(124, 110, 0), 9, 7, light)
	for i in 8:
		var a := lerpf(-1.3, 1.3, i / 8.0)
		var b := lerpf(-1.3, 1.3, (i + 1) / 8.0)
		k.limb(Vector3(-68 - cos(a) * 40, 46 + sin(a) * 36, 0), Vector3(-68 - cos(b) * 40, 46 + sin(b) * 36, 0), 7, 7, dark)
	var mi := _still(set_, k)
	mi.position = at
	mi.scale = Vector3.ONE * size
	mi.rotation.y = atan2(-at.x, -at.z)  # side on, so the spout and handle show


static func _giant_sunflower(k: MeshKit, at: Vector3, tall: float, haze: float, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var head := at + Vector3(0, tall, 0)
	k.limb(at, head, tall * 0.035, tall * 0.02, _far(Color("5f8f3a"), haze), 0.0, 6)
	for i in 3:
		var out := Vector3(sin(i * 2.4), 0.1, cos(i * 2.4)) * tall * 0.22
		k.ball(Vector3(tall * 0.15, tall * 0.02, tall * 0.07), at + Vector3(0, tall * (0.25 + i * 0.2), 0) + out * 0.6,
			_far(Color("6f9c44"), haze), Vector3(0, i * 137, 18), 0.0, 8)
	for i in 14:
		var a := TAU * i / 14.0
		k.cone(head, head + b * Vector3(sin(a), cos(a), 0.05) * tall * 0.28, tall * 0.055, _far(Color("ffc52e"), haze))
	k.ball(Vector3(tall * 0.11, tall * 0.11, tall * 0.04), head + b * Vector3(0, 0, tall * 0.02), _far(Color("5a3116"), haze),
		Vector3(0, rad_to_deg(yaw), 0), 0.0, 10)


static func _dream_tree(k: MeshKit, at: Vector3, tall: float, haze: float, rng: RandomNumberGenerator) -> void:
	var trunk := _far(Color("7a5a50"), haze)
	var bend := at + Vector3(rng.randf_range(-0.1, 0.1) * tall, tall * 0.55, 0)
	var top := at + Vector3(rng.randf_range(-0.18, 0.18) * tall, tall, rng.randf_range(-0.1, 0.1) * tall)
	k.limb(at, bend, tall * 0.085, tall * 0.05, trunk, 0.0, 6)
	k.limb(bend, top, tall * 0.05, tall * 0.03, trunk, 0.0, 6)
	var leaf: Color = [Color("e88a9c"), Color("f0ac5c"), Color("9aae62"), Color("b490c8")][rng.randi() % 4]
	for i in 5:
		var off := Vector3(rng.randf_range(-0.26, 0.26), rng.randf_range(-0.08, 0.2), rng.randf_range(-0.2, 0.2)) * tall
		k.ball(Vector3(0.24, 0.17, 0.22) * tall * rng.randf_range(0.8, 1.3), top + off, _far(leaf.lightened(0.05 * i), haze), Vector3.ZERO, 0.0, 10)


static func _island(set_: Node3D, size: float, haze: float, rng: RandomNumberGenerator) -> MeshInstance3D:
	var k := MeshKit.new()
	k.ball(Vector3(size, size * 0.22, size * 0.8), Vector3.ZERO, _far(Color("94a056"), haze), Vector3.ZERO, 0.0, 14)
	k.cone(Vector3(0, -size * 0.08, 0), Vector3(size * 0.1, -size * 1.25, 0), size * 0.8, _far(Color("8a6a66"), haze))
	for i in 3:
		_dream_tree(k, Vector3(rng.randf_range(-0.6, 0.6) * size, size * 0.1, rng.randf_range(-0.4, 0.4) * size), size * rng.randf_range(0.45, 0.8), haze, rng)
	return _still(set_, k)
