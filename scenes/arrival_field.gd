extends PrologueScene
## M2 — CS-S04 + CS-S05. The brothers wake on their backs in a field of giant sunflowers under a
## sleeping sun. They sit up and talk; the Collector steps out of the flowers, then walks off into the fog.
## Beats are driven by "cue" nodes in dialogue.json: sit_up, collector_appears, collector_leaves.

const COLLECTOR_START := Vector3(6.5, 0, -3.5)   # hidden in the flowers
const COLLECTOR_STAND := Vector3(2.4, 0, -0.3)
const COLLECTOR_EXIT := Vector3(10, 0, -34)      # "The village is that way." He goes into the fog.

var collector: Node3D
var jar_light: OmniLight3D
var awake := false


func build() -> void:
	dialogue_ids = ["CS-S04", "CS-S05"]
	dream_light(0.026, Vector3(-38, -38, 0))
	var lift := func(x: float, z: float) -> float:  # flat where they stand and where he walks, hills around
		return smoothstep(9.0, 30.0, Vector2(x * 1.3, z * 0.7).length()) * hills(x, z) * 0.85
	ground(lift, ground_material(Color("b99a52"), Color("94924a")))
	Vista.horizon(self, 7, Vector3(-150, 150, -400))
	var clearing := func(p: Vector3) -> bool:  # where they wake, plus the camera's side of it
		return pow(p.x / 4.6, 2) + pow(p.z / 4.0, 2) < 1.0 or (absf(p.x) < 4.0 and p.z > 0.0 and p.z < 7.5)
	sunflowers(Rect2(-40, -62, 80, 90), clearing, Vector3.ZERO, 11, lift)  # skips the clearing where they wake
	far_field(230.0, 5.5, func(q: Vector3) -> int:
		return 0 if q.x > -40.0 and q.x < 40.0 and q.z > -62.0 and q.z < 28.0 else 1, 71, lift)
	grass(Rect2(-22, -26, 44, 40), 2600, func(_p: Vector3) -> bool: return false, 5, Color("a59a4c"), lift)
	Fx.motes(self, Vector3(0, 2.2, 0), Vector3(9, 2.2, 9), Color("ffe2a0"), 60)
	Fx.motes(self, Vector3(0, 5.0, -24), Vector3(30, 4.0, 22), Color("ffd27a"), 90)
	Vista.shafts(self, Vector3(-6, 0, -30), Vector2(30, 18), 9)
	Vista.birds(self, Vector3(0, 30, -40), 48.0)
	Vista.critters(self, Vector3(0, 0, -8), Vector2(10, 12), 28)

	collector = character("The Collector", COLLECTOR_START, 0)
	collector.hide()
	var jar := rig_of(collector).grip
	jar_light = OmniLight3D.new()
	jar_light.light_color = Color("ffb347")
	jar_light.light_energy = 1.8
	jar_light.omni_range = 4.5
	jar.add_child(jar_light)
	var drift := Fx.particles(Color("ffd27a"), 16, 1.8, 0.05)
	drift.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	drift.emission_sphere_radius = 0.16
	drift.gravity = Vector3(0, 0.35, 0)
	drift.initial_velocity_max = 0.12
	jar.add_child(drift)

	# Lying on their backs, heads toward -Z, faces up.
	character("Amoras", Vector3(-0.55, 0.14, 0.6), 0).rotation_degrees.x = -90
	character("Momoras", Vector3(0.55, 0.14, 0.85), 0).rotation_degrees.x = -90
	for who in ["Amoras", "Momoras"]:
		rig_of(brothers[who]).pose("down")

	# The reveal: start on the sleeping sun, sink down over the flowers to the two of them while the title is up.
	move_camera(Vector3(-9, 9.0, 16), Vector3(30, 8.0, -60), 0.0)  # the whole valley, Spire first
	move_camera(Vector3(-1.5, 6.6, 8.5), Vector3(-14, 9.0, -40), 4.5)
	camera_tween.finished.connect(func(): move_camera(Vector3(0.0, 3.3, 2.3), Vector3(0, 0.2, -0.4), 4.0))


func _on_cue(beat: String) -> void:
	match beat:
		"sit_up":
			awake = true
			var delay := 0.0
			for who in ["Amoras", "Momoras"]:
				var t := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				t.tween_interval(delay)
				t.tween_callback(func(): rig_of(brothers[who]).relax(4.0))
				t.tween_property(brothers[who], "rotation_degrees:x", 0.0, 1.0)
				t.parallel().tween_property(brothers[who], "position:y", 0.0, 1.0)
				delay += 0.35
			move_camera(Vector3(0.4, 1.5, 4.6), Vector3(0, 1.15, 0.2), 2.4)
		"collector_appears":
			collector.show()
			_walk_collector(COLLECTOR_STAND, 2.8)
			for who in ["Amoras", "Momoras"]:
				turn_toward(brothers[who], COLLECTOR_STAND, 0.8)
				rig_of(brothers[who]).look_toward(collector)
			move_camera(Vector3(-1.2, 1.4, 4.3), Vector3(1.2, 1.4, -0.4), 2.8)
		"collector_leaves":
			_walk_collector(COLLECTOR_EXIT, 14.0, false).tween_callback(collector.hide)
			create_tween().tween_property(jar_light, "light_energy", 0.0, 12.0)
			for who in ["Amoras", "Momoras"]:  # they watch him go
				turn_toward(brothers[who], COLLECTOR_EXIT, 4.0)
			move_camera(Vector3(-1.6, 1.9, 4.6), Vector3(2.5, 1.5, -6), 5.0)


## While he talks the camera creeps in on him; on the brothers it eases back to the three of them.
func _on_line_started(speaker: String) -> void:
	super(speaker)
	if not awake or not collector.visible or DialogueManager.current.has("cue"):
		return
	if speaker == "The Collector":
		move_camera(Vector3(0.9, 1.75, 2.5), COLLECTOR_STAND + Vector3(0.0, 1.75, 0), 2.6)
	elif brothers.has(speaker):
		move_camera(Vector3(2.0, 1.6, 4.1), (brothers[speaker] as Node3D).position + Vector3(0.3, 1.25, 0), 2.0)


func _walk_collector(to: Vector3, seconds: float, face_brothers_after := true) -> Tween:
	turn_toward(collector, to, 0.4)
	var t := create_tween()
	t.tween_property(collector, "position", to, seconds)
	if face_brothers_after:
		t.tween_callback(turn_toward.bind(collector, Vector3(0, 0, 0.7), 0.6))
	return t

