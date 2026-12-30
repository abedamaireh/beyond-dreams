class_name CharacterLooks
extends RefCounted
## What each character is made of: proportions and shapes. CharacterRig.make() calls dress().
## Each joint has its own MeshKit in rig.kits (limbs hang down along -Y, torso and head grow up along +Y).

## "big": how much larger than life the head is drawn ("head" already counts it).
const SIZES := {
	"Amoras": {"leg": 0.5, "torso": 0.4, "neck": 0.03, "head": 0.3, "shoulder": 0.19, "arm": 0.46, "hip": 0.095, "big": 1.58},
	"Momoras": {"leg": 0.6, "torso": 0.44, "neck": 0.03, "head": 0.29, "shoulder": 0.185, "arm": 0.52, "hip": 0.09, "big": 1.55},
	"Pip": {"leg": 0.32, "torso": 0.34, "neck": 0.03, "head": 0.24, "shoulder": 0.15, "arm": 0.36, "hip": 0.07, "big": 1.2},
	"Auntie Antenna": {"leg": 0.74, "torso": 0.62, "neck": 0.09, "head": 0.25, "shoulder": 0.25, "arm": 0.66, "hip": 0.12, "big": 1.25},
	"Tallow": {"leg": 0.44, "torso": 0.36, "neck": 0.04, "head": 0.234, "shoulder": 0.16, "arm": 0.42, "hip": 0.08, "big": 1.3},
	"The Collector": {"leg": 1.02, "torso": 0.66, "neck": 0.1, "head": 0.2, "shoulder": 0.24, "arm": 0.86, "hip": 0.1},
	"Pallid": {"leg": 0.64, "torso": 0.46, "neck": 0.05, "head": 0.2, "shoulder": 0.2, "arm": 0.72, "hip": 0.09},
	"Sir Napsalot": {"leg": 1.05, "torso": 0.92, "neck": 0.08, "head": 0.34, "shoulder": 0.46, "arm": 1.05, "hip": 0.2},
	"Marrow": {"leg": 0.66, "torso": 0.5, "neck": 0.05, "head": 0.263, "shoulder": 0.25, "arm": 0.58, "hip": 0.11, "big": 1.25},
	"Drowseman": {"leg": 1.45, "torso": 1.05, "neck": 0.1, "head": 0.3, "shoulder": 0.48, "arm": 1.3, "hip": 0.2},
	"Dummy": {"leg": 0.6, "torso": 0.52, "neck": 0.05, "head": 0.2, "shoulder": 0.26, "arm": 0.55, "hip": 0.1},
	"Juniper": {"leg": 0.46, "torso": 0.4, "neck": 0.04, "head": 0.264, "shoulder": 0.17, "arm": 0.46, "hip": 0.08, "big": 1.2},
	"Chipped": {"leg": 0.3, "torso": 0.3, "neck": 0.02, "head": 0.2, "shoulder": 0.16, "arm": 0.36, "hip": 0.09},
	"Lantern-Witch": {"leg": 0.66, "torso": 0.56, "neck": 0.08, "head": 0.25, "shoulder": 0.23, "arm": 0.64, "hip": 0.11, "big": 1.25},
	"Porcelain Queen": {"leg": 1.5, "torso": 0.95, "neck": 0.16, "head": 0.28, "shoulder": 0.34, "arm": 1.15, "hip": 0.18},
	"Old Kettler": {"leg": 0.56, "torso": 0.5, "neck": 0.04, "head": 0.25, "shoulder": 0.22, "arm": 0.56, "hip": 0.1, "big": 1.25},
	"Wren": {"leg": 0.7, "torso": 0.46, "neck": 0.02, "head": 0.234, "shoulder": 0.18, "arm": 0.6, "hip": 0.09, "big": 1.3},
	"Hollow Keeper": {"leg": 1.35, "torso": 0.9, "neck": 0.08, "head": 0.3, "shoulder": 0.38, "arm": 1.2, "hip": 0.16},
	"Greywether": {"leg": 1.28, "torso": 0.9, "neck": 0.12, "head": 0.27, "shoulder": 0.38, "arm": 1.15, "hip": 0.16},
}
const INK := Color("1b1a20")
const SKIN := Color("c98d66")
const SKIN_PALE := Color("d9b79d")


static func dress(r: CharacterRig) -> void:
	match r.kind:
		"Amoras": _amoras(r)
		"Momoras": _momoras(r)
		"Pip": _pip(r)
		"Auntie Antenna": _auntie(r)
		"Tallow": _tallow(r)
		"Hollow Keeper": _keeper(r)
		"Old Kettler": _kettler(r)
		"Wren": _wren(r)
		"The Collector": _collector(r)
		"Pallid": _pallid(r)
		"Greywether": _greywether(r)
		"Sir Napsalot": _napsalot(r)
		"Marrow": _marrow(r)
		"Drowseman": _drowseman(r)
		"Dummy": _dummy(r)
		"Juniper": _juniper(r)
		"Chipped": _chipped(r)
		"Lantern-Witch": _witch(r)
		"Porcelain Queen": _queen(r)


# --- the brothers ---------------------------------------------------------------------------------------

## What the brothers wear, picked in the menu (looks only). Capes, hats, crowns and visors belong to the dream: in the
## real world they are two boys in hoodies.
## hood, trim, shirt (open over it, or none), pants, shoe; optional cape, hair, robe (a long skirt), stars, hat, crown,
## visor, cap, chains.
const OUTFITS := {
	"adventurers": {"name": "The Adventurers",
		"Amoras": {"hood": "3f8a45", "trim": "2c6233", "shirt": "a9adb3", "pants": "6b4a34", "shoe": "3f8a45", "cape": "23593a"},
		"Momoras": {"hood": "c2333a", "trim": "8c1f2b", "shirt": "", "pants": "2b2a33", "shoe": "c2333a", "cape": "a8232f"}},
	"mages": {"name": "The Mages",
		"Amoras": {"hood": "2a2430", "trim": "d23c8c", "shirt": "", "pants": "2a2430", "shoe": "7a5238", "robe": "2a2430", "cape": "8f2866"},
		"Momoras": {"hood": "1f6f78", "trim": "e0b04a", "shirt": "", "pants": "23435a", "shoe": "7a5238", "robe": "1f6f78", "hat": "1b4a63"}},
	"hackers": {"name": "The Hackers",
		"Amoras": {"hood": "26222a", "trim": "e23b4a", "shirt": "c9303f", "pants": "201d24", "shoe": "c9303f", "visor": "ff4d5e", "chains": true},
		"Momoras": {"hood": "1d2a48", "trim": "3fb8ff", "shirt": "", "pants": "1b2136", "shoe": "2f7fd6", "visor": "4fc8ff", "chains": true}},
	"elements": {"name": "The Elemental Brothers",
		"Amoras": {"hood": "c9382c", "trim": "ff9a3d", "shirt": "", "pants": "26232b", "shoe": "e0562e", "cape": "e8702e"},
		"Momoras": {"hood": "1f5c7d", "trim": "8fe0ff", "shirt": "", "pants": "1f3a55", "shoe": "2f8fc0", "cape": "7fcdf0"}},
	"dreamers": {"name": "The Dreamers",
		"Amoras": {"hood": "4a78d6", "trim": "ffe08a", "shirt": "", "pants": "4a78d6", "shoe": "e9eefc", "cape": "2f55b0", "hair": "6b4aa8", "cap": "7a55c8", "stars": true},
		"Momoras": {"hood": "7d5cc9", "trim": "ffe08a", "shirt": "", "pants": "7d5cc9", "shoe": "e9eefc", "hair": "cfc4ee", "stars": true}},
	"legends": {"name": "The Legends",
		"Amoras": {"hood": "3f8a45", "trim": "e8b83f", "shirt": "", "pants": "5a4030", "shoe": "e8b83f", "cape": "2a7040", "crown": true},
		"Momoras": {"hood": "c2333a", "trim": "e8b83f", "shirt": "", "pants": "2b2a33", "shoe": "e8b83f", "cape": "a8232f", "crown": true}},
}
static var outfit := "adventurers"


static func _amoras(r: CharacterRig) -> void:
	var hair := _hoodie(r, SKIN, Color("35211b"))
	var h: MeshKit = r.kits["head"]
	h.ball(Vector3(0.196, 0.165, 0.196), Vector3(0, 0.25, -0.024), hair)
	h.ball(Vector3(0.172, 0.15, 0.1), Vector3(0, 0.17, -0.1), hair)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 46:  # curly: clumps of little balls, not spikes
		var a := i * 2.4
		var up := rng.randf_range(0.2, 0.98)
		var out := Vector3(sin(a) * sqrt(1.0 - up * up), up, cos(a) * sqrt(1.0 - up * up))
		if out.z > 0.55 and up < 0.6:
			continue  # keep the face free
		var root := Vector3(0, 0.25, -0.02) + out * Vector3(0.195, 0.165, 0.195)
		h.ball(Vector3.ONE * rng.randf_range(0.045, 0.072), root, hair.lightened(0.07 * (i % 3)), Vector3.ZERO, 0.0, 9)
	for x in [-0.1, -0.03, 0.05, 0.12]:
		h.ball(Vector3.ONE * 0.046, Vector3(x, 0.325, 0.145), hair)
		h.ball(Vector3.ONE * 0.032, Vector3(x + 0.035, 0.292, 0.168), hair.lightened(0.07))
	_face(r, 0.076, 0.168, 0.168, 0.044, Color("5a3018"), hair, 0.092)

	# Hip lantern: the lamplighter's.
	var lamp := MeshKit.new()
	lamp.tube(0.005, 0.045, 0.03, Vector3(0, 0.0, 0), Color("6b5330"))
	lamp.tube(0.038, 0.038, 0.075, Vector3(0, -0.055, 0), Color("ffb04a"), Vector3.ZERO, 0.75)
	lamp.tube(0.048, 0.048, 0.015, Vector3(0, -0.1, 0), Color("6b5330"))
	_dream_part(r, lamp, r.j["hips"], Vector3(0.23, 0.0, 0.06))


static func _momoras(r: CharacterRig) -> void:
	var hair := _hoodie(r, SKIN_PALE, Color("201f2b"))
	var h: MeshKit = r.kits["head"]
	h.ball(Vector3(0.193, 0.165, 0.193), Vector3(0, 0.255, -0.024), hair)
	h.ball(Vector3(0.175, 0.17, 0.11), Vector3(0, 0.17, -0.09), hair)
	for i in 14:  # tousled: soft tufts falling every way
		var a := i * 2.4
		var up := 0.35 + 0.6 * fposmod(i * 0.618, 1.0)
		var out := Vector3(sin(a) * sqrt(1.0 - up * up), up, cos(a) * sqrt(1.0 - up * up))
		if out.z > 0.5 and up < 0.7:
			continue
		var root := Vector3(0, 0.25, -0.02) + out * Vector3(0.17, 0.145, 0.17)
		h.cone(root, root + out * 0.09 + Vector3(0.03, -0.035, 0.0), 0.06, hair.lightened(0.05 * (i % 3)))
	for x in [-0.13, -0.075, -0.015, 0.05, 0.11]:  # the fringe, swept to one side
		h.cone(Vector3(x, 0.385 - absf(x) * 0.35, 0.09), Vector3(x + 0.035, 0.262, 0.182), 0.05, hair.lightened(0.04))
	_face(r, 0.076, 0.168, 0.164, 0.04, Color("4d8fe0"), hair, 0.088)
	var visor: bool = _worn(r).has("visor")
	var g := MeshKit.new() if visor else h
	for side in [-1, 1]:  # black square glasses
		for bar in [[0.0, 0.056, 0.128, 0.013], [0.0, -0.056, 0.128, 0.013], [0.06, 0.0, 0.013, 0.12], [-0.06, 0.0, 0.013, 0.12]]:
			g.box(Vector3(bar[2], bar[3], 0.012), Vector3(side * 0.078 + bar[0], 0.168 + bar[1], 0.208 - absf(side * 0.078 + bar[0]) * 0.12), INK)
		g.limb(Vector3(side * 0.142, 0.185, 0.188), Vector3(side * 0.19, 0.185, 0.03), 0.007, 0.007, INK, 0.0, 5)
	g.box(Vector3(0.04, 0.012, 0.012), Vector3(0, 0.182, 0.21), INK)
	if visor:  # no glasses under it
		r.real_parts.append(g.build(r.skin, r.j["head"]))

	# Strands that never come down: the static holds them up.
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		var pivot := Node3D.new()
		pivot.position = Vector3(sin(a) * 0.08, 0.385, -0.03 + cos(a) * 0.08)
		var tilt := Vector3(cos(a) * 34.0, 0, -sin(a) * 34.0)
		pivot.set_meta("rest", tilt)
		pivot.rotation_degrees = tilt
		r.j["head"].add_child(pivot)
		var k := MeshKit.new()
		var p := Vector3.ZERO
		var bend := rng.randf_range(-0.5, 0.5)
		for piece in 3:  # a soft curl, not a spike
			var next := p + Vector3(sin(bend), cos(bend), 0) * rng.randf_range(0.025, 0.04)
			k.limb(p, next, 0.018 - piece * 0.004, 0.014 - piece * 0.004, hair.lightened(0.05 * piece), 0.0, 5)
			p = next
			bend += rng.randf_range(0.35, 0.75)
		r.meshes.append(k.build(r.skin, pivot))
		r.strands.append(pivot)
		if _worn(r).has("hat") or _worn(r).has("crown"):
			r.real_parts.append(pivot)  # nothing sticks out through a hat
	var crackle := Fx.particles(VisualSpec.color("shaders.hair_static", Color("a8d4ff")), 7, 0.45, 0.035)
	crackle.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	crackle.emission_sphere_radius = 0.26
	crackle.initial_velocity_max = 0.5
	crackle.position.y = 0.36
	r.j["head"].add_child(crackle)
	r.dream_parts.append(crackle)


static func _worn(r: CharacterRig) -> Dictionary:
	return OUTFITS.get(outfit, OUTFITS["adventurers"])[r.kind]


## Everything but the hair and the face: a hoodie, trousers and big sneakers, and what the outfit adds in the dream.
## Returns the hair colour.
static func _hoodie(r: CharacterRig, skin: Color, own_hair: Color) -> Color:
	var o := _worn(r)
	var hood := VisualSpec.tint(r.kind, "primary", Color(o["hood"]))
	var trim := VisualSpec.tint(r.kind, "accent", Color(o["trim"]))
	var hair := VisualSpec.tint(r.kind, "secondary", Color(o["hair"]) if o.has("hair") else own_hair)
	var pants := Color(o["pants"])
	var shoe := Color(o["shoe"])
	var white := Color("f1ece2")
	var tall: float = r.size["torso"] / 0.4
	var half: float = r.size["leg"] * 0.5
	for s in [["l", 1], ["r", -1]]:
		r.kits["leg_" + s[0]].limb(Vector3(0, 0.02, 0), Vector3(0, -half, 0), 0.098, 0.09, pants)
		var k: MeshKit = r.kits["shin_" + s[0]]
		k.limb(Vector3.ZERO, Vector3(0, -half * 0.62, 0), 0.09, 0.082, pants)
		k.torus(0.062, 0.1, Vector3(0, -half * 0.58, 0), pants.darkened(0.22))                        # turn-up
		k.tube(0.074, 0.08, 0.09, Vector3(0, -half + 0.1, -0.005), shoe)                                 # high-top
		k.ball(Vector3(0.088, 0.07, 0.115), Vector3(0, -half + 0.062, 0.035), shoe)
		k.ball(Vector3(0.078, 0.052, 0.062), Vector3(0, -half + 0.05, 0.108), white)                     # toe cap
		k.ball(Vector3(0.098, 0.026, 0.148), Vector3(0, -half + 0.022, 0.038), white)                    # sole
		for lace in 2:
			k.box(Vector3(0.07, 0.012, 0.02), Vector3(0, -half + 0.105 + lace * 0.03, 0.09 - lace * 0.016), white, Vector3(-30, 0, 0))
		var arm: float = r.size["arm"] * 0.5
		r.kits["arm_" + s[0]].limb(Vector3.ZERO, Vector3(0, -arm, 0), 0.078, 0.074, hood)
		var f: MeshKit = r.kits["fore_" + s[0]]
		f.limb(Vector3.ZERO, Vector3(0, -arm * 0.74, 0), 0.074, 0.07, hood)
		f.torus(0.05, 0.082, Vector3(0, -arm * 0.74, 0), trim)
		f.ball(Vector3(0.056, 0.064, 0.06), Vector3(0, -arm * 0.98, 0), skin)
		f.ball(Vector3(0.022, 0.034, 0.022), Vector3(-s[1] * 0.045, -arm * 0.95, 0.034), skin)

	var t: MeshKit = r.kits["torso"]
	t.ball(Vector3(0.17, 0.09, 0.135), Vector3(0, 0.0, 0), pants)
	t.tube(0.165, 0.198, 0.27 * tall, Vector3(0, 0.17 * tall, 0), hood)
	t.ball(Vector3(0.196, 0.1, 0.15), Vector3(0, 0.32 * tall, 0), hood)
	t.torus(0.15, 0.206, Vector3(0, 0.045, 0), trim)                                                     # hem
	if o["shirt"] != "":
		t.box(Vector3(0.12, 0.29 * tall, 0.05), Vector3(0, 0.2 * tall, 0.166), Color(o["shirt"]), Vector3(-5, 0, 0))
		for side in [-1, 1]:
			t.box(Vector3(0.022, 0.3 * tall, 0.03), Vector3(side * 0.066, 0.2 * tall, 0.186), trim, Vector3(-5, 0, 0))
	else:
		t.box(Vector3(0.21, 0.085, 0.03), Vector3(0, 0.12, 0.178), hood.darkened(0.16), Vector3(-6, 0, 0))  # front pocket
	for side in [-1, 1]:  # drawstrings
		t.limb(Vector3(side * 0.045, 0.35 * tall, 0.15), Vector3(side * 0.05, 0.25 * tall, 0.196), 0.008, 0.008, white, 0.0, 5)
	t.torus(0.085, 0.165, Vector3(0, 0.385 * tall, -0.012), hood.lightened(0.05), Vector3(10, 0, 0))      # the hood, down
	t.ball(Vector3(0.15, 0.1, 0.085), Vector3(0, 0.35 * tall, -0.14), hood.darkened(0.08))
	if o.get("stars", false):
		for at in [Vector3(-0.1, 0.27, 0.16), Vector3(0.12, 0.2, 0.165), Vector3(-0.12, 0.13, 0.155), Vector3(0.09, 0.3, -0.13), Vector3(-0.08, 0.17, -0.18)]:
			for turn in [0, 45]:
				t.box(Vector3(0.036, 0.036, 0.012), at * Vector3(1, tall, 1), trim, Vector3(0, 0, turn), 0.35)
	if o.get("chains", false):
		for i in 9:
			var a := lerpf(-1.1, 1.1, i / 8.0)
			t.ball(Vector3.ONE * 0.014, Vector3(sin(a) * 0.13, (0.24 + 0.1 * absf(sin(a))) * tall, 0.15 + cos(a) * 0.05), Color("c8ced8"), Vector3.ZERO, 0.0, 6)
	if o.has("robe"):
		_skirt(r, 0.175, 0.27, r.size["leg"] * 0.72, [Color(o["robe"]), Color(o["robe"]).lightened(0.05)], 14, true)
	if o.has("cape"):
		_cape(r, Color(o["cape"]), trim, tall)

	var h: MeshKit = r.kits["head"]
	h.tube(0.05, 0.05, 0.08, Vector3(0, 0.0, 0), skin)
	h.ball(Vector3(0.186, 0.186, 0.182), Vector3(0, 0.18, 0), skin, Vector3.ZERO, 0.0, 20)
	for side in [-1, 1]:
		h.ball(Vector3(0.03, 0.042, 0.03), Vector3(side * 0.185, 0.165, 0), skin)
	h.ball(Vector3(0.018, 0.015, 0.018), Vector3(0, 0.138, 0.182), skin.darkened(0.08))
	_headgear(r, o, trim)
	return hair


## Five slats from the shoulders that lift as he runs (the rig sways everything in `skirt`; PI = the back).
static func _cape(r: CharacterRig, cloth: Color, trim: Color, tall: float) -> void:
	var node := r._joint("cape", r.j["torso"], Vector3(0, 0.37 * tall, -0.12))
	r.skirt.append([node, PI])
	r.dream_parts.append(node)
	var k: MeshKit = r.kits["cape"]
	var long: float = r.size["torso"] * 0.92 + r.size["leg"] * 0.68
	for i in 5:
		var x := (i - 2) / 2.0
		var turn := Vector3(9.0 - absf(x) * 2.0, -x * 16.0, x * 7.0)
		var shade := cloth.darkened(0.1) if i % 2 else cloth
		k.box(Vector3(0.125, long, 0.02), Vector3(x * 0.19, -long * 0.49, -0.085 + absf(x) * 0.035), shade, turn)
		k.box(Vector3(0.127, 0.035, 0.024), Vector3(x * 0.222, -long * 0.96, -0.155 + absf(x) * 0.04), trim, turn)
	k.ball(Vector3(0.18, 0.06, 0.07), Vector3(0, -0.01, 0.0), cloth)
	for side in [-1, 1]:  # over the shoulders, with a clasp
		k.ball(Vector3(0.085, 0.05, 0.12), Vector3(side * 0.15, -0.005, 0.1), cloth)


static func _headgear(r: CharacterRig, o: Dictionary, trim: Color) -> void:
	var k := MeshKit.new()
	if o.has("hat"):
		var felt := Color(o["hat"])
		k.tube(0.34, 0.35, 0.025, Vector3(0, 0.3, -0.01), felt, Vector3(-6, 0, 0), 0.0)
		k.tube(0.15, 0.215, 0.2, Vector3(0, 0.4, -0.02), felt, Vector3(-6, 0, 0))
		k.torus(0.19, 0.228, Vector3(0, 0.325, -0.012), trim, Vector3(-6, 0, 0))
		k.tube(0.08, 0.15, 0.17, Vector3(0.02, 0.57, -0.05), felt, Vector3(-14, 0, -8))
		k.cone(Vector3(0.045, 0.63, -0.075), Vector3(0.16, 0.78, -0.16), 0.08, felt)
	elif o.has("crown"):
		k.torus(0.15, 0.178, Vector3(0, 0.395, -0.02), trim, Vector3(-6, 0, 0), 0.2)
		for i in 7:
			var a := TAU * i / 7.0
			var foot := Vector3(sin(a) * 0.164, 0.395, -0.02 + cos(a) * 0.164)
			k.cone(foot, foot + Vector3(sin(a) * 0.03, 0.11, cos(a) * 0.03), 0.045, trim, 0.2)
			k.ball(Vector3.ONE * 0.016, foot + Vector3(sin(a) * 0.032, 0.115, cos(a) * 0.032), Color("fff2c0"), Vector3.ZERO, 0.5, 6)
	elif o.has("visor"):
		for i in 9:
			var a := lerpf(-1.25, 1.25, i / 8.0)
			k.box(Vector3(0.072, 0.085, 0.018), Vector3(sin(a) * 0.207, 0.172, cos(a) * 0.207), Color(o["visor"]), Vector3(0, rad_to_deg(a), 0), 0.45)
			k.box(Vector3(0.074, 0.014, 0.024), Vector3(sin(a) * 0.207, 0.219, cos(a) * 0.207), INK, Vector3(0, rad_to_deg(a), 0))
	elif o.has("cap"):  # a nightcap, its tip hanging to one side
		var wool := Color(o["cap"])
		k.torus(0.16, 0.222, Vector3(0, 0.335, -0.03), wool.lightened(0.35), Vector3(-8, 0, 0))
		k.tube(0.12, 0.2, 0.17, Vector3(0, 0.41, -0.05), wool, Vector3(-10, 0, 0))
		k.limb(Vector3(0, 0.48, -0.06), Vector3(0.2, 0.48, -0.12), 0.115, 0.06, wool)
		k.limb(Vector3(0.2, 0.48, -0.12), Vector3(0.285, 0.32, -0.12), 0.06, 0.03, wool)
		k.ball(Vector3.ONE * 0.045, Vector3(0.292, 0.28, -0.12), Color("fff2c0"))
	if not k.is_empty():
		_dream_part(r, k, r.j["head"], Vector3.ZERO)


static func sword() -> MeshKit:
	var k := MeshKit.new()
	k.tube(0.02, 0.022, 0.2, Vector3(0, 0.0, 0), Color("4a3226"))
	for i in 3:
		k.torus(0.018, 0.028, Vector3(0, -0.06 + i * 0.05, 0), Color("6b4a34"))
	k.ball(Vector3.ONE * 0.034, Vector3(0, -0.115, 0), Color("a8853f"))
	k.box(Vector3(0.05, 0.035, 0.2), Vector3(0, 0.11, 0), Color("a8853f"))                  # guard
	var p := Vector3(0, 0.12, 0)
	var bend := 0.0
	for i in 9:  # a curved blade: short pieces, each turned a little more
		var dir := Vector3(0, cos(deg_to_rad(bend)), -sin(deg_to_rad(bend)))
		var width := lerpf(0.085, 0.07, i / 8.0) if i < 7 else (0.052 if i == 7 else 0.028)
		k.box(Vector3(0.016, 0.115, width), p + dir * 0.05, VisualSpec.color("weapons.hearthblade.blade", Color("9a9da3")), Vector3(-bend, 0, 0), 1.0)
		k.box(Vector3(0.02, 0.115, 0.014), p + dir * 0.05 + Vector3(0, 0, -width * 0.42), Color("6f7278"), Vector3(-bend, 0, 0), 0.35)
		p += dir * 0.1
		bend += 5.0
	return k


static func spear() -> MeshKit:
	var k := MeshKit.new()
	k.tube(0.017, 0.02, 2.0, Vector3(0, 0.1, 0), Color("6f665c"))
	for y in [-0.5, -0.1, 0.35, 0.95]:
		k.torus(0.014, 0.028, Vector3(0, y, 0), Color("8e98a8"), Vector3.ZERO, 0.5)
	k.tube(0.02, 0.0, 0.12, Vector3(0, -0.95, 0), Color("8e98a8"))
	k.tube(0.03, 0.02, 0.1, Vector3(0, 1.12, 0), Color("7a828e"))
	k.prism(Vector3(0.1, 0.44, 0.018), Vector3(0, 1.49, 0), VisualSpec.color("weapons.quiet_spear.blade", Color("a3abb6")), Vector3.ZERO, 1.0)  # a long leaf blade
	k.prism(Vector3(0.1, 0.12, 0.018), Vector3(0, 1.21, 0), VisualSpec.color("weapons.quiet_spear.blade", Color("a3abb6")), Vector3(180, 0, 0), 1.0)
	return k


static func broom() -> MeshKit:
	var k := MeshKit.new()
	var straw := Color("d9b35f")
	k.tube(0.018, 0.02, 1.15, Vector3(0, -0.05, 0), Color("8a6a48"))
	k.tube(0.05, 0.04, 0.1, Vector3(0, 0.55, 0), Color("a3453a"))
	k.tube(0.15, 0.05, 0.3, Vector3(0, 0.72, 0), straw)
	for i in 10:
		var a := TAU * i / 10.0
		k.tube(0.006, 0.018, 0.16, Vector3(sin(a) * 0.135, 0.92, cos(a) * 0.135), straw.darkened(0.1 * (i % 2)),
			Vector3(cos(a) * 14, 0, -sin(a) * 14), 0.0, 5)
	for side in [-1, 1]:  # the painted face
		k.ball(Vector3(0.018, 0.026, 0.012), Vector3(side * 0.042, 0.76, 0.112), INK)
		k.box(Vector3(0.03, 0.012, 0.012), Vector3(side * 0.044, 0.695, 0.098), Color("a3453a"), Vector3(0, 0, side * 40))
	k.box(Vector3(0.07, 0.012, 0.012), Vector3(0, 0.685, 0.1), Color("a3453a"))
	return k


static func grey_sword() -> MeshKit:
	var k := MeshKit.new()
	k.tube(0.03, 0.03, 0.42, Vector3(0, -0.05, 0), Color("2b2c33"))
	k.box(Vector3(0.46, 0.05, 0.08), Vector3(0, 0.19, 0), Color("4c4e57"))
	k.box(Vector3(0.13, 1.75, 0.025), Vector3(0, 1.08, 0), Color("a3a7b0"))
	k.box(Vector3(0.035, 1.6, 0.034), Vector3(0, 1.0, 0), Color("6d717b"))
	k.prism(Vector3(0.13, 0.22, 0.025), Vector3(0, 2.065, 0), Color("a3a7b0"))
	for i in 4:  # notches
		k.box(Vector3(0.03, 0.04, 0.03), Vector3(0.062 * (1 if i % 2 else -1), 0.6 + i * 0.33, 0), Color("3a3c44"), Vector3(0, 0, 45))
	return k


# --- Emberfall ---------------------------------------------------------------------------------------------

static func _pip(r: CharacterRig) -> void:
	var wool := VisualSpec.tint(r.kind, "primary", Color("9a9ca3"))
	var skin := Color("e0ab85")
	var hair := VisualSpec.tint(r.kind, "secondary", Color("d98a3f"))
	_legs(r, Color("5a6b8c"), Color("a3453a"), 0.055, 0.045)
	_arms(r, wool, wool, skin, 0.065, 0.062)
	var t: MeshKit = r.kits["torso"]
	t.tube(0.15, 0.2, 0.36, Vector3(0, 0.13, 0), wool)             # the sweater is three sizes too big
	t.ball(Vector3(0.165, 0.08, 0.14), Vector3(0, 0.31, 0), wool)
	t.torus(0.15, 0.205, Vector3(0, -0.04, 0), wool.darkened(0.15))
	t.torus(0.07, 0.115, Vector3(0, 0.36, 0), wool.lightened(0.12))
	for i in 3:
		t.torus(0.155 - i * 0.006, 0.186 - i * 0.011, Vector3(0, 0.06 + i * 0.08, 0), wool.lightened(0.07))
	var h: MeshKit = r.kits["head"]
	h.ball(Vector3(0.2, 0.2, 0.19), Vector3(0, 0.19, 0), skin)
	for side in [-1, 1]:
		h.ball(Vector3(0.03, 0.04, 0.025), Vector3(side * 0.195, 0.17, 0), skin)
		h.ball(Vector3(0.034, 0.02, 0.012), Vector3(side * 0.115, 0.13, 0.152), Color("ec8f7c"), Vector3(0, side * 34, 0))
	h.ball(Vector3(0.02, 0.018, 0.02), Vector3(0, 0.165, 0.19), Color("ec8f7c"))
	h.ball(Vector3(0.207, 0.15, 0.2), Vector3(0, 0.255, -0.022), hair)
	for i in 7:
		var a := i * 0.9
		h.cone(Vector3(sin(a) * 0.05, 0.38, cos(a) * 0.05 - 0.02), Vector3(sin(a) * 0.13, 0.475, cos(a) * 0.12 - 0.02), 0.035, hair)
	for x in [-0.09, 0.0, 0.08]:
		h.cone(Vector3(x, 0.36, 0.13), Vector3(x + 0.03, 0.275, 0.205), 0.04, hair)
	_face(r, 0.075, 0.195, 0.175, 0.034, Color("3a5a3a"), hair.darkened(0.3), 0.09)


static func _auntie(r: CharacterRig) -> void:
	var curtain := VisualSpec.tint(r.kind, "primary", Color("7a4a86"))
	var gold := VisualSpec.tint(r.kind, "accent", Color("c79a45"))
	var wood := VisualSpec.tint(r.kind, "secondary", Color("7a4a2c"))
	_legs(r, Color("3b2c40"), Color("3b2c40"), 0.07, 0.06)
	_arms(r, curtain, curtain.lightened(0.06), Color("d8c7b0"), 0.08, 0.075)
	for s in ["l", "r"]:
		r.kits["fore_" + s].torus(0.06, 0.095, Vector3(0, -0.27, 0), gold)
	var t: MeshKit = r.kits["torso"]
	t.tube(0.235, 0.25, 0.6, Vector3(0, 0.28, 0), curtain)
	for i in 14:  # the curtain's folds
		var a := TAU * i / 14.0
		t.tube(0.03, 0.034, 0.6, Vector3(sin(a) * 0.232, 0.28, cos(a) * 0.232), curtain.darkened(0.14 if i % 2 else 0.0), Vector3.ZERO, 0.0, 6)
	t.ball(Vector3(0.27, 0.1, 0.22), Vector3(0, 0.57, 0), curtain.lightened(0.08))
	t.torus(0.12, 0.22, Vector3(0, 0.62, 0), gold.darkened(0.1))                                  # curtain-rod collar
	t.limb(Vector3(-0.2, 0.5, 0.16), Vector3(0.12, 0.2, 0.26), 0.018, 0.018, gold)                 # tieback cord
	t.limb(Vector3(0.12, 0.2, 0.26), Vector3(0.14, 0.02, 0.27), 0.022, 0.03, gold)
	_skirt(r, 0.25, 0.4, 0.7, [curtain, curtain.darkened(0.14)], 18, false)
	# An old woman with a big silver bun; the two long hairpins in it are why they call her Antenna.
	var skin := Color("b07a58")
	var hair := Color("cfc6d6")
	var h: MeshKit = r.kits["head"]
	h.tube(0.055, 0.065, 0.14, Vector3(0, 0.0, 0), skin)
	h.ball(Vector3(0.18, 0.2, 0.175), Vector3(0, 0.2, 0), skin)
	h.ball(Vector3(0.028, 0.03, 0.035), Vector3(0, 0.175, 0.175), skin.darkened(0.08))
	h.ball(Vector3(0.198, 0.165, 0.19), Vector3(0, 0.275, -0.04), hair)
	h.ball(Vector3(0.13, 0.115, 0.125), Vector3(0, 0.46, -0.08), hair.lightened(0.12))               # the bun
	h.torus(0.08, 0.115, Vector3(0, 0.385, -0.07), wood)
	for side in [-1, 1]:
		h.ball(Vector3(0.085, 0.05, 0.06), Vector3(side * 0.08, 0.335, 0.12), hair.lightened(0.06), Vector3(0, side * 24, -side * 22))
		h.limb(Vector3(side * 0.175, 0.27, 0.05), Vector3(side * 0.182, 0.1, 0.04), 0.035, 0.012, hair)  # a loose lock
		h.ball(Vector3(0.026, 0.038, 0.022), Vector3(side * 0.178, 0.18, 0), skin)
		h.torus(0.018, 0.03, Vector3(side * 0.19, 0.115, 0.01), gold, Vector3(90, 90, 0))
		h.ball(Vector3(0.035, 0.018, 0.012), Vector3(side * 0.1, 0.135, 0.145), Color("d98a78"), Vector3(0, side * 34, 0))
	h.limb(Vector3(0.02, 0.44, -0.08), Vector3(0.2, 0.72, -0.1), 0.01, 0.007, gold, 0.0, 6)
	h.limb(Vector3(-0.02, 0.44, -0.08), Vector3(-0.2, 0.66, -0.1), 0.01, 0.007, gold, 0.0, 6)
	h.ball(Vector3.ONE * 0.026, Vector3(-0.2, 0.67, -0.1), gold)
	_face(r, 0.068, 0.205, 0.158, 0.03, Color("6a4a7a"), hair.darkened(0.25), 0.105)
	# The bead on one hairpin glows in its own material, so it can stutter when she cries.
	var lamp := MeshKit.new()
	lamp.ball(Vector3.ONE * 0.034, Vector3.ZERO, Color("ff8a4a"), Vector3.ZERO, 1.0)
	var bulb := lamp.build(MeshKit.toon(), r.j["head"])
	bulb.name = "Bulb"
	bulb.position = Vector3(0.2, 0.735, -0.1)
	r.meshes.append(bulb)


static func _tallow(r: CharacterRig) -> void:
	var cloth := VisualSpec.tint(r.kind, "primary", Color("5b4a3a"))
	var wax := VisualSpec.tint(r.kind, "accent", Color("f3e6c8"))
	var skin := Color("d9a27c")
	var hair := VisualSpec.tint(r.kind, "secondary", Color("6b3a22"))
	_legs(r, Color("3a3230"), Color("2c2624"), 0.055, 0.045)
	_arms(r, cloth, cloth, skin, 0.052, 0.044)
	var t: MeshKit = r.kits["torso"]
	t.tube(0.15, 0.13, 0.32, Vector3(0, 0.15, 0), cloth)
	t.ball(Vector3(0.16, 0.07, 0.11), Vector3(0, 0.31, 0), cloth)
	t.box(Vector3(0.15, 0.24, 0.02), Vector3(0, 0.12, 0.142), Color("b8863a"), Vector3(4, 0, 0))     # apron
	t.torus(0.125, 0.155, Vector3(0, 0.03, 0), Color("2c2624"))
	t.torus(0.06, 0.12, Vector3(0, 0.34, 0), Color("a3453a"))
	_skirt(r, 0.14, 0.2, 0.16, [cloth, cloth.darkened(0.15)], 10, true)
	var h: MeshKit = r.kits["head"]
	h.ball(Vector3(0.16, 0.18, 0.16), Vector3(0, 0.17, 0), skin)
	h.cone(Vector3(0, 0.16, 0.14), Vector3(0, 0.15, 0.22), 0.028, skin.darkened(0.08))                 # sharp nose
	h.ball(Vector3(0.17, 0.13, 0.165), Vector3(0, 0.215, -0.03), hair)
	for side in [-1, 1]:
		h.cone(Vector3(side * 0.13, 0.17, -0.02), Vector3(side * 0.22, 0.06, -0.05), 0.05, hair)
	h.tube(0.215, 0.23, 0.03, Vector3(0, 0.285, 0), wax.darkened(0.12))                                # candle-stub hat
	h.tube(0.12, 0.14, 0.2, Vector3(0, 0.39, 0), wax)
	for i in 7:  # drips
		var a := i * 0.95
		h.limb(Vector3(sin(a) * 0.125, 0.48, cos(a) * 0.125), Vector3(sin(a) * 0.14, 0.46 - 0.04 * (i % 4), cos(a) * 0.14), 0.02, 0.026, wax.lightened(0.2))
	h.tube(0.006, 0.006, 0.05, Vector3(0, 0.51, 0), INK)
	h.ball(Vector3(0.032, 0.06, 0.032), Vector3(0, 0.575, 0), Color("ffab3d"), Vector3.ZERO, 1.0)
	h.cone(Vector3(0, 0.59, 0), Vector3(0, 0.68, 0), 0.026, Color("ffab3d"), 1.0)
	_face(r, 0.062, 0.18, 0.15, 0.03, Color("8a5a1a"), hair, 0.085)
	r.give_weapon(broom(), 0.5, 0.95)


## A bell that walks: hollow where a face should be, a lit clapper inside, broken mirrors hanging round it.
static func _keeper(r: CharacterRig) -> void:
	var iron := VisualSpec.tint(r.kind, "primary", Color("475569"))
	var rust := VisualSpec.tint(r.kind, "secondary", Color("6b5a4a"))
	var glass := VisualSpec.tint(r.kind, "accent", Color("a9c4d8"))
	_legs(r, iron.darkened(0.3), iron.darkened(0.45), 0.09, 0.06)
	_arms(r, iron, iron.darkened(0.2), rust, 0.08, 0.06)
	var t: MeshKit = r.kits["torso"]
	t.tube(0.2, 0.52, 0.95, Vector3(0, 0.42, 0), iron, Vector3.ZERO, 0.0, 20)      # the bell
	t.torus(0.48, 0.58, Vector3(0, -0.05, 0), rust)
	t.torus(0.24, 0.31, Vector3(0, 0.74, 0), rust)
	t.limb(Vector3(0, 0.1, 0.36), Vector3(0.02, -0.55, 0.34), 0.03, 0.03, rust)    # the cut rope
	var h: MeshKit = r.kits["head"]
	h.ball(Vector3(0.3, 0.26, 0.3), Vector3(0, 0.24, 0), iron, Vector3.ZERO, 0.0, 20)
	h.ball(Vector3(0.2, 0.19, 0.1), Vector3(0, 0.2, 0.23), Color("15161c"))       # nothing in there
	h.torus(0.06, 0.1, Vector3(0, 0.54, 0), rust, Vector3(90, 0, 0))              # the hanging loop
	var mirrors := MeshKit.new()
	for i in 4:
		var side := -1.0 if i % 2 == 0 else 1.0
		var at := Vector3(side * (0.75 + 0.1 * (i / 2)), 0.25 + 0.55 * (i / 2), -0.25)
		mirrors.box(Vector3(0.3, 0.44, 0.03), at, glass, Vector3(0, side * -20, side * 12), 0.35)
		mirrors.box(Vector3(0.36, 0.5, 0.02), at - Vector3(0, 0, 0.02), rust, Vector3(0, side * -20, side * 12))
		mirrors.box(Vector3(0.012, 0.42, 0.035), at, Color("2a2e38"), Vector3(0, side * -20, side * 40))  # crack
	_dream_part(r, mirrors, r.j["torso"], Vector3.ZERO)
	# The clapper is its own mesh: a reflection has none lit.
	var lamp := MeshKit.new()
	lamp.ball(Vector3.ONE * 0.085, Vector3.ZERO, Color("ffd27a"), Vector3.ZERO, 1.0)
	var clapper := lamp.build(MeshKit.toon(), r.j["head"])
	clapper.name = "Clapper"
	clapper.position = Vector3(0, 0.17, 0.32)
	r.meshes.append(clapper)


# --- the Spire ------------------------------------------------------------------------------------------

## Short, old, bearded, with the kettle still on his back.
static func _kettler(r: CharacterRig) -> void:
	var coat := VisualSpec.tint(r.kind, "primary", Color("6d5440"))
	var white := Color("e8e2d6")
	var copper := VisualSpec.tint(r.kind, "accent", Color("b4744a"))
	_legs(r, Color("3a3230"), Color("2c2624"), 0.075, 0.06)
	_arms(r, coat, coat, SKIN, 0.07, 0.06)
	var t: MeshKit = r.kits["torso"]
	t.tube(0.19, 0.23, 0.5, Vector3(0, 0.24, 0), coat)
	t.ball(Vector3(0.23, 0.1, 0.17), Vector3(0, 0.46, 0), coat)
	t.ball(Vector3(0.22, 0.22, 0.2), Vector3(0, 0.34, -0.3), copper)                       # the kettle
	t.limb(Vector3(0.1, 0.36, -0.42), Vector3(0.3, 0.55, -0.42), 0.05, 0.03, copper)
	t.torus(0.11, 0.14, Vector3(0, 0.58, -0.3), copper.darkened(0.3), Vector3(90, 0, 0))
	for side in [-1, 1]:
		t.limb(Vector3(side * 0.13, 0.5, 0.1), Vector3(side * 0.12, 0.2, -0.18), 0.022, 0.022, Color("3a3230"))
	_skirt(r, 0.22, 0.3, 0.36, [coat, coat.darkened(0.12)], 12, true)
	var h: MeshKit = r.kits["head"]
	h.ball(Vector3(0.18, 0.2, 0.18), Vector3(0, 0.19, 0), SKIN)
	h.ball(Vector3(0.035, 0.035, 0.04), Vector3(0, 0.17, 0.18), SKIN.darkened(0.1))
	h.ball(Vector3(0.15, 0.17, 0.09), Vector3(0, 0.04, 0.11), white)                        # beard
	h.ball(Vector3(0.19, 0.09, 0.19), Vector3(0, 0.3, -0.04), white)
	_face(r, 0.068, 0.21, 0.165, 0.028, Color("4a5a6a"), white, 0.1)


## Auntie's old companion: a cloak of small feathers, hair gone grey.
static func _wren(r: CharacterRig) -> void:
	var cloak := VisualSpec.tint(r.kind, "primary", Color("5f7046"))
	var hair := VisualSpec.tint(r.kind, "secondary", Color("b9b2a4"))
	_legs(r, Color("43392f"), Color("2c2624"), 0.055, 0.045)
	_arms(r, cloak, cloak.darkened(0.15), SKIN_PALE, 0.055, 0.045)
	var t: MeshKit = r.kits["torso"]
	t.tube(0.14, 0.13, 0.48, Vector3(0, 0.23, 0), cloak.darkened(0.25))
	t.tube(0.06, 0.06, 0.14, Vector3(0, 0.5, 0), SKIN_PALE)
	for row in 3:
		for i in 12:
			var a := TAU * (i + row * 0.5) / 12.0
			var out := Vector3(sin(a), 0, cos(a))
			var at := Vector3(0, 0.42 - row * 0.12, 0) + out * (0.14 + row * 0.035)
			t.cone(at, at + out * 0.05 + Vector3(0, -0.18, 0), 0.055, cloak.lightened(0.07 * ((i + row) % 3)))
	_skirt(r, 0.14, 0.27, 0.5, [cloak, cloak.darkened(0.18)], 12, true, true)
	var h: MeshKit = r.kits["head"]
	h.ball(Vector3(0.16, 0.18, 0.16), Vector3(0, 0.17, 0), SKIN_PALE)
	h.cone(Vector3(0, 0.16, 0.14), Vector3(0, 0.14, 0.23), 0.025, SKIN_PALE.darkened(0.1))
	h.ball(Vector3(0.2, 0.17, 0.19), Vector3(0, 0.24, -0.05), hair)
	h.ball(Vector3(0.11, 0.1, 0.11), Vector3(0, 0.18, -0.2), hair)
	for i in 3:
		h.cone(Vector3(0, 0.34, -0.06), Vector3(-0.08 + i * 0.08, 0.5, -0.16), 0.04, hair)
	_face(r, 0.062, 0.18, 0.15, 0.028, Color("5a6a3a"), hair.darkened(0.2), 0.085)


# --- the dream's other people ---------------------------------------------------------------------------------

static func _collector(r: CharacterRig) -> void:
	var dark := VisualSpec.tint(r.kind, "primary", Color("3b3540"))
	var stolen := [Color("8d6f5c"), Color("6f7d6a"), Color("7d6b86"), Color("8a7a4c"), Color("5f7385"), Color("8a5f5c")]
	_legs(r, dark, INK, 0.07, 0.055)
	_arms(r, dark, stolen[2], Color("2b2730"), 0.07, 0.06)
	for s in ["l", "r"]:
		for i in 4:
			r.kits["arm_" + s].tube(0.076, 0.08, 0.055, Vector3(0, -0.08 - i * 0.09, 0), stolen[(i + (3 if s == "l" else 0)) % 6])
	var t: MeshKit = r.kits["torso"]
	t.tube(0.2, 0.18, 0.62, Vector3(0, 0.3, 0), dark)
	var coat := MeshKit.new()
	for i in 16:  # strips of other people's colours
		var a := TAU * i / 16.0
		coat.box(Vector3(0.07, 0.56, 0.02), Vector3(sin(a) * 0.202, 0.28, cos(a) * 0.202), stolen[(i * 5) % 6], Vector3(0, rad_to_deg(a), 3))
	for i in 14:  # shoulder cape
		var a := TAU * i / 14.0
		coat.box(Vector3(0.115, 0.26, 0.02), Vector3(sin(a) * 0.25, 0.52, cos(a) * 0.235), stolen[(i * 5 + 2) % 6].darkened(0.15), Vector3(-24, rad_to_deg(a), 0))
	t.torus(0.08, 0.17, Vector3(0, 0.66, 0), dark)
	var worn := coat.build(r.skin, r.j["torso"])
	worn.name = "Coat"
	r.meshes.append(worn)
	_skirt(r, 0.17, 0.36, 0.94, [dark], 14, false)
	_skirt(r, 0.2, 0.42, 0.98, stolen, 20, false)
	var h: MeshKit = r.kits["head"]
	h.tube(0.05, 0.06, 0.14, Vector3(0, 0.0, 0), dark)
	_kettle_mask(h, 0.19, Color("cbbfae"), Color("8b7f70"))
	for side in [-1, 1]:  # button eyes, stitched on
		h.tube(0.036, 0.036, 0.02, Vector3(side * 0.078, 0.245, 0.168), INK, Vector3(90, side * 24, 0))
		for d in [-1, 1]:
			h.ball(Vector3.ONE * 0.007, Vector3(side * 0.082 + d * 0.012, 0.245, 0.18), Color("9a94a0"))
	# The jar: the warmth he keeps.
	var jar := MeshKit.new()
	jar.ball(Vector3(0.1, 0.125, 0.1), Vector3(0, -0.02, 0), Color("ffc04a"), Vector3.ZERO, 0.75)
	jar.tube(0.062, 0.062, 0.04, Vector3(0, 0.11, 0), Color("6b5330"))
	jar.torus(0.05, 0.075, Vector3(0, 0.09, 0), Color("8a6a40"))
	r.meshes.append(jar.build(MeshKit.toon(), r.grip))


static func _pallid(r: CharacterRig) -> void:
	var grey := VisualSpec.tint(r.kind, "primary", Color("8b9099"))
	var dark := VisualSpec.tint(r.kind, "secondary", Color("5d626c"))
	var hand := VisualSpec.tint(r.kind, "accent", Color("a9adb5"))
	_legs(r, dark, dark.darkened(0.2), 0.065, 0.045)
	_arms(r, grey, dark, hand, 0.055, 0.045)
	for s in ["l", "r"]:  # long fingers
		for i in 3:
			r.kits["fore_" + s].cone(Vector3(-0.025 + i * 0.025, -0.38, 0), Vector3(-0.04 + i * 0.04, -0.52, 0.03), 0.018, hand)
	var t: MeshKit = r.kits["torso"]
	t.tube(0.17, 0.13, 0.42, Vector3(0, 0.2, 0), grey)
	t.ball(Vector3(0.2, 0.09, 0.13), Vector3(0, 0.4, 0), grey)
	for i in 6:  # rags
		var a := i * 1.1
		t.box(Vector3(0.09, 0.24, 0.015), Vector3(sin(a) * 0.17, 0.24, cos(a) * 0.17), dark, Vector3(6, rad_to_deg(a), 8 if i % 2 else -10))
	_skirt(r, 0.14, 0.22, 0.34, [grey, dark, grey.darkened(0.1)], 11, false, true)
	_kettle_mask(r.kits["head"], 0.18, Color("a4a8b0"), Color("6d727c"))


static func _greywether(r: CharacterRig) -> void:
	var steel := VisualSpec.tint(r.kind, "secondary", Color("7c838f"))
	var dark := VisualSpec.tint(r.kind, "primary", Color("474c57"))
	var stolen := [Color("ffc93c"), Color("f4a7a0"), Color("9fd8cb"), Color("c7b3ef"), Color("ff9f5a"), Color("5c8a3a")]
	_legs(r, dark, Color("33363e"), 0.12, 0.09)
	_arms(r, dark, steel, Color("3a3e47"), 0.11, 0.09)
	for s in [["l", 1], ["r", -1]]:
		r.kits["arm_" + s[0]].ball(Vector3(0.17, 0.13, 0.16), Vector3(s[1] * 0.03, 0.02, 0), steel)
		r.kits["arm_" + s[0]].torus(0.1, 0.15, Vector3(0, -0.12, 0), steel.darkened(0.2))
		r.kits["fore_" + s[0]].tube(0.11, 0.1, 0.34, Vector3(0, -0.26, 0), steel)
	var t: MeshKit = r.kits["torso"]
	t.tube(0.33, 0.24, 0.82, Vector3(0, 0.4, 0), dark)
	t.ball(Vector3(0.38, 0.16, 0.25), Vector3(0, 0.8, 0), steel.darkened(0.2))
	t.box(Vector3(0.3, 0.42, 0.06), Vector3(0, 0.58, 0.29), steel, Vector3(-6, 0, 0))
	t.torus(0.23, 0.3, Vector3(0, 0.06, 0), steel.darkened(0.3))
	for i in 14:  # scraps of the colours he took, sewn all over him
		var a := i * 2.4
		t.box(Vector3(0.12, 0.11, 0.02), Vector3(sin(a) * 0.325, 0.2 + (i % 5) * 0.12, cos(a) * 0.325),
			stolen[i % 6].darkened(0.1), Vector3(0, rad_to_deg(a), 12 if i % 2 else -9))
	_skirt(r, 0.27, 0.62, 1.2, [dark, steel.darkened(0.35), dark.lightened(0.05)], 20, false, true)
	# tattered cloak, hanging from the shoulders
	var cloak := r._joint("cloak", r.j["torso"], Vector3(0, 0.84, -0.2))
	for i in 9:
		var x := (i - 4) * 0.1
		var length := 1.45 + (i * 37 % 10) * 0.045
		r.kits["cloak"].box(Vector3(0.125, length, 0.02), Vector3(x * 1.15, -length / 2, -0.09 + absf(x) * 0.28),
			stolen[i % 6].lerp(Color("4a4e58"), 0.6) if i % 2 else Color("41454f"), Vector3(4, -x * 60, x * 14))
	r.skirt.append([cloak, PI])
	var h: MeshKit = r.kits["head"]
	h.tube(0.08, 0.1, 0.18, Vector3(0, 0.0, 0), dark)
	_kettle_mask(h, 0.26, Color("8f949e"), Color("555a65"))
	for side in [-1, 1]:  # a captain's crest
		h.cone(Vector3(side * 0.16, 0.5, -0.04), Vector3(side * 0.34, 0.74, -0.1), 0.07, Color("555a65"))
	r.give_weapon(grey_sword(), 0.4, 2.1)


# --- Snooze Fields --------------------------------------------------------------------------------------------

## A giant scarecrow in dented armour, stitched eyes shut, pillow on a stick in his left hand.
static func _napsalot(r: CharacterRig) -> void:
	var steel := VisualSpec.tint(r.kind, "accent", Color("9aa0a8"))
	var sack := VisualSpec.tint(r.kind, "secondary", Color("d2b98a"))
	var straw := Color("e0bd55")
	var cloth := VisualSpec.tint(r.kind, "primary", Color("7d5a43"))
	_legs(r, cloth, Color("4a3226"), 0.13, 0.1)
	_arms(r, cloth, steel, sack, 0.12, 0.1)
	for s in [["l", 1], ["r", -1]]:
		r.kits["arm_" + s[0]].ball(Vector3(0.22, 0.16, 0.2), Vector3(s[1] * 0.04, 0.0, 0), steel)
		r.kits["arm_" + s[0]].ball(Vector3(0.07, 0.05, 0.07), Vector3(s[1] * 0.12, 0.08, 0.12), steel.darkened(0.3))  # dent
		for i in 7:  # straw out of the cuffs
			var a := i * 0.9
			r.kits["fore_" + s[0]].cone(Vector3(0, -0.46, 0), Vector3(sin(a) * 0.14, -0.66, cos(a) * 0.14), 0.035, straw)
	var t: MeshKit = r.kits["torso"]
	t.tube(0.4, 0.34, 0.8, Vector3(0, 0.4, 0), cloth)
	t.ball(Vector3(0.45, 0.42, 0.34), Vector3(0, 0.52, 0.03), steel)                     # breastplate
	for dent in [Vector3(0.2, 0.62, 0.3), Vector3(-0.17, 0.42, 0.33), Vector3(-0.1, 0.74, 0.27)]:
		t.ball(Vector3(0.09, 0.07, 0.04), dent, steel.darkened(0.28))
	t.torus(0.32, 0.42, Vector3(0, 0.08, 0), Color("4a3226"))
	t.torus(0.18, 0.3, Vector3(0, 0.88, 0), straw)
	_skirt(r, 0.36, 0.5, 0.55, [cloth, steel.darkened(0.3), cloth.darkened(0.15)], 14, false, true)
	var h: MeshKit = r.kits["head"]
	var skin := Color("d9a67c")
	h.ball(Vector3(0.34, 0.34, 0.32), Vector3(0, 0.34, 0), skin)
	h.ball(Vector3(0.055, 0.05, 0.06), Vector3(0, 0.3, 0.32), skin.darkened(0.08))
	for side in [-1, 1]:  # rosy cheeks and a straw moustache
		h.ball(Vector3(0.05, 0.03, 0.02), Vector3(side * 0.2, 0.25, 0.26), Color("e0907a"), Vector3(0, side * 34, 0))
		h.ball(Vector3(0.1, 0.034, 0.035), Vector3(side * 0.075, 0.225, 0.305), straw, Vector3(0, side * 16, -side * 16))
	_face(r, 0.115, 0.375, 0.285, 0.05, Color("5a7a9a"), straw.darkened(0.25), 0.225)
	h.tube(0.28, 0.36, 0.22, Vector3(0, 0.62, 0), steel)                                    # dented helm
	h.ball(Vector3(0.28, 0.12, 0.28), Vector3(0, 0.73, 0), steel)
	h.ball(Vector3(0.09, 0.06, 0.09), Vector3(0.14, 0.76, 0.08), steel.darkened(0.3))
	h.torus(0.33, 0.4, Vector3(0, 0.52, 0), steel.darkened(0.2))
	for i in 14:  # straw hair
		var a := i * 0.45 + 0.9
		if cos(a) < 0.55:  # keep the face clear
			h.cone(Vector3(sin(a) * 0.27, 0.46, cos(a) * 0.27), Vector3(sin(a) * 0.45, 0.28, cos(a) * 0.42), 0.04, straw)
	var p := MeshKit.new()  # pillow on a stick
	p.tube(0.035, 0.035, 2.3, Vector3(0, -0.35, 0), Color("7a5232"))
	p.ball(Vector3(0.36, 0.26, 0.15), Vector3(0, 0.86, 0), Color("f3ece0"))
	for c in [Vector2(-0.3, 0.2), Vector2(0.3, 0.2), Vector2(-0.3, -0.2), Vector2(0.3, -0.2)]:
		p.ball(Vector3.ONE * 0.07, Vector3(c.x, 0.86 + c.y, 0), Color("f3ece0"))
	for i in 4:  # the rhyme, stitched on
		p.box(Vector3(0.36 - (i % 2) * 0.08, 0.016, 0.01), Vector3(0, 0.96 - i * 0.066, 0.148), Color("6f8fbf"))
	r.meshes.append(p.build(r.skin, r.grip))


static func _marrow(r: CharacterRig) -> void:
	var shirt := VisualSpec.tint(r.kind, "primary", Color("c4694a"))
	var denim := VisualSpec.tint(r.kind, "secondary", Color("56708c"))
	var skin := Color("b97a55")
	var straw := VisualSpec.tint(r.kind, "accent", Color("dcb863"))
	var hair := Color("d8d2c4")
	_legs(r, denim, Color("4a3226"), 0.09, 0.068)
	_arms(r, shirt, shirt, skin, 0.075, 0.06)
	var t: MeshKit = r.kits["torso"]
	t.tube(0.22, 0.21, 0.42, Vector3(0, 0.22, 0), shirt)
	t.ball(Vector3(0.26, 0.11, 0.18), Vector3(0, 0.4, 0), shirt)
	t.ball(Vector3(0.22, 0.16, 0.19), Vector3(0, 0.08, 0.02), denim)
	t.box(Vector3(0.24, 0.24, 0.03), Vector3(0, 0.24, 0.205), denim)
	for side in [-1, 1]:
		t.box(Vector3(0.045, 0.22, 0.02), Vector3(side * 0.1, 0.42, 0.18), denim, Vector3(-18, 0, side * 6))
		t.ball(Vector3.ONE * 0.022, Vector3(side * 0.09, 0.34, 0.225), Color("c9a24a"))
	t.box(Vector3(0.1, 0.09, 0.02), Vector3(0.04, 0.2, 0.228), Color("8a9a55"))
	var h: MeshKit = r.kits["head"]
	h.ball(Vector3(0.2, 0.2, 0.19), Vector3(0, 0.19, 0), skin)
	h.ball(Vector3(0.04, 0.035, 0.04), Vector3(0, 0.17, 0.19), skin.darkened(0.08))
	for side in [-1, 1]:  # big grey moustache
		h.ball(Vector3(0.08, 0.035, 0.035), Vector3(side * 0.06, 0.12, 0.175), hair, Vector3(0, 0, -side * 18))
		h.ball(Vector3(0.05, 0.09, 0.07), Vector3(side * 0.17, 0.17, -0.03), hair)
	h.tube(0.36, 0.38, 0.03, Vector3(0, 0.32, 0), straw)
	h.tube(0.15, 0.19, 0.16, Vector3(0, 0.4, 0), straw)
	h.torus(0.17, 0.2, Vector3(0, 0.34, 0), Color("a3453a"))
	_face(r, 0.072, 0.21, 0.172, 0.03, Color("4a3018"), hair, 0.11)


## A giant nightmare farmer, asleep on his feet: long coat, sagging hat, shut eyes, a scythe.
static func _drowseman(r: CharacterRig) -> void:
	var coat := VisualSpec.tint(r.kind, "primary", Color("3f3552"))
	var dark := VisualSpec.tint(r.kind, "secondary", Color("2a2438"))
	var skin := Color("8f8aa6")
	var sleep := VisualSpec.tint(r.kind, "accent", Color("b48cff"))
	_legs(r, dark, Color("1f1b28"), 0.16, 0.12)
	_arms(r, coat, coat.darkened(0.15), skin, 0.14, 0.11)
	for s in ["l", "r"]:
		for i in 3:
			r.kits["fore_" + s].cone(Vector3(-0.05 + i * 0.05, -0.64, 0), Vector3(-0.08 + i * 0.08, -0.86, 0.06), 0.035, skin)
	var t: MeshKit = r.kits["torso"]
	t.tube(0.4, 0.34, 0.95, Vector3(0, 0.46, 0), coat)
	t.ball(Vector3(0.5, 0.22, 0.34), Vector3(0, 0.9, 0), coat)
	t.ball(Vector3(0.36, 0.3, 0.33), Vector3(0, 0.3, 0.06), dark)
	t.torus(0.3, 0.38, Vector3(0, 0.1, 0), Color("6a5a3a"))
	for i in 3:
		t.ball(Vector3.ONE * 0.05, Vector3(0, 0.45 + i * 0.16, 0.4), sleep, Vector3.ZERO, 0.8)
	_skirt(r, 0.36, 0.72, 1.35, [coat, dark, coat.darkened(0.1)], 18, false, true)
	var h: MeshKit = r.kits["head"]
	h.ball(Vector3(0.3, 0.34, 0.28), Vector3(0, 0.32, 0), skin)
	for side in [-1, 1]:  # heavy shut lids
		h.ball(Vector3(0.085, 0.045, 0.04), Vector3(side * 0.115, 0.36, 0.25), skin.darkened(0.25))
		h.box(Vector3(0.14, 0.02, 0.02), Vector3(side * 0.115, 0.335, 0.29), INK, Vector3(0, side * 20, -side * 10))
	h.ball(Vector3(0.09, 0.13, 0.04), Vector3(0, 0.14, 0.255), INK)                       # yawning mouth
	h.tube(0.52, 0.56, 0.05, Vector3(0, 0.56, 0), dark)
	h.tube(0.24, 0.3, 0.3, Vector3(0, 0.72, 0), dark)
	h.limb(Vector3(0, 0.84, 0), Vector3(0.34, 1.14, -0.14), 0.2, 0.05, dark)                 # sags like a nightcap
	h.ball(Vector3.ONE * 0.09, Vector3(0.37, 1.12, -0.15), sleep, Vector3.ZERO, 0.8)
	r.give_weapon(scythe(), 1.2, 2.3)


static func scythe() -> MeshKit:
	var k := MeshKit.new()
	k.tube(0.045, 0.055, 2.9, Vector3(0, 0.6, 0), Color("4a3226"))
	k.tube(0.07, 0.07, 0.16, Vector3(0, 2.02, 0), Color("55525f"))
	var p := Vector3(0, 2.05, 0)
	var dir := Vector3(0, 0.1, 1).normalized()
	for i in 8:  # the blade curves down
		var width := lerpf(0.26, 0.05, i / 7.0)
		k.box(Vector3(0.025, width, 0.19), p + dir * 0.085, Color("b9b4d0"), Vector3(rad_to_deg(atan2(-dir.y, dir.z)), 0, 0), 0.25)
		p += dir * 0.16
		dir = dir.rotated(Vector3.RIGHT, deg_to_rad(9.0))
	return k


static func _dummy(r: CharacterRig) -> void:
	var sack := VisualSpec.tint(r.kind, "primary", Color("c8ac7c"))
	var straw := VisualSpec.tint(r.kind, "accent", Color("e0bd55"))
	var wood := VisualSpec.tint(r.kind, "secondary", Color("7a5232"))
	_legs(r, wood, wood, 0.05, 0.045)
	_arms(r, sack, sack, straw, 0.07, 0.06)
	r.kits["torso"].tube(0.22, 0.18, 0.5, Vector3(0, 0.26, 0), sack)
	r.kits["torso"].torus(0.18, 0.24, Vector3(0, 0.08, 0), wood)
	r.kits["torso"].torus(0.07, 0.13, Vector3(0, 0.52, 0), straw)
	var h: MeshKit = r.kits["head"]
	h.ball(Vector3(0.2, 0.22, 0.19), Vector3(0, 0.2, 0), sack)
	for side in [-1, 1]:
		for turn in [45, -45]:
			h.box(Vector3(0.07, 0.016, 0.014), Vector3(side * 0.07, 0.23, 0.182), INK, Vector3(0, side * 20, turn))
	for i in 8:
		var a := TAU * i / 8.0
		h.cone(Vector3(sin(a) * 0.06, 0.38, cos(a) * 0.06), Vector3(sin(a) * 0.17, 0.5, cos(a) * 0.17), 0.03, straw)


# --- Act 3: Porcelain -------------------------------------------------------------------------------------------

## A boy made of blue static: every part is lit, with a jagged bright fringe. The scene pulses skin "glow".
static func _juniper(r: CharacterRig) -> void:
	var blue := VisualSpec.tint(r.kind, "primary", Color("3f8fd8"))
	var deep := VisualSpec.tint(r.kind, "secondary", Color("2a5ba8"))
	var light := VisualSpec.tint(r.kind, "accent", Color("a8e6ff"))
	_legs(r, deep, deep, 0.06, 0.045)
	_arms(r, blue, blue, light, 0.052, 0.042)
	var t: MeshKit = r.kits["torso"]
	t.tube(0.14, 0.12, 0.38, Vector3(0, 0.18, 0), blue, Vector3.ZERO, 0.35)
	t.ball(Vector3(0.17, 0.09, 0.12), Vector3(0, 0.34, 0), blue, Vector3.ZERO, 0.35)
	var h: MeshKit = r.kits["head"]
	h.ball(Vector3(0.22, 0.23, 0.21), Vector3(0, 0.22, 0), Color("6fb8ee"), Vector3.ZERO, 0.3)
	for i in 34:  # the static fringe
		var a := i * 2.4
		var up := 0.25 + 0.75 * fposmod(i * 0.618, 1.0)
		var out := Vector3(sin(a) * (1.0 - up * 0.5), up * 0.9, cos(a) * (1.0 - up * 0.5)).normalized()
		if out.z > 0.5 and up < 0.6:
			continue  # keep the face clear
		h.cone(Vector3(0, 0.22, 0) + out * 0.19, Vector3(0, 0.22, 0) + out * (0.31 + 0.08 * fposmod(i * 0.37, 1.0)), 0.03, light, 0.8)
	for i in 14:  # loose flecks
		t.box(Vector3.ONE * 0.022, Vector3(sin(i * 2.4) * 0.22, 0.05 + i * 0.03, cos(i * 2.4) * 0.19), light, Vector3(i * 31, i * 47, 0), 0.9)
	_face(r, 0.078, 0.22, 0.19, 0.036, Color("10254a"), deep, 0.11)


## A little person of broken porcelain: teacup head, chipped rim, glowing cracks.
static func _chipped(r: CharacterRig) -> void:
	var white := VisualSpec.tint(r.kind, "primary", Color("bfc3d6"))
	var crack := VisualSpec.tint(r.kind, "accent", Color("4a4560"))
	var blue := VisualSpec.tint(r.kind, "secondary", Color("5f7fc0"))
	_legs(r, white.darkened(0.15), white.darkened(0.3), 0.055, 0.035)
	_arms(r, white, white.darkened(0.1), white.darkened(0.2), 0.045, 0.035)
	var t: MeshKit = r.kits["torso"]
	t.ball(Vector3(0.18, 0.2, 0.16), Vector3(0, 0.15, 0), white)
	t.torus(0.14, 0.19, Vector3(0, 0.15, 0), blue)
	var h: MeshKit = r.kits["head"]
	h.tube(0.22, 0.14, 0.24, Vector3(0, 0.15, 0), white)
	h.torus(0.19, 0.23, Vector3(0, 0.27, 0), blue)
	h.torus(0.05, 0.09, Vector3(0.24, 0.15, 0), white, Vector3(90, 0, 0))
	for i in 3:  # the bites out of the rim
		h.cone(Vector3(-0.1 + i * 0.09, 0.28, 0.17), Vector3(-0.07 + i * 0.09, 0.17, 0.19), 0.035, crack)
	for side in [-1, 1]:
		h.ball(Vector3(0.035, 0.045, 0.02), Vector3(side * 0.07, 0.13, 0.185), Color("ffb45a"), Vector3(0, side * 20, 0), 0.8)


## An old dream-witch: patchwork cloak, bent hat, silver hair and a staff with a lantern on it.
static func _witch(r: CharacterRig) -> void:
	var cloak := VisualSpec.tint(r.kind, "primary", Color("5a3f6e"))
	var patches: Array = [cloak, Color("8a5a38"), Color("4a6a62"), Color("7a3f52"), Color("6a5a96")]
	var skin := Color("a87a5e")
	var hair := VisualSpec.tint(r.kind, "secondary", Color("c9c4d4"))
	_legs(r, Color("3a2c40"), Color("2a2028"), 0.075, 0.055)
	_arms(r, cloak, patches[1], skin, 0.075, 0.055)
	var t: MeshKit = r.kits["torso"]
	t.tube(0.22, 0.2, 0.5, Vector3(0, 0.25, 0), cloak)
	t.ball(Vector3(0.28, 0.14, 0.2), Vector3(0, 0.48, 0), patches[3])
	for i in 6:
		var a := i * 1.05
		t.box(Vector3(0.11, 0.11, 0.02), Vector3(sin(a) * 0.215, 0.12 + 0.07 * (i % 4), cos(a) * 0.215), patches[1 + i % 4], Vector3(0, rad_to_deg(a), 8))
	_skirt(r, 0.2, 0.5, 0.8, patches, 16, false, true)
	var h: MeshKit = r.kits["head"]
	h.ball(Vector3(0.19, 0.2, 0.18), Vector3(0, 0.19, 0), skin)
	h.ball(Vector3(0.035, 0.05, 0.05), Vector3(0, 0.17, 0.18), skin.darkened(0.08))
	for i in 9:
		var a := PI * 0.45 + i * PI * 0.14
		h.limb(Vector3(sin(a) * 0.16, 0.3, cos(a) * 0.16), Vector3(sin(a) * 0.26, -0.08, cos(a) * 0.24), 0.05, 0.015, hair)
	h.tube(0.4, 0.44, 0.03, Vector3(0, 0.34, 0), patches[0].darkened(0.2))
	h.limb(Vector3(0, 0.34, 0), Vector3(0.02, 0.66, -0.06), 0.17, 0.07, patches[0])
	h.limb(Vector3(0.02, 0.66, -0.06), Vector3(0.2, 0.74, -0.16), 0.07, 0.02, patches[0])
	h.ball(Vector3.ONE * 0.05, Vector3(0.21, 0.73, -0.17), Color("ffc978"), Vector3.ZERO, 0.8)
	_face(r, 0.068, 0.21, 0.162, 0.027, Color("5a3a10"), hair, 0.11)
	var k := MeshKit.new()  # the lantern-staff
	k.tube(0.025, 0.032, 1.55, Vector3(0, -0.05, 0), Color("6b4a30"))
	k.torus(0.07, 0.1, Vector3(0, 0.8, 0), Color("8f632d"), Vector3(90, 0, 0))
	k.ball(Vector3(0.12, 0.15, 0.12), Vector3(0, 0.99, 0), Color("ffc070"), Vector3.ZERO, 0.85)
	k.tube(0.06, 0.09, 0.05, Vector3(0, 1.15, 0), Color("8f432d"))
	r.meshes.append(k.build(r.skin, r.grip))


## The Porcelain Queen: a tall cracked noble in white and blue, walking on porcelain spider legs.
static func _queen(r: CharacterRig) -> void:
	var white := VisualSpec.tint(r.kind, "primary", Color("b4b8d0"))
	var blue := VisualSpec.tint(r.kind, "secondary", Color("3f5aa8"))
	var gold := VisualSpec.tint(r.kind, "accent", Color("b8904a"))
	var crack := Color("332c4a")
	var leg: float = r.size["leg"]
	var hips: MeshKit = r.kits["hips"]
	for i in 6:  # spider legs: up from the waist, over a knee, down to a point
		var a := deg_to_rad([48.0, -48.0, 98.0, -98.0, 148.0, -148.0][i])
		var out := Vector3(sin(a), 0, cos(a))
		var knee := out * 0.95 + Vector3(0, 0.45, 0)
		var foot := out * 1.55 + Vector3(0, -leg, 0)
		hips.limb(out * 0.2, knee, 0.12, 0.08, white)
		hips.limb(knee, foot, 0.08, 0.015, white.darkened(0.12))
		hips.ball(Vector3.ONE * 0.11, knee, blue)
	_arms(r, white, white, white.darkened(0.1), 0.085, 0.055)
	for s in ["l", "r"]:
		r.kits["arm_" + s].ball(Vector3(0.18, 0.16, 0.18), Vector3.ZERO, blue)
		for i in 3:
			r.kits["fore_" + s].cone(Vector3(-0.03 + i * 0.03, -0.56, 0), Vector3(-0.06 + i * 0.06, -0.82, 0.05), 0.024, white)
	var t: MeshKit = r.kits["torso"]
	t.tube(0.24, 0.17, 0.8, Vector3(0, 0.4, 0), white)
	t.ball(Vector3(0.34, 0.18, 0.22), Vector3(0, 0.78, 0), white)
	t.torus(0.17, 0.24, Vector3(0, 0.1, 0), gold)
	t.box(Vector3(0.09, 0.6, 0.02), Vector3(0, 0.42, 0.215), blue)
	for i in 11:  # the high collar
		var a := PI * 0.4 + i * PI * 0.12
		t.cone(Vector3(sin(a) * 0.24, 0.86, cos(a) * 0.2), Vector3(sin(a) * 0.55, 1.3, cos(a) * 0.45), 0.09, blue if i % 2 else white)
	for c in [[Vector3(0.12, 0.62, 0.23), 24.0], [Vector3(-0.1, 0.34, 0.2), -35.0], [Vector3(0.06, 0.2, 0.19), 60.0]]:
		t.box(Vector3(0.016, 0.24, 0.012), c[0], crack, Vector3(0, 0, c[1]))
	_skirt(r, 0.3, 0.95, 1.15, [white, blue, white.darkened(0.1)], 20, false, true)
	var h: MeshKit = r.kits["head"]
	h.ball(Vector3(0.24, 0.31, 0.23), Vector3(0, 0.3, 0), white)
	for side in [-1, 1]:
		h.ball(Vector3(0.06, 0.035, 0.02), Vector3(side * 0.09, 0.34, 0.215), Color("7fb8ff"), Vector3(0, side * 20, side * 12), 0.85)
	h.ball(Vector3(0.05, 0.018, 0.02), Vector3(0, 0.17, 0.22), blue)
	h.box(Vector3(0.012, 0.22, 0.01), Vector3(0.1, 0.45, 0.205), crack, Vector3(0, 20, 28))
	h.ball(Vector3(0.27, 0.22, 0.26), Vector3(0, 0.55, -0.04), blue.darkened(0.3))  # hair
	for i in 7:  # crown
		var a := -1.2 + i * 0.4
		h.cone(Vector3(sin(a) * 0.2, 0.66, cos(a) * 0.14), Vector3(sin(a) * 0.3, 0.92 + 0.12 * (1 - absi(i - 3) / 3.0), cos(a) * 0.18), 0.045, gold, 0.3)


# --- shared pieces ----------------------------------------------------------------------------------------------

## A smooth faceless kettle: round belly, lid, knob and a short spout where a nose would be.
static func _kettle_mask(h: MeshKit, radius: float, color: Color, dark: Color) -> void:
	var y := radius * 1.1
	h.ball(Vector3(radius, radius * 1.08, radius * 0.97), Vector3(0, y, 0), color, Vector3.ZERO, 0.0, 18)
	h.torus(radius * 0.66, radius * 0.84, Vector3(0, y + radius * 0.72, 0), dark)
	h.ball(Vector3(radius * 0.7, radius * 0.34, radius * 0.7), Vector3(0, y + radius * 0.82, 0), color.lightened(0.08))
	h.ball(Vector3.ONE * radius * 0.15, Vector3(0, y + radius * 1.24, 0), dark)
	h.limb(Vector3(0, y - radius * 0.25, radius * 0.85), Vector3(0, y + radius * 0.1, radius * 1.4), radius * 0.16, radius * 0.1, dark)
	h.torus(radius * 0.86, radius * 1.0, Vector3(0, y - radius * 0.5, 0), dark)
	for side in [-1, 1]:  # handle arch
		h.limb(Vector3(side * radius * 0.98, y + radius * 0.2, 0), Vector3(side * radius * 0.72, y + radius * 1.3, 0), radius * 0.05, radius * 0.05, dark)
	h.limb(Vector3(-radius * 0.72, y + radius * 1.3, 0), Vector3(radius * 0.72, y + radius * 1.3, 0), radius * 0.06, radius * 0.06, dark)


static func _legs(r: CharacterRig, cloth: Color, boot: Color, thick: float, thin: float) -> void:
	var half: float = r.size["leg"] * 0.5
	var scale: float = r.size["leg"] / 0.8
	for s in ["l", "r"]:
		r.kits["leg_" + s].limb(Vector3.ZERO, Vector3(0, -half, 0), thick, (thick + thin) * 0.5, cloth)
		var k: MeshKit = r.kits["shin_" + s]
		k.limb(Vector3.ZERO, Vector3(0, -half * 0.55, 0), (thick + thin) * 0.5, thin, cloth)
		k.tube(thin * 1.35, thin * 1.15, half * 0.52, Vector3(0, -half * 0.68, 0), boot)
		k.torus(thin * 1.1, thin * 1.6, Vector3(0, -half * 0.45, 0), boot.lightened(0.1))
		k.ball(Vector3(thin * 1.25, 0.05 * scale, 0.12 * scale), Vector3(0, -half + 0.045 * scale, 0.045 * scale), boot)


static func _arms(r: CharacterRig, sleeve: Color, fore: Color, hand: Color, thick: float, thin: float) -> void:
	var half: float = r.size["arm"] * 0.5
	for s in [["l", 1], ["r", -1]]:
		r.kits["arm_" + s[0]].limb(Vector3.ZERO, Vector3(0, -half, 0), thick, (thick + thin) * 0.5, sleeve)
		var k: MeshKit = r.kits["fore_" + s[0]]
		k.limb(Vector3.ZERO, Vector3(0, -half * 0.86, 0), (thick + thin) * 0.5, thin, fore)
		k.ball(Vector3(thin * 0.85, thin * 1.15, thin), Vector3(0, -half, 0), hand)
		k.ball(Vector3(thin * 0.35, thin * 0.6, thin * 0.35), Vector3(-s[1] * thin * 0.6, -half * 0.97, thin * 0.7), hand)


## Coat tails: slats around the waist in four groups (front, sides, back) that sway by themselves.
static func _skirt(r: CharacterRig, top: float, bottom: float, length: float, colors: Array, slats: int, open_front: bool,
		ragged := false) -> void:
	var groups := {}
	var lean := rad_to_deg(atan2(bottom - top, length))
	for i in slats:
		var a := wrapf(TAU * (i + 0.5) / slats, -PI, PI)
		if open_front and absf(a) < 0.38:
			continue
		var side := roundi(a / (PI / 2))
		side = 2 if side == -2 else side
		if not groups.has(side):
			var id := "skirt%d" % r.skirt.size()
			groups[side] = id
			r.skirt.append([r._joint(id, r.j["hips"], Vector3.ZERO), side * PI / 2])
		var l := length * (0.72 + 0.28 * fposmod(i * 0.618, 1.0)) if ragged else length
		var mid := Vector3(sin(a), 0, cos(a)) * lerpf(top, bottom, l / length * 0.5)
		var width := TAU * lerpf(top, bottom, 0.62) / slats * 1.12
		r.kits[groups[side]].box(Vector3(width, l / cos(deg_to_rad(lean)), 0.018), mid + Vector3(0, -l / 2 + 0.02, 0),
			colors[i % colors.size()], Vector3(-lean, rad_to_deg(a), 0))


## Eyes (blink), brows (mood) and mouth (talks) are separate pieces so they can move.
static func _face(r: CharacterRig, gap: float, y: float, z: float, eye_size: float, iris: Color, brow: Color, mouth_drop: float) -> void:
	var e := MeshKit.new()
	for side in [-1, 1]:
		var turn := Vector3(0, side * 18, 0)
		var p := Vector3(side * gap, 0, 0)
		e.ball(Vector3(eye_size, eye_size * 1.2, eye_size * 0.45), p, Color("f7f3ea"), turn, 0.004)
		e.ball(Vector3(eye_size * 0.6, eye_size * 0.78, eye_size * 0.3), p + Vector3(-side * 0.002, -0.002, eye_size * 0.28), iris, turn, 0.004)
		e.ball(Vector3(eye_size * 0.36, eye_size * 0.5, eye_size * 0.2), p + Vector3(-side * 0.002, -0.002, eye_size * 0.44), INK, turn, 0.004)
		e.ball(Vector3.ONE * eye_size * 0.16, p + Vector3(eye_size * 0.22, eye_size * 0.38, eye_size * 0.58), Color.WHITE, Vector3.ZERO, 0.4)
	r.eyes = Node3D.new()
	r.eyes.position = Vector3(0, y, z)
	r.j["head"].add_child(r.eyes)
	r.meshes.append(e.build(r.skin, r.eyes))

	r.brows = Node3D.new()
	r.brows.position = Vector3(0, y + eye_size * 1.85, z + 0.006)
	r.j["head"].add_child(r.brows)
	for side in [-1, 1]:
		var b := Node3D.new()
		b.position.x = side * gap
		r.brows.add_child(b)
		var k := MeshKit.new()
		k.box(Vector3(eye_size * 1.9, eye_size * 0.42, 0.018), Vector3.ZERO, brow, Vector3(0, side * 20, -side * 5))
		r.meshes.append(k.build(r.skin, b))

	r.mouth = Node3D.new()
	r.mouth.position = Vector3(0, y - mouth_drop, z - 0.006)
	r.j["head"].add_child(r.mouth)
	var m := MeshKit.new()
	m.ball(Vector3(0.034, 0.02, 0.012), Vector3.ZERO, Color("5c2a24"))
	r.meshes.append(m.build(r.skin, r.mouth))


static func _dream_part(r: CharacterRig, kit: MeshKit, parent: Node3D, pos: Vector3) -> void:
	var mi := kit.build(MeshKit.toon(), parent)
	mi.position = pos
	r.dream_parts.append(mi)
