extends PrologueScene
## Behind the title menu: the brothers at the edge of the sunflowers, looking at the Spire they have to climb.

func build() -> void:
	free_roam = true  # no letterbox
	dream_light(0.02, Vector3(-24, -52, 0))
	var lift := func(x: float, z: float) -> float:
		return smoothstep(10.0, 34.0, Vector2(x, z).length()) * hills(x, z) * 0.8 - smoothstep(2.0, 14.0, -z) * 1.6
	ground(lift, ground_material(Color("b99a52"), Color("94924a")))
	Vista.horizon(self, 7, Vector3(-230, 105, -400))
	var open := func(p: Vector3) -> bool:  # the view past them to the Spire, and the camera's side
		return absf(p.x - 1.0) < 5.0 + maxf(-p.z, 0.0) * 0.45 and p.z > -46.0
	sunflowers(Rect2(-44, -64, 90, 78), open, Vector3(0, 0, 10), 23, lift)
	far_field(230.0, 5.5, func(q: Vector3) -> int:
		return 0 if q.x > -44.0 and q.x < 46.0 and q.z > -64.0 and q.z < 14.0 else 1, 71, lift)
	grass(Rect2(-20, -30, 40, 40), 3200, func(_p: Vector3) -> bool: return false, 5, Color("a59a4c"), lift)
	Fx.motes(self, Vector3(1, 2.0, -2), Vector3(9, 2.2, 8), Color("ffe2a0"), 70)
	Vista.shafts(self, Vector3(8, 0, -30), Vector2(30, 18), 8)
	Vista.birds(self, Vector3(10, 26, -50), 44.0)
	Vista.critters(self, Vector3(0, 0, -8), Vector2(10, 12), 26)
	for who in [["Amoras", Vector3(1.5, 0, 0.2), 196.0, Color("ff8a2a")], ["Momoras", Vector3(2.7, 0, -0.1), 168.0, Color("4d9dff")]]:
		var rig := rig_of(character(who[0], who[1], who[2]))
		if who[0] == "Amoras":
			rig.give_weapon(CharacterLooks.sword(), 0.15, 1.0)
		else:
			rig.give_weapon(CharacterLooks.spear(), 0.9, 1.6)
		rig.set_weapon_glow(who[3], 1.0)
	move_camera(Vector3(-0.6, 1.5, 5.2), Vector3(1.0, 2.0, -6), 0.0)
	var drift := create_tween().set_loops()
	drift.tween_method(func(a: float): camera.look_at_from_position(Vector3(-0.6 + sin(a) * 0.5, 1.5 + sin(a * 2.0) * 0.08, 5.2),
		Vector3(1.0, 2.0, -6)), 0.0, TAU, 26.0)
