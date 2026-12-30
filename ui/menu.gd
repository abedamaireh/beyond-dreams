extends CanvasLayer
## The title menu, the pause menu (Esc / Start), settings, the "Abilities & Themes" cards and the credits.
## The game is paused while any page is up, except behind the title.

signal closed
signal restart  # the player confirmed Restart area
signal travel(stop: Dictionary)  # from the map: where main.gd goes next
signal picked(choice: Dictionary)  # from the title: {index} or a saved game {index, flags, road_points}

const Icon := preload("res://ui/ability_icon.gd")
const WorldMap := preload("res://ui/world_map.gd")
const INTRO_SECONDS := 9.0
## Only moves the game really has: the keys are the ones in combat/brother.gd.
const BROTHERS := [
	{"who": "Amoras", "title": "The Explorer (Hearth / Adventure)", "back": Color("17423c"), "frame": Color("3fbf9a"),
		"accent": Color("ff7a2e"), "soft": Color("ffb347"), "moves": [
		["grab", "Clinch & Throw  [I]", "Grab and throw. Pulls a latched enemy off his brother."],
		["guard", "Warm Guard  [Shift]", "Hold to block damage."],
		["dash", "Ember Lean  [O]", "Quick dodge out of danger."],
		["burst", "Hearth Surge  [U]", "A burst of fire all around. Unlocked in the story."]]},
	{"who": "Momoras", "title": "The Strategist (Storm / Intelligence)", "back": Color("3d1736"), "frame": Color("b23a6a"),
		"accent": Color("7c5cff"), "soft": Color("e9a6d6"), "moves": [
		["sweep", "Static Sweep  [L]", "A wide spear sweep that hits the space around him."],
		["bolt", "Thunderclap  [U]", "A dash-thrust that stuns. Unlocked in the story."],
		["ghost", "Afterimage Dash  [I]", "Blink across the fight."],
		["parry", "Static Parry  [Shift]", "Tap on the hit to block it and open the enemy."]]},
]
const CREDITS := "BEYOND DREAMS\n\nConcept, story, direction and decisions: the Beyond Dreams team\nStory developed with DeepSeek\n" \
	+ "Code, scenes, effects and tests: written by Claude (Claude Code) under the team's direction\n" \
	+ "Store banner art: Gemini\nVoice pilot clip: ElevenLabs (elevenlabs.io)\nMusic and sound effects: synthesised in code\n" \
	+ "Fonts: Inter, Droid Serif\nMade with Godot 4.7\n\nAn original world and original characters."

const MOVES := [["Light attack", "light"], ["Heavy attack", "heavy"], ["Kick / spear sweep", "special"], ["Clinch & throw / dash", "grab"],
	["Block / parry", "guard"], ["Dodge", "dodge"], ["Special", "surge"], ["Dreamflower / tea", "heal"], ["Swap brother", "swap"]]

var page: Control
var on_title := false
var chapters: Array = []
var saved := {}
var capturing: Array = []  # [keys or pad, action, button]: the next press becomes that binding


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	var file := ConfigFile.new()
	if file.load(Pad.settings_path) == OK:
		for bus in ["Music", "SFX", "Voice"]:
			AudioManager.set_volume(bus, clampf(float(file.get_value("volume", bus, 1.0)), 0.0, 1.0))
		AudioManager.read_aloud = bool(file.get_value("volume", "read_aloud", true))
		Pad.rumble_on = bool(file.get_value("controller", "rumble", true))
		Pad.sensitivity = clampf(float(file.get_value("controller", "sensitivity", 1.0)), 0.3, 2.5)
		Pad.invert_y = bool(file.get_value("controller", "invert_y", false))
		var binds: Variant = file.get_value("controller", "binds", {})
		Pad.load_binds(binds if binds is Dictionary else {})
		var worn := str(file.get_value("look", "outfit", ""))
		if CharacterLooks.OUTFITS.has(worn):
			CharacterLooks.outfit = worn
	Lang.apply(str(file.get_value("language", "locale", "en")))


## Shows the title menu and waits for a game to be picked.
func title(chapter_list: Array, save: Dictionary) -> Dictionary:
	on_title = true
	chapters = chapter_list
	saved = save
	_title_page()
	var choice: Dictionary = await picked
	on_title = false
	close()
	return choice


func is_open() -> bool:
	return page != null


## Shown once when the brothers arrive; any key closes it, and it closes by itself.
func intro() -> void:
	_abilities(true)
	var mine := page.get_instance_id()  # an id: the page itself may be gone by then
	get_tree().create_timer(INTRO_SECONDS).timeout.connect(func():
		if page and page.get_instance_id() == mine:
			close())
	await closed


func close() -> void:
	if page == null:
		return
	page.queue_free()
	page = null
	get_tree().paused = false
	closed.emit()


## While a binding waits for its new button every press comes here first. Esc / Start keeps the old one.
func _capture(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		return
	get_viewport().set_input_as_handled()
	var no_pad: bool = capturing[0] == "pad" and (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed()
	if no_pad or (event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE) or Pad.pressed(event, JOY_BUTTON_START):
		var kept := capturing
		capturing = []
		_controls(kept[0], kept[1])
		return
	var code := Pad.code_of(event, capturing[0])
	if code != "":
		var to := capturing
		capturing = []
		Pad.rebind(to[0], to[1], code)
		_save_settings()
		Fx.sfx("confirm", -8.0)
		_controls(to[0], to[1])
	elif event.is_pressed() and Pad.is_pad(event) == (capturing[0] == "pad"):
		capturing[2].text = "Not that one"


func _input(event: InputEvent) -> void:
	if not capturing.is_empty():
		_capture(event)
		return
	var pressed: bool = (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) \
		and event.pressed and not event.is_echo()
	var back := page != null and Pad.pressed(event, JOY_BUTTON_B)
	var wants_map: bool = (event is InputEventKey and pressed and event.physical_keycode == KEY_M) or Pad.pressed(event, JOY_BUTTON_DPAD_DOWN)
	if wants_map and not on_title and ((page and page.has_meta("map") and event is InputEventKey) or (page == null and get_parent().idle())):
		if page:
			close()
		else:
			map_page()
		get_viewport().set_input_as_handled()
	elif page and page.has_meta("any_key") and pressed:
		if Time.get_ticks_msec() - int(page.get_meta("any_key")) > 500:
			close()
		get_viewport().set_input_as_handled()
	elif back or Pad.pressed(event, JOY_BUTTON_START) or (event is InputEventKey and pressed and event.physical_keycode == KEY_ESCAPE):
		if on_title:
			_title_page()
		elif page and back and not page.has_meta("root"):
			_pause_page()
		elif page:
			close()
		else:
			_pause_page()
		get_viewport().set_input_as_handled()


func _open(dim: Color) -> VBoxContainer:
	if page:
		page.queue_free()
	page = ColorRect.new()
	(page as ColorRect).color = dim
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(page)
	get_tree().paused = not on_title
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 14)
	page.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return column


func _button(column: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(300, 46)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UiStyle.style_button(b)
	b.pressed.connect(action)
	column.add_child(b)
	return b


func _pause_page() -> void:
	if on_title:
		_title_page()
		return
	var column := _open(Color(0.06, 0.04, 0.07, 0.82))
	column.add_theme_constant_override("separation", 6)
	page.set_meta("root", true)
	var scene: Node = get_parent().get("current")
	var roaming := scene is FreeRoamScene
	column.add_child(_label("Paused", 48, UiStyle.GOLD, true))
	_button(column, "Resume", close).grab_focus.call_deferred()
	if roaming:
		var kettle := _button(column, "The kettle (spend sparks)", shop.bind(true))
		if scene.fight:
			kettle.disabled = true
			kettle.text = "The kettle (not in a fight)"
		var map := _button(column, "Map", map_page)
		map.disabled = not get_parent().idle()
	if not GameState.entry.is_empty():
		_button(column, "Restart area", _restart_page)
	_button(column, "Controls", _controls)
	_coop_button(column)
	_button(column, "Settings", _settings)
	_button(column, "Outfits", _outfits)
	_button(column, "Abilities & Themes", _abilities.bind(false))
	_button(column, "Credits", _credits)
	_button(column, "Quit to title", func():
		close()
		DialogueManager.stop()
		GameState.reset()
		get_tree().reload_current_scene())
	for b in column.get_children():
		if b is Button:
			b.custom_minimum_size.y = 40


## The map. Between two acts it is also how you travel; in the middle of one it only shows where you are.
func map_page() -> void:
	var main := get_parent()
	var free: bool = not main.stop.is_empty()
	var column := _open(Color(0.06, 0.04, 0.07, 0.9))
	page.set_meta("root", true)
	page.set_meta("map", true)
	column.add_theme_constant_override("separation", 10)
	column.add_child(_label("Beyond Dreams", 40, UiStyle.GOLD, true))
	var map := WorldMap.new()
	map.reached = main.reached()
	map.here = main.stop if free else {"place": main.reached()}
	column.add_child(map)
	var on_road: bool = main.stop.has("road")
	for i in WorldMap.PLACES:
		var b := Button.new()
		UiStyle.style_button(b)
		b.add_theme_font_size_override("font_size", 14)
		b.text = WorldMap.PLACES[i][0] if i <= map.reached else "?"
		b.custom_minimum_size = Vector2(124, 32)
		b.layout_direction = Control.LAYOUT_DIRECTION_LTR
		b.disabled = not free or i > map.reached or main.stop.get("place", -1) == i
		b.pressed.connect(func():
			close()
			travel.emit({"place": i}))
		map.add_child(b)
		b.position = WorldMap.PLACES[i][1] + Vector2(-62, 34)
	column.add_child(_label("Pick a place to go there at once, or close the map and walk." if free
		else "Finish what you came here for. Then the roads are open again.", 16, UiStyle.CREAM))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	if free and not on_road:
		_button(row, "Walk the road north", func():
			var from: int = main.stop["place"]
			close()
			travel.emit({"road": from}))
	_button(row, "Close", close).grab_focus.call_deferred()


## Six looks for the brothers. Whoever is standing in the scene changes at once.
func _outfits() -> void:
	var column := _open(Color(0.06, 0.04, 0.07, 0.95))
	column.add_child(_label("Outfits", 44, UiStyle.GOLD, true))
	column.add_child(_label("How the brothers look in Beyond Dreams. Nothing else changes.", 15, UiStyle.CREAM))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 44)
	column.add_child(row)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	row.add_child(list)
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 16)
	row.add_child(pair)
	for data in BROTHERS:
		pair.add_child(_portrait(data, true))
	for id in CharacterLooks.OUTFITS:
		var b := _button(list, Lang.t(CharacterLooks.OUTFITS[id]["name"]) + ("   " + Lang.t("(worn)") if id == CharacterLooks.outfit else ""), func():
			CharacterLooks.outfit = id
			_save_settings()
			var scene: Node = get_parent().get("current")
			if scene and scene.has_method("redress"):
				scene.redress()
			_outfits())
		if id == CharacterLooks.outfit:
			b.grab_focus.call_deferred()
	_button(column, "Back", _pause_page)


func _restart_page() -> void:
	var column := _open(Color(0.06, 0.04, 0.07, 0.92))
	column.add_child(_label("Restart this area?", 44, UiStyle.GOLD, true))
	column.add_child(_label("You go back to its entrance. What you did, earned and spent in this area is undone;\n"
		+ "everything from the areas before it stays.", 18, UiStyle.CREAM))
	_button(column, "Keep playing", _pause_page).grab_focus.call_deferred()
	_button(column, "Restart area", func():
		close()
		restart.emit())


## The kettle's shop. Opened by sitting down at one, or from the pause menu.
func shop(from_pause := false, focus := "mend") -> void:
	var column := _open(Color(0.1, 0.05, 0.05, 0.93))
	if not from_pause:
		page.set_meta("root", true)  # B leaves, it doesn't go to the pause menu
	column.add_child(_label("The kettle is on", 44, UiStyle.GOLD, true))
	column.add_child(_label(Lang.t("You have %d sparks. Beaten enemies give back the light they held.") % GameState.coins, 18, UiStyle.CREAM))
	for id in GameState.SHOP:
		var item: Array = GameState.SHOP[id]
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		row.add_theme_constant_override("separation", 24)
		var words := VBoxContainer.new()
		words.custom_minimum_size.x = 460
		words.add_theme_constant_override("separation", 0)
		var have: int = GameState.tea if id == "tea" else GameState.upgrades.get(id, 0)
		words.add_child(_label(Lang.t(item[0]) + ("" if id == "mend" else "   %d / 3" % have), 21, UiStyle.GOLD, false, HORIZONTAL_ALIGNMENT_LEFT))
		words.add_child(_label(Pad.text(item[1]), 15, UiStyle.CREAM, false, HORIZONTAL_ALIGNMENT_LEFT))
		row.add_child(words)
		column.add_child(row)
		var cost: int = GameState.price(id)
		var b := _button(row, Lang.t("%d sparks") % cost if cost >= 0 else "Sold out", func():
			Fx.sfx("buy" if GameState.buy(id) else "block", -4.0)
			shop(from_pause, id))
		b.custom_minimum_size.x = 150
		if cost > GameState.coins:
			b.text = Lang.t("%d sparks") % cost
			b.modulate.a = 0.55  # still focusable, so a controller can walk past it
		if id == focus:
			b.grab_focus.call_deferred()
	_button(column, "Back", _pause_page if from_pause else close)


func _title_page() -> void:
	var column := _open(Color(0, 0, 0, 0))
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.anchor_right = 0.0
	column.offset_left = 70
	column.offset_right = 560
	var shade := TextureRect.new()  # darker behind the words, so they read against the bright sky
	var fall := GradientTexture2D.new()
	fall.gradient = Gradient.new()
	fall.gradient.colors = PackedColorArray([Color(0.1, 0.05, 0.1, 0.82), Color(0.1, 0.05, 0.1, 0.0)])
	shade.texture = fall
	shade.flip_h = Lang.arabic()  # the words sit on the right then
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(shade)
	page.move_child(shade, 0)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.anchor_right = 0.62
	column.add_theme_constant_override("separation", 7)
	var name_label := _label("BEYOND\nDREAMS", 66, UiStyle.GOLD, true, HORIZONTAL_ALIGNMENT_LEFT)
	name_label.add_theme_constant_override("line_spacing", -14)
	column.add_child(name_label)
	column.add_child(_label("Two brothers. One download. A world going cold.", 18, UiStyle.CREAM, false, HORIZONTAL_ALIGNMENT_LEFT))
	var first: Button
	if not saved.is_empty():
		first = _title_button(column, "Continue", func(): picked.emit(saved))
	var fresh := _title_button(column, "New game", func(): picked.emit({"index": 0}))
	(first if first else fresh).grab_focus.call_deferred()
	_title_button(column, "Chapters", _chapters)
	var pair := HBoxContainer.new()  # two to a row: one more line would push Quit off a 648 px window
	pair.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pair.add_theme_constant_override("separation", 8)
	column.add_child(pair)
	for b in [_coop_button(pair), _language_button(pair, _title_page)]:
		b.custom_minimum_size = Vector2(146, 40)
	_title_button(column, "Controls", _controls)
	_title_button(column, "Settings", _settings)
	_title_button(column, "Outfits", _outfits)
	_title_button(column, "Abilities & Themes", _abilities.bind(false))
	_title_button(column, "Credits", _credits)
	if not OS.has_feature("web"):
		_title_button(column, "Quit", get_tree().quit)


func _title_button(column: Control, text: String, action: Callable) -> Button:
	var b := _button(column, text, action)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.custom_minimum_size.y = 40
	return b


func _chapters() -> void:
	var column := _open(Color(0.06, 0.04, 0.07, 0.82))
	column.add_child(_label("Chapters", 48, UiStyle.GOLD, true))
	column.add_child(_label("Later chapters assume the kindest choices so far.", 15, UiStyle.CREAM))
	for c in chapters:
		var b := _button(column, c[0], func(): picked.emit({"index": c[1]}))
		if c == chapters[0]:
			b.grab_focus.call_deferred()
	_button(column, "Back", _title_page)


func _coop_button(column: Control) -> Button:
	var words := func() -> String: return "Two players: on" if Pad.coop() else "Two players: off"
	var b := _button(column, words.call(), func(): pass)
	b.pressed.connect(func():
		b.text = words.call() if Pad.toggle_coop() else "Connect a controller first")
	return b


## Every binding. The fight buttons can be changed: pick one, then press the new button.
func _controls(focus_kind := "", focus_move := "") -> void:
	var column := _open(Color(0.06, 0.04, 0.07, 0.95))
	column.add_theme_constant_override("separation", 8)
	column.add_child(_label("Controls", 40, UiStyle.GOLD, true))
	column.add_child(_label("Pick a fight button to change it (Esc keeps the old one). Everything else is fixed.", 15, UiStyle.CREAM))
	var halves := HBoxContainer.new()
	halves.alignment = BoxContainer.ALIGNMENT_CENTER
	halves.add_theme_constant_override("separation", 56)
	column.add_child(halves)
	var keys: Dictionary = Pad.key_names()
	var pad: Dictionary = Pad.names(Pad.p2 if Pad.coop() else Pad.last_device)
	var grids: Array = []
	for i in 2:
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 14 if i == 0 else 24)
		grid.add_theme_constant_override("v_separation", 5 if i == 0 else 12)
		halves.add_child(grid)
		grids.append(grid)
	for title_text in ["In a fight", "Keyboard, mouse", "Controller"]:
		grids[0].add_child(_label(title_text, 16, UiStyle.GOLD, false, HORIZONTAL_ALIGNMENT_LEFT))
	for move in MOVES:
		grids[0].add_child(_label(move[0], 16, UiStyle.GOLD, false, HORIZONTAL_ALIGNMENT_LEFT))
		for kind in ["keys", "pad"]:
			var b := _button(grids[0], (keys if kind == "keys" else pad)[move[1]], func(): pass)
			b.custom_minimum_size = Vector2(140, 34)
			b.add_theme_font_size_override("font_size", 15)
			b.pressed.connect(func():
				capturing = [kind, move[1], b]
				b.text = "Press a key..." if kind == "keys" else "Press a button...")
			if kind == focus_kind and move[1] == focus_move:
				b.grab_focus.call_deferred()
	for row in [["", "Keyboard, mouse", "Controller"], ["Move", "WASD / arrows", "Left stick"],
			["Camera", "Drag right or middle", "Right stick"], ["Zoom", "Wheel, + and -", "D-pad left / right"],
			["Jump", "Space", pad["interact"]], ["Talk, next line", "E / click", pad["interact"]],
			["Skip a scene", "Hold Tab / Backspace", "Hold Back / Share"], ["Map", "M", "D-pad down"], ["Pause", "Esc", "Start / Options"]]:
		for i in 3:
			grids[1].add_child(_label(row[i], 15, UiStyle.GOLD if row[0] == "" or i == 0 else UiStyle.CREAM, false, HORIZONTAL_ALIGNMENT_LEFT))
	column.add_child(_label("Two players: player 1 is Amoras, player 2 is Momoras on a controller. With one controller, player 1 uses the keyboard.", 14, UiStyle.CREAM))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	var back := _button(row, "Back", _pause_page)
	if focus_move == "":
		back.grab_focus.call_deferred()
	_button(row, "Back to the original buttons", func():
		Pad.load_binds({})
		_save_settings()
		_controls())


func _settings() -> void:
	var column := _open(Color(0.06, 0.04, 0.07, 0.95))
	column.add_theme_constant_override("separation", 7)
	column.add_child(_label("Settings", 40, UiStyle.GOLD, true))
	for bus in [["Music", "Music"], ["SFX", "Effects"], ["Voice", "Voices"]]:
		var row := _slider_row(bus[1], 0.0, 1.0, AudioManager.volume[bus[0]], func(v: float): AudioManager.set_volume(bus[0], v))
		column.add_child(row)
		if bus[0] == "Music":
			row.get_child(1).grab_focus.call_deferred()
	if not Lang.arabic():  # the reading voices are English
		_toggle(column, func() -> String: return "Characters: " + ("speak their lines" if AudioManager.read_aloud else "mumble"),
			func(): AudioManager.read_aloud = not AudioManager.read_aloud)
	column.add_child(_slider_row("Camera speed", 0.3, 2.5, Pad.sensitivity, func(v: float): Pad.sensitivity = v))
	_toggle(column, func() -> String: return "Camera up / down: " + ("inverted" if Pad.invert_y else "normal"),
		func(): Pad.invert_y = not Pad.invert_y)
	_toggle(column, func() -> String: return "Controller rumble: " + ("on" if Pad.rumble_on else "off"),
		func(): Pad.rumble_on = not Pad.rumble_on)
	_language_button(column, _settings)
	_button(column, "Change the buttons", _controls)
	_button(column, "Full screen on / off", func():
		var full := get_window().mode == Window.MODE_FULLSCREEN
		get_window().mode = Window.MODE_WINDOWED if full else Window.MODE_FULLSCREEN)
	_button(column, "Back", _pause_page)


## Shows the other language's own name; the page is rebuilt in it.
func _language_button(column: Control, again: Callable) -> Button:
	var b := _button(column, "English" if Lang.arabic() else "العربية", func():
		Lang.apply("en" if Lang.arabic() else "ar")
		_save_settings()
		again.call())
	b.custom_minimum_size.y = 40
	return b


func _slider_row(words: String, low: float, high: float, value: float, changed: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var name_label := _label(words, 18, UiStyle.CREAM, false, HORIZONTAL_ALIGNMENT_LEFT)
	name_label.custom_minimum_size.x = 140
	row.add_child(name_label)
	var slider := HSlider.new()
	slider.custom_minimum_size = Vector2(280, 28)
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.05
	slider.value = value
	slider.value_changed.connect(func(v: float):
		changed.call(v)
		_save_settings())
	row.add_child(slider)
	return row


func _toggle(column: Control, words: Callable, flip: Callable) -> void:
	var b := _button(column, words.call(), func(): pass)
	b.pressed.connect(func():
		flip.call()
		b.text = words.call()
		_save_settings())


func _save_settings() -> void:
	var file := ConfigFile.new()
	for bus in ["Music", "SFX", "Voice"]:
		file.set_value("volume", bus, AudioManager.volume[bus])
	file.set_value("volume", "read_aloud", AudioManager.read_aloud)
	file.set_value("controller", "rumble", Pad.rumble_on)
	file.set_value("controller", "sensitivity", Pad.sensitivity)
	file.set_value("controller", "invert_y", Pad.invert_y)
	file.set_value("controller", "binds", Pad.binds)
	file.set_value("look", "outfit", CharacterLooks.outfit)
	file.set_value("language", "locale", TranslationServer.get_locale())
	file.save(Pad.settings_path)


func _credits() -> void:
	var column := _open(Color(0.06, 0.04, 0.07, 0.95))
	column.add_child(_label(CREDITS, 20, UiStyle.CREAM))
	_button(column, "Back", _pause_page).grab_focus.call_deferred()


func _abilities(as_intro: bool) -> void:
	var column := _open(Color("1c1015"))
	if as_intro:
		page.set_meta("any_key", Time.get_ticks_msec())

	var chip := _label("ABILITIES & THEMES", 24, Color.WHITE, true)
	var chip_box := StyleBoxFlat.new()
	chip_box.bg_color = Color("18213f")
	chip_box.set_corner_radius_all(14)
	chip_box.set_content_margin_all(10)
	chip_box.content_margin_left = 22
	chip_box.content_margin_right = 22
	chip.add_theme_stylebox_override("normal", chip_box)
	chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var corner := MarginContainer.new()
	corner.add_theme_constant_override("margin_left", 36)
	corner.add_child(chip)
	column.add_child(corner)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 28)
	column.add_child(row)
	for data in BROTHERS:
		row.add_child(_card(data))

	if as_intro:
		column.add_child(_label("Press any key   ·   the pause menu opens this again", 15, UiStyle.GOLD))
	else:
		_button(column, "Back", _pause_page).grab_focus.call_deferred()


func _card(data: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	var back := StyleBoxFlat.new()
	back.bg_color = data["back"]
	back.set_corner_radius_all(22)
	back.set_border_width_all(3)
	back.border_color = data["frame"]
	back.set_content_margin_all(20)
	back.shadow_color = Color(data["accent"], 0.25)
	back.shadow_size = 18
	card.add_theme_stylebox_override("panel", back)
	card.custom_minimum_size.x = 520

	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	card.add_child(rows)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 18)
	rows.add_child(head)
	head.add_child(_portrait(data))
	var names := VBoxContainer.new()
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(names)
	names.add_child(_label(data["who"], 36, UiStyle.CREAM, true, HORIZONTAL_ALIGNMENT_LEFT))
	names.add_child(_label(data["title"], 15, data["soft"], false, HORIZONTAL_ALIGNMENT_LEFT))

	for move in data["moves"]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 14)
		line.add_child(Icon.new(move[0], data["soft"]))
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", 0)
		words.add_child(_label(Pad.text(move[1]), 18, UiStyle.CREAM, false, HORIZONTAL_ALIGNMENT_LEFT))
		words.add_child(_label(move[2], 13, Color(UiStyle.CREAM, 0.7), false, HORIZONTAL_ALIGNMENT_LEFT))
		line.add_child(words)
		rows.add_child(line)
	return card


## The portrait is the game's own 3D model, lit in the card's accent colour.
func _portrait(data: Dictionary, whole := false) -> PanelContainer:
	var frame := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = (data["back"] as Color).darkened(0.45)
	s.set_corner_radius_all(16)
	s.set_border_width_all(3)
	s.border_color = data["frame"]
	s.set_content_margin_all(4)
	frame.add_theme_stylebox_override("panel", s)
	var holder := SubViewportContainer.new()
	frame.add_child(holder)
	var view := SubViewport.new()
	view.size = Vector2i(230, 330) if whole else Vector2i(170, 200)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	holder.add_child(view)
	var stand := Node3D.new()
	view.add_child(stand)
	var rig := CharacterRig.make(data["who"])
	stand.add_child(rig)
	rig.rotation_degrees.y = -14.0
	var cam := Camera3D.new()
	var size: Dictionary = CharacterLooks.SIZES[data["who"]]
	var head_height: float = size["leg"] + size["torso"] + size["neck"] + size["head"]
	cam.position = Vector3(0, head_height * 0.75, 3.8) if whole else Vector3(0, head_height - 0.02, 1.75)
	cam.fov = 38
	stand.add_child(cam)
	for light in [[Vector3(-30, -35, 0), Color("fff0e0"), 1.1], [Vector3(-10, 140, 0), data["accent"], 1.6]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = light[0]
		sun.light_color = light[1]
		sun.light_energy = light[2]
		stand.add_child(sun)
	return frame


func _label(text: String, size: int, color: Color, title := false, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if title:
		l.add_theme_font_override("font", UiStyle.title_font())
	return l
