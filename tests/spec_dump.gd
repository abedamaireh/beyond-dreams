extends SceneTree
## Prints every colour and light value the visual spec can change, one per line. Two runs with the same output look
## the same: `--headless --path . -s tests/spec_dump.gd`, with VISUAL_SPEC_DIR pointing at a test spec if wanted.

const SCENES := ["prologue_college.gd", "prologue_bedroom.gd", "prologue_midnight.gd", "arrival_field.tscn",
	"emberfall.tscn", "snooze_fields.tscn", "porcelain.tscn", "bell.tscn"]


func _initialize() -> void:
	await process_frame
	var looks: Variant = load("res://characters/character_looks.gd")
	var rig: Variant = load("res://characters/character_rig.gd")
	for who in looks.SIZES:
		var r: Node = rig.make(who)
		root.add_child(r)
		var sum := {}
		for m in r.find_children("*", "MeshInstance3D", true, false):
			var mat := m.material_override as ShaderMaterial
			if mat and mat.get_shader_parameter("rim_color") != null:
				sum["rim %s glow %s" % [mat.get_shader_parameter("rim_color"), mat.get_shader_parameter("glow_color")]] = true
			if m.mesh is ArrayMesh:
				for c in m.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
					sum[c.to_html()] = true
		var keys: Array = sum.keys()
		keys.sort()
		print("char ", who, " ", str(keys).md5_text())
		r.free()
	for kit in ["sword", "spear"]:
		print("weapon ", kit, " ", str(looks.call(kit).to_mesh().surface_get_arrays(0)[Mesh.ARRAY_COLOR]).md5_text())
	var ui: Variant = load("res://ui/ui_style.gd")
	print("ui ", ui.INK, ui.CREAM, ui.GOLD)
	var spec: Variant = load("res://autoload/visual_spec_manager.gd")
	print("picture store_banner ", spec.texture("ui/store_banner") != null)
	print("speaker ", spec.color("ui.speakers.porcelain_queen", Color.BLACK).to_html(), " collector ",
		spec.color("characters.the_collector.primary", Color.BLACK).to_html())
	for f in SCENES:
		var res: Resource = load("res://scenes/" + f)
		var s: Node = res.instantiate() if res is PackedScene else res.new()
		root.add_child(s)
		await process_frame
		for w in s.find_children("*", "WorldEnvironment", true, false):
			var e: Environment = w.environment
			print(f, " env ", e.background_color, e.ambient_light_color, " %.3f" % e.ambient_light_energy, " fog ",
				e.fog_enabled, e.fog_light_color, " %.5f" % e.fog_density, " glow %.2f %.2f" % [e.glow_intensity, e.glow_bloom])
			if e.sky:
				var m: ShaderMaterial = e.sky.sky_material
				print(f, " sky ", m.get_shader_parameter("horizon"), m.get_shader_parameter("top"), m.get_shader_parameter("cloud"))
		for l in s.find_children("*", "DirectionalLight3D", true, false):
			print(f, " sun ", l.light_color, " %.3f " % l.light_energy, l.rotation_degrees.snapped(Vector3.ONE * 0.01))
		var colors := {}
		for m in s.find_children("*", "MeshInstance3D", true, false):
			if m.mesh is ArrayMesh and m.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR] != null:
				colors[str(m.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]).md5_text()] = true
		var keys: Array = colors.keys()
		keys.sort()
		print(f, " meshes ", keys.size())  # positions of random scatter differ, so only the count
		s.queue_free()
		await process_frame
	quit()
