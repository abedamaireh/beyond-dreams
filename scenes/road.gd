extends FreeRoamScene
## A walk between two villages (main.gd plays it after an act). `stretch` = the index in main.SCENES of the village it
## starts from. The far end leads on, the signpost at the near end leads back. Nothing here writes story flags.

const START_Z := 46.0
const END_Z := -66.0
const HALF_WIDTH := 8.0  # from the middle of the road to the hedge
## name, ground, patches, path, share of grey flowers (0-2: 2 = everything grey), sun angle, talks [[z, dialogue id]].
const ROADS := {
	4: {"name": "The Sunflower Road", "ground": Color("a29750"), "patch": Color("7c8f49"), "path": Color("cfa67c"), "grey": 1,
		"sun": Vector3(-30, 30, 0), "talks": [[22.0, "ROAD_SNOOZE_1"], [-30.0, "ROAD_SNOOZE_2"]]},
	5: {"name": "The Saucer Road", "ground": Color("b99a62"), "patch": Color("b47a5e"), "path": Color("d8bc9a"), "grey": 1,
		"sun": Vector3(-26, -36, 0), "talks": [[22.0, "ROAD_PORCELAIN_1"], [-30.0, "ROAD_PORCELAIN_2"]]},
	6: {"name": "The Quiet Road", "ground": Color("8f8460"), "patch": Color("7d7468"), "path": Color("b8a694"), "grey": 1,
		"sun": Vector3(-20, 44, 0), "talks": [[22.0, "ROAD_BELL_1"], [-30.0, "ROAD_BELL_2"]]},
	7: {"name": "Gone", "ground": Color("77737a"), "patch": Color("68656e"), "path": Color("8f8b92"), "grey": 2,
		"sun": Vector3(-34, 20, 0), "talks": [[22.0, "ROAD_SPIRE_1"], [-30.0, "ROAD_SPIRE_2"]]},
}

var stretch := 4
var from_far := false     # walking it back: you start at the far end
var fresh := true         # the first time along: the brothers talk
var talks: Array = []


static func middle(z: float) -> float:
	return sin(z * 0.062) * 7.0 + sin(z * 0.027 + 1.0) * 5.0


static func on_road(z: float) -> Vector3:
	return Vector3(middle(z), 0, z)


func build() -> void:
	free_roam = true
	var r: Dictionary = ROADS[stretch]
	env = dream_light(0.012 if stretch != 7 else 0.02, r["sun"])
	if stretch == 7:
		env.ambient_light_color = Color("b9b4cc")
		env.adjustment_saturation = 0.72
		env.fog_light_color = Color("a8a2b4")
		var sky := env.sky.sky_material as ShaderMaterial
		sky.set_shader_parameter("horizon", Color("b9aeb4"))
		sky.set_shader_parameter("top", Color("6f6a88"))
		sky.set_shader_parameter("cloud", Color("c9c2cc"))
	talks = r["talks"].duplicate() if fresh else []
	var lift := func(x: float, z: float) -> float:
		return smoothstep(HALF_WIDTH + 3.0, 44.0, absf(x - middle(clampf(z, -90.0, 70.0)))) * (hills(x, z) + 2.5)
	land = lift
	ground(lift, ground_material(r["ground"], r["patch"]))
	solid(WorldBoundaryShape3D.new(), Vector3.ZERO)
	var line: Array = []
	for i in 21:
		line.append(on_road(START_Z + 24.0 - i * 9.0))
	Vista.path(self, line, 3.6, ground_material(r["path"], (r["path"] as Color).darkened(0.12), 0.6), lift)
	_edges()
	var near := func(p: Vector3) -> bool: return absf(p.x - middle(p.z)) < HALF_WIDTH + (1.5 if p.z < 20.0 else 4.0)
	var land_area := Rect2(-44, -96, 88, 170)
	if r["grey"] == 2:
		far_field(170.0, 6.0, func(p: Vector3) -> int: return 0 if near.call(p) else 2, 31 + stretch, lift)
	else:
		sunflowers(land_area, func(p: Vector3) -> bool:
			return near.call(p) or sin(p.x * 0.19 + stretch) + cos(p.z * 0.13) < [-0.9, 0.2, 0.7][stretch - 4], Vector3(0, 0, 0), 20 + stretch, lift)
		far_field(200.0, 7.0, func(p: Vector3) -> int:
			return 0 if land_area.has_point(Vector2(p.x, p.z)) else 1, 31 + stretch, lift)
		grass(Rect2(-22, -80, 44, 150), 3600, func(p: Vector3) -> bool:
			return absf(p.x - middle(p.z)) < 2.2, 40 + stretch, (r["patch"] as Color).lightened(0.08), lift)
		Fx.motes(self, Vector3(0, 2.4, -10), Vector3(14, 2.4, 55), Color("ffe0a0"), 70)
	Vista.horizon(self, 40 + stretch)
	if stretch < 6:  # past Porcelain nothing sings
		Vista.birds(self, Vector3(0, 30, -20), 44.0)
		Vista.shafts(self, Vector3(0, 0, -10), Vector2(16, 46), 8)
	match stretch:
		4: _travellers()
		5: _china()
		6: _bells()
		7: _gone()
	var at := on_road(END_Z + 9.0) if from_far else on_road(START_Z - 6.0)
	build_brothers(at, at + Vector3(1.6, 0, 0.9))
	stall(on_road(-12.0) + Vector3(-4.6, 0, 0))
	arm_awakened()
	sign_at("back", on_road(START_Z) + Vector3(-3.0, 0, -1.0), 20.0)
	Village._signpost(self, on_road(END_Z + 3.0) + Vector3(3.2, 0, 0), -20.0)
	_build_ui()
	camera.fov = 62
	move_camera(Vector3(-20, 20, START_Z + 26), on_road(-30.0), 0.0)
	camera.make_current()
	DialogueManager.started.connect(func(_id): _freeze(true))
	DialogueManager.finished.connect(func(_id):
		_freeze(false)
		framing = false
		_camera_home())


func _freeze(on: bool) -> void:
	for b in [amoras_body, momoras_body]:
		b.frozen = on or not free_roam
	prompt_panel.hide()


## The look over the land, then the walk. main.gd waits for `leave`.
func play() -> void:
	place_title(ROADS[stretch]["name"])
	var to := player.global_position
	await vista_pan(Vector3(-20, 20, START_Z + 26), on_road(-30.0), to + Vector3(6, 7, 13), to + Vector3(0, 1, -10), 5.0,
		Vector3(0, 0, -5.5 if from_far else 5.5))
	if from_far:
		player.arm.rotation.y = PI  # they are walking south
	_camera_home()
	_freeze(false)


func _process(_delta: float) -> void:
	update_prompt()
	if touring or not free_roam or DialogueManager.is_active():
		return
	var z := player.global_position.z
	if z < END_Z:
		_walk_off()
	elif not talks.is_empty() and z < talks[0][0]:
		var id: String = talks.pop_front()[1]
		_frame(amoras_body.global_position, momoras_body.global_position, 1.4, 0.6)
		DialogueManager.start(id)


## Out of sight round the last bend, seen from behind and low down.
func _walk_off() -> void:
	cutscene(true)
	DialogueManager.cutscene(true)
	var at := player.global_position
	shot(at + Vector3(2.4, 0.9, 5.0), at + Vector3(0, 1.6, -9), 0.6, 4.0)
	for b in [amoras_body, momoras_body]:
		var t := create_tween()
		t.tween_property(b, "global_position", b.global_position + Vector3(0, 0, -9.0), 2.4)
	await DialogueManager.beat(2.0)
	DialogueManager.cutscene(false)
	leave.emit({"place": stretch + 1})


# --- the set --------------------------------------------------------------------------------------

## A hedge and an invisible wall down both sides, and across the south end.
func _edges() -> void:
	for side in [-1.0, 1.0]:
		var points: Array = []
		for i in 22:
			points.append(on_road(START_Z + 9.0 - i * 6.0) + Vector3(side * HALF_WIDTH, 0, 0))
		for i in points.size() - 1:
			var a: Vector3 = points[i]
			var b: Vector3 = points[i + 1]
			_wall((a + b) / 2.0, Vector3(0.8, 5, a.distance_to(b) + 0.8), atan2(b.x - a.x, b.z - a.z))
		if stretch != 7:
			Vista.hedge(self, points, 9 + stretch + int(side))
	_wall(on_road(START_Z + 4.0), Vector3(22, 5, 0.8), 0.0)


func _wall(at: Vector3, size: Vector3, yaw: float) -> void:
	var box := BoxShape3D.new()
	box.size = size
	solid(box, at + Vector3(0, 2, 0)).rotation.y = yaw


## Off the road on one side: where a prop of this road stands.
func _beside(z: float, side: float, away := 5.6) -> Vector3:
	return on_road(z) + Vector3(side * away, 0, 0)


func _travellers() -> void:
	Vista.villagers(self, [[_beside(30, 1, 4.0), _beside(12, 1, 4.0)], [_beside(-24, -1, 4.0), _beside(-44, -1, 4.0)]])
	Vista.critters(self, on_road(0), Vector2(14, 40), 26)
	Vista.lanterns(self, [_beside(24, 1) + Vector3(0, 4, 0), _beside(-6, 1) + Vector3(0, 4.6, 0), _beside(-40, 1) + Vector3(0, 4, 0)])


## The first china lying in the fields: Porcelain is close.
func _china() -> void:
	var white := Color("b9b6c8")
	var blue := Color("5f7fc0")
	var k := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 16:
		var side := 1.0 if i % 2 else -1.0
		var size := rng.randf_range(0.5, 1.0) + maxf(i - 8, 0) * 0.22
		var at := _beside(34.0 - i * 6.4, side, HALF_WIDTH + 1.0 + size * 2.2)
		var lean := Vector3(rng.randf_range(-16, 16), rng.randf() * 360, rng.randf_range(-16, 16))
		if i % 3 == 0:  # a plate, stuck in the ground on its edge
			k.tube(size * 2.0, size * 1.3, 0.2, at + Vector3(0, size * 1.4, 0), white, Vector3(78, lean.y, 0), 0.0, 18)
			k.torus(size * 1.7, size * 2.05, at + Vector3(0, size * 1.4, 0), blue, Vector3(78, lean.y, 0))
		else:
			k.tube(size * 1.5, size * 0.95, size * 1.9, at + Vector3(0, size * 0.8, 0), white, lean, 0.0, 16)
			k.torus(size * 1.3, size * 1.58, at + Vector3(0, size * 1.7, 0), blue, lean)
			k.torus(size * 0.4, size * 0.66, at + Vector3(size * 1.6, size * 0.9, 0), white, Vector3(90, 0, 0))
	k.build(set_material(), self)
	Vista.critters(self, on_road(0), Vector2(14, 40), 18, 6, Color("9fd0ff"))


## Posts with bells that don't ring, closer together the nearer you get.
func _bells() -> void:
	var k := MeshKit.new()
	var wood := Color("5d4a44")
	var iron := Color("6d6a78")
	var z := 32.0
	var side := 1.0
	var gap := 13.0
	while z > END_Z + 4.0:
		var at := _beside(z, side)
		var arm := Vector3(-side * 0.9, 0, 0)
		k.limb(at, at + Vector3(0, 3.2, 0), 0.1, 0.08, wood)
		k.limb(at + Vector3(0, 3.1, 0), at + arm + Vector3(0, 3.1, 0), 0.06, 0.05, wood)
		k.tube(0.13, 0.32, 0.5, at + arm + Vector3(0, 2.6, 0), iron, Vector3.ZERO, 0.0, 12)
		k.ball(Vector3(0.14, 0.1, 0.14), at + arm + Vector3(0, 2.86, 0), iron)
		k.ball(Vector3.ONE * 0.08, at + arm + Vector3(0, 2.3, 0), Color("e8b04a"), Vector3.ZERO, 0.4)
		z -= gap
		gap = maxf(gap - 1.2, 6.0)
		side = -side
	k.build(set_material(), self)
	Vista.lanterns(self, [_beside(10, -1) + Vector3(0, 4, 0), _beside(-34, 1) + Vector3(0, 4.4, 0)])


## What is left of the village called Gone: doorways, a table still laid, no colour anywhere.
func _gone() -> void:
	var k := MeshKit.new()
	var stone := Color("7b7880")
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 13:
		var side := 1.0 if i % 2 else -1.0
		var at := _beside(36.0 - i * 8.0, side, HALF_WIDTH + 0.4)
		var shade := stone.darkened(rng.randf() * 0.25)
		var wide := rng.randf_range(2.6, 4.0)
		for end in [-1.0, 1.0]:  # broken walls either side of a doorway that still stands
			var tall := rng.randf_range(0.7, 2.6)
			k.box(Vector3(0.5, tall, wide), at + Vector3(0, tall / 2.0, end * (wide / 2.0 + 0.8)), shade, Vector3(0, 0, rng.randf_range(-3, 3)))
		k.box(Vector3(0.4, 2.7, 0.24), at + Vector3(-side * 0.1, 1.35, -0.75), shade.darkened(0.2))
		k.box(Vector3(0.4, 2.7, 0.24), at + Vector3(-side * 0.1, 1.35, 0.75), shade.darkened(0.2))
		k.box(Vector3(0.46, 0.28, 1.9), at + Vector3(-side * 0.1, 2.8, 0), shade.darkened(0.2))
		for n in 5:
			k.ball(Vector3(0.4, 0.24, 0.34) * rng.randf_range(0.5, 1.2), at + Vector3(rng.randf_range(-1.4, 1.4), 0.08, rng.randf_range(-3, 3)), shade.lightened(0.06), Vector3(0, rng.randf() * 180, 0), 0.0, 7)
	var table := _beside(-26, 1, 5.0)
	k.box(Vector3(1.3, 0.1, 2.2), table + Vector3(0, 0.8, 0), stone.lightened(0.05))
	for corner in [Vector3(0.5, 0.4, 0.9), Vector3(-0.5, 0.4, 0.9), Vector3(0.5, 0.4, -0.9), Vector3(-0.5, 0.4, -0.9)]:
		k.box(Vector3(0.1, 0.8, 0.1), table + corner, stone)
	for z in [-0.6, 0.0, 0.6]:
		k.tube(0.09, 0.07, 0.14, table + Vector3(0.2, 0.92, z), stone.lightened(0.2))
	k.build(set_material(), self)
	Fx.motes(self, Vector3(0, 2.4, -10), Vector3(14, 2.4, 55), Color("c9c6d6"), 70)
