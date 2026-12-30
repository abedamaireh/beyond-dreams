class_name Fx
extends RefCounted
## Every one-shot effect: sparks, dust, rings, pierce lines, afterimages, light pops, hitstop, sounds.
## All static: Fx.burst(parent, pos, color). Each effect frees itself.

static var _dot: GradientTexture2D
static var _mats := {}
static var _stopping := false


## A spray of soft glowing dots. power 1 = a normal hit, 4+ = a big moment.
static func burst(parent: Node, pos: Vector3, color: Color, power := 1.0) -> void:
	var p := particles(color, maxi(int(12 * power), 4), 0.35 if power <= 1.0 else 0.7, 0.16)
	p.one_shot = true
	p.explosiveness = 1.0
	p.gravity = Vector3(0, -5, 0)
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 5.0 * maxf(power * 0.5, 1.0)
	p.position = pos
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


## A puff on the ground: steps, landings, dodges.
static func dust(parent: Node, pos: Vector3, power := 1.0, color := Color(0.93, 0.8, 0.62, 0.45)) -> void:
	color = VisualSpec.pick(VisualSpec.area_spec(VisualSpec.area), "dust_color", color)
	var p := particles(color, maxi(int(5 * power), 3), 0.5, 0.3 * sqrt(power), false)
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 85.0
	p.gravity = Vector3(0, 0.4, 0)
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.1 * sqrt(power)
	p.damping_min = 1.0
	p.damping_max = 2.0
	p.position = Vector3(pos.x, pos.y + 0.06, pos.z)
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


## Expanding ring on the ground.
static func ring(parent: Node, pos: Vector3, color: Color, radius: float, seconds := 0.5, lightning := false) -> void:
	var mi := MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * radius * 2.0
	mi.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/shockwave.gdshader")
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("streaks", 1.0 if lightning else 0.0)
	mi.material_override = mat
	mi.position = pos + Vector3(0, 0.08, 0)
	parent.add_child(mi)
	var t := mi.create_tween()
	t.tween_method(func(k: float): mat.set_shader_parameter("progress", k), 0.0, 1.0, seconds) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_callback(mi.queue_free)


## A thin streak along a thrust.
static func pierce(parent: Node, from: Vector3, dir: Vector3, length: float, color: Color, width := 0.05) -> void:
	var mi := MeshInstance3D.new()
	var bar := CylinderMesh.new()
	bar.top_radius = 0.0
	bar.bottom_radius = 1.0
	bar.height = 1.0
	bar.radial_segments = 6
	bar.rings = 0
	mi.mesh = bar
	var mat := _unlit(color)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.global_position = from + dir * length * 0.5
	mi.quaternion = Quaternion(Vector3.UP, dir.normalized())
	mi.scale = Vector3(width, length, width)
	var t := mi.create_tween().set_parallel()
	t.tween_property(mi, "scale", Vector3(0.002, length * 1.15, 0.002), 0.22)
	t.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	t.chain().tween_callback(mi.queue_free)


## A light that flashes once.
static func pop(parent: Node, pos: Vector3, color: Color, energy := 4.0, reach := 8.0, seconds := 0.6) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.position = pos
	parent.add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "light_energy", 0.0, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(l.queue_free)


## A see-through copy of a character in its current pose. Call sync_ghost() to make it follow.
static func make_ghost(rig: CharacterRig, color: Color) -> Node3D:
	var ghost := Node3D.new()
	ghost.top_level = true
	var mat := _unlit(color)
	for m in rig.meshes:
		var copy := MeshInstance3D.new()
		copy.mesh = m.mesh
		copy.material_override = mat
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ghost.add_child(copy)
	return ghost


static func sync_ghost(ghost: Node3D, rig: CharacterRig, offset := Vector3.ZERO, alpha := 0.35) -> void:
	for i in ghost.get_child_count():
		var copy: MeshInstance3D = ghost.get_child(i)
		copy.global_transform = rig.meshes[i].global_transform.translated(offset)
	(ghost.get_child(0).material_override as StandardMaterial3D).albedo_color.a = alpha


## One afterimage left behind (Momoras's dash).
static func afterimage(parent: Node, rig: CharacterRig, color: Color, seconds := 0.35) -> void:
	var ghost := make_ghost(rig, color)
	parent.add_child(ghost)
	sync_ghost(ghost, rig)
	var t := ghost.create_tween()
	t.tween_property(ghost.get_child(0).material_override, "albedo_color:a", 0.0, seconds)
	t.tween_callback(ghost.queue_free)


## Floating glowing motes filling a box around `center`.
static func motes(parent: Node, center: Vector3, extents: Vector3, color: Color, amount: int) -> CPUParticles3D:
	color = VisualSpec.pick(VisualSpec.area_spec(VisualSpec.area), "dust_color", color)
	var p := particles(color, amount, 7.0, 0.09)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.gravity = Vector3(0.05, 0.04, 0.0)
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.25
	p.preprocess = 7.0
	p.position = center
	parent.add_child(p)
	return p


## Soft round billboard particles (not added to the tree, not emitting a burst: the caller sets it up).
static func particles(color: Color, amount: int, lifetime: float, size: float, glowing := true) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.spread = 180.0
	p.gravity = Vector3.ZERO
	p.color = color
	p.scale_amount_min = 0.5
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 0.6, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	if lifetime < 1.0:
		fade.set_color(0, Color.WHITE)
	p.color_ramp = fade
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = _dot_material(glowing)
	p.mesh = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Hitstop: the whole game holds its breath for a few hundredths of a second on heavy hits.
static func hitstop(seconds := 0.045) -> void:
	if _stopping or not is_equal_approx(Engine.time_scale, 1.0):
		return
	_stopping = true
	Engine.time_scale = 0.05
	await (Engine.get_main_loop() as SceneTree).create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0
	_stopping = false


## Slow motion for `seconds` of real time, after any hitstop. Not when something else already changed the speed (tests).
static func slow(seconds: float, speed := 0.3) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	while _stopping:
		await tree.process_frame
	if not is_equal_approx(Engine.time_scale, 1.0):
		return
	_stopping = true
	Engine.time_scale = speed
	await tree.create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0
	_stopping = false


## Plays a sound by name through the AudioManager autoload (looked up so tests can compile this file early).
static func sfx(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	var audio := (Engine.get_main_loop() as SceneTree).root.get_node_or_null("AudioManager")
	if audio:
		audio.play_sfx(sound, volume_db, pitch)


## Mixed, not additive: added light turns white against this bright sky, and the effects must keep their colour.
static func _unlit(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.disable_fog = true
	mat.albedo_color = color
	return mat


static func _dot_material(glowing: bool) -> StandardMaterial3D:
	if _mats.has(glowing):
		return _mats[glowing]
	if _dot == null:
		_dot = GradientTexture2D.new()
		_dot.width = 32
		_dot.height = 32
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)])
		_dot.gradient = g
	var mat := _unlit(Color.WHITE)
	if not glowing:
		mat.disable_fog = false
	var picture := VisualSpec.texture("vfx/particle")
	mat.albedo_texture = picture if picture else _dot
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	_mats[glowing] = mat
	return mat
