extends Node
## Plays the game in order: College -> Bedroom -> Midnight -> (white flash) -> Arrival Field -> Emberfall.
## Each scene is built, its dialogue_ids play in order, then (free-roam scenes) its play() runs until the
## scene says it's done. Then we fade to the scene's exit_fade colour and build the next one.
## After the last scene: fade to black and the slice end card (SLICE_END in dialogue.json), R plays again.

signal story_finished

const FADE_SECONDS := 1.2
const SCENES := [
	"res://scenes/prologue_college.gd",
	"res://scenes/prologue_bedroom.gd",
	"res://scenes/prologue_midnight.gd",
	"res://scenes/arrival_field.tscn",
	"res://scenes/emberfall.tscn",
	"res://scenes/snooze_fields.tscn",
	"res://scenes/porcelain.tscn",
	"res://scenes/bell.tscn",
	"res://scenes/spire.tscn",
	"res://scenes/ending.gd",
]
## The title menu's chapters: [name, index in SCENES].
const CHAPTERS := [["Prologue", 0], ["Arrival", 3], ["Emberfall", 4], ["Snooze Fields", 5], ["Porcelain", 6],
	["The Bell", 7], ["The Spire", 8]]
## What a chapter picked from the menu assumes happened in each set before it (the kindest choices: every road is open).
const STORY_SO_FAR := {
	3: {"joined_beyond_dreams": true},
	5: {"auntie_briefed": true, "tallow_talked": true, "ambush_done": true, "greywether_seen": true, "pip_gone": true, "awakened": true},
	6: {"napsalot_met": true, "napsalot_gentle": true, "ember_of_warmth": true, "surge_mastered": true, "marrow_met": true,
		"marrow_dead": true, "drowseman_defeated": true, "napsalot_joined": true},
	7: {"juniper_met": true, "juniper_bridge": true, "juniper_told_truth": true, "ember_memory_got": true, "witch_met": true,
		"lantern_witch_dead": true, "porcelain_queen_defeated": true, "juniper_joined": true},
	8: {"auntie_confessed": true, "grumble_chose": true, "ember_of_courage": true, "hollow_keeper_sealed": true, "auntie_dead": true},
}
const WorldMap := preload("res://ui/world_map.gd")
const Road := preload("res://scenes/road.gd")
const BAR_HEIGHT := 64.0

var index := -1
var skip_title := false  # tests: straight into the story
var saving := false      # only a game started from the title writes the save file
var menu := preload("res://ui/menu.gd").new()
var current: Node
var stop := {}           # on the way between two acts: {"place": index} (a visit) or {"road": index}; else {}
var fade: ColorRect
var bars: Array[ColorRect] = []
var objective_box: PanelContainer
var objective_label: Label
var end_card: VBoxContainer
var end_art: TextureRect  # the spec's picture behind the end card
var ended := false


func _ready() -> void:
	var bar_layer := CanvasLayer.new()
	bar_layer.layer = 5  # under the dialogue box (layer 10)
	add_child(bar_layer)
	for top in [true, false]:  # cinematic letterbox
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.anchor_right = 1.0
		if top:
			bar.offset_bottom = BAR_HEIGHT
		else:
			bar.anchor_top = 1.0
			bar.anchor_bottom = 1.0
			bar.offset_top = -BAR_HEIGHT
		bar_layer.add_child(bar)
		bars.append(bar)
	_build_objective(bar_layer)
	var lens := CanvasLayer.new()
	lens.layer = 1  # over the world, under every bit of UI
	add_child(lens)
	var frame := ColorRect.new()
	frame.material = ShaderMaterial.new()
	frame.material.shader = preload("res://shaders/vignette.gdshader")
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lens.add_child(frame)

	var top_layer := CanvasLayer.new()
	top_layer.layer = 20
	add_child(top_layer)
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top_layer.add_child(fade)
	_build_end_card(top_layer)
	add_child(menu)
	menu.restart.connect(func():
		restart_area()
		get_tree().reload_current_scene())

	menu.travel.connect(func(to: Dictionary): current.leave.emit(to))
	GameState.objective_changed.connect(_on_objective_changed)
	DialogueManager.started.connect(func(_id): _letterbox(true))
	DialogueManager.finished.connect(func(_id): _letterbox(not current.free_roam))
	# For testing a debug web export: index.html?scene=spire starts at that set.
	if OS.is_debug_build() and OS.has_feature("web"):
		var from: Variant = JavaScriptBridge.eval("new URLSearchParams(location.search).get('scene')", true)
		var at := SCENES.find("res://scenes/%s.tscn" % from)
		if at >= 0:
			index = at - 1
	if not GameState.pending.is_empty():  # Restart area
		var from := GameState.pending
		GameState.pending = {}
		GameState.restore(from)
		index = from["index"] - 1
		saving = from["saving"]
	elif index == -1 and not skip_title:
		await _title()
	_play_next()


## The title menu over its own set. Sets up index and flags for what was picked.
func _title() -> void:
	current = load("res://scenes/title_scene.gd").new()
	add_child(current)
	_letterbox(false)
	AudioManager.enter_area("dream")
	_fade_to(Color(fade.color, 0.0))
	var pick: Dictionary = await menu.title(CHAPTERS, GameState.saved())
	await _fade_to(Color.BLACK)
	GameState.restore(pick)
	if not pick.has("flags"):
		GameState.coins = maxi(pick["index"] - 4, 0) * 35  # about what the earlier fights pay
		for at in STORY_SO_FAR:
			if at <= pick["index"]:
				GameState.flags.merge(STORY_SO_FAR[at])
	index = clampi(pick["index"], 0, SCENES.size() - 1) - 1
	saving = true


## The next main scene starts at the entrance of this area, as things stood when it was entered. The whole scene is
## rebuilt: the old one is still waiting inside its own play() and must not go on.
func restart_area() -> void:
	DialogueManager.stop()
	GameState.pending = GameState.entry


func _play_next() -> void:
	index += 1
	GameState.retries = 0
	GameState.entry = GameState.snapshot(index)
	GameState.entry["saving"] = saving
	if saving:
		GameState.save(index)
	_open_set(_make(index))
	_area_sound(index)
	await _fade_to(Color(fade.color, 0.0))  # keeps the colour, so after the white flash we fade in from white
	if SCENES[index].ends_with("arrival_field.tscn"):
		await menu.intro()  # who the brothers are, before they wake
	for id in current.dialogue_ids:
		DialogueManager.start(id)
		await DialogueManager.finished
	if current.has_method("play"):
		await current.play()
	if index == SCENES.size() - 1:
		await _fade_to(Color.BLACK)
		for part in [end_art, end_card]:
			part.modulate.a = 0.0
			part.show()
			create_tween().tween_property(part, "modulate:a", 1.0, 1.5)
		ended = true
		if saving:
			GameState.forget()  # the story is over: the title offers a new one
		AudioManager.stop_music(4.0)
		story_finished.emit()
		return
	await _fade_to(current.exit_fade)
	if Road.ROADS.has(index):
		await _journey()
	_play_next()


func _make(at: int) -> Node:
	var res: Resource = load(SCENES[at])
	return res.instantiate() if res is PackedScene else res.new()


func _open_set(next: Node) -> void:
	if current:
		current.queue_free()
	current = next
	add_child(current)
	if current is PrologueScene:
		current.letterbox.connect(_letterbox)
	if current is FreeRoamScene:
		current.shop_wanted.connect(menu.shop)
		if current.free_roam:  # it opens on a look over the land: nobody walks off while the screen is still fading in
			current.hold_for_arrival()
	_letterbox(not current.free_roam or current.get("touring") == true)


func _area_sound(at: int) -> void:
	var key: String = SCENES[at].get_file().get_basename()
	AudioManager.enter_area(key if AudioManager.AREAS.has(key) else "dream" if current.dream else "real")


## Between two acts: the road to the next village, and from there (or from the map) back to any village already done.
## Each stop is built fresh. The next act starts when you get there. Continue from the title goes straight to it.
func _journey() -> void:
	var goal := index + 1
	if saving:
		GameState.save(goal)
	GameState.entry = {}  # nothing to restart here
	var story := GameState.flags.duplicate(true)
	stop = {"road": index}
	var first := true
	while stop.get("place", -1) != goal:
		var on_road := stop.has("road")
		var at: int = stop["road"] if on_road else stop["place"]
		var next: Node = Road.new() if on_road else _make(at)
		if on_road:
			next.stretch = at
			next.from_far = stop.get("back", false)
			next.fresh = first
		else:
			next.visiting = at
		first = false
		_open_set(next)
		_area_sound(at)
		await _fade_to(Color(fade.color, 0.0))
		if on_road:
			current.play()
		else:
			current.visit(WorldMap.PLACES[at][0])
		stop = await current.leave
		current.hold_for_arrival()
		await _fade_to(Color.BLACK)
	GameState.flags = story
	stop = {}


## The furthest village on the map: the act being played, or the one the road leads to.
func reached() -> int:
	return clampi(index + (0 if stop.is_empty() else 1), 4, 8)


## Free to open the map or set off: walking about, nothing else going on.
func idle() -> bool:
	return current is FreeRoamScene and current.free_roam and not current.touring and current.fight == null \
		and not DialogueManager.is_active() and not DialogueManager.in_cutscene


## Slide the cinematic bars in (dialogue, cutscenes) or out (free roam).
func _letterbox(on: bool) -> void:
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(bars[0], "offset_bottom", BAR_HEIGHT if on else 0.0, 0.6)
	t.tween_property(bars[1], "offset_top", -BAR_HEIGHT if on else 0.0, 0.6)


func _fade_to(color: Color) -> void:
	var t := create_tween()
	t.tween_property(fade, "color", color, FADE_SECONDS)
	await t.finished


func _build_end_card(layer: CanvasLayer) -> void:
	var card: Dictionary = DialogueManager.data["SLICE_END"]["nodes"]["01"]
	end_card = VBoxContainer.new()
	end_card.alignment = BoxContainer.ALIGNMENT_CENTER
	end_card.add_theme_constant_override("separation", 26)
	end_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for line in [[card["title"], 84, UiStyle.GOLD], [card["text"], 24, UiStyle.CREAM], ["[R]  Play again", 18, UiStyle.GOLD]]:
		var l := Label.new()
		l.text = line[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", line[1])
		l.add_theme_color_override("font_color", line[2])
		if line[1] == 84:
			l.add_theme_font_override("font", UiStyle.title_font())
		elif line[1] == 18:
			l.add_theme_stylebox_override("normal", UiStyle.pill())
			l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var logo := VisualSpec.texture("ui/title_logo") if line[1] == 84 and line[0] == "BEYOND DREAMS" else null
		if logo:
			var picture := TextureRect.new()
			picture.texture = logo
			picture.custom_minimum_size = Vector2(0, 160)
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			end_card.add_child(picture)
			l.free()
		else:
			end_card.add_child(l)
		if line[1] == 84:
			var rule := ColorRect.new()
			rule.color = Color("ff8a2a")
			rule.custom_minimum_size = Vector2(340, 3)
			rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			end_card.add_child(rule)
	var embers := CPUParticles2D.new()  # last sparks of the Hearthblade, rising
	embers.amount = 40
	embers.lifetime = 7.0
	embers.preprocess = 7.0
	embers.position = Vector2(576, 680)
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(640, 10)
	embers.direction = Vector2.UP
	embers.spread = 20.0
	embers.gravity = Vector2(0, -8)
	embers.initial_velocity_min = 25.0
	embers.initial_velocity_max = 70.0
	embers.scale_amount_min = 1.5
	embers.scale_amount_max = 4.0
	var fade_out := Gradient.new()
	fade_out.set_color(0, Color(1.0, 0.62, 0.25, 0.8))
	fade_out.set_color(1, Color(1.0, 0.35, 0.15, 0.0))
	embers.color_ramp = fade_out
	end_card.add_child(embers)
	end_card.resized.connect(func(): embers.position = Vector2(end_card.size.x / 2.0, end_card.size.y + 32.0))  # any window shape
	end_art = TextureRect.new()
	end_art.texture = VisualSpec.texture("ui/end_card")
	end_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	end_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	end_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(end_art)
	end_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	end_art.hide()
	layer.add_child(end_card)
	UiStyle.adopt(end_card)
	end_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	end_card.hide()


func _build_objective(layer: CanvasLayer) -> void:
	objective_box = UiStyle.card("OBJECTIVE", VisualSpec.color("ui.objective", Color("ffd166")), 21)
	UiStyle.adopt(objective_box)
	objective_box.position = Vector2(36, 84)
	objective_label = objective_box.get_meta("label")
	layer.add_child(objective_box)
	objective_box.hide()


func _on_objective_changed(text: String) -> void:
	objective_label.text = text
	objective_box.visible = text != ""
	if text != "":  # slide in from the left so the change gets noticed
		UiStyle.slide_in(objective_box)
		AudioManager.objective_sting()


func _unhandled_input(event: InputEvent) -> void:
	if ended and ((event is InputEventKey and event.pressed and event.physical_keycode == KEY_R) or Pad.pressed(event, JOY_BUTTON_A)):
		GameState.reset()
		get_tree().reload_current_scene()
