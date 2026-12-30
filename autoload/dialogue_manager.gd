extends CanvasLayer
## Plays dialogue scenes from data/dialogue.json: typewriter text, speaker name, choices, and a
## big "screen" card for in-world screens (store page, console). Format is documented in CLAUDE.md.
## Call start(scene_id); listen for finished. Sets can listen to line_started to animate the speaker.

signal started(scene_id: String)
signal finished(scene_id: String)
signal line_started(speaker: String)
signal cue(name: String)  # a node's "cue": the scene plays that beat (e.g. "sit_up")

const PATH := "res://data/dialogue.json"
const ConsoleOS := preload("res://ui/console_os.gd")
const CHARS_PER_SEC := 40.0
const SKIP_HOLD := 0.5  # seconds of Tab (or gamepad Back)
const SPEAKER_COLORS := {
	"Amoras": Color("ffb347"), "Momoras": Color("7c5cff"), "The Collector": Color("e8c27a"),
	"Pip": Color("a8f0c6"), "Auntie Antenna": Color("d6b0ff"), "Tallow": Color("ffdd99"),
	"Sir Napsalot": Color("d8c48a"), "Marrow": Color("b6d97a"), "Drowseman": Color("b9a6e0"),
	"Sun Flower": Color("ffd84d"), "Teacup Flower": Color("f4b8c8"), "Bell Flower": Color("9fd8ff"),
	"Juniper": Color("6fd4ff"), "Chip": Color("fff0c0"), "Lantern-Witch": Color("ffc978"), "Porcelain Queen": Color("cfdcff"), "Hollow Keeper": Color("aebbcc"),
	"Old Kettler": Color("e3a98a"), "Wren": Color("c6e59a"), "Old Friend": Color("c6e59a"), "Morrow": Color("ffc9a0"),
}

var data: Dictionary = {}
var scene_id := ""
var current: Dictionary = {}
var tween: Tween
var panel: VBoxContainer   # the whole dialogue box: name badge + text panel
var speaker: Label
var text: Label
var choice_box: HBoxContainer
var screen_panel: ConsoleOS
var screen_label: Label
var card: PanelContainer   # an in-world card for "screen" nodes with no "view" (riddle, item)
var hint: Label
var hint_tween: Tween
var title_label: Label
var title_rule: ColorRect
var portrait: TextureRect     # the speaker's picture beside their name, when there is one
var logo: TextureRect         # the title picture, when there is one
var skip_tip: Label
var skip_box: VBoxContainer  # the [ SKIP >> ] button and its hint, top right
var skipping := false        # fast-forwarding: cue handlers don't wait and sounds are muted
var in_cutscene := false     # a scripted scene with no dialogue box is running (see cutscene())
var _hold := 0.0
var _armed := false          # Tab has to be pressed afresh for each skip


func _ready() -> void:
	layer = 10
	Pad.setup()
	Input.joy_connection_changed.connect(_on_pad_changed)
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if parsed is Dictionary:
		data = parsed
	else:
		push_error("Could not read %s (missing file or bad JSON)" % PATH)
	_build_ui()


func is_active() -> bool:
	return scene_id != ""


func start(id: String) -> void:
	if not data.has(id):
		push_error("No dialogue scene '%s' in %s" % [id, PATH])
		return
	scene_id = id
	skipping = skipping and in_cutscene
	_armed = false
	started.emit(id)
	_show(data[id]["start"])


## Skips the rest of this dialogue (or cutscene). Every node still applies its flags, objective, screen and cue, and
## `finished` fires as usual. Stops at a choice: that one is always the player's.
func skip() -> void:
	if not is_active():
		skipping = in_cutscene
		return
	if current.has("choices"):
		if _typing():
			advance()
		return
	skipping = true
	if tween:
		tween.kill()
	AudioManager.stop_voice()
	var nodes: Dictionary = data[scene_id]["nodes"]
	_settle()
	while true:
		var next: String = current.get("next", "")
		if next == "" or not nodes.has(next):
			_go(next)  # ends the dialogue (and reports a bad id); `finished` may start the next one right here
			break
		if nodes[next].has("choices"):
			skipping = in_cutscene
			_show(next)
			advance()  # text in full, choices up
			return
		current = nodes[next]
		_enter()
		_settle()
	if not in_cutscene and not is_active():
		skipping = false


## Scripted scenes without a dialogue box call this so that Skip works there too.
func cutscene(on: bool) -> void:
	in_cutscene = on
	if not on:
		skipping = false


## A pause inside a cue handler: no pause at all while skipping.
func beat(seconds: float) -> void:
	if not skipping:
		await get_tree().create_timer(seconds, false).timeout


## Drops whatever is playing without finishing it (back to the title).
func stop() -> void:
	scene_id = ""
	current = {}
	in_cutscene = false
	skipping = false
	if tween:
		tween.kill()
	AudioManager.stop_voice()
	for part in [panel, choice_box, screen_panel, card, title_label, hint]:
		part.hide()
	screen_label.text = ""


## Jumps every running tween (walks, camera moves, fades) to its end. Endless loops are left alone.
func _settle() -> void:
	for pass_no in 3:  # a finished tween's callback can start another
		for t in get_tree().get_processed_tweens():
			if t.is_valid() and t.is_running() and t.get_loops_left() != -1:
				t.custom_step(60.0)


func _process(delta: float) -> void:
	var waiting_on_player := is_active() and current.has("choices")
	skip_box.visible = (is_active() or in_cutscene) and not waiting_on_player and not skipping
	var held := Pad.skip_held()
	if not held:
		_hold = 0.0
		_armed = true
	elif _armed and skip_box.visible:
		_hold += delta
		if _hold >= SKIP_HOLD:
			_armed = false
			skip()
	else:
		_armed = false
	if skipping and in_cutscene:  # stays on until the cutscene ends: its walks, shots and lines all jump ahead
		_settle()
		if is_active():
			skip()


## Finishes the typewriter if it is running, otherwise moves to the next line.
func advance() -> void:
	if not is_active():
		return
	if _typing():
		tween.kill()
		text.visible_ratio = 1.0
		_ready_for_input()
	elif not current.has("choices"):
		_go(current.get("next", ""))


func choose(index: int) -> void:
	if not is_active() or _typing() or index < 0 or index >= current.get("choices", []).size():
		return
	var choice: Dictionary = current["choices"][index]
	if choice.has("locked"):
		return  # number keys come straight here, past the greyed-out button
	_apply_set(choice)
	Fx.sfx("confirm", -8.0)
	_go(choice.get("next", ""))


static func speaker_color(who: String) -> Color:
	var key := who.to_lower().trim_prefix("the ").replace(" ", "_").replace("-", "_")
	return VisualSpec.color("ui.speakers." + key, SPEAKER_COLORS.get(who, Color("ffd166")))


## "set" on a choice or a node writes story flags into GameState.
func _apply_set(from: Dictionary) -> void:
	var to_set: Dictionary = from.get("set", {})
	for key in to_set:
		GameState.flags[key] = to_set[key]


func _go(node_id: String) -> void:
	if node_id == "":
		_end()
	else:
		_show(node_id)


func _show(node_id: String) -> void:
	var nodes: Dictionary = data[scene_id]["nodes"]
	if not nodes.has(node_id):
		push_error("Dialogue '%s' has no node '%s'" % [scene_id, node_id])
		_end()
		return
	current = nodes[node_id]
	_enter()
	_dress()


## What a node does to the game. Skip runs this for every node it passes.
func _enter() -> void:
	if current.has("screen"):  # stays up until a later node changes or clears it ("")
		screen_label.text = Pad.text(current["screen"])
	if current.has("screen") or current.has("view"):
		if screen_label.text == "":
			screen_panel.hide()
			card.hide()
		elif current.has("view"):
			card.hide()
			screen_panel.show_node(current, screen_label.text)
		else:
			card.show()
	_apply_set(current)
	if current.has("objective"):
		GameState.set_objective(current["objective"])
	if current.has("cue"):
		cue.emit(current["cue"])


## What a node shows: title, speaker, typewriter text, voice, choices.
func _dress() -> void:
	_show_title(current.get("title", ""))
	var who: String = current.get("speaker", "")
	speaker.text = who
	speaker.visible = who != ""
	var badge := speaker_color(who)
	speaker.add_theme_stylebox_override("normal", UiStyle.badge(badge))
	speaker.add_theme_color_override("font_color", UiStyle.text_on(badge))
	portrait.texture = VisualSpec.texture("portraits/" + who.to_lower().trim_prefix("the ").replace(" ", "_").replace("-", "_")) if who != "" else null
	portrait.visible = portrait.texture != null
	text.text = current.get("text", "")
	text.visible = text.text != ""
	text.visible_ratio = 0.0

	for slot in [choice_box, screen_panel.choice_slot]:
		for child in slot.get_children():
			slot.remove_child(child)
			child.queue_free()
	choice_box.hide()
	screen_panel.choice_slot.hide()
	var choices: Array = current.get("choices", [])
	for i in choices.size():
		var b := Button.new()
		b.text = choices[i]["text"] if screen_panel.visible else "%d. %s" % [i + 1, Lang.t(choices[i]["text"])]
		if screen_panel.visible:  # on the TV the choices are part of the screen
			b.custom_minimum_size.y = 50
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 20)
		UiStyle.style_button(b)
		if choices[i].has("locked"):  # seen but not to be had, with the reason under it
			b.disabled = true
			b.text = Lang.t(b.text) + "\n" + Lang.t(choices[i]["locked"])
		if b.text.length() > 30:
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.pressed.connect(choose.bind(i))
		_choices().add_child(b)
	var was_open := panel.visible
	panel.visible = text.visible or (not choices.is_empty() and not screen_panel.visible)
	if panel.visible and not was_open:
		panel.modulate.a = 0.0
		create_tween().tween_property(panel, "modulate:a", 1.0, 0.22)
	hint.visible = choices.is_empty()
	if hint_tween:
		hint_tween.kill()
	hint.modulate.a = 0.0

	if tween:
		tween.kill()
	var spoken := AudioManager.play_voice(current.get("voice_clip", ""))  # 0 = no clip
	var typing := text.text.length() / CHARS_PER_SEC
	if spoken > 0.0:
		typing = minf(typing, spoken * 0.9)
	elif not AudioManager.read_line(who, text.text):
		AudioManager.babble_line(who, text.text, typing)
	tween = create_tween()
	tween.tween_property(text, "visible_ratio", 1.0, max(typing, 0.01))
	tween.finished.connect(_ready_for_input)
	line_started.emit(who)


func _ready_for_input() -> void:
	AudioManager.hush()
	if current.has("choices"):
		choice_box.visible = not screen_panel.visible
		_choices().show()
		_choices().get_child(0).grab_focus()
	elif current.has("wait"):  # cutscene beat: moves on by itself (E still skips it)
		var node := current
		await get_tree().create_timer(maxf(float(current["wait"]), AudioManager.voice_left() + 0.3), false).timeout  # never cut a line off
		if is_same(node, current) and is_active():
			_go(current.get("next", ""))
	else:
		if hint_tween:
			hint_tween.kill()
		hint_tween = hint.create_tween().set_loops()
		hint_tween.tween_property(hint, "modulate:a", 0.9, 0.5)
		hint_tween.tween_property(hint, "modulate:a", 0.35, 0.7)


func _choices() -> BoxContainer:
	return screen_panel.choice_slot if screen_panel.visible else choice_box


## Big centred title that fades in, and fades out on the next node.
func _show_title(title: String) -> void:
	if title == "" and not title_label.visible:
		return
	var fade := create_tween()
	if title != "":
		title_label.text = title
		logo.texture = VisualSpec.texture("ui/title_logo") if title == "BEYOND DREAMS" else null
		logo.visible = logo.texture != null
		title_label.self_modulate.a = 0.0 if logo.visible else 1.0  # the picture stands in for the words
		title_rule.visible = not logo.visible
		title_label.modulate.a = 0.0
		title_label.show()
		title_label.pivot_offset = title_label.size / 2.0
		title_label.scale = Vector2.ONE * 1.08
		title_rule.scale.x = 0.0
		fade.tween_property(title_label, "modulate:a", 1.0, 1.2)
		fade.parallel().tween_property(title_label, "scale", Vector2.ONE, 2.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		fade.parallel().tween_property(title_rule, "scale:x", 1.0, 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		fade.tween_property(title_label, "modulate:a", 0.0, 0.8)
		fade.tween_callback(title_label.hide)


func _end() -> void:
	var id := scene_id
	scene_id = ""
	current = {}
	AudioManager.stop_voice()
	panel.hide()
	screen_panel.hide()
	card.hide()
	hint.hide()
	_show_title("")
	finished.emit(id)


func _typing() -> bool:
	return text.visible_ratio < 1.0


func _on_pad_changed(device: int, connected: bool) -> void:
	Pad.connection_changed(device, connected)


func _input(event: InputEvent) -> void:
	Pad.note(event)
	hint.text = "%s  >" % Pad.names()["interact"] if Pad.using else "E / click  >"
	skip_tip.text = "[Hold Back: Skip Scene]" if Pad.using else "[Tab: Skip Scene]"


func _unhandled_input(event: InputEvent) -> void:
	var key: int = event.physical_keycode if event is InputEventKey and event.pressed and not event.echo else 0
	if key == KEY_BACKSPACE and (is_active() or in_cutscene):
		skip()
		get_viewport().set_input_as_handled()
		return
	if not is_active():
		return
	var clicked: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if event.is_action_pressed("ui_accept") or key == KEY_E or clicked:
		Fx.sfx("click", -12.0)
		advance()
	elif key >= KEY_1 and key <= KEY_9:
		choose(key - KEY_1)
	else:
		return
	get_viewport().set_input_as_handled()


func _build_ui() -> void:
	screen_panel = ConsoleOS.new()  # the console on the TV; screen_label only remembers the current screen text
	add_child(screen_panel)
	screen_panel.setup(data.get("CONSOLE_UI", {}))
	screen_panel.download_pressed.connect(advance)
	card = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiStyle.panel(UiStyle.GOLD, 16, Vector2(32, 28)))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.position.y -= 60  # sit above the dialogue box
	screen_label = Label.new()
	screen_label.custom_minimum_size.x = 640
	screen_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	screen_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	screen_label.add_theme_font_size_override("font_size", 28)
	screen_label.add_theme_color_override("font_color", UiStyle.CREAM)
	card.add_child(screen_label)
	card.hide()

	panel = VBoxContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE  # clicks on the box fall through to "advance"
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.add_theme_constant_override("separation", -14)  # the badge sits on the panel's edge
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 24)
	panel.anchor_left = 0.11
	panel.anchor_right = 0.89
	panel.offset_left = 0
	panel.offset_right = 0

	speaker = Label.new()
	speaker.z_index = 1
	speaker.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	speaker.add_theme_font_size_override("font_size", 18)
	speaker.size_flags_vertical = Control.SIZE_SHRINK_END
	var indent := MarginContainer.new()
	indent.add_theme_constant_override("margin_left", 22)
	indent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var who_row := HBoxContainer.new()
	who_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait = TextureRect.new()
	portrait.custom_minimum_size = Vector2(96, 96)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.hide()
	who_row.add_child(portrait)
	who_row.add_child(speaker)
	indent.add_child(who_row)
	panel.add_child(indent)

	var back := PanelContainer.new()
	back.add_theme_stylebox_override("panel", UiStyle.panel(Color(1, 0.85, 0.65, 0.28), 18, Vector2(28, 20)))
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(back)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(box)

	text = Label.new()
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING  # words don't jump lines while typing
	text.add_theme_color_override("font_color", UiStyle.CREAM)
	text.custom_minimum_size.y = 58
	text.add_theme_font_size_override("font_size", 22)
	box.add_child(text)

	choice_box = HBoxContainer.new()
	choice_box.add_theme_constant_override("separation", 16)
	box.add_child(choice_box)
	panel.hide()

	hint = Label.new()
	hint.text = "E / click  >"
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", UiStyle.GOLD)
	hint.size_flags_horizontal = Control.SIZE_SHRINK_END
	box.add_child(hint)
	hint.hide()

	title_label = Label.new()
	title_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.add_theme_font_override("font", UiStyle.title_font())
	title_label.add_theme_font_size_override("font_size", 84)
	title_label.add_theme_color_override("font_color", Color("fff6ec"))
	title_label.add_theme_constant_override("outline_size", 14)
	title_label.add_theme_color_override("font_outline_color", Color("7a3f2c"))
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title_label)
	title_rule = ColorRect.new()
	title_rule.color = UiStyle.GOLD
	title_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_label.add_child(title_rule)
	title_rule.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	title_rule.offset_left = -190
	title_rule.offset_right = 190
	title_rule.offset_top = 62
	title_rule.offset_bottom = 65
	title_rule.pivot_offset = Vector2(190, 0)
	title_label.hide()
	logo = TextureRect.new()
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_label.add_child(logo)
	logo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 80)
	logo.hide()
	_build_skip()
	for top in [panel, card, skip_box]:
		UiStyle.adopt(top)


func _build_skip() -> void:
	skip_box = VBoxContainer.new()
	skip_box.add_theme_constant_override("separation", 2)
	skip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(skip_box)
	skip_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 8)
	skip_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var button := Button.new()
	button.text = "[ SKIP >> ]"
	button.focus_mode = Control.FOCUS_NONE  # or Tab would focus it, and Space would skip instead of advancing
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	button.add_theme_font_size_override("font_size", 15)
	UiStyle.style_button(button)
	button.pressed.connect(skip)
	skip_box.add_child(button)
	var tip := Label.new()
	skip_tip = tip
	tip.text = "[Tab: Skip Scene]"
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tip.add_theme_font_size_override("font_size", 12)
	tip.add_theme_color_override("font_color", Color(UiStyle.CREAM, 0.6))
	skip_box.add_child(tip)
	skip_box.hide()
