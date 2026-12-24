extends "res://scenes/prologue_bedroom.gd"
## After the Spire: the real bedroom, a grey morning, then the epilogue cards over black (docs/THE_SPIRE.md).
## Which ones depends on ending_wake / ending_keep / ending_pour and on what the brothers did on the way.

var black: ColorRect


func build() -> void:
	morning = true
	super.build()
	dialogue_ids = []
	GameState.set_objective("")
	lamp.light_energy = 0.0
	for child in get_children():
		if child is WorldEnvironment:
			child.environment.ambient_light_color = Color("b9c0cc")
			child.environment.ambient_light_energy = 0.55
			child.environment.adjustment_saturation = 0.5
	var keep: bool = GameState.flags.get("ending_keep", false)
	for who in ["Amoras", "Momoras"]:
		var body: Node3D = brothers[who]
		if keep:  # nobody got up
			body.hide()
		else:
			body.rotation_degrees.x = -90
			body.position.y = 0.14
			rig_of(body).pose("down")
	if keep:
		move_camera(Vector3(0.2, 2.3, -2.2), Vector3(0, 0.6, 1.8), 0.0)  # from the TV: both beds, empty
		move_camera(Vector3(0.1, 2.0, -1.6), Vector3(0, 0.6, 1.8), 16.0)
	else:  # from the TV, low enough to meet them when they sit
		face_cuts = false
		move_camera(Vector3(1.0, 1.75, -2.5), Vector3(0, 0.45, 0.25), 0.0)
		move_camera(Vector3(0.3, 1.35, -1.9), Vector3(0, 0.6, 0.3), 14.0)

	var layer := CanvasLayer.new()
	layer.layer = 8  # under the cards (10)
	add_child(layer)
	black = ColorRect.new()
	black.color = Color(0, 0, 0, 0)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(black)


func play() -> void:
	var f := GameState.flags
	var ending := "KEEP" if f.get("ending_keep", false) else ("POUR" if f.get("ending_pour", false) else "WAKE")
	if ending != "KEEP":
		await get_tree().process_frame
		DialogueManager.cutscene(true)
		await DialogueManager.beat(1.6)
		for who in ["Amoras", "Momoras"]:  # both at the same time
			var body: Node3D = brothers[who]
			var rig := rig_of(body)
			var leg: float = CharacterLooks.SIZES[who]["leg"]
			rig.pose("sit")
			var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
			t.tween_property(body, "rotation_degrees:x", 0.0, 1.1)
			t.tween_property(body, "position:y", 0.0, 1.1)
			t.tween_property(body, "position:z", body.position.z + leg, 1.1)  # the hips stay where they lay
		await DialogueManager.beat(1.6)
		DialogueManager.cutscene(false)
	DialogueManager.start("EPI_%s_ROOM" % ending)
	await DialogueManager.finished
	await create_tween().tween_property(black, "color:a", 1.0, 1.2).finished
	for id in cards(ending):
		DialogueManager.start(id)
		await DialogueManager.finished


## The epilogue cards of an ending, in the script's order.
static func cards(ending: String) -> Array:
	var f := GameState.flags
	var truth: bool = f.get("juniper_told_truth", false)
	var kind: bool = f.get("juniper_protected", false)
	var gentle: bool = f.get("napsalot_gentle", false)
	var list: Array = []
	match ending:
		"WAKE":
			list = [["CHOSE", true], ["BROOM", true], ["TRUTH", truth], ["KIND", kind], ["GENTLE", gentle],
				["GRUMPY", f.get("napsalot_grumpy", false)], ["KETTLER", true]]
		"KEEP":
			list = [["CHOSE", true], ["LAMP", true], ["TOWN", true], ["TRUTH", truth], ["KIND", kind], ["BROOM", true]]
		"POUR":
			list = [["CHOSE", true], ["COLD", true], ["FREE", true], ["NAMES", true], ["TRUTH", truth], ["GENTLE", gentle], ["BROOM", true]]
	return list.filter(func(c): return c[1]).map(func(c): return "EPI_%s_%s" % [ending, c[0]])
