class_name PrologueScene
extends Node3D
## Shared helpers for every story set: sky, light, ground, sunflowers, the characters, a camera that glides.
## A set overrides build() and fills dialogue_ids; main.gd plays them in order, then fades.
## Override _on_cue(name) to play beats that dialogue.json asks for with "cue".
## Scenery is built with MeshKit (one mesh per object, colours in the vertices) to keep the web build fast.

signal letterbox(on: bool)  # free-roam scenes: bars in/out for a cutscene that isn't dialogue

const PEACH := Color("f2b99a")

var dialogue_ids: Array[String] = []
var exit_fade := Color.BLACK  # colour main.gd fades to when leaving this scene
var free_roam := false        # true: player walks around; letterbox only shows during dialogue
var dream := true             # false in the prologue: no lantern, no glowing collar, no static
var flower_material: ShaderMaterial  # set before calling sunflowers() to make them drainable
var camera: Camera3D
var look_point := Vector3.ZERO  # what the scene camera is looking at
var camera_tween: Tween
var roads: Array = []   # every path laid with Vista.path, for the small map
var brothers := {}  # name -> root Node3D of everyone who can speak; its child "Body" is the CharacterRig


func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 50
	add_child(camera)
	camera.make_current()
	build()
	DialogueManager.line_started.connect(_on_line_started)
	DialogueManager.finished.connect(_on_talk_over)
	DialogueManager.cue.connect(_on_cue)


func build() -> void:
	pass


func _on_cue(_name: String) -> void:
	pass


# --- sky and light ----------------------------------------------------------------------------------

func set_environment(background: Color, ambient: Color, ambient_energy: float) -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = background
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient
	env.ambient_light_energy = ambient_energy
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.glow_enabled = true  # soft halo on lamps, blades and the TV
	env.glow_intensity = 0.4
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.95
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	_apply_area(env)
	return env


func area_name() -> String:
	return get_script().resource_path.get_file().get_basename().trim_prefix("prologue_")


## The visual spec's say over this set's light. Untouched keys keep the values above.
func _apply_area(env: Environment) -> void:
	VisualSpec.area = area_name()
	var spec := VisualSpec.area_spec(VisualSpec.area)
	env.background_color = VisualSpec.pick(spec, "background_color", env.background_color)
	env.ambient_light_color = VisualSpec.pick(spec, "ambient_color", env.ambient_light_color)
	env.ambient_light_energy = VisualSpec.number(spec, "ambient_energy", env.ambient_light_energy, 0.0, 2.0)
	env.glow_enabled = VisualSpec.flag(spec, "glow", env.glow_enabled)
	env.glow_intensity = VisualSpec.number(spec, "glow_intensity", env.glow_intensity, 0.0, 2.0)
	env.glow_bloom = VisualSpec.number(spec, "bloom", env.glow_bloom, 0.0, 0.5)


## The dream's light: painted peach-gold sky, fog, a soft key light with shadows and a back light for the rims.
func dream_light(fog_density: float, key_angle: Vector3, ambient_energy := 0.46) -> Environment:
	fog_density *= 0.34  # long sightlines: the horizon is part of the set
	var env := set_environment(PEACH, Color("d3b6e0"), ambient_energy * 0.8)
	env.adjustment_contrast = 1.2
	env.adjustment_saturation = 1.2
	env.tonemap_white = 2.6
	var sky := Sky.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/dream_sky.gdshader")
	sky.sky_material = mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32  # nothing reflects it
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.fog_enabled = true
	env.fog_light_color = Color("dca3a6")
	env.fog_density = fog_density
	env.fog_sky_affect = 0.1
	_apply_area(env)  # again: the lines above set their own values
	var spec := VisualSpec.area_spec(area_name())
	mat.set_shader_parameter("horizon", VisualSpec.pick(spec, "sky_horizon", Color(0.98, 0.72, 0.56)))
	mat.set_shader_parameter("top", VisualSpec.pick(spec, "sky_top", Color(0.56, 0.48, 0.76)))
	mat.set_shader_parameter("cloud", VisualSpec.pick(spec, "sky_cloud", Color(1.0, 0.9, 0.78)))
	var panorama := VisualSpec.texture("skies/" + area_name())
	if panorama:
		mat.set_shader_parameter("panorama", panorama)
		mat.set_shader_parameter("use_panorama", true)
	env.fog_light_color = VisualSpec.pick(spec, "fog_color", env.fog_light_color)
	if spec.has("fog_density"):  # given as the game's own numbers are: before the long-sightline scaling
		env.fog_density = VisualSpec.number(spec, "fog_density", fog_density / 0.34, 0.0, 0.05) * 0.34
	var key := DirectionalLight3D.new()
	key.rotation_degrees = VisualSpec.angle(spec, "sun_angle", key_angle)
	key.light_color = VisualSpec.pick(spec, "sun_color", Color("ffdcb0"))
	key.light_energy = VisualSpec.number(spec, "sun_energy", 0.95, 0.0, 3.0)
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL  # one shadow pass, not four
	key.directional_shadow_max_distance = 58.0
	key.shadow_blur = 1.5
	add_child(key)
	var back := DirectionalLight3D.new()
	back.rotation_degrees = Vector3(-18, key_angle.y + 165, 0)
	back.light_color = VisualSpec.pick(spec, "rim_light_color", Color("ff9f7a"))
	back.light_energy = 0.36  # rim light
	add_child(back)
	return env


func omni(pos: Vector3, color: Color, energy: float, light_range: float, shadow := false) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = light_range
	light.shadow_enabled = shadow
	add_child(light)
	return light


# --- scenery -------------------------------------------------------------------------------------------

## Scenery material: the characters' toon shader with hardly any rim.
func set_material() -> ShaderMaterial:
	return MeshKit.toon(0.05)


## Invisible wall/floor the player bumps into.
func solid(shape: Shape3D, pos: Vector3) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.position = pos
	var cs := CollisionShape3D.new()
	cs.shape = shape
	sb.add_child(cs)
	add_child(sb)
	return sb


func ground_material(color: Color, patches: Color, patch_scale := 0.22) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ground.gdshader")
	mat.set_shader_parameter("albedo", color)
	mat.set_shader_parameter("patch_color", patches)
	mat.set_shader_parameter("patch_scale", patch_scale)
	VisualSpec.set_drain_color(mat, Color("99c2ff"))
	var slot := "textures/%s_%s" % ["path" if patch_scale > 0.5 else "ground", area_name()]
	var picture := VisualSpec.texture(slot)
	if picture:
		mat.set_shader_parameter("picture", picture)
		mat.set_shader_parameter("use_picture", true)
	return mat


## Rolling ground: `cells` x `cells` of 3 m around the middle, then ever coarser out to 520 m, so the edge of the
## world is always behind the horizon. height(x, z) shapes the middle; far_hills() is added further out.
func ground(height: Callable, mat: Material, cells := 70) -> void:
	var axis: Array[float] = []
	for i in cells + 1:
		axis.append(i * 3.0 - cells * 1.5)
	var step := 4.0
	while axis[-1] < 520.0:
		axis.append(axis[-1] + step)
		axis.push_front(axis[0] - step)
		step *= 1.2
	var n := axis.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in n:
		for x in n:
			st.add_vertex(Vector3(axis[x], height.call(axis[x], axis[z]) + far_hills(axis[x], axis[z]), axis[z]))
	for z in n - 1:
		for x in n - 1:
			var i := z * n + x
			for v in [i, i + 1, i + n, i + 1, i + n + 1, i + n]:
				st.add_index(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## The big rolls in the land beyond where anyone walks.
static func far_hills(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	return smoothstep(75.0, 190.0, r) * (7.0 + sin(x * 0.031 + 2.0) * 6.0 + cos(z * 0.027) * 6.0)


static func hills(x: float, z: float) -> float:
	return 1.6 + sin(x * 0.11) * 1.5 + cos(z * 0.09 + 1.0) * 1.5 + sin((x + z) * 0.06) * 1.2


const FLOWER_LOD := 34.0  # beyond this, the cheap flower


## Giant sunflowers on a 2 m grid inside `area` (x/z), except where skip(p) is true. Living ones turn to face
## `face`; grey ones hang their heads. One MultiMesh for each kind = 2 draw calls (matters for the web export).
func sunflowers(area: Rect2, skip: Callable, face: Vector3, seed: int, height := Callable(), jitter := 0.7) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var live: Array[Transform3D] = []
	var grey: Array[Transform3D] = []
	for gx in range(int(area.position.x), int(area.end.x) + 1, 2):
		for gz in range(int(area.position.y), int(area.end.y) + 1, 2):
			var p := Vector3(gx + rng.randf_range(-jitter, jitter), 0, gz + rng.randf_range(-jitter, jitter))
			if skip.call(p):
				continue
			p.y = (height.call(p.x, p.z) if height.is_valid() else 0.0) + far_hills(p.x, p.z)
			var yaw := atan2(face.x - p.x, face.z - p.z) + rng.randf_range(-0.4, 0.4)
			var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, rng.randf_range(-0.05, 0.08))
			var xf := Transform3D(basis.scaled(Vector3.ONE * rng.randf_range(0.78, 1.28)), p)
			(grey if rng.randf() < 0.3 else live).append(xf)
	for kind in [[false, live], [true, grey]]:
		scatter_tiles(_flower_mesh(kind[0]), kind[1], 0.0, FLOWER_LOD, true)
		scatter_tiles(_far_flower_mesh(kind[0]), kind[1], FLOWER_LOD, 0.0, false)


## The fields rolling away to the horizon: cheap flowers, thin, out to `reach`. keep(p) says where (and whether
## they are grey there: 0 = none, 1 = yellow, 2 = drained).
func far_field(reach: float, spacing: float, keep: Callable, seed: int, height := Callable()) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var live: Array[Transform3D] = []
	var grey: Array[Transform3D] = []
	var steps := int(reach * 2.0 / spacing)
	for gx in steps:
		for gz in steps:
			var p := Vector3(gx * spacing - reach + rng.randf_range(-2.5, 2.5), 0, gz * spacing - reach + rng.randf_range(-2.5, 2.5))
			if Vector2(p.x, p.z).length() > reach:
				continue
			var kind: int = keep.call(p)
			if kind == 0:
				continue
			p.y = (height.call(p.x, p.z) if height.is_valid() else 0.0) + far_hills(p.x, p.z) - 0.1
			var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.6)), p)
			(grey if kind == 2 or rng.randf() < 0.18 else live).append(xf)
	scatter_tiles(_far_flower_mesh(false), live, 0.0, 0.0, false, 80.0)
	scatter_tiles(_far_flower_mesh(true), grey, 0.0, 0.0, false, 80.0)


## A MultiMesh per square of ground, so what is off screen is culled, and near and far meshes can swap at
## `begin` / `end` metres (0 = no limit).
func scatter_tiles(mesh: Mesh, spots: Array[Transform3D], begin: float, end: float, shadows: bool, tile := 22.0) -> void:
	var tiles := {}
	for xf in spots:
		var key := Vector2i(floori(xf.origin.x / tile), floori(xf.origin.z / tile))
		if not tiles.has(key):
			tiles[key] = [] as Array[Transform3D]
		tiles[key].append(xf)
	for key: Vector2i in tiles:
		var centre := Vector3((key.x + 0.5) * tile, 0, (key.y + 0.5) * tile)
		var local: Array[Transform3D] = []
		for xf: Transform3D in tiles[key]:
			local.append(Transform3D(xf.basis, xf.origin - centre))
		var mmi := scatter(mesh, local, _foliage())
		mmi.position = centre
		mmi.visibility_range_begin = begin
		mmi.visibility_range_end = end
		if not shadows:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The same flower from far off: a stem, eight petals and a centre, about 20 triangles.
func _far_flower_mesh(grey: bool) -> ArrayMesh:
	var k := MeshKit.new()
	var stem := Color("7d7a72") if grey else Color("5f8f3a")
	var head := Vector3(0, 3.6 if grey else 3.85, 0.45 if grey else 0.12)
	k.quad(Vector3(-0.09, 0, 0), Vector3(0.09, 0, 0), head + Vector3(0.06, -0.1, -0.1), head + Vector3(-0.06, -0.1, -0.1), stem)
	k.quad(Vector3(0, 1.5, 0), Vector3(0.45, 1.95, 0.1), Vector3(0.95, 1.7, 0), Vector3(0.45, 1.5, -0.1), stem)
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(62.0 if grey else -12.0))
	for i in 8:
		var a := TAU * i / 8.0
		var side := Vector3(cos(a), -sin(a), 0) * 0.27
		var out := Vector3(sin(a), cos(a), 0)
		k.quad(head, head + tilt * (out * 0.5 - side), head + tilt * (out * 0.9), head + tilt * (out * 0.5 + side),
			Color("a7a39b") if grey else Color("ffc52e").darkened(0.07 * (i % 2)))
	var c: Array = []
	for i in 6:
		var a := TAU * i / 6.0
		c.append(head + tilt * Vector3(sin(a) * 0.36, cos(a) * 0.36, 0.06))
	var center := Color("55514c") if grey else Color("5a3116")
	k.quad(c[0], c[1], c[2], c[3], center)
	k.quad(c[0], c[3], c[4], c[5], center)
	return k.to_mesh()


## Tufts of grass anywhere skip(p) allows.
func grass(area: Rect2, count: int, skip: Callable, seed: int, color := Color("9a9a4e"), height := Callable()) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var spots: Array[Transform3D] = []
	var blooms: Array[Transform3D] = []
	for i in count * 3:
		var p := Vector3(rng.randf_range(area.position.x, area.end.x), 0, rng.randf_range(area.position.y, area.end.y))
		if skip.call(p):
			continue
		p.y = (height.call(p.x, p.z) if height.is_valid() else 0.0) + far_hills(p.x, p.z)
		# In drifts, not evenly: thick here, bare there.
		if sin(p.x * 0.31 + seed) + cos(p.z * 0.27 - p.x * 0.11) + rng.randf_range(-1.1, 1.1) < -0.35:
			continue
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.7)), p)
		(blooms if i % 23 == 0 else spots).append(xf)
	var k := MeshKit.new()
	for i in 7:
		var a := TAU * i / 7.0
		var out := Vector3(sin(a), 0, cos(a))
		var side := Vector3(cos(a), 0, -sin(a)) * 0.022
		var tip := out * (0.12 + 0.05 * (i % 3)) + Vector3(0, 0.2 + 0.07 * (i % 2), 0)
		k.quad(out * 0.03 - side, out * 0.03 + side, tip + side * 0.15, tip - side * 0.15, color.lightened(0.1 * (i % 3)))
	scatter_tiles(k.to_mesh(), spots, 0.0, 52.0, false)
	scatter_tiles(_wild_flowers(color), blooms, 0.0, 52.0, false)


## Two little clumps of daisies, white and violet, a step apart: one mesh, so one draw call a tile.
func _wild_flowers(stem: Color) -> ArrayMesh:
	var k := MeshKit.new()
	for i in 6:
		var a := i * 2.4
		var petal := Color("fff1dc") if i < 3 else Color("b78be0")
		var foot := Vector3(sin(a), 0, cos(a)) * 0.12 + Vector3(0 if i < 3 else 1, 0, 0) * 1.1
		var head := foot + Vector3(sin(a) * 0.08, 0.26 + 0.09 * (i % 3), cos(a) * 0.08)
		var side := Vector3(cos(a), 0, -sin(a)) * 0.012
		k.quad(foot - side, foot + side, head + side, head - side, stem.darkened(0.15))
		for n in 5:
			var b := TAU * n / 5.0
			var out := Vector3(sin(b), 0.25, cos(b)) * 0.085
			var wide := Vector3(cos(b), 0, -sin(b)) * 0.036
			k.quad(head, head + out * 0.6 - wide, head + out, head + out * 0.6 + wide, petal)
		k.ball(Vector3(0.026, 0.02, 0.026), head + Vector3(0, 0.012, 0), Color("ffbf3d"), Vector3.ZERO, 0.0, 5)
	return k.to_mesh()


func _foliage() -> ShaderMaterial:
	if flower_material == null:
		flower_material = ShaderMaterial.new()
		flower_material.shader = preload("res://shaders/foliage.gdshader")
		VisualSpec.set_drain_color(flower_material, Color("99c2ff"))
	return flower_material


func scatter(mesh: Mesh, spots: Array[Transform3D], mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	add_child(mmi)
	return mmi


## One sunflower, 4 m tall: stem, leaves, two layers of petals, dark seeded centre.
func _flower_mesh(grey: bool) -> ArrayMesh:
	var petal := Color("a7a39b") if grey else Color("ffc52e")
	var inner := Color("8f8b84") if grey else Color("ff9f1c")
	var center := Color("55514c") if grey else Color("5a3116")
	var stem := Color("7d7a72") if grey else Color("5f8f3a")
	var k := MeshKit.new()
	var bend := Vector3(0, 3.1, 0.12)
	var neck := Vector3(0, 3.72, 0.55) if grey else Vector3(0, 3.85, 0.1)
	k.tube(0.065, 0.1, 1.6, Vector3(0, 0.8, 0), stem, Vector3.ZERO, 0.0, 6)
	k.limb(Vector3(0, 1.55, 0), bend, 0.065, 0.055, stem, 0.0, 5)
	k.limb(bend, neck, 0.055, 0.05, stem, 0.0, 5)
	for i in 4:
		var a := i * 2.2
		var y := 0.9 + i * 0.55
		var out := Vector3(sin(a), 0, cos(a))
		var side := Vector3(cos(a), 0, -sin(a)) * 0.2
		var droop := -0.35 if grey else 0.18
		var mid := out * 0.42 + Vector3(0, y + 0.1 + droop * 0.4, 0)
		k.quad(Vector3(0, y, 0), mid - side, out * 0.95 + Vector3(0, y + droop, 0), mid + side, stem.lightened(0.08 * (i % 2)))
	var tilt := 62.0 if grey else -12.0  # living heads look ahead and a little up, grey ones at the ground
	k.at = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(tilt)), neck + (Vector3(0, -0.1, 0.12) if grey else Vector3(0, 0, 0.08)))
	for layer in 2:
		var n := 15
		for i in n:
			var a := TAU * (i + layer * 0.5) / n
			var out := Vector3(sin(a), cos(a), 0)
			var side := Vector3(cos(a), -sin(a), 0) * (0.12 if grey else 0.145)
			var far := (0.86 if layer == 0 else 0.7) * (0.85 + 0.15 * sin(i * 5.0))
			var z := 0.02 + layer * 0.045
			k.quad(out * 0.26 + Vector3(0, 0, z), out * far * 0.62 - side + Vector3(0, 0, z + 0.06), out * far + Vector3(0, 0, z - 0.03),
				out * far * 0.62 + side + Vector3(0, 0, z + 0.06), petal.darkened(0.07 * (i % 2)) if layer == 0 else inner.lerp(petal, 0.45))
	k.ball(Vector3(0.34, 0.34, 0.13), Vector3(0, 0, 0.05), center, Vector3.ZERO, 0.0, 12)
	k.ball(Vector3(0.2, 0.2, 0.06), Vector3(0, 0, 0.135), center.lightened(0.14), Vector3.ZERO, 0.0, 10)
	return k.to_mesh()


# --- characters -----------------------------------------------------------------------------------------

## A character standing at pos. The returned root moves and turns; its child "Body" is the CharacterRig.
func character(who: String, pos: Vector3, facing_deg: float, parent: Node = self) -> Node3D:
	var root := Node3D.new()
	root.name = who
	root.position = pos
	root.rotation_degrees.y = facing_deg
	var rig := CharacterRig.make(who)
	rig.in_dream(dream)
	root.add_child(rig)
	parent.add_child(root)
	if who not in ["Pallid", "Greywether", "Dummy", "Chipped"]:  # they never speak
		brothers[who] = root
	return root


var redressing := false


func _can_change() -> bool:
	if DialogueManager.is_active() or DialogueManager.in_cutscene or is_instance_valid(get("fight")) or get("busy") == true or get("touring") == true:
		return false
	return ["Amoras", "Momoras"].all(func(who: String) -> bool:
		var rig := rig_of(brothers[who]) if brothers.get(who) else null
		return rig == null or (rig.posed == "" and rig.queue.is_empty()))


## The outfit was changed in the menu: put it on as soon as nobody is in the middle of something.
func redress() -> void:
	if redressing:
		return
	redressing = true
	while not _can_change():
		await get_tree().process_frame
	redressing = false
	for who in ["Amoras", "Momoras"]:
		var root: Node3D = brothers.get(who)
		if root == null:
			continue
		var old := rig_of(root)
		var rig := old.redressed()
		rig.in_dream(dream)
		root.remove_child(old)
		old.queue_free()
		root.add_child(rig)
		if root.get_parent() is Brother:
			(root.get_parent() as Brother).visual = rig


static func rig_of(root: Node3D) -> CharacterRig:
	return root.get_node("Body")


func turn_toward(node: Node3D, target: Vector3, seconds: float) -> void:
	var d := target - node.global_position
	if Vector2(d.x, d.z).length() < 0.01:
		return
	var yaw := rad_to_deg(atan2(d.x, d.z))
	var from := node.rotation_degrees.y
	yaw = from + wrapf(yaw - from, -180.0, 180.0)  # turn the short way round
	create_tween().tween_property(node, "rotation_degrees:y", yaw, seconds).set_trans(Tween.TRANS_SINE)


## Whoever speaks moves their mouth and hands; everyone else looks at them.
func _on_line_started(speaker: String) -> void:
	var root: Node3D = brothers.get(speaker)
	if root == null:
		return
	rig_of(root).speak(maxf(DialogueManager.current.get("text", "").length() / DialogueManager.CHARS_PER_SEC, AudioManager.talk_left - 0.6))
	for who in brothers:
		if who != speaker:
			rig_of(brothers[who]).look_toward(root)


func _on_talk_over(_id: String) -> void:
	for who in brothers:
		rig_of(brothers[who]).look_toward(null)


# --- camera -----------------------------------------------------------------------------------------------

## The scene camera glides to a new place while its aim glides to a new point. 0 seconds = a cut.
func move_camera(to: Vector3, look: Vector3, seconds: float) -> void:
	if camera_tween:
		camera_tween.kill()
	if seconds <= 0.0:
		_camera_step(1.0, to, to, look, look)
		return
	camera_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	camera_tween.tween_method(_camera_step.bind(camera.global_position, to, look_point, look), 0.0, 1.0, seconds)


func _camera_step(k: float, from: Vector3, to: Vector3, look_from: Vector3, look_to: Vector3) -> void:
	look_point = look_from.lerp(look_to, k)
	camera.look_at_from_position(from.lerp(to, k), look_point)
