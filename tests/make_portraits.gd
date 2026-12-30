extends SceneTree
## Renders each speaker's head from the game's own model into assets/portraits/. Needs a window:
## godot --path . --resolution 320x240 -s tests/make_portraits.gd

const WHO := ["Amoras", "Momoras", "The Collector", "Pip", "Auntie Antenna", "Tallow", "Sir Napsalot", "Marrow",
	"Drowseman", "Juniper", "Lantern-Witch", "Porcelain Queen", "Old Kettler", "Wren", "Hollow Keeper"]

# Framing for the tall hats and the stoopers: [how far back, how much higher (negative = lower)], in head sizes.
const FRAME := {"The Collector": [8.5, 0.4], "Drowseman": [11.0, -0.4], "Porcelain Queen": [10.0, 0.6],
	"Tallow": [8.5, 0.5], "Lantern-Witch": [9.0, 0.5], "Marrow": [8.5, 0.3], "Wren": [8.5, 0.5]}


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute("res://assets/portraits")
	var looks: Script = load("res://characters/character_looks.gd")
	for who in WHO:
		var view := SubViewport.new()
		view.size = Vector2i(192, 192)
		view.own_world_3d = true
		view.transparent_bg = true
		view.msaa_3d = Viewport.MSAA_4X
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var stand := Node3D.new()
		view.add_child(stand)
		var rig = load("res://characters/character_rig.gd").make(who)
		stand.add_child(rig)
		rig.rotation_degrees.y = -16.0
		var size: Dictionary = looks.SIZES[who]
		var head: float = size["head"]
		var cam := Camera3D.new()
		var frame: Array = FRAME.get(who, [7.0, 0.0])
		cam.position = Vector3(0, size["leg"] + size["torso"] + size["neck"] + head * (0.85 + frame[1]), head * frame[0])
		cam.fov = 30
		stand.add_child(cam)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-28, -35, 0)
		sun.light_color = Color("fff0e0")
		stand.add_child(sun)
		for i in 30:
			await process_frame
		await RenderingServer.frame_post_draw
		var key: String = who.to_lower().trim_prefix("the ").replace(" ", "_").replace("-", "_")
		view.get_texture().get_image().save_png("res://assets/portraits/%s.png" % key)
		view.queue_free()
	quit()
