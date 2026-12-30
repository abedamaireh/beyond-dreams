extends SceneTree
## Headless check of the whole game so far:
## College -> Bedroom -> Midnight (answers NO until only YES is left: all 4 "boring" lines, white flash)
## -> Arrival Field (cues, objectives) -> Emberfall (walk, Momoras follows, Tallow locked before the briefing,
## Pip's drawing, Auntie's briefing + weapons, kettle quest, Tallow spar won, Pallid ambush with the latch)
## -> Greywether (survival shortened), Pip, the Awakening, The Pull
## -> Snooze Fields: Napsalot, flower puzzle, mastery, Marrow and both quests, the Drowseman.
## -> Porcelain: Juniper, the plate popped (Chipped fight), Chip, the Ember, the Witch, the Porcelain Queen, end card.
## Then Porcelain again the other way: the bridge, the squeaky saucer, the kind lie, a lost boss fight and a retry.
## SMOKE_ONLY=porcelain runs just the two Porcelain passes.
## Also the grumpy wake, the Momoras Bell pop and losing to the Drowseman, in a fresh scene.
## Then: each combat mechanic in a small arena, and both ways of losing (Tallow pity, ambush respawn).

var failed := false
var last_check := ""
var skip_mode := OS.get_environment("SMOKE_SKIP") == "1"  # every conversation is skipped, only choices are answered
var act3_passes := 0
var dm: Node
var gs: Node


func _initialize() -> void:
	await process_frame  # autoloads get _ready() after _initialize
	create_timer(1000.0, true, false, true).timeout.connect(func():  # a stuck await fails the test instead of hanging it
		printerr("FAIL: smoke test timed out after: ", last_check)
		quit(1))
	Pad.real = false
	Pad.settings_path = "user://smoke_settings_%d.cfg" % OS.get_process_id()  # never the player's own
	dm = root.get_node("DialogueManager")
	gs = root.get_node("GameState")
	for id in ["CS-S01", "CS-S02", "CS-S03", "CS-S04", "CS-S05", "CS-S06", "CS-S07", "CS-S08", "CS-S08_RETURN", "CS-S09",
			"CS-S10", "CS-S10_WIN", "CS-S10_LOSE", "CS-S11", "CS-S11_LATCH", "CS-S11_FREED", "CS-S11_AFTER", "CS-S11_RETRY",
			"CS-S12", "CS-S12_PIP", "CS-S13", "CS-S13_AFTER", "SLICE_END", "SNZ_ARRIVE", "SNZ_NAPSALOT", "SNZ_FLOWER_SUN",
			"SNZ_FLOWER_TEACUP", "SNZ_FLOWER_BELL", "SNZ_WAKE", "SNZ_WAKE_GENTLE", "SNZ_WAKE_GRUMPY", "SNZ_MASTERY",
			"SNZ_MASTERY_DONE", "SNZ_MARROW", "SNZ_SILENT", "SNZ_GARDEN", "SNZ_BOSS", "SNZ_MARROW_FALL", "SNZ_RETRY",
			"SNZ_AFTER", "SNZ_AFTER_GENTLE", "SNZ_AFTER_GRUMPY", "SNZ_PORCELAIN", "PRC_ARRIVE", "PRC_JUNIPER", "PRC_ROOF", "PRC_PLATE",
			"PRC_PLATE_POP", "PRC_PLATE_SEE", "PRC_CHIP", "PRC_QUESTION", "PRC_ANSWER", "PRC_TRUTH", "PRC_KIND", "PRC_EMBER",
			"PRC_WITCH", "PRC_BOSS", "PRC_WITCH_SHIELD", "PRC_WITCH_LAST", "PRC_JOIN", "PRC_RETRY", "BEL_ARRIVE", "BEL_AUNTIE", "BEL_COURAGE", "BEL_CHOICE",
			"BEL_CHOSE", "BEL_COMFORTED", "BEL_PUSHED", "BEL_EMBER", "BEL_KEEPER", "BEL_DOOR", "BEL_AFTER", "BEL_WARNING",
			"BEL_TALLOW", "BEL_TALLOW_RESPECT", "BEL_TALLOW_PITY", "BEL_NAP_GENTLE", "BEL_NAP_GRUMPY", "BEL_JUNIPER", "BEL_CHIP",
			"BEL_RETRY", "ACT6_TITLE", "ACT6_BASE", "ACT6_LANDING1", "ACT6_LANDING2", "ACT6_LANDING3", "ACT6_FIRE", "ACT6_WREN",
			"ACT6_TALLOW_FALLS", "ACT6_CHARGE", "ACT6_NAP_GRUMPY", "ACT6_NAP_GENTLE", "ACT6_WREN_DOOR", "ACT6_KETTLER_FALLS",
			"ACT6_JUNIPER_FADE", "ACT6_JUNIPER_STAYS", "ACT6_COLLECTOR", "ACT6_TIRED", "ACT6_RETRY", "ACT6_ROADS",
			"ACT6_CHOICE_OPEN", "ACT6_CHOICE_LOCKED", "ACT6_WAKE", "ACT6_KEEP", "ACT6_POUR", "EPI_WAKE_ROOM", "EPI_KEEP_ROOM", "EPI_POUR_ROOM"]:
		_check(dm.data.has(id), "dialogue.json has " + id)

	_check_audio()
	await _check_skip()
	if OS.get_environment("SMOKE_TRACE") == "1":  # to compare what a normal and a skipped run leave behind
		dm.finished.connect(func(id):
			var keys: Array = gs.flags.keys()
			keys.sort()
			print("TRACE ", id, " | ", gs.objective, " | ", keys.map(func(k): return "%s=%s" % [k, gs.flags[k]])))
	if OS.get_environment("SMOKE_ONLY") == "pad":
		await _test_title()
		await _test_pad()
		await _test_mechanics()
		await _test_upgrades()
		await _test_restart()
		print("SMOKE FAILED" if failed else "SMOKE OK")
		quit(1 if failed else 0)
		return
	if OS.get_environment("SMOKE_ONLY") == "porcelain":
		await _porcelain_both()
		_check(act3_passes == 2, "both Act 3 passes ran to the end (%d)" % act3_passes)
		print("SMOKE FAILED" if failed else "SMOKE OK")
		quit(1 if failed else 0)
		return
	if OS.get_environment("SMOKE_ONLY") == "spire":
		_check_pour()
		var kind := {"napsalot_gentle": true, "juniper_told_truth": true, "grumble_chose": true, "tallow_respect": true, "chip_joined": true}
		var hard := {"napsalot_grumpy": true, "juniper_protected": true, "grumble_pushed": true, "tallow_pity": true}
		for run in [[kind, 2, false], [hard, 1, false], [hard, 0, true]]:  # pour, keep, wake after two losses
			var one := _main_at("spire")
			gs.flags.merge(run[0])
			await _spire(one, run[1], run[2])
			one.free()
			await process_frame
		print("SMOKE FAILED" if failed else "SMOKE OK")
		quit(1 if failed else 0)
		return
	if OS.get_environment("SMOKE_ONLY") == "bell":
		for choice in 3:
			var one := _main_at("bell")
			await _bell(one, choice, choice == 1)
			one.free()
			await process_frame
		print("SMOKE FAILED" if failed else "SMOKE OK")
		quit(1 if failed else 0)
		return
	var main: Node = load("res://main.tscn").instantiate()
	main.skip_title = true
	root.add_child(main)
	var seen: Array[String] = []
	var screens: Array[String] = []
	var objectives: Array[String] = []
	var cues: Array[String] = []
	var no_count := 0
	var views := {}  # console pages shown in the prologue
	var download_live := false
	var clicked := {}  # real mouse clicks on the TV's buttons
	var installs := [0]
	dm.screen_panel.installed.connect(func(): installs[0] += 1)
	var last_midnight_choices: Array = []
	var saw_white := false
	gs.objective_changed.connect(func(t): objectives.append(t))
	dm.cue.connect(func(c): cues.append(c))
	dm.started.connect(func(id): seen.append(id))

	# --- cutscenes up to Emberfall: just play through ---
	Engine.time_scale = 4.0  # no gameplay in there, so hurry the fades and walks
	for frame in 30000:
		if main.current and main.current.has_method("interact") and not dm.is_active() and seen.has("CS-S06"):
			break
		await process_frame
		saw_white = saw_white or main.fade.color == Color.WHITE
		if not dm.is_active():
			continue
		if dm.screen_panel.visible:
			views[dm.screen_panel.view] = true
			download_live = download_live or not dm.screen_panel.button.disabled
		if dm.screen_panel.visible and (screens.is_empty() or screens[-1] != dm.screen_label.text):
			screens.append(dm.screen_label.text)
		var choices: Array = dm.current.get("choices", [])
		if not clicked.has("download") and not dm._typing() and dm.screen_panel.visible and not dm.screen_panel.button.disabled:
			await process_frame
			await _click(dm.screen_panel.button)
			clicked["download"] = dm.current.get("view", "") == "download"
			continue
		if dm._typing() or choices.is_empty():
			_next()
			continue
		last_midnight_choices = choices
		if not clicked.has("no") and dm.screen_panel.visible and choices.size() > 1:
			await process_frame  # let the buttons lay out
			await _click(dm.screen_panel.choice_slot.get_child(1))
			clicked["no"] = gs.flags.get("times_said_no", 0) == 1
			no_count += 1
			continue
		var pick := 0
		for i in choices.size():
			if choices[i]["text"].begins_with("NO"):
				pick = i
				no_count += 1
		dm.choose(pick)

	Engine.time_scale = 1.0
	_check(seen == ["CS-S01", "CS-S02", "CS-S03", "CS-S04", "CS-S05", "CS-S06"], "cutscenes in order: %s" % [seen])
	_check(no_count == 4, "NO can be pressed exactly 4 times (got %d)" % no_count)
	_check(last_midnight_choices.size() == 1 and last_midnight_choices[0]["text"] == "YES, WE WANT", "last screen only offers YES")
	_check(skip_mode or screens.has("Why are you so boring?") and screens.any(func(s): return s.begins_with("You didn't press No.")), "boring lines shown")
	_check(skip_mode or screens.any(func(s): return "AN_OLD_FRIEND" in s), "store review shown")
	_check(skip_mode or views.has_all(["store", "store_ready", "download", "review", "ask", "boring"]), "console pages: %s" % [views.keys()])
	_check(skip_mode or download_live and installs[0] == 1, "DOWNLOAD went live and installed once (live %s, installs %d)" % [download_live, installs[0]])
	_check(skip_mode or clicked.get("download", false) and clicked.get("no", false), "the mouse reaches the TV buttons: %s" % [clicked])
	_check(saw_white, "midnight YES flashes white")
	_check(gs.flags.get("joined_beyond_dreams") == true and gs.flags.get("times_said_no") == 4, "prologue flags: %s" % gs.flags)
	_check(cues.slice(0, 4) == ["lights_out", "sit_up", "collector_appears", "collector_leaves"], "field cues: %s" % [cues])
	_check(objectives == ["Find out where you are.", "Find the village.", "Find Auntie at the bell tower."], "objectives: %s" % [objectives])

	# --- Emberfall ---
	var town: Node = main.current
	_check(town.free_roam and town.has_method("play"), "emberfall is a free-roam scene")
	_check(not town.player.frozen, "player can move after CS-S06")
	_check(main.fade.color.a == 0.0, "emberfall faded in")

	var start: Vector3 = town.player.global_position
	Input.action_press("move_up")
	for i in 60:
		await physics_frame
	Input.action_release("move_up")
	for i in 60:
		await process_frame
	_check(town.player.global_position.z < start.z - 2.0, "Amoras walks north (z %.1f -> %.1f)" % [start.z, town.player.global_position.z])
	_check(town._flat_distance(town.player.global_position, town.momoras.global_position) < 2.5, "Momoras keeps up")

	town.interact("tallow")
	_check(not dm.is_active(), "Tallow is locked before the briefing")

	await _talk(town, "pip", "CS-S09")
	_check(gs.flags.get("sun_drawing") == true, "sun_drawing set")
	_check(town.pip.is_ancestor_of(town.drawing), "Pip has the drawing back")

	await _talk(town, "auntie", "CS-S07")
	_check(gs.objective == "Find Tallow at the gate.", "objective after briefing: " + gs.objective)
	_check(town.amoras_body.visual.weapon != null and town.momoras_body.visual.weapon != null, "weapons handed over")

	_check(not town.kettle.visible, "kettle hidden before Auntie asks")
	await _talk(town, "auntie", "CS-S08")
	_check(town.kettle.visible and town.prompt_for("kettle") != "", "kettle appears behind the tower")
	town.interact("kettle")
	_check(gs.flags.get("kettle_carried") == true and town.amoras.is_ancestor_of(town.kettle), "Amoras carries the kettle")
	await _talk(town, "auntie", "CS-S08_RETURN")
	_check(gs.flags.get("kettle_found") == true, "kettle_found set")
	_check(town.prompt_for("auntie") == "", "nothing left to do with Auntie")

	# --- M4: Tallow spar (Fight branch), won ---
	town.interact("tallow")
	_check(dm.scene_id == "CS-S10", "Tallow talks after the briefing")
	await _play_dialogue(0)  # Fight
	await process_frame
	_check(town.fight != null, "Fight starts a real spar")
	_check(town.fight.brothers.size() == 2 and town.tallow_body.combat == town.fight, "spar: both brothers vs Tallow")
	town.amoras_body.global_position = town.tallow_body.global_position + Vector3(0, 0, 1.6)
	for i in 240:  # 4 s of real fighting: Momoras's AI and Tallow's AI trade blows
		await physics_frame
	_check(town.tallow_body.hp < town.tallow_body.max_hp or town.amoras_body.hp < 120.0 or town.momoras_body.hp < 80.0,
		"blows landed in the spar")
	await _defeat([town.tallow_body], town.amoras_body)
	await _until(func(): return dm.scene_id == "CS-S10_WIN", 600)
	_check(dm.scene_id == "CS-S10_WIN", "winning plays CS-S10_WIN")
	await _play_dialogue(0)
	_check(gs.flags.get("tallow_respect") == true and not gs.flags.has("tallow_pity"), "tallow_respect set")
	_check(gs.objective == "Find Sir Napsalot in Snooze Fields.", "objective after the spar: " + gs.objective)
	_check(town.gate_open, "gate opens after Tallow")
	_check(town.amoras_body.hp == 120.0 and town.momoras_body.hp == 80.0, "brothers back on their feet")

	# --- M4: CS-S11 the Pallid ambush, with the scripted latch ---
	town.amoras_body.global_position = Vector3(0, 0, -31)
	town.momoras_body.global_position = Vector3(1.5, 0, -30.5)
	await _until(func(): return dm.scene_id == "CS-S11", 120)
	_check(dm.scene_id == "CS-S11" and town.pallid.size() == 3, "walking out of the gate starts CS-S11 with 3 Pallid")
	await _play_dialogue(0)
	await _until(func(): return town.fight != null, 200)
	_check(town.fight != null, "ambush fight starts")
	_check(town.pallid.all(func(e): return e.body.position.y > -0.02), "Pallid rose out of the sunflowers first")
	await _until(func(): return dm.scene_id == "CS-S11_LATCH" and dm.is_active(), 600)
	_check(town.momoras_body.state == Brother.S.LATCHED, "a Pallid latched onto Momoras")
	_check(town.amoras_body.controlled, "Amoras has control while Momoras is latched")
	await _play_dialogue(0)
	_check(town.fight.hint != "", "hint tells you to throw it off")
	await _free_momoras(town.amoras_body, town.momoras_body)
	_check(dm.scene_id == "CS-S11_FREED", "Amoras throws it off -> CS-S11_FREED (got '%s')" % dm.scene_id)
	await _play_dialogue(0)
	_check(gs.flags.get("latch_taught") == true and town.momoras_body.state != Brother.S.LATCHED, "Momoras is free")
	await _defeat(town.pallid, town.amoras_body)
	await _until(func(): return dm.scene_id == "CS-S11_AFTER", 600)
	await _play_dialogue(0)
	_check(gs.flags.get("ambush_done") == true and gs.objective == "Snooze Fields.", "ambush won: objective " + gs.objective)
	await _greywether(main, town)
	main.free()
	await process_frame

	await _test_title()
	await _test_pad()
	await _test_mechanics()
	await _test_upgrades()
	await _test_restart()
	await _test_losing()
	await _test_snooze_losing()
	await _porcelain_bridge()
	_check(act3_passes == 2, "both Act 3 passes ran to the end (%d)" % act3_passes)

	_check(not dm.in_cutscene and not dm.skipping, "skip mode never outlives its scene")
	print("SMOKE FAILED" if failed else "SMOKE OK")
	quit(1 if failed else 0)


## CS-S12 + CS-S13: survival (shortened), both brothers falling, Pip, the Awakening, The Pull, end card.
func _greywether(main: Node, town: Node) -> void:
	var seq: Node = town.greywether
	await _frames(30)
	_check(seq.stage == "" and not main.ended, "free to walk after the ambush, the Greywether waits")
	seq.survive_seconds = 8.0
	town.amoras_body.global_position = Vector3(0, 0, -46.5)
	town.momoras_body.global_position = Vector3(1.5, 0, -46)
	await _until(func(): return dm.scene_id == "CS-S12", 900)
	_check(dm.scene_id == "CS-S12", "walking to the far edge starts CS-S12")
	await _play_dialogue(0)
	await _until(func(): return town.fight != null, 60)
	_check(gs.objective == "Survive." and town.fight != null and not town.player.frozen, "survival fight running")

	var foe: Enemy = seq.foe
	var a: Brother = town.amoras_body
	var m: Brother = town.momoras_body
	_check(foe.take_hit(a, {"dmg": 17.0, "knock": 8.0, "knockdown": true, "break_guard": true}) == "weak" and foe.hp > 999.0,
		"ordinary hits are too weak (hp %s)" % foe.hp)
	a.do_action("surge")
	_check(a.state != Brother.S.ATTACK, "Hearth Surge is locked before the Awakening")
	_check(seq.map_image.get_pixel(32, 64 - 42).r > 0.3, "colour drained where he stood")
	m.hurt(999.0)
	await _until(func(): return not m.is_out(), 360)
	_check(not m.is_out(), "a fallen brother gets back up")
	a.hurt(999.0)
	m.hurt(999.0)
	await _until(func(): return not a.is_out() and not m.is_out() and not town.fight.suspended, 300)
	_check(not a.is_out() and not m.is_out() and seq.stage == "survive", "both down: back on their feet, no game over")

	await _until(func(): return dm.scene_id == "CS-S12_PIP", 900)
	_check(dm.scene_id == "CS-S12_PIP" and town.pip.visible, "time's up: Pip runs in")
	await _play_dialogue(0)
	_check(a.frozen and m.frozen, "nobody can step in")
	await _until(func(): return dm.scene_id == "CS-S13", 1800)
	_check(town.pip.get_node("Body").skin.get_shader_parameter("grey_below") > 1.2, "Pip went grey")
	_check(town.drawing_mat.get_shader_parameter("grey_below") > 1.0, "his drawing went grey after him")
	_check(town.drawing.get_parent() == town and town.drawing.position.y < 0.1, "the drawing is on the ground")
	await _play_dialogue(0)
	await _until(func(): return not a.frozen, 600)
	_check(a.awakened and m.awakened and a.controlled and seq.fire_light.light_energy > 0.5, "both awakened, control on Amoras")

	for b in [a, m]:  # let the specials land: first one, then the other brother's
		var hp := foe.hp
		if foe.state == Enemy.S.OPEN:
			m.surge_wait = 0.0
		b.global_position = foe.global_position + Vector3(0, 0, 2.0)
		b.go(Brother.S.FREE)
		b.do_action("surge")
		await _frames(30)
		_check(foe.hp <= hp - 20.0, "%s's special hurts him (%s -> %s)" % [b.who, hp, foe.hp])
	_check(foe.state == Enemy.S.OPEN and "The Pull" in town.fight.hint, "he's open for The Pull")
	for i in 90:
		if seq.stage == "pull":
			break
		a.global_position = foe.global_position + Vector3(0, 0, 1.3)
		a.body.rotation.y = PI
		a.do_action("grab")
		await physics_frame
	_check(seq.stage == "pull", "Amoras's clinch starts The Pull")
	await _until(func(): return dm.scene_id == "CS-S13_AFTER", 1200)
	_check(seq.foe == null, "the Greywether fled into the fog")
	await _play_dialogue(0)
	_check(gs.flags.get("pip_gone") == true and gs.flags.get("awakened") == true, "pip_gone + awakened set")
	await _until(func(): return not town.drawing.visible, 900)
	_check(not town.drawing.visible and town.amoras.is_ancestor_of(town.drawing), "the drawing is in Amoras's pocket")
	await _snooze(main)


## The way between two acts: on foot, straight there from the map, or back to the last village first.
func _road(main: Node, how: String) -> void:
	await _until(func(): return main.stop.has("road") and main.idle(), 2400)
	_check(main.stop.has("road") and main.idle(), "on the road after act %d" % main.index)
	if not main.stop.has("road"):
		return
	var from: int = main.index
	var road: Node = main.current
	var before: Dictionary = gs.flags.duplicate(true)
	_check(gs.entry.is_empty(), "nothing to restart on a road")
	if how == "walk":
		var talks := [0]
		var count := func(_id): talks[0] += 1
		dm.started.connect(count)
		var start: Vector3 = road.player.global_position
		var end := Time.get_ticks_msec() + 60000
		Input.action_press("move_up")
		while main.current == road and not main.stop.is_empty() and Time.get_ticks_msec() < end:
			if dm.is_active():
				await _play_dialogue(0)
			var at: Vector3 = road.player.global_position
			var to: Vector3 = road.on_road(at.z - 4.0) - at
			road.player.arm.rotation.y = atan2(-to.x, -to.z)
			await physics_frame
			if not is_instance_valid(road):
				break
		Input.action_release("move_up")
		dm.started.disconnect(count)
		_check(start.z > 30.0 and talks[0] >= 2, "walked the road, %d talks on the way" % talks[0])
	else:
		if how == "visit":
			main.menu.travel.emit({"place": from})
			await _until(func(): return main.stop.get("place", -1) == from and main.idle(), 1500)
			var town: Node = main.current
			_check(town.visiting == from and not town.visits.is_empty(), "back in the last village")
			await _seconds(0.5)
			for id in town.visits:
				_check(town._prompt(id) != "", "someone to talk to: " + id)
				town._visit_talk(id)
				await _play_dialogue(0)
			_check(gs.flags == before, "a visit changes no flags")
			main.menu.map_page()
			await process_frame
			_check(main.menu.is_open() and paused, "the map opens")
			main.menu.close()
		main.menu.travel.emit({"place": from + 1})
	await _until(func(): return main.index == from + 1, 900)
	_check(main.index == from + 1 and main.stop.is_empty(), "the next act starts (%s)" % how)


## Act 2, start to end card.
func _snooze(main: Node) -> void:
	await _road(main, "walk")
	await _until(func(): return dm.scene_id == "SNZ_ARRIVE", 900)
	_check(dm.scene_id == "SNZ_ARRIVE", "Emberfall leads into Snooze Fields")
	var field: Node = main.current
	await _play_dialogue(0)
	_check(gs.objective == "Find Sir Napsalot in Snooze Fields.", "objective on arrival: " + gs.objective)
	_check(field.amoras_body.awakened and field.momoras_body.visual.weapon != null, "awakened and armed")
	_check(field.prompt_for("sun") == "", "flowers wait for Napsalot")
	_check(field.prompt_for("garden") == "", "no planting before Marrow asks")

	await _talk(field, "napsalot", "SNZ_NAPSALOT")
	await _talk(field, "marrow", "SNZ_MARROW")
	_check(gs.flags.get("marrow_met") == true and field.prompt_for("garden") != "", "Marrow met, garden open")
	await _talk(field, "silent", "SNZ_SILENT")
	_check(gs.flags.get("silent_sunflower_done") == true and field.momoras_body.charged, "Thundervein")
	await _talk(field, "garden", "SNZ_GARDEN")
	_check(gs.flags.get("marrow_garden_done") == true and gs.flags.get("dreamflower") == true, "garden gives the Dreamflower")

	await _talk(field, "sun", "SNZ_FLOWER_SUN")
	field.interact("bell")  # wrong order, as Amoras
	_check(field.lit.is_empty() and not dm.is_active(), "wrong flower resets the puzzle")
	for id in ["sun", "teacup", "bell"]:
		await _talk(field, id, "SNZ_FLOWER_" + id.to_upper())
	_check(field.lit.size() == 3, "Sun, Teacup, Bell")

	field.interact("napsalot")
	await _play_dialogue(0)  # the choice: gently
	await _until(func(): return dm.scene_id == "SNZ_WAKE_GENTLE", 120)
	_check(gs.flags.get("napsalot_gentle") == true and not gs.flags.has("napsalot_grumpy"), "gentle wake")
	await _play_dialogue(0)
	await _until(func(): return dm.scene_id == "SNZ_MASTERY", 120)
	await _play_dialogue(0)
	await _until(func(): return field.fight != null, 120)
	_check(gs.flags.get("ember_of_warmth") == true and field.fight.enemies.size() == 2, "Ember, then the dummies")
	var a: Brother = field.amoras_body
	var m: Brother = field.momoras_body
	field.fight.enemies[0].take_hit(a, {"dmg": 30.0, "awakened": true})
	await _frames(10)
	_check(field.fight != null, "one special isn't enough")
	field.fight.enemies[1].take_hit(m, {"dmg": 35.0, "awakened": true})
	await _until(func(): return dm.scene_id == "SNZ_MASTERY_DONE", 300)
	_check(gs.flags.get("surge_mastered") == true, "both specials learned")
	await _play_dialogue(0)
	_check(gs.objective.begins_with("Face the Drowseman"), "objective after mastery: " + gs.objective)
	await _frames(10)

	# --- the Drowseman ---
	a.global_position = Vector3(0, 0, -21)
	m.global_position = Vector3(1.5, 0, -20)
	await _until(func(): return dm.scene_id == "SNZ_BOSS", 300)
	await _play_dialogue(0)
	await _until(func(): return field.fight != null, 600)
	var boss_run: Node = field.boss_fight
	var boss: Enemy = boss_run.boss
	_check(field.fight != null and field.prompt_for("garden") == "", "boss fight on")
	boss.attack = {}
	field.fight.hold_attacks = true
	var hp := boss.hp
	boss.take_hit(a, {"dmg": 20.0, "break_guard": true})
	_check(is_equal_approx(boss.hp, hp - 5.0), "guarded: a quarter gets through (%s)" % (hp - boss.hp))
	boss.take_hit(a, {"dmg": 30.0, "awakened": true, "break_guard": true})
	_check(boss.broken > 0.0 and is_equal_approx(boss.hp, hp - 35.0), "Hearth Surge breaks the guard")
	boss.broken = 0.0
	boss.go(Enemy.S.APPROACH)
	boss.take_hit(m, {"dmg": 10.0, "awakened": true})
	_check(boss.state == Enemy.S.OPEN, "Thunderclap stuns him")

	# the Dreamflower, then roots on Momoras
	a.hp = 30.0
	a.do_action("heal")
	_check(a.hp == a.max_hp and gs.flags.get("dreamflower") == false, "Dreamflower heals once")
	a.hp = 30.0
	a.do_action("heal")
	_check(a.hp == 30.0, "and only once")
	a.hp = a.max_hp
	if not m.controlled:
		a.give_control_to(m)
	boss_run.root_wait = 0.0
	await _until(func(): return m.state == Brother.S.LATCHED, 300)
	_check(m.state == Brother.S.LATCHED and a.controlled, "roots hold Momoras, control passes to Amoras")
	boss_run.root_wait = 999.0
	a.drowsy = 0.0
	await _free_momoras(a, m)
	_check(m.state != Brother.S.LATCHED, "Amoras's clinch cuts him free")

	# half health: Marrow
	boss.hp = boss.max_hp * 0.5 - 1.0
	await _until(func(): return dm.scene_id == "SNZ_MARROW_FALL", 300)
	_check(dm.scene_id == "SNZ_MARROW_FALL" and field.fight.suspended, "Marrow's cutscene at half health")
	await _play_dialogue(0)
	_check(gs.flags.get("marrow_dead") == true, "marrow_dead set")
	await _until(func(): return not field.fight.suspended, 300)
	await _frames(30)
	_check(not dm.is_active(), "it only plays once")
	await _defeat([boss], a)
	await _until(func(): return dm.scene_id == "SNZ_AFTER", 900)
	await _play_dialogue(0)
	_check(gs.flags.get("drowseman_defeated") == true, "drowseman_defeated set")
	_check(field.drain_mats[0].get_shader_parameter("drain_amount") < 0.05, "colour came back to the field")
	await _until(func(): return dm.scene_id == "SNZ_AFTER_GENTLE", 120)
	await _play_dialogue(0)
	await _until(func(): return dm.scene_id == "SNZ_PORCELAIN", 120)
	await _play_dialogue(0)
	_check(gs.objective == "Go to Porcelain.", "objective: " + gs.objective)
	await _road(main, "visit")
	await _until(func(): return dm.scene_id == "PRC_ARRIVE", 900)
	_check(dm.scene_id == "PRC_ARRIVE" and not main.ended, "Snooze Fields leads into Porcelain")
	_check(gs.flags.get("napsalot_joined") == true, "Napsalot joined")
	await _porcelain_pop(main)
	await _bell(main, 0)
	await _spire(main, 0, false)


## Act 3 with the plate popped and the truth told, to the end card.
func _porcelain_pop(main: Node) -> void:
	var town: Node = main.current
	await _play_dialogue(0)
	var a: Brother = town.amoras_body
	var m: Brother = town.momoras_body
	_check(gs.objective == "Find Juniper in Porcelain.", "objective on arrival: " + gs.objective)
	_check(a.awakened and m.visual.weapon != null, "awakened and armed in Porcelain")
	_check(town.prompt_for("plate") == "" and town.prompt_for("ember") == "", "nothing before Juniper")
	await _walk_north(town, Vector3(0, 0, -16.5), -25.0)
	_check(town.player.global_position.z > -21.0, "the plate is in the way (z %.1f)" % town.player.global_position.z)

	await _talk(town, "juniper", "PRC_JUNIPER")
	_check(gs.objective == "Find a way to the Ember of Memory.", "objective: " + gs.objective)
	town.interact("chip")
	await _until(func(): return dm.scene_id == "PRC_CHIP", 200)
	await _play_dialogue(0)
	_check(gs.flags.get("chip_joined") == true, "Chip joined")

	town.player.global_position = Vector3(0.2, 0, -19.6)  # right up against it, as a player would be
	town.interact("plate")
	_check(dm.scene_id == "PRC_ROOF", "the plate is his roof")
	await _play_dialogue(0)  # pop it
	_check(gs.flags.get("juniper_plate_broken") == true and not gs.flags.has("juniper_bridge"), "juniper_plate_broken")
	await _until(func(): return town.fight != null, 200)
	_check(town.fight != null and town.fight.enemies.size() == 3, "three Chipped out of the shards")
	town.fight.hold_attacks = true
	await _frames(30)
	_check_in_ring(town, Vector3(2.0, 0, -13.5))
	if not m.controlled:
		a.give_control_to(m)
	m.global_position = town.fight.enemies[0].global_position + Vector3(0, 0, 3.0)
	m.go(Brother.S.FREE)
	town.fight.enemies[0].leap_at(m)
	await _until(func(): return m.state == Brother.S.LATCHED, 120)
	_check(m.state == Brother.S.LATCHED and a.controlled, "a Chipped latches on; control passes to Amoras")
	await _free_momoras(a, m)
	_check(m.state != Brother.S.LATCHED, "Amoras pulls it off")
	await _defeat(town.fight.enemies, a)
	await _until(func(): return town.fight == null and not town.busy, 400)
	_check(gs.objective == "Reach the Ember of Memory.", "objective: " + gs.objective)
	await _walk_north(town, Vector3(0, 0, -16.5), -25.0)
	_check(town.player.global_position.z < -24.5, "the way is open (z %.1f)" % town.player.global_position.z)

	await _ember_and_witch(town, 0)
	_check(gs.flags.get("juniper_told_truth") == true and not gs.flags.has("juniper_protected"), "told the truth")
	await _queen_to_witch(town)
	await _queen_finish(town)
	await _until(func(): return dm.scene_id == "PRC_WITCH_LAST", 900)
	await _play_dialogue(0)
	await _until(func(): return dm.scene_id == "PRC_JOIN", 400)
	await _play_dialogue(0)
	_check(gs.objective == "Go to The Bell.", "objective: " + gs.objective)
	_check(gs.flags.get("porcelain_queen_defeated") == true and gs.flags.get("juniper_joined") == true and gs.road_points == 1,
		"Act 3 flags and road point")
	await _road(main, "travel")
	await _until(func(): return dm.scene_id == "BEL_ARRIVE", 1500)
	_check(dm.scene_id == "BEL_ARRIVE" and not main.ended, "Porcelain leads into The Bell")
	_check(not is_instance_valid(town) or town.drain_mats[0].get_shader_parameter("drain_amount") < 0.5 and town.heal_mat.get_shader_parameter("grey_below") < 0.0,
		"part of the colour came back")
	act3_passes += 1


## The other way: the bridge, one saucer woken, the kind lie, a lost boss fight after the witch is gone, a retry.
func _porcelain_bridge() -> void:
	var main: Node = _porcelain_main()
	await _until(func(): return dm.scene_id == "PRC_ARRIVE", 900)
	var town: Node = main.current
	await _play_dialogue(0)
	var a: Brother = town.amoras_body
	var m: Brother = town.momoras_body
	await _walk_north(town, Vector3(9, 0, -14), -25.0)
	_check(town.player.global_position.z > -17.0, "no bridge to see yet (z %.1f)" % town.player.global_position.z)
	await _talk(town, "juniper", "PRC_JUNIPER")
	town.interact("plate")
	await _play_dialogue(1)  # wait, I see something
	_check(gs.flags.get("juniper_bridge") == true and not gs.flags.has("juniper_plate_broken"), "juniper_bridge")
	await _until(func(): return not town.busy, 200)
	_check(town.fight == null and town.bridge.visible and town.plate.visible, "bridge up, roof intact, no fight")
	town.player.look_home()
	town.player.global_position = Vector3(9, 0, -15)
	town.player.partner.global_position = Vector3(9, 0, -13.5)
	var top := 0.0
	Input.action_press("move_up")
	var end := Time.get_ticks_msec() + 9000
	while Time.get_ticks_msec() < end and not town.busy:
		await physics_frame
		top = maxf(top, town.player.global_position.y)
	Input.action_release("move_up")
	_check(town.busy and gs.flags.get("squeaked") == true, "across the bridge, the saucer squeaks (z %.1f)" % town.player.global_position.z)
	_check(top > 1.2, "walked over the top of the bridge (y %.2f)" % top)
	await _until(func(): return town.fight != null, 200)
	_check(town.fight != null and town.fight.enemies.size() == 1, "one Chipped wakes")
	await _frames(30)
	_check_in_ring(town, Vector3(6.0, 0, -31.0))
	a.hurt(999.0)
	m.hurt(999.0)
	await _until(func(): return dm.scene_id == "PRC_RETRY", 600)
	_check(dm.scene_id == "PRC_RETRY", "losing to a Chipped: try again")
	await _play_dialogue(0)
	await _until(func(): return town.fight != null, 200)
	_check(town.fight != null and town.fight.enemies.size() == 1 and not a.is_out() and not m.is_out(), "the Chipped is back")
	await _defeat(town.fight.enemies, a)
	await _until(func(): return town.fight == null and not town.busy, 400)

	await _ember_and_witch(town, 1)
	_check(gs.flags.get("juniper_protected") == true and not gs.flags.has("juniper_told_truth"), "protected him")
	await _queen_to_witch(town)
	a.hurt(999.0)
	m.hurt(999.0)
	await _until(func(): return dm.scene_id == "PRC_RETRY", 600)
	_check(dm.scene_id == "PRC_RETRY", "losing to the Queen: try again, no game over")
	await _play_dialogue(0)
	await _frames(10)
	_check(not a.is_out() and not m.is_out() and gs.flags.get("lantern_witch_dead") == true, "back up; the witch stays gone")
	var fell: Vector3 = town.witch.position
	await _frames(60)
	_check(town.witch.position.is_equal_approx(fell), "the fallen witch doesn't get up and follow")
	a.global_position = Vector3(0, 0, -40)
	m.global_position = Vector3(1.5, 0, -39.5)
	await _until(func(): return town.fight != null and not town.fight.suspended, 600)
	var boss: Enemy = town.queen_fight.boss
	town.fight.hold_attacks = true
	boss.take_hit(m, {"dmg": 999.0, "awakened": true})
	await _frames(10)
	boss.take_hit(a, {"dmg": 1.0, "awakened": true})
	boss.take_hit(a, {"dmg": 999.0})
	await _frames(10)
	_check(town.queen_fight.phase == 3 and not dm.is_active(), "phase 3 again without the cutscene")
	await _queen_finish(town)
	await _until(func(): return dm.scene_id == "PRC_WITCH_LAST", 900)
	_check(dm.scene_id == "PRC_WITCH_LAST", "she can still be beaten after a retry")
	act3_passes += 1
	main.free()
	await process_frame


func _ember_and_witch(town: Node, answer: int) -> void:
	town.interact("ember")
	await _until(func(): return dm.scene_id == "PRC_QUESTION", 400)
	_check(dm.scene_id == "PRC_QUESTION", "Juniper asks his question")
	await _play_dialogue(answer)
	_check(gs.flags.get("ember_memory_got") == true, "ember_memory_got")
	await _frames(10)
	await _talk(town, "witch", "PRC_WITCH")
	_check(gs.objective == "Face the Porcelain Queen.", "objective: " + gs.objective)


## Walk in on her, check phases 1 and 2, and play the Lantern-Witch's last stand.
func _queen_to_witch(town: Node) -> void:
	var a: Brother = town.amoras_body
	var m: Brother = town.momoras_body
	a.global_position = Vector3(0, 0, -40)
	m.global_position = Vector3(1.5, 0, -39.5)
	await _until(func(): return dm.scene_id == "PRC_BOSS", 300)
	await _play_dialogue(0)
	await _until(func(): return town.fight != null and not town.fight.suspended, 300)
	var run: Node = town.queen_fight
	var boss: Enemy = run.boss
	_check(town.fight != null and boss.kind == "Porcelain Queen", "boss fight on")
	town.fight.hold_attacks = true
	run.summon_wait = 0.0
	run.saucer_wait = 0.0
	await _frames(20)
	_check(run.minions.any(func(e): return not e.is_out()), "she summons Chipped")
	_check(not run.saucers.is_empty(), "saucers fly")
	run.summon_wait = 999.0
	run.saucer_wait = 999.0
	boss.take_hit(a, {"dmg": 999.0})
	_check(is_equal_approx(boss.hp, boss.max_hp * 0.66), "phase 1 can't be skipped (%s)" % boss.hp)
	await _until(func(): return boss.shield, 120)
	_check(boss.shield and run.shield_dome.visible, "phase 2: the Porcelain Shield")
	var hp := boss.hp
	boss.take_hit(m, {"dmg": 35.0, "awakened": true})
	boss.take_hit(a, {"dmg": 15.0, "break_guard": true})
	boss.open(2.0)
	_check(boss.hp == hp and boss.shield and boss.state != Enemy.S.OPEN, "only Hearth Surge gets through")
	boss.take_hit(a, {"dmg": 30.0, "awakened": true})
	_check(not boss.shield and boss.state == Enemy.S.OPEN and boss.hp < hp, "Hearth Surge shatters the shield")
	boss.take_hit(a, {"dmg": 999.0})
	await _until(func(): return dm.scene_id == "PRC_WITCH_SHIELD", 300)
	_check(dm.scene_id == "PRC_WITCH_SHIELD" and town.fight.suspended, "the shatter-wave: the witch steps in")
	await _play_dialogue(0)
	_check(gs.flags.get("lantern_witch_dead") == true, "lantern_witch_dead")
	await _until(func(): return not town.fight.suspended, 300)
	await _frames(10)


func _queen_finish(town: Node) -> void:
	var a: Brother = town.amoras_body
	var m: Brother = town.momoras_body
	var boss: Enemy = town.queen_fight.boss
	town.fight.hold_attacks = true
	town.queen_fight.saucer_wait = 999.0
	town.queen_fight.summon_wait = 999.0
	boss.go(Enemy.S.APPROACH)
	boss.stun_rest = 0.0
	boss.take_hit(a, {"dmg": 999.0})
	_check(not boss.is_out(), "she needs the combo to go down")
	if not m.controlled:
		a.give_control_to(m)
	boss.take_hit(m, {"dmg": 35.0, "awakened": true})
	_check(boss.state == Enemy.S.OPEN, "Thunderclap stuns her")
	boss.take_hit(a, {"dmg": 9.0})
	_check(not boss.is_out(), "the AI brother doesn't take the finish")
	m.give_control_to(a)
	boss.take_hit(a, {"dmg": 9.0})
	_check(boss.is_out(), "Amoras finishes her")


## Both brothers and every Chipped are inside the ring posts.
func _check_in_ring(town: Node, centre: Vector3) -> void:
	for f in [town.amoras_body, town.momoras_body] + town.fight.enemies:
		var off := Vector2((f.global_position.x - centre.x) / 8.0, (f.global_position.z - centre.z) / 6.5)
		_check(off.length() < 0.95, "%s inside the ring (%s)" % [f.name, f.global_position])


## Holds "up" from `from` until past `z` or for three seconds.
func _walk_north(town: Node, from: Vector3, z: float) -> void:
	town.player.look_home()  # "up" is where the camera looks, and a fight may have turned it
	town.player.global_position = from
	town.player.partner.global_position = from + Vector3(0, 0, 1.6)
	Input.action_press("move_up")
	var end := Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < end and town.player.global_position.z > z:
		await physics_frame
	Input.action_release("move_up")
	await _frames(5)


## The director, starting at Porcelain.
func _porcelain_main() -> Node:
	gs.reset()
	return _main_at("porcelain")


## The director, starting at one of the sets.
func _main_at(set_name: String) -> Node:
	gs.reset()
	var main: Node = load("res://main.tscn").instantiate()
	main.index = main.SCENES.find("res://scenes/%s.tscn" % set_name) - 1
	root.add_child(main)
	return main


## Act 4 to the end card. choice: 0 let him choose, 1 comfort, 2 push. lose: no Chip, a grumpy Napsalot and a lost fight.
func _bell(main: Node, choice: int, lose := false) -> void:
	var flag: String = ["grumble_chose", "grumble_comforted", "grumble_pushed"][choice]
	if lose:
		gs.flags["napsalot_grumpy"] = true
		gs.flags.erase("chip_joined")
	await _until(func(): return dm.scene_id == "BEL_ARRIVE", 900)
	var town: Node = main.current
	await _play_dialogue(0)
	await _until(func(): return not town.touring and not dm.is_active(), 200)
	var a: Brother = town.amoras_body
	var m: Brother = town.momoras_body
	_check(a.awakened and m.visual.weapon != null, "awakened and armed at The Bell")
	_check(gs.objective == "Talk to Auntie Antenna at the garrison.", "objective: " + gs.objective)
	_check(town.prompt_for("tower") == "", "no tower before Auntie")
	_check(town.allies.has("chip") == bool(gs.flags.get("chip_joined", false)), "Chip only if he joined")
	await _talk(town, "napsalot", "BEL_NAP_GRUMPY" if lose else "BEL_NAP_GENTLE")
	await _talk(town, "warning", "BEL_WARNING")
	_check(gs.flags.get("bell_rung") == true, "bell_rung")
	await _talk(town, "auntie", "BEL_AUNTIE")
	_check(gs.objective == "Sit with Momoras by the tower.", "objective: " + gs.objective)
	town.interact("tower")
	await _through(func(): return not town.busy, choice)
	_check(gs.flags.get(flag) == true and gs.flags.get("ember_of_courage") == true, flag + " and the Ember")
	town.player.global_position = Vector3(0, 0, -22)
	await _through(func(): return town.fight != null, 0)
	var run: Node = town.keeper_fight
	var boss: Enemy = run.boss
	_check(town.fight != null and boss.kind == "Hollow Keeper", "the Hollow Keeper fight is on")
	town.fight.hold_attacks = true
	if lose:
		a.hurt(999.0)
		m.hurt(999.0)
		await _until(func(): return dm.scene_id == "BEL_RETRY", 900)
		_check(dm.scene_id == "BEL_RETRY", "losing: try again")
		await _play_dialogue(0)
		await _until(func(): return not town.busy, 200)
		town.player.global_position = Vector3(0, 0, -22)
		await _until(func(): return town.fight != null, 600)
		boss = run.boss
		_check(town.fight != null and not a.is_out() and not m.is_out() and boss.hp == boss.max_hp, "the Keeper waits again")
		town.fight.hold_attacks = true
	for want in [2, 3]:
		boss.take_hit(a, {"dmg": 999.0})
		_check(not boss.is_out(), "a phase can't be skipped")
		await _frames(20)
		var live: Array = run.mirrors.filter(func(e): return e.is_target())
		_check(live.size() == want, "%d reflections (%d)" % [want, live.size()])
		boss.go(Enemy.S.APPROACH)
		boss.target = town.player
		boss._start_windup(Enemy.KINDS["Hollow Keeper"]["attacks"][0])
		await _frames(3)
		live = live.filter(func(e): return e.state in [Enemy.S.IDLE, Enemy.S.APPROACH])  # not one being hit
		_check(boss.icon.text == "!" and live.all(func(e): return e.icon.visible and e.icon.text == "¡" \
			and not e.visual.get_node("hips/torso/head/Clapper").visible), "reflections give themselves away without sound")
		boss.go(Enemy.S.APPROACH)
		var one: Enemy = run.mirrors.filter(func(e): return e.is_target())[0]
		var how := one.take_hit(a, {"dmg": 30.0, "awakened": true})
		await _frames(3)
		_check(one.is_out() and not one.body.visible, "a reflection shatters (%s, state %d, seen %s, paused %s)" % [how, one.state, one.body.visible, town.fight.paused()])
	await _frames(10)
	boss.take_hit(a, {"dmg": 999.0})
	await _through(func(): return gs.flags.get("hollow_keeper_sealed", false), 0)
	_check(gs.flags.get("auntie_dead") == true, "Auntie stayed behind the door")
	_check(town.allies.values().all(func(n): return n.position.z < town.DOOR.z), "the others got out first")
	var objectives: Array[String] = []
	var note := func(t): objectives.append(t)
	gs.objective_changed.connect(note)
	var bell_id: int = town.get_instance_id()  # the set is freed when the Spire loads
	await _through(func(): return main.current != null and main.current.get_instance_id() != bell_id, 0)
	gs.objective_changed.disconnect(note)
	_check(objectives.has("Go on to Gone.") or gs.objective == "Go on to Gone." or skip_mode, "objective: %s" % [objectives])
	await _road(main, "travel")
	_check(main.current.has_signal("act_done") and main.current.has_method("pour_open"), "Act 4 leads to the Spire")


## Every road into Pour, and every way to be locked out of it.
func _check_pour() -> void:
	var spire: GDScript = load("res://scenes/spire.gd")
	for tallow in ["tallow_talked", "tallow_respect"]:
		gs.reset()
		gs.flags.merge({"napsalot_gentle": true, "juniper_told_truth": true, "grumble_chose": true, tallow: true})
		_check(spire.pour_open(), "Pour open with " + tallow)
		for missing in ["napsalot_gentle", "juniper_told_truth", "grumble_chose", tallow]:
			gs.flags.erase(missing)
			_check(not spire.pour_open(), "Pour locked without " + missing)
			gs.flags[missing] = true
	gs.flags.erase("tallow_respect")
	gs.flags["tallow_pity"] = true
	_check(not spire.pour_open(), "losing to Tallow does not count")
	gs.reset()


## Act 6 to the last card. pick: 0 wake, 1 keep, 2 pour. lose: the flower goes out once, then both brothers fall once.
func _spire(main: Node, pick: int, lose: bool) -> void:
	var town: Node = main.current
	var open: bool = town.pour_open()
	var seen: Array[String] = []
	var note := func(id): seen.append(id)
	dm.started.connect(note)
	Engine.time_scale = 4.0  # the climb and the battle have nothing to play
	await _through(func(): return town.fight != null, 0)
	Engine.time_scale = 1.0
	_check(seen.has("ACT6_TITLE") and seen.has("ACT6_LANDING3") and seen.has("ACT6_FIRE") and seen.has("ACT6_COLLECTOR"),
		"climb, fire, battle and the Collector: %s" % [seen])
	var f: Dictionary = gs.flags
	_check(seen.has("ACT6_NAP_GRUMPY") == f.get("napsalot_grumpy", false) and seen.has("ACT6_NAP_GENTLE") == f.get("napsalot_gentle", false), "Napsalot's end matches")
	_check(seen.has("ACT6_JUNIPER_STAYS") == f.get("juniper_told_truth", false) and seen.has("ACT6_JUNIPER_FADE") == f.get("juniper_protected", false), "Juniper's end matches")
	var run: Node = town.collector_fight
	var a: Brother = town.amoras_body
	var m: Brother = town.momoras_body
	var boss: Enemy = run.boss
	_check(boss.kind == "The Collector" and boss.visible and a.visible, "the Collector fight is on")
	town.fight.hold_attacks = true
	if lose:
		for way in ["flower", "brothers"]:
			if way == "flower":
				boss.take_hit(a, {"dmg": 999.0})
				await _frames(20)
				_check(run.phase == 2 and run.flower.visible, "phase 2 brings the flower")
				a.global_position = town.ROOM + Vector3(9, 0, 2)  # nobody in the way
				m.global_position = town.ROOM + Vector3(-9, 0, 2)
				for i in 3:
					run._fire(town.ROOM + Vector3(0, 0, -5), run.flower.global_position)
				_check(run.flower_hp == 0, "three beams put the flower out")
			else:
				a.hurt(999.0)
				m.hurt(999.0)
			await _until(func(): return dm.scene_id == "ACT6_RETRY", 900)
			_check(dm.scene_id == "ACT6_RETRY", "losing (%s): try again" % way)
			await _play_dialogue(0)
			await _until(func(): return town.fight != null, 600)
			boss = run.boss
			_check(town.fight != null and not a.is_out() and not m.is_out() and boss.hp == boss.max_hp and run.phase == 1, "he waits again")
			town.fight.hold_attacks = true
		_check(seen.count("ACT6_COLLECTOR") == 1, "no monologue twice")
	boss.take_hit(a, {"dmg": 999.0})
	_check(not boss.is_out(), "a phase can't be skipped")
	await _frames(20)
	var at: Vector3 = town.ROOM + Vector3(0, 0, 1)
	m.global_position = town.ROOM + Vector3(9, 0, 2)
	a.global_position = at + Vector3(0, 0, -2)  # between him and the flower
	var hp := a.hp
	var petals: int = run.flower_hp
	_check(petals == 3 + mini(gs.retries, 2), "the flower takes 3 hits, more after a loss (%d)" % petals)
	run._fire(town.ROOM + Vector3(0, 0, -5), at)
	_check(run.flower_hp == petals and a.hp < hp, "a brother takes the beam for the flower")
	await _until(func(): return run.phase == 2, 60)
	boss.take_hit(a, {"dmg": 999.0})
	await _through(func(): return run.phase == 3, 0)
	await _play_dialogue(0)
	_check(seen.has("ACT6_TIRED") and not boss.visual.get_node("hips/torso/Coat").visible, "the coat comes off")
	boss.take_hit(a, {"dmg": 999.0})
	var until := Time.get_ticks_msec() + 40000
	while Time.get_ticks_msec() < until and dm.current.get("choices", []).is_empty():  # _through would answer it
		await process_frame
		if dm.is_active() and dm.current.get("choices", []).is_empty():
			_next()
	var id: String = dm.scene_id
	_check(id == ("ACT6_CHOICE_OPEN" if open else "ACT6_CHOICE_LOCKED"), "choice: " + id)
	await _until(func(): return not dm._typing(), 300)
	_check(dm.choice_box.get_child(2).disabled == (not open), "Pour greyed out only when locked")
	if not open:
		dm.choose(2)
		_check(dm.is_active() and not gs.flags.has("ending_pour"), "a locked Pour can't be picked")
	dm.choose(pick if open or pick < 2 else 0)
	Engine.time_scale = 4.0
	await _through(func(): return main.ended, 0)
	Engine.time_scale = 1.0
	dm.started.disconnect(note)
	var ending: String = ["WAKE", "KEEP", "POUR"][pick]
	_check(gs.flags.get("ending_" + ending.to_lower()) == true, "ending_" + ending.to_lower())
	var cards: Array = load("res://scenes/ending.gd").cards(ending)
	_check(seen.has("EPI_%s_ROOM" % ending) and cards.all(func(c): return dm.data.has(c) and seen.has(c)), "%s epilogue: %s" % [ending, cards])
	_check(main.ended and main.end_card.visible, "the end card")


## Plays whatever dialogue turns up (picking `pick`) until `done` is true.
func _through(done: Callable, pick: int) -> void:
	var end := Time.get_ticks_msec() + 40000
	while Time.get_ticks_msec() < end and not done.call():
		if dm.is_active():
			await _play_dialogue(pick)
		await process_frame


func _porcelain_both() -> void:
	var main: Node = _porcelain_main()
	await _until(func(): return dm.scene_id == "PRC_ARRIVE", 900)
	await _porcelain_pop(main)
	main.free()
	await process_frame
	await _porcelain_bridge()


## Starts a conversation the way the player would (interact) and plays it to the end.
func _talk(town: Node, who: String, expect: String) -> void:
	town.interact(who)
	_check(dm.scene_id == expect, "%s starts %s (got '%s')" % [who, expect, dm.scene_id])
	for frame in 3000:
		if not dm.is_active():
			break
		await process_frame
		if dm.current.get("choices", []).is_empty():
			_next()
		else:
			dm.choose(0)
	if skip_mode and town.fight == null:  # a skipped talk hands the game straight back
		await _frames(40)
		if not dm.is_active():
			_check(town.player.cam.is_current() and not town.amoras_body.frozen and not dm.in_cutscene and not dm.skipping,
				"gameplay camera and control back after %s" % expect)


func _click(c: Control) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = c.get_global_rect().get_center()
	e.pressed = true
	root.push_input(e, true)
	var up := e.duplicate()
	up.pressed = false
	root.push_input(up, true)
	await process_frame


## Buses exist, every spoken line names a clip, and a missing clip is just silence.
func _check_audio() -> void:
	var audio := root.get_node("AudioManager")
	for bus in ["Music", "SFX", "Voice"]:
		_check(AudioServer.get_bus_index(bus) >= 0, "audio bus " + bus)
	for id in dm.data:
		for node in dm.data[id].get("nodes", {}).values():
			if node.get("speaker", "") != "" and node.get("text", "") != "":
				_check(node.has("voice_clip"), "voice_clip on a line in " + id)
	_check(audio.play_voice("res://audio/voices/nope.mp3") == 0.0, "a missing clip is silent")
	audio.play_music("no_such_track")
	audio.stop_music(0.1)
	for id in dm.data:  # a line without a recording is never silent
		for node in dm.data[id].get("nodes", {}).values():
			if node.get("speaker", "") != "":
				_check(audio.speech_of(node["speaker"])[0] > 0, "a voice for " + node["speaker"])
	audio.babble_line("Amoras", "Where are we?", 1.0)
	_check(audio.saying != "", "a missing clip becomes speech sounds")
	_check(audio._syllable(audio.speech_of("Pip"), 750.0).data != audio._syllable(audio.speech_of("Marrow"), 750.0).data, "speakers differ")
	audio.stop_voice()
	_check(audio.saying == "", "advancing stops them")
	for key in audio.AREAS:
		for part in ["bed", "sting", "detail"]:
			if audio.AREAS[key].has(part):
				var sound: String = audio.AREAS[key][part]
				_check(audio.SOUNDS.has(sound) or audio.FILES.has(sound), "%s has its %s" % [key, part])
		_check(ResourceLoader.exists("res://audio/music/%s.wav" % audio.AREAS[key]["music"]), "music for " + key)


func _check(ok: bool, what: String) -> void:
	last_check = what
	if OS.get_environment("SMOKE_VERBOSE") != "":
		print("  ", "ok   " if ok else "FAIL ", what)
	if not ok:
		failed = true
		printerr("FAIL: ", what)


## Plays the active dialogue to its end, picking choice `pick` whenever there is one.
func _play_dialogue(pick: int) -> void:
	for frame in 3000:
		if not dm.is_active():
			return
		await process_frame
		if dm.current.get("choices", []).is_empty():
			_next()
		else:
			dm.choose(pick)


func _next() -> void:
	if skip_mode:
		dm.skip()
	else:
		dm.advance()


func _key(code: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _seconds(s: float) -> void:
	await create_timer(s, true, false, true).timeout


## Skip on its own, with no scene around it: mid-line, first frame, at a choice, and the Tab hold.
func _check_skip() -> void:
	var ended: Array[String] = []
	var note := func(id): ended.append(id)
	dm.finished.connect(note)
	dm.start("CS-S07")
	dm.skip()  # the very first frame
	_check(not dm.is_active() and ended == ["CS-S07"] and not dm.skipping, "skip on the first frame ends the dialogue")
	_check(gs.flags.get("auntie_briefed") == true or gs.objective != "", "skipped nodes still set state")
	dm.start("CS-S10")
	await _frames(3)
	dm.skip()  # mid-typewriter, with a choice further on
	_check(dm.is_active() and dm.current.has("choices") and not dm._typing(), "skip stops at the choice")
	var at: Dictionary = dm.current
	await _frames(2)
	dm.skip()
	_key(KEY_BACKSPACE, true)
	_key(KEY_BACKSPACE, false)
	_key(KEY_TAB, true)
	await _seconds(0.7)
	_key(KEY_TAB, false)
	_check(dm.is_active() and is_same(dm.current, at) and not dm.skip_box.visible, "a choice can't be skipped")
	dm.choose(0)
	dm.skip()
	ended.clear()
	dm.start("CS-S06")
	await _frames(3)
	_key(KEY_TAB, true)
	await _seconds(0.25)
	_key(KEY_TAB, false)
	_check(dm.is_active(), "a short Tab doesn't skip")
	await _frames(3)
	_key(KEY_TAB, true)
	await _seconds(0.75)
	_check(not dm.is_active() and ended == ["CS-S06"], "holding Tab skips")
	dm.start("CS-S06")
	await _seconds(0.75)
	_check(dm.is_active(), "the same hold doesn't skip the next one too")
	_key(KEY_TAB, false)
	_key(KEY_BACKSPACE, true)
	_key(KEY_BACKSPACE, false)
	_check(not dm.is_active(), "Backspace skips")
	dm.finished.disconnect(note)
	gs.reset()


## Waits until cond is true, for at most `frames` at 60 fps (real time: headless frames run much faster).
func _until(cond: Callable, frames: int) -> void:
	var end := Time.get_ticks_msec() + frames * 1000 / 60
	while Time.get_ticks_msec() < end:
		if cond.call():
			return
		await process_frame


## Finish a fight fast: hit every enemy until it's out (dialogue is played through as it comes).
func _defeat(foes: Array, by: Node3D) -> void:
	for i in 400:
		if dm.is_active():
			await _play_dialogue(0)
		var left := foes.filter(func(e): return not e.is_out())
		if left.is_empty():
			return
		for e in left:
			if e.is_target():
				e.take_hit(by, {"dmg": 12.0, "knock": 0.0})
		await physics_frame


func _free_momoras(amoras: Node3D, momoras: Node3D) -> void:
	amoras.global_position = momoras.global_position + Vector3(1.0, 0, 0)
	for i in 60:
		if momoras.state != Brother.S.LATCHED:
			break
		if amoras.state == Brother.S.FREE:
			amoras.do_action("grab")
		await physics_frame
	await _until(func(): return dm.is_active(), 30)


## Each mechanic on its own, in a tiny arena with no AI on the brothers' side.
func _test_mechanics() -> void:
	gs.reset()
	var arena := Node3D.new()
	root.add_child(arena)
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	floor_shape.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(floor_shape)
	arena.add_child(floor_body)
	var a := _brother(arena, "Amoras", Vector3.ZERO)
	var m := _brother(arena, "Momoras", Vector3(6, 0, 0))
	a.partner = m
	m.partner = a
	var t := _enemy(arena, "Tallow", Vector3(0, 0, 1.5))
	var p := _enemy(arena, "Pallid", Vector3(6, 0, 3.5))
	var fight := Combat.new([a, m], [t, p])
	arena.add_child(fight)
	await physics_frame
	for e in [t, p]:
		e.cooldown = 9999.0  # they only do what the test tells them
	t.guard_chance = 0.0  # no random blocks in the test
	_check(a.max_hp == 120.0 and m.max_hp == 80.0, "health: Amoras 120, Momoras 80")

	a.body.rotation.y = 0.0  # facing +Z, at Tallow
	t.armor = 0.0  # her shield is checked in _test_upgrades
	a.do_action("light")
	await _frames(20)
	_check(is_equal_approx(t.hp, t.max_hp - 7.0), "Amoras jab hits Tallow for 7 (hp %s)" % t.hp)

	Input.action_press("fight_guard")
	a.do_action("guard")
	t.target = a
	t._start_windup(Enemy.KINDS["Tallow"]["attacks"][0])  # red
	await _frames(70)
	_check(a.hp == 120.0 and a.state == Brother.S.GUARD, "block stops Tallow's red swing")
	await _frames(50)
	t._start_windup(Enemy.KINDS["Tallow"]["attacks"][1])  # yellow, still blocking when she fakes
	await _frames(90)
	Input.action_release("fight_guard")
	_check(a.hp < 120.0, "blocking early into a yellow feint gets the guard broken (hp %s)" % a.hp)

	await _frames(60)
	var before := a.hp
	t._start_windup(Enemy.KINDS["Tallow"]["attacks"][0])
	await _frames(int((0.8 - 0.1) * 60))
	a.do_action("dodge")
	await _frames(30)
	_check(a.hp == before, "lean dodges a red swing")

	await _frames(60)
	m.global_position = t.global_position + Vector3(0, 0, -2.5)
	m.body.rotation.y = 0.0
	t.target = m
	t._start_windup(Enemy.KINDS["Tallow"]["attacks"][0])
	await _frames(int((0.8 - 0.12) * 60))
	m.do_action("guard")  # Momoras's guard key is a parry
	await _frames(12)
	_check(t.state == Enemy.S.OPEN and m.hp == 80.0, "Momoras's parry opens Tallow")
	t.cooldown = 9999.0  # being parried resets her cooldown; keep her out of the next checks

	# Blue: a hit during the windup interrupts it.
	t.global_position = Vector3(-30, 0, 0)  # out of the way: attacks turn to the nearest enemy
	a.global_position = p.global_position + Vector3(0, 0, -1.5)
	a.body.rotation.y = 0.0
	p.target = a
	p._start_windup(Enemy.KINDS["Pallid"]["attacks"][1])
	await _frames(5)
	a.do_action("light")
	await _frames(15)
	_check(p.state == Enemy.S.STAGGER, "a hit interrupts the blue leap")

	# Latch on Momoras: he loses control, only Amoras can throw it off.
	a.give_control_to(m)
	await _frames(40)
	m.global_position = p.global_position + Vector3(0, 0, 3)
	p.leap_at(m)
	await _frames(40)
	_check(m.state == Brother.S.LATCHED and a.controlled and not m.controlled, "latched Momoras hands control to Amoras")
	var freed := [false]
	a.freed_partner.connect(func(): freed[0] = true)
	await _free_momoras(a, m)
	_check(freed[0] and m.state != Brother.S.LATCHED and p.state in [Enemy.S.DOWN, Enemy.S.OUT],
		"Amoras throws the Pallid off Momoras")  # OUT if the AI brother already wore it down

	# Latch on Amoras: Momoras can't help (his grab key is a dash); Amoras mashes out.
	await _frames(90)
	if p.is_out():  # need a Pallid that's still up
		p = _enemy(arena, "Pallid", a.global_position + Vector3(0, 0, 5))
		fight.enemies.append(p)
		await physics_frame
	p.cooldown = 9999.0
	a.global_position = p.global_position + Vector3(0, 0, 3)
	m.global_position = a.global_position + Vector3(1, 0, 0)
	p.leap_at(a)
	await _frames(40)
	_check(a.state == Brother.S.LATCHED and a.controlled, "latched Amoras keeps control (must break out himself)")
	m.do_action("grab")
	await _frames(20)
	_check(a.state == Brother.S.LATCHED, "Momoras cannot free Amoras")
	for i in 9:
		a.do_action("light")
	_check(a.state != Brother.S.LATCHED, "Amoras mashes himself free")

	a.do_action("swap")
	_check(m.controlled and not a.controlled, "Swap gives control to Momoras")
	m.do_action("swap")
	_check(a.controlled and not m.controlled, "and back")
	arena.free()


## Shields, mending, sparks, the shop, the swap's safe moment, zoom and changed buttons.
func _test_upgrades() -> void:
	gs.reset()
	var arena := Node3D.new()
	root.add_child(arena)
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	floor_shape.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(floor_shape)
	arena.add_child(floor_body)
	var a := _brother(arena, "Amoras", Vector3.ZERO)
	var m := _brother(arena, "Momoras", Vector3(3, 0, 0))
	a.partner = m
	m.partner = a
	m.controlled = false
	var audio := root.get_node("AudioManager")
	audio.area = "porcelain"
	audio.area_music(0.1)
	var p := _enemy(arena, "Pallid", Vector3(0, 0, 9))
	var q := _enemy(arena, "Hollow Keeper", Vector3(6, 0, 12))
	var fight := Combat.new([a, m], [p, q])
	arena.add_child(fight)
	await physics_frame
	for e in [p, q]:
		e.cooldown = 9999.0
	m.ai_cooldown = 9999.0
	_check(audio.music_name == "fight_theme", "a fight has its own music: " + audio.music_name)
	_check(fight.boss == q and fight.boss_bar.size() == 4, "a boss gets the big bar")

	a.hurt(20.0)
	_check(is_equal_approx(a.hp, 110.0) and is_equal_approx(a.shield, 30.0), "the shield takes half (hp %s, shield %s)" % [a.hp, a.shield])
	a.shield = 2.0
	a.hurt(20.0)
	_check(is_equal_approx(a.hp, 92.0) and a.shield == 0.0, "and no more than it has (hp %s)" % a.hp)
	p.take_hit(m, {"dmg": 10.0, "knock": 0.0})
	_check(is_equal_approx(p.hp, p.max_hp - 5.0) and is_equal_approx(p.armor, 3.0), "enemies' shields too")
	await _frames(60)
	_check(a.hp == 92.0 and not a.mending, "no mending right after a hit")
	a.calm = 10.0
	await _frames(30)
	_check(a.mending and a.hp > 92.0 and a.shield > 0.0, "left in peace he mends")
	var mended := a.hp
	a.drain(1.0)
	await _frames(5)
	_check(a.hp < mended and not a.mending, "a hit stops it")

	_check(gs.coins == 0 and not gs.buy("mend"), "nothing is free")
	p.take_hit(m, {"dmg": 99.0})
	_check(p.is_out() and gs.coins == 5, "a beaten Pallid pays 5 (%d)" % gs.coins)
	p.pay_out()
	_check(gs.coins == 5, "once")
	gs.coins = 42
	_check(gs.buy("health") and gs.coins == 12 and a.max_hp == 130.0 and m.max_hp == 90.0, "bigger hearts, for both")
	_check(not gs.buy("health") and gs.coins == 12, "the next one costs more")
	_check(gs.buy("tea") and gs.tea == 1 and gs.coins == 0, "tea")
	a.hp = 10.0
	a.do_action("heal")
	_check(is_equal_approx(a.hp, 75.0) and gs.tea == 0, "tea gives half the health back (%s)" % a.hp)

	a.do_action("swap")
	_check(m.controlled and m.safe_for > 0.0 and m.take_hit(q, {"dmg": 10.0}) == "dodged", "nothing hits you in the middle of a swap")
	await _frames(50)
	_check(m.can_move() and m.take_hit(q, {"dmg": 10.0}) == "hit", "it wears off and leaves you in control")
	m.do_action("swap")
	_check(a.controlled and a.safe_for <= 0.0, "swapping again at once protects nobody")
	a.do_action("swap")

	var far: float = m.arm.spring_length
	for i in 40:
		Pad.zoom_by(0.12)
	await _frames(60)
	_check(Pad.zoom == 1.7 and m.arm.spring_length > far + 2.0, "zooming out has an end")
	Pad.zoom = 1.0
	fight.finish(true)
	await process_frame
	_check(gs.coins == 50, "a boss that never falls still pays (%d)" % gs.coins)
	_check(audio.music_name == "porcelain_theme", "the area's music comes back: " + audio.music_name)
	var kept: Dictionary = JSON.parse_string(JSON.stringify(gs.snapshot(6)))
	gs.reset()
	_check(gs.coins == 0 and gs.upgrades["health"] == 0, "a new game starts with nothing")
	gs.restore(kept)
	_check(gs.coins == 50 and gs.upgrades["health"] == 1, "sparks and upgrades survive the save file")
	arena.free()

	Pad.using = false
	Pad.rebind("keys", "surge", "key:%d" % KEY_L)
	var press := InputEventKey.new()
	press.physical_keycode = KEY_L
	press.pressed = true
	_check(press.is_action_pressed("fight_surge") and not press.is_action_pressed("fight_special"), "a changed key does the new move")
	_check(Pad.text("[U]  Special, [L]") == "[L]  Special, [U]", "prompts follow, and the two traded places: " + Pad.text("[U]  Special, [L]"))
	Pad.load_binds({"keys": {"light": "key:%d" % KEY_K, "nonsense": 4}})
	_check(Pad.binds["keys"].is_empty(), "a damaged file can't put two moves on one key")
	Pad.load_binds({})
	Pad.invert_y = true
	_check(Pad.turned(Vector2(1, 1)).y < 0.0, "inverted camera")
	Pad.invert_y = false
	gs.reset()


## Restart area, and changing a button through the real Controls page.
func _test_restart() -> void:
	var main := _main_at("porcelain")
	gs.flags["from_before"] = true
	await _until(func(): return main.current != null, 60)
	_check(main.current.touring and main.current.amoras_body.frozen and not main.current.coin_box.visible, "nobody walks off while the screen fades in")
	gs.coins = 20
	await _until(func(): return not gs.entry.is_empty() and main.index == 6 and dm.is_active(), 900)
	_check(main.current.interactables.has("stall"), "a kettle to rest at")
	_check(main.current.amoras_body.global_position.distance_to(main.current.START) < 1.0, "the walk in ends at the start")
	gs.entry["flags"]["from_before"] = true
	gs.entry["coins"] = 20
	gs.flags["squeaked"] = true
	gs.coins = 3
	main.menu._pause_page()
	main.menu._restart_page()
	_check(paused and not gs.flags.is_empty(), "it asks first")
	main.menu.close()
	main.restart_area()
	main.free()
	await process_frame
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _until(func(): return main.index == 6 and dm.is_active(), 900)
	_check(gs.flags.get("from_before") == true and not gs.flags.has("squeaked") and gs.coins == 20, "restart: this area undone, the rest kept")
	_check(main.index == 6 and gs.pending.is_empty() and not main.menu.is_open(), "straight back in, no title")
	dm.stop()

	main.menu._controls()
	main.menu._controls("pad", "dodge")
	await _frames(3)
	await _pad_tap(0, JOY_BUTTON_A)
	_check(main.menu.capturing.size() == 3, "A on a binding waits for the new button")
	await _pad_tap(0, JOY_BUTTON_X)
	_check(main.menu.capturing.is_empty() and Pad.bound("pad", "dodge") == ["joy:2"] and Pad.bound("pad", "light") == ["joy:1"], "dodge is on X now, light on B")
	Pad.load_binds({})
	main.menu._settings()
	main.menu.shop()
	var mid_move: CharacterRig = main.current.amoras_body.visual
	mid_move.pose("guard")
	main.current.redress()
	await _frames(3)
	_check(main.current.amoras_body.visual == mid_move, "no change of clothes in the middle of a move")
	mid_move.relax()
	await _until(func(): return main.current.amoras_body.visual != mid_move, 60)
	_check(main.current.amoras_body.visual != mid_move and main.current.amoras_body.visual.posed == "", "changed once he is idle again")
	for id in CharacterLooks.OUTFITS:
		CharacterLooks.outfit = id
		var old_sword: Node3D = main.current.amoras_body.visual.weapon
		main.current.redress()
		var rig: CharacterRig = main.current.amoras_body.visual
		_check(rig.is_inside_tree() and rig == main.current.rig_of(main.current.brothers["Amoras"]) and rig.weapon != old_sword and rig.weapon != null, "wears " + id)
	main.menu._outfits()
	main.menu._save_settings()
	CharacterLooks.outfit = "adventurers"
	main.menu._ready()
	_check(CharacterLooks.outfit == "legends", "the outfit is remembered")
	CharacterLooks.outfit = "adventurers"
	main.menu.close()
	main.free()
	dm.stop()
	await process_frame
	DirAccess.remove_absolute(Pad.settings_path)
	gs.reset()


## The title menu: chapters, the save file and Continue. Uses its own save file, never the player's.
func _test_title() -> void:
	gs.save_path = "user://smoke_save_%d.json" % OS.get_process_id()  # runs in parallel share user://
	gs.forget()
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(5)
	_check(main.menu.is_open() and main.menu.on_title and not paused, "the game opens on the title menu")
	_check(gs.saved().is_empty(), "no save yet, so no Continue")
	await _pad_tap(0, JOY_BUTTON_DPAD_DOWN)
	await _frames(3)
	await _pad_tap(0, JOY_BUTTON_A)
	await _frames(3)
	_check(main.menu.page.find_children("*", "Button", true, false).size() == main.CHAPTERS.size() + 1, "D-pad and A open Chapters, with a button for each")
	main.menu.picked.emit({"index": 6})  # Porcelain
	await _until(func(): return main.index == 6, 400)
	_check(gs.flags.get("awakened") == true and gs.flags.get("ember_of_warmth") == true and not gs.flags.has("auntie_dead"),
		"a chapter starts with what came before it, and nothing later")
	var save: Dictionary = gs.saved()
	_check(save.get("index") == 6 and save["flags"].get("awakened") == true, "entering a set saves it")
	await _until(func(): return dm.is_active(), 400)
	var line: Dictionary = dm.current
	for i in 2:  # finish the typing, then the next line
		await _pad_tap(0, JOY_BUTTON_A)
	_check(not is_same(line, dm.current), "A moves the dialogue on")
	dm.stop()
	_check(not dm.is_active() and not dm.panel.visible, "quitting to the title drops the dialogue")
	main.free()
	await process_frame
	gs.reset()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(5)
	_check(main.menu.saved.get("index") == 6, "the title offers Continue")
	main.menu.picked.emit(main.menu.saved)
	await _until(func(): return main.index == 6, 400)
	_check(gs.flags.get("ember_of_warmth") == true, "Continue brings the flags back")
	main.free()
	dm.stop()
	await process_frame
	FileAccess.open(gs.save_path, FileAccess.WRITE).store_string("not json {")
	_check(gs.saved().is_empty(), "a broken save file is ignored")
	gs.forget()
	gs.reset()


## A pretend controller (0) for player 1 and another (1) for player 2, through the real input path.
func _test_pad() -> void:
	gs.reset()
	Pad.pretend = [0, 1]
	var arena := Node3D.new()
	root.add_child(arena)
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	floor_shape.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(floor_shape)
	arena.add_child(floor_body)
	var a := _brother(arena, "Amoras", Vector3.ZERO)
	var m := _brother(arena, "Momoras", Vector3(6, 0, 0))
	a.partner = m
	m.partner = a
	a.controlled = true
	m.controlled = false
	var t := _enemy(arena, "Tallow", Vector3(0, 0, 9))
	await physics_frame

	# Outside a fight: stick, camera, prompts.
	_stick(0, JOY_AXIS_LEFT_Y, -1.0)
	_check(a.move_dir().z < -0.9, "left stick up walks away from the camera")
	a.look(Vector2(PI / 2, 0))
	_check(absf(a.move_dir().x) > 0.9 and absf(a.move_dir().z) < 0.1, "walking follows the camera's direction")
	_stick(0, JOY_AXIS_LEFT_Y, 0.1)
	_check(a.move_dir() == Vector3.ZERO, "a drifting stick doesn't walk")
	_stick(0, JOY_AXIS_LEFT_Y, 0.0)
	a.look_home()
	_check(Pad.text("[E]  Talk") == "[A]  Talk", "prompts name the pad's button: " + Pad.text("[E]  Talk"))
	_key(KEY_F9, true)
	_key(KEY_F9, false)
	await process_frame
	_check(Pad.text("[E]  Talk") == "[E]  Talk", "and the key again after a key press")

	var fight := Combat.new([a, m], [t])
	arena.add_child(fight)
	await physics_frame
	t.cooldown = 9999.0
	m.ai_cooldown = 9999.0
	await _pad_tap(0, JOY_BUTTON_X)
	_check(a.state == Brother.S.ATTACK, "X attacks")
	await _pad_tap(0, JOY_BUTTON_B)
	_check(a.buffered == "dodge", "a press during a move is remembered")
	await _until(func(): return a.buffered == "", 60)
	await _until(func(): return a.state == Brother.S.FREE, 120)
	_stick(0, JOY_AXIS_TRIGGER_LEFT, 1.0)
	await _frames(6)
	_check(a.state == Brother.S.GUARD, "holding LT blocks")
	_stick(0, JOY_AXIS_TRIGGER_LEFT, 0.0)
	await _frames(6)
	_check(a.state == Brother.S.FREE, "letting go stops blocking")
	await _pad_tap(0, JOY_BUTTON_LEFT_SHOULDER)
	_check(m.controlled, "LB swaps brothers")
	await _pad_tap(0, JOY_BUTTON_LEFT_SHOULDER)
	_check(a.controlled, "and back")

	# Two players.
	_check(Pad.toggle_coop() and Pad.p2 == 1, "two players: the last controller is player 2")
	_check(m.is_human() and not m.controlled, "Momoras is player 2, the camera stays with player 1")
	await _until(func(): return m.state == Brother.S.FREE, 120)
	_stick(1, JOY_AXIS_LEFT_X, 1.0)
	_check(m.move_dir().x > 0.9 and a.move_dir() == Vector3.ZERO, "player 2's stick moves only Momoras")
	_stick(1, JOY_AXIS_LEFT_X, 0.0)
	await _pad_tap(1, JOY_BUTTON_X)
	_check(m.state == Brother.S.ATTACK and a.state == Brother.S.FREE, "player 2's X is Momoras's attack")
	await _pad_tap(0, JOY_BUTTON_LEFT_SHOULDER)
	_check(a.controlled, "no swapping with two players")
	m.hurt(999.0)
	_check(a.controlled and m.is_out(), "player 2 down: player 1 keeps Amoras")
	Pad.connection_changed(1, false)
	_check(not Pad.coop(), "pulling out player 2's controller goes back to one player")
	arena.free()
	Pad.pretend = []
	Pad.using = false


func _stick(device: int, axis: int, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = device
	e.axis = axis
	e.axis_value = value
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _pad_tap(device: int, button: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = device
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
	await physics_frame


func _brother(parent: Node, who: String, pos: Vector3) -> Brother:
	var b := Brother.new()
	b.who = who
	var look := Node3D.new()
	look.add_child(CharacterRig.make(who))
	b.body = look
	b.position = pos
	parent.add_child(b)
	return b


func _enemy(parent: Node, kind: String, pos: Vector3) -> Enemy:
	var e := Enemy.new()
	e.kind = kind
	var look := Node3D.new()
	look.add_child(CharacterRig.make(kind))
	e.body = look
	e.position = pos
	parent.add_child(e)
	return e


func _frames(n: int) -> void:
	for i in n:
		await physics_frame
	await process_frame  # on a slow frame all n ticks fit between two drawn ones
	await process_frame


## Losing both ways, in a fresh Emberfall: Tallow's pity, and the ambush respawn.
func _test_losing() -> void:
	gs.reset()
	gs.flags["auntie_briefed"] = true
	var town: Node = load("res://scenes/emberfall.tscn").instantiate()
	root.add_child(town)
	await process_frame
	town.interact("tallow")
	await _play_dialogue(0)  # Fight
	await process_frame
	_check(town.fight != null, "lose test: spar started")
	for b in [town.amoras_body, town.momoras_body]:
		b.hurt(999.0)
	await _until(func(): return dm.scene_id == "CS-S10_LOSE", 600)
	_check(dm.scene_id == "CS-S10_LOSE", "losing the spar plays CS-S10_LOSE (no game over)")
	await _play_dialogue(0)
	_check(gs.flags.get("tallow_pity") == true and not gs.flags.has("tallow_respect"), "tallow_pity set")
	_check(town.gate_open, "gate opens after losing too")

	gs.flags["pallid_seen"] = true
	gs.flags["latch_taught"] = true
	town.amoras_body.global_position = Vector3(0, 0, -31)  # whoever you control after losing walks out
	town.momoras_body.global_position = Vector3(1.5, 0, -31)
	await _until(func(): return town.fight != null, 300)
	_check(town.fight != null, "ambush starts (no intro on a retry)")
	for b in [town.amoras_body, town.momoras_body]:
		b.hurt(999.0)
	await _until(func(): return dm.scene_id == "CS-S11_RETRY", 600)
	_check(dm.scene_id == "CS-S11_RETRY", "both down in the ambush -> respawn line")
	_check(town.amoras_body.global_position.distance_to(town.RESPAWN) < 1.0 and town.amoras_body.hp == 120.0,
		"respawned by the bell tower at full health")
	_check(town.pallid.is_empty() and town.fader.color.a < 0.05, "Pallid reset, screen faded back in")
	await _play_dialogue(0)
	_check(not town.ambush_running and not gs.flags.has("ambush_done"), "ambush can be retried")
	town.free()


## A fresh Snooze Fields: Momoras pops the Bell early, the bucket wake, and losing to the Drowseman.
func _test_snooze_losing() -> void:
	gs.reset()
	var field: Node = load("res://scenes/snooze_fields.tscn").instantiate()
	root.add_child(field)
	await process_frame
	gs.flags["napsalot_met"] = true
	field.amoras_body.give_control_to(field.momoras_body)
	await _talk(field, "bell", "SNZ_FLOWER_BELL")
	_check(field.lit == ["bell"], "Momoras's static pops the Bell early")
	await _talk(field, "sun", "SNZ_FLOWER_SUN")
	await _talk(field, "teacup", "SNZ_FLOWER_TEACUP")
	field.interact("napsalot")
	await _play_dialogue(1)  # the bucket
	await _until(func(): return dm.scene_id == "SNZ_WAKE_GRUMPY", 180)
	_check(gs.flags.get("napsalot_grumpy") == true, "grumpy wake")
	await _play_dialogue(0)
	await _until(func(): return dm.scene_id == "SNZ_MASTERY", 180)
	_check(gs.flags.get("ember_of_warmth") == true, "Ember either way")
	await _play_dialogue(0)
	await _until(func(): return field.fight != null, 120)
	for e in field.fight.enemies:
		e.struck = {"Amoras": true, "Momoras": true}
	await _until(func(): return dm.scene_id == "SNZ_MASTERY_DONE", 300)
	await _play_dialogue(0)
	gs.flags["marrow_met"] = true
	for round in 2:  # lose, retry, lose again
		await _frames(20)
		field.amoras_body.global_position = Vector3(0, 0, -21)
		field.momoras_body.global_position = Vector3(1.5, 0, -21)
		await _until(func(): return dm.scene_id == "SNZ_BOSS" or field.fight != null, 600)
		if dm.scene_id == "SNZ_BOSS":
			await _play_dialogue(0)
		await _until(func(): return field.fight != null, 300)
		_check(field.fight != null, "boss fight starts (try %d)" % (round + 1))
		for b in [field.amoras_body, field.momoras_body]:
			b.hurt(999.0)
		await _until(func(): return dm.scene_id == "SNZ_RETRY", 600)
		_check(dm.scene_id == "SNZ_RETRY", "both down -> retry line, no game over")
		_check(field.boss_fight.boss == null and field.amoras_body.hp == 120.0, "boss reset, brothers back up")
		await _play_dialogue(0)
		await _frames(5)
		_check(field.prompt_for("silent") != "" and field.prompt_for("garden") != "", "side quests stay open after losing")
		_check(field.marrow.position.distance_to(field.MARROW_POS) < 1.0, "Marrow goes back to his garden")
	_check(not gs.flags.has("marrow_dead") and not gs.flags.has("drowseman_defeated"), "nothing lost by losing")
	field.free()
