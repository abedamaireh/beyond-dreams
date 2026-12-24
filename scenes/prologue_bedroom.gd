extends PrologueScene
## CS-S02: the brothers' bedroom in the evening, browsing the console store.
## prologue_midnight.gd reuses this room with midnight = true.
## The camera sits behind them when the screen matters, and cuts to their faces in the TV light when they talk.

const FACES := {"Amoras": Vector3(-0.62, 1.22, -0.55), "Momoras": Vector3(0.68, 1.5, -0.45)}

var midnight := false
var morning := false    # the endings: grey outside, lamp off
var face_cuts := true   # off when a scene holds its own camera
var screen_light: OmniLight3D
var screen_energy := 1.6
var behind := true
var lines := 0
var lamp: OmniLight3D
var tv_color: Color


func build() -> void:
	dream = false
	dialogue_ids = ["CS-S03" if midnight else "CS-S02"]
	if midnight:
		set_environment(Color("05060c"), Color("33436e"), 0.32)
	else:
		set_environment(Color("171a22"), Color("a9b3c9"), 0.36)
	for child in get_children():
		if child is WorldEnvironment:
			child.environment.adjustment_saturation = 0.78
			child.environment.adjustment_contrast = 1.1
	_room()
	_clutter()
	Vista.shafts(self, Vector3(0.5, 0.3, -0.9), Vector2(0.3, 0.2), 3, 6, Color(0.62, 0.74, 1.0, 0.05), 2.2, Vector3(-0.15, 0.45, -0.85))
	Fx.motes(self, Vector3(0, 1.5, -1.2), Vector3(2.0, 1.0, 1.6), Color(0.7, 0.8, 1.0, 0.45), 40).scale_amount_max = 0.3
	var screen_color := Color("dfeeff") if midnight else Color("86b4ff")
	var tv := MeshKit.new()
	tv.box(Vector3(1.55, 0.86, 0.02), Vector3(0, 1.35, -2.79), Color("15121c"), Vector3.ZERO, 0.6)
	if midnight:  # dark, with something warm waiting in the middle
		tv.box(Vector3(0.9, 0.42, 0.01), Vector3(0, 1.39, -2.778), Color("4a2418"), Vector3.ZERO, 0.7)
		tv.box(Vector3(0.6, 0.07, 0.01), Vector3(0, 1.44, -2.772), Color("ffb864"), Vector3.ZERO, 0.9)
		for x in [-0.17, 0.17]:
			tv.box(Vector3(0.28, 0.07, 0.01), Vector3(x, 1.2, -2.772), Color("ffd9a0"), Vector3.ZERO, 0.6)
	else:  # the store page in miniature: nav, key art, price, button
		for i in 4:
			tv.box(Vector3(0.17, 0.05, 0.01), Vector3(-0.64, 1.62 - i * 0.09, -2.778), Color("4a3a60" if i == 0 else "24202e"), Vector3.ZERO, 0.2)
		tv.box(Vector3(0.8, 0.29, 0.01), Vector3(-0.1, 1.52, -2.778), Color("3a1c3c"), Vector3.ZERO, 0.2)
		tv.box(Vector3(0.8, 0.29, 0.01), Vector3(-0.1, 1.23, -2.778), Color("8a3c30"), Vector3.ZERO, 0.2)
		tv.box(Vector3(0.3, 0.07, 0.01), Vector3(0.53, 1.62, -2.778), Color("9a5a20"), Vector3.ZERO, 0.25)
		tv.box(Vector3(0.38, 0.18, 0.01), Vector3(0.55, 1.45, -2.778), Color("24202e"), Vector3.ZERO, 0.2)
		tv.box(Vector3(0.38, 0.1, 0.01), Vector3(0.55, 1.14, -2.778), Color("9a6a30"), Vector3.ZERO, 0.25)
	tv.build(set_material(), self)
	screen_energy = 3.2 if midnight else 1.5
	tv_color = screen_color
	screen_light = omni(Vector3(0, 1.35, -2.2), screen_color, screen_energy, 7.0, true)
	if not midnight:
		lamp = omni(Vector3(2.35, 1.1, -0.35), Color("ffc58a"), 0.9, 4.5)  # nightstand lamp
		DialogueManager.screen_panel.installed.connect(_pulse)
	else:
		omni(Vector3(-2.6, 2.1, -0.8), Color("6f8ad0"), 0.5, 4.0)     # moonlight

	character("Amoras", Vector3(-0.62, 0, -0.55), 172)
	character("Momoras", Vector3(0.68, 0, -0.45), 188)
	rig_of(brothers["Amoras"]).pose("game")
	if midnight:
		for who in brothers:
			rig_of(brothers[who]).mood("sad")
			rig_of(brothers[who]).relax()
	move_camera(Vector3(0.0, 2.2, 2.7), Vector3(0, 1.1, -2.8), 0.0)
	move_camera(Vector3(0.0, 1.95, 1.7), Vector3(0, 1.15, -2.8), 14.0)


func _room() -> void:
	var k := MeshKit.new()
	var wood := Color("6d5a4c")
	for i in 12:  # floorboards
		k.box(Vector3(0.49, 0.06, 6), Vector3(-2.75 + i * 0.5, -0.03, 0), Color("7a6656").darkened(0.06 * (i % 3)))
	k.box(Vector3(6, 3, 0.1), Vector3(0, 1.5, -3.05), Color("8d95a6"))
	k.box(Vector3(6, 3, 0.1), Vector3(0, 1.5, 3.05), Color("8d95a6"))
	k.box(Vector3(6.2, 0.1, 6.2), Vector3(0, 3.05, 0), Color("9aa0ad"))
	for side in [-1, 1]:
		k.box(Vector3(0.1, 3, 6), Vector3(side * 3.05, 1.5, 0), Color("858da0"))
		k.box(Vector3(0.04, 0.14, 6), Vector3(side * 2.98, 0.07, 0), wood)
	k.box(Vector3(6, 0.14, 0.04), Vector3(0, 0.07, -2.98), wood)
	# window, curtains
	k.box(Vector3(0.06, 1.2, 1.4), Vector3(-2.97, 1.8, -0.8), wood)
	k.box(Vector3(0.05, 1.05, 1.25), Vector3(-2.95, 1.8, -0.8), Color("24325e") if midnight else Color("aab2bf") if morning else Color("c98a6a"), Vector3.ZERO, 0.45)
	k.box(Vector3(0.04, 1.05, 0.04), Vector3(-2.91, 1.8, -0.8), wood)
	k.box(Vector3(0.04, 0.04, 1.25), Vector3(-2.91, 1.8, -0.8), wood)
	for side in [-1, 1]:
		for f in 4:
			k.tube(0.05, 0.06, 1.5, Vector3(-2.87, 1.75, -0.8 + side * (0.62 + f * 0.09)), Color("4d5a78").darkened(0.1 * (f % 2)), Vector3.ZERO, 0.0, 6)
	# TV stand, TV, console, controllers, games
	k.box(Vector3(2.4, 0.06, 0.65), Vector3(0, 0.78, -2.62), wood)
	for x in [-1.12, 0.0, 1.12]:
		k.box(Vector3(0.06, 0.76, 0.6), Vector3(x, 0.38, -2.62), wood.darkened(0.15))
	k.box(Vector3(2.3, 0.05, 0.6), Vector3(0, 0.4, -2.62), wood.darkened(0.1))
	k.box(Vector3(1.72, 1.02, 0.08), Vector3(0, 1.35, -2.85), Color("15161a"))
	k.box(Vector3(0.5, 0.04, 0.24), Vector3(0, 0.82, -2.8), Color("15161a"))
	k.box(Vector3(0.46, 0.09, 0.32), Vector3(0.82, 0.86, -2.6), Color("2b2c33"))
	k.box(Vector3(0.1, 0.015, 0.01), Vector3(0.82, 0.87, -2.435), Color("6fc3ff"), Vector3.ZERO, 0.9)
	for i in 13:
		k.box(Vector3(0.05, 0.24 + 0.02 * (i % 3), 0.2), Vector3(-1.0 + i * 0.062, 0.55, -2.6),
			[Color("a3564a"), Color("56779a"), Color("b59a58"), Color("5f8a70"), Color("77608f")][i % 5], Vector3(0, 0, 8 if i == 12 else 0))
	# rug
	k.tube(1.35, 1.35, 0.02, Vector3(0, 0.012, -0.5), Color("5a6484"), Vector3.ZERO, 0.0, 28)
	k.torus(1.05, 1.2, Vector3(0, 0.02, -0.5), Color("8a93ad"))
	# two beds: Amoras's unmade and orange, Momoras's made and blue
	for side in [-1, 1]:
		var x: float = side * 2.15
		k.box(Vector3(1.35, 0.3, 2.3), Vector3(x, 0.25, 1.6), wood)
		k.box(Vector3(1.4, 0.95, 0.08), Vector3(x, 0.5, 2.78), wood.darkened(0.15))
		k.box(Vector3(1.25, 0.18, 2.2), Vector3(x, 0.47, 1.6), Color("c9cdd6"))
		k.ball(Vector3(0.42, 0.12, 0.24), Vector3(x, 0.62, 2.42), Color("dfe2e8"))
	k.box(Vector3(1.34, 0.12, 1.5), Vector3(2.15, 0.56, 1.25), Color("4f6690"))
	k.box(Vector3(1.36, 0.1, 0.25), Vector3(2.15, 0.6, 1.95), Color("6f86b0"))
	for i in 5:
		k.ball(Vector3(0.45, 0.14, 0.4), Vector3(-2.3 + (i % 2) * 0.35, 0.6, 0.8 + i * 0.28), Color("a8603c").lightened(0.05 * (i % 2)), Vector3(0, i * 40, 8))
	# nightstand, lamp, clock
	k.box(Vector3(0.5, 0.6, 0.45), Vector3(2.65, 0.3, -0.35), wood)
	k.box(Vector3(0.4, 0.2, 0.02), Vector3(2.65, 0.42, -0.585), wood.lightened(0.1))
	k.tube(0.03, 0.06, 0.25, Vector3(2.65, 0.72, -0.35), Color("3c3f48"))
	k.tube(0.1, 0.17, 0.2, Vector3(2.65, 0.92, -0.35), Color("6f7587") if midnight or morning else Color("ffd9a6"), Vector3.ZERO, 0.0 if midnight or morning else 0.7)
	k.box(Vector3(0.18, 0.08, 0.06), Vector3(2.5, 0.65, -0.5), Color("1c1d22"), Vector3(0, -20, 0))
	k.box(Vector3(0.12, 0.04, 0.01), Vector3(2.49, 0.65, -0.535), Color("ff5a4a"), Vector3(0, -20, 0), 0.8)
	# posters: games they've finished (our own, all made up)
	for p in [[Vector3(-1.75, 1.95, -2.98), Color("3a4a78"), Color("e0b45a"), 4.0], [Vector3(1.75, 2.0, -2.98), Color("7a3f3a"), Color("d7d0c0"), -3.0],
			[Vector3(2.35, 1.5, -2.98), Color("3f6a5a"), Color("c8d890"), 2.0]]:
		k.box(Vector3(0.62, 0.86, 0.015), p[0], p[1], Vector3(0, 0, p[3]))
		k.ball(Vector3(0.16, 0.16, 0.01), p[0] + Vector3(0, 0.12, 0.01), p[2])
		k.prism(Vector3(0.5, 0.3, 0.01), p[0] + Vector3(0, -0.2, 0.01), p[1].lightened(0.25), Vector3(0, 0, p[3]))
	# the floor: a pile of clothes, a controller lead, a mug
	for i in 4:
		k.ball(Vector3(0.22, 0.08, 0.18), Vector3(-1.2 + i * 0.12, 0.07 + i * 0.03, 0.75 + (i % 2) * 0.12), [Color("8a3a24"), Color("5d7290"), Color("c9cdd6"), Color("3d3a45")][i])
	k.tube(0.045, 0.04, 0.1, Vector3(1.28, 0.06, -1.1), Color("b5bac4"))
	k.build(set_material(), self)


## Two brothers' worth of things: shelves, a desk, a door, books, shoes, cables, and the city out of the window.
func _clutter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	var k := MeshKit.new()
	var wood := Color("6d5a4c")
	var spines := [Color("a3564a"), Color("56779a"), Color("b59a58"), Color("5f8a70"), Color("77608f"), Color("c9cdd6")]
	for shelf in [[Vector3(-2.82, 2.35, 1.0), 90.0], [Vector3(2.82, 2.2, -1.7), -90.0], [Vector3(-1.2, 2.3, 2.9), 180.0]]:
		var b := Basis(Vector3.UP, deg_to_rad(shelf[1]))
		var at: Vector3 = shelf[0]
		var turn := Vector3(0, shelf[1], 0)
		k.box(Vector3(1.3, 0.05, 0.28), at, wood, turn)
		var x := -0.6
		while x < 0.3:
			var w := rng.randf_range(0.04, 0.09)
			var h := rng.randf_range(0.18, 0.3)
			k.box(Vector3(w, h, 0.2), at + b * Vector3(x, h / 2 + 0.025, 0), spines[rng.randi() % 6], turn + Vector3(0, 0, rng.randf_range(-4, 4)))
			x += w + 0.008
		k.ball(Vector3.ONE * 0.09, at + b * Vector3(0.45, 0.12, 0), Color("d0a060"), Vector3.ZERO, 0.0, 10)  # a figurine
		k.ball(Vector3.ONE * 0.065, at + b * Vector3(0.45, 0.25, 0), Color("d0a060"), Vector3.ZERO, 0.0, 10)
	# the door, behind them
	k.box(Vector3(1.05, 2.25, 0.06), Vector3(0.9, 1.12, 2.98), wood.darkened(0.25))
	k.box(Vector3(0.92, 2.15, 0.08), Vector3(0.9, 1.08, 2.96), Color("8a8f9c"))
	k.ball(Vector3.ONE * 0.045, Vector3(0.55, 1.05, 2.9), Color("b8bfc9"))
	k.box(Vector3(0.5, 0.35, 0.01), Vector3(0.9, 1.65, 2.915), Color("c9d6e6"), Vector3(0, 0, 4))
	k.limb(Vector3(-0.2, 1.7, 2.95), Vector3(-0.2, 1.7, 2.85), 0.02, 0.02, Color("3c3f48"))
	k.ball(Vector3(0.22, 0.42, 0.09), Vector3(-0.2, 1.3, 2.87), Color("5a6e8c"), Vector3.ZERO, 0.0, 10)  # a coat on its hook
	# desk, chair and a sleeping laptop in the corner
	k.box(Vector3(0.6, 0.05, 1.1), Vector3(-2.65, 0.76, -2.2), wood)
	for z in [-2.7, -1.7]:
		k.box(Vector3(0.55, 0.74, 0.05), Vector3(-2.65, 0.37, z), wood.darkened(0.2))
	k.box(Vector3(0.3, 0.02, 0.4), Vector3(-2.62, 0.8, -2.2), Color("2b2c33"))
	k.box(Vector3(0.02, 0.28, 0.4), Vector3(-2.79, 0.94, -2.2), Color("2b2c33"), Vector3(0, 0, 10))
	k.box(Vector3(0.42, 0.05, 0.42), Vector3(-2.1, 0.45, -2.15), Color("3d424e"))
	k.box(Vector3(0.05, 0.55, 0.42), Vector3(-1.9, 0.72, -2.15), Color("3d424e"), Vector3(0, 0, -8))
	k.tube(0.03, 0.03, 0.43, Vector3(-2.1, 0.22, -2.15), Color("22262c"))
	for i in 6:  # papers and homework nobody is doing
		k.box(Vector3(0.21, 0.004, 0.28), Vector3(-1.5 + rng.randf_range(-0.7, 0.7), 0.006 + i * 0.001, -1.7 + rng.randf_range(-0.4, 0.6)),
			Color("d7dbe2"), Vector3(0, rng.randf() * 180, 0))
	for side in [-1.0, 1.0]:  # shoes kicked off
		k.ball(Vector3(0.09, 0.06, 0.16), Vector3(1.55 + side * 0.13, 0.06, 0.35 + side * 0.08), Color("8a3a34"), Vector3(0, 30 * side, 0), 0.0, 10)
		k.ball(Vector3(0.09, 0.06, 0.16), Vector3(-1.6 + side * 0.13, 0.06, 0.1), Color("39465c"), Vector3(0, -18 * side, 0), 0.0, 10)
	for lead in [[Vector3(0.82, 0.02, -2.3), Vector3(-0.45, 0.02, -1.0)], [Vector3(0.82, 0.02, -2.3), Vector3(0.6, 0.02, -0.75)]]:
		var last: Vector3 = lead[0]
		for i in range(1, 9):
			var p: Vector3 = (lead[0] as Vector3).lerp(lead[1], i / 8.0) + Vector3(sin(i * 1.9) * 0.09, 0, 0)
			k.limb(last, p, 0.01, 0.01, Color("22262c"), 0.0, 4)
			last = p
	# ceiling lamp (off), a plant, a snack bag, headphones
	k.tube(0.02, 0.02, 0.3, Vector3(0, 2.86, 0), Color("3c3f48"))
	k.tube(0.14, 0.34, 0.2, Vector3(0, 2.62, 0), Color("9aa0ad"))
	k.tube(0.14, 0.11, 0.28, Vector3(2.7, 0.14, -2.6), Color("8a6a58"))
	for i in 9:
		var a := i * 2.4
		k.ball(Vector3(0.05, 0.19, 0.02), Vector3(2.7 + sin(a) * 0.1, 0.45 + (i % 3) * 0.08, -2.6 + cos(a) * 0.1),
			Color("567a58"), Vector3(cos(a) * 30, 0, -sin(a) * 30), 0.0, 8)
	k.box(Vector3(0.22, 0.09, 0.3), Vector3(-0.1, 0.06, -1.15), Color("c2924e"), Vector3(0, 24, 8))
	k.torus(0.09, 0.12, Vector3(2.62, 0.63, -0.18), Color("22262c"))
	# the city out of the window
	for i in 9:
		var h := rng.randf_range(0.2, 0.62)
		var z := -1.36 + i * 0.14
		k.box(Vector3(0.006, h, 0.12), Vector3(-2.918, 1.28 + h / 2, z), Color("2a3050") if midnight else Color("6a5566"))
		for w in 2:
			if rng.randf() < 0.6:
				k.box(Vector3(0.004, 0.035, 0.03), Vector3(-2.912, 1.34 + rng.randf() * (h - 0.1), z + rng.randf_range(-0.035, 0.035)),
					Color("ffd9a0"), Vector3.ZERO, 0.7)
	k.build(set_material(), self)


func _on_line_started(speaker: String) -> void:
	super(speaker)
	lines += 1
	if not face_cuts:
		return
	var screen_matters: bool = DialogueManager.screen_panel.visible  # no face cuts behind the console
	if screen_matters or lines == 1 or not FACES.has(speaker):
		if not behind:
			behind = true
			move_camera(Vector3(0.0, 2.0, 1.7), Vector3(0, 1.15, -2.8), 0.0)
			move_camera(Vector3(0.0, 1.8, 1.0), Vector3(0, 1.2, -2.8), 9.0)
		return
	# Their faces, lit by the TV. Cut in once, then drift between them.
	var face: Vector3 = FACES[speaker]
	var from := Vector3(face.x * 0.35, 1.3, -2.25)
	if behind:
		behind = false
		move_camera(from + Vector3(0, 0.05, -0.2), face.lerp(Vector3(0, 1.35, -0.5), 0.45), 0.0)
	move_camera(from, face.lerp(Vector3(0, 1.35, -0.5), 0.35), 2.2)


## The install finishes: the console throws light across the room.
func _pulse() -> void:
	screen_energy = 7.0
	create_tween().tween_property(self, "screen_energy", 1.5, 1.2).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


func _on_cue(beat: String) -> void:
	if beat == "lights_out":
		var t := create_tween().set_parallel()
		t.tween_property(self, "screen_energy", 0.25, 2.5)
		t.tween_property(lamp, "light_energy", 0.0, 1.2)
		for child in get_children():
			if child is WorldEnvironment:
				t.tween_property(child.environment, "ambient_light_energy", 0.1, 2.5)


func _process(_delta: float) -> void:  # the screen light breathes
	var t := Time.get_ticks_msec() / 1000.0
	var tints := {"ask": Color("ffb070"), "boring": Color("4a4a70")}  # the light on their faces matches the page
	var tint: Color = tints.get(DialogueManager.screen_panel.view, tv_color) if DialogueManager.screen_panel.visible else tv_color
	screen_light.light_color = screen_light.light_color.lerp(tint, 0.1)
	screen_light.light_energy = screen_energy * (1.0 + sin(t * 3.3) * 0.1 + sin(t * 11.0) * 0.04)
