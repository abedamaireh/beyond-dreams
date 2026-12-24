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
const BAR_HEIGHT := 64.0

var index := -1
var current: Node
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

	var top_layer := CanvasLayer.new()
	top_layer.layer = 20
	add_child(top_layer)
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top_layer.add_child(fade)
	_build_end_card(top_layer)

	GameState.objective_changed.connect(_on_objective_changed)
	DialogueManager.started.connect(func(_id): _letterbox(true))
	DialogueManager.finished.connect(func(_id): _letterbox(not current.free_roam))
	_play_next()


func _play_next() -> void:
	index += 1
	if current:
		current.queue_free()
	var res: Resource = load(SCENES[index])
	current = res.instantiate() if res is PackedScene else res.new()
	add_child(current)
	if current is PrologueScene:
		current.letterbox.connect(_letterbox)
	_letterbox(not current.free_roam)
	AudioManager.ambience("wind" if current.dream else "room")
	AudioManager.play_music("prologue_real_world_theme" if not current.dream
		else "emberfall_snooze_theme" if current is FreeRoamScene else "beyond_dreams_theme")
	await _fade_to(Color(fade.color, 0.0))  # keeps the colour, so after the white flash we fade in from white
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
		AudioManager.stop_music(4.0)
		story_finished.emit()
		return
	await _fade_to(current.exit_fade)
	_play_next()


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
		Fx.sfx("chime", -14.0)


func _unhandled_input(event: InputEvent) -> void:
	if ended and event is InputEventKey and event.pressed and event.physical_keycode == KEY_R:
		GameState.reset()
		get_tree().reload_current_scene()
