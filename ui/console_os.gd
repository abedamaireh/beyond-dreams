extends Control
## The console on the bedroom TV: every "screen" node in dialogue.json is shown here. A node's "view" picks the page:
##   store | store_ready (DOWNLOAD is live) | download (+ "progress": %) | review (install finishes) | ask | boring
## Interface strings are CONSOLE_UI in dialogue.json. Choices are put in `choice_slot` by DialogueManager.

signal installed         # the download has finished (the room's light answers)
signal download_pressed

const SIZE := Vector2(1000, 452)
const TOP := 14.0         # clear of the dialogue box below
const WARM := Color("ffb864")
const DIM := Color("9a93a8")
const REGULAR := preload("res://fonts/Inter-Regular.otf")
const BOLD := preload("res://fonts/Inter-SemiBold.otf")
const SERIF := preload("res://fonts/DroidSerif-Bold.ttf")
const ITALIC := preload("res://fonts/DroidSerif-Italic.ttf")

var ui: Dictionary
var choice_slot: VBoxContainer
var shade: ColorRect      # dims the room, so the TV owns the picture
var screen: Control        # everything on the glass
var backdrop: ColorRect
var midnight: TextureRect  # the spec's picture behind the midnight pages
var clock: Label
var pages := {}            # "store" | "ask" | "boring"
var big: Label             # ask / boring headline
var sub: Label
var tag: Label
var legend: Label
var button: Button
var bar: ProgressBar
var status: Label
var review_card: PanelContainer
var nav_first: Control
var ring: Panel
var ring_target: Control
var glass: ShaderMaterial
var view := ""
var progress_tween: Tween
var done := false


func setup(strings: Dictionary) -> void:
	ui = strings
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade = ColorRect.new()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var bezel := _panel(self, Color("07070a"), 22, Color("2b2a33"), 2)
	bezel.anchor_left = 0.5
	bezel.anchor_right = 0.5
	bezel.offset_left = -SIZE.x / 2
	bezel.offset_right = SIZE.x / 2
	bezel.offset_top = TOP
	bezel.offset_bottom = TOP + SIZE.y
	bezel.get_theme_stylebox("panel").shadow_color = Color(0.45, 0.65, 1.0, 0.22)  # the TV's light
	bezel.get_theme_stylebox("panel").shadow_size = 34
	screen = Control.new()
	screen.clip_contents = true
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(bezel, screen, Rect2(12, 12, SIZE.x - 24, SIZE.y - 24))
	backdrop = ColorRect.new()
	_place(screen, backdrop, Rect2(Vector2.ZERO, screen.size))
	midnight = TextureRect.new()
	midnight.texture = VisualSpec.texture("backgrounds/midnight_bg")
	midnight.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	midnight.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	midnight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(screen, midnight, Rect2(Vector2.ZERO, screen.size))
	_build_top_bar()
	_build_store()
	_build_prompts()
	legend = _label(screen, "", 13, DIM, Rect2(0, screen.size.y - 24, screen.size.x - 18, 20))
	legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ring = _panel(screen, Color(0, 0, 0, 0), 14, WARM, 3)
	ring.get_theme_stylebox("panel").draw_center = false
	var overlay := ColorRect.new()  # scanlines, vignette, glitch
	glass = ShaderMaterial.new()
	glass.shader = preload("res://shaders/crt.gdshader")
	overlay.material = glass
	_place(screen, overlay, Rect2(Vector2.ZERO, screen.size))
	for c in find_children("*", "Control", true, false):  # only buttons take the mouse; the rest lets clicks through
		if not c is BaseButton:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


## A node with a "view" (or new "screen" text) arrives.
func show_node(node: Dictionary, text: String) -> void:
	var next: String = node.get("view", view)
	if not visible:
		done = false
		if progress_tween:
			progress_tween.kill()
		bar.value = 0
		_set_button(ui["download"], false)
		bar.hide()
		status.text = ""
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.3)
		ring.position = Vector2(8, 60)
		ring.size = Vector2(130, 40)
	show()
	view = next
	var page := "store" if view in ["store", "store_ready", "download", "review"] else view
	for key in pages:
		pages[key].visible = key == page
	var dark := page != "store"
	shade.color = Color(0.0, 0.0, 0.03, 0.68 if dark else 0.34)
	backdrop.color = Color("17161f") if not dark else Color("050409") if page == "boring" else Color("120a12")
	midnight.visible = midnight.texture != null and page in ["ask", "boring"]
	clock.text = ui["clock_midnight"] if dark else ui["clock"]
	legend.text = ui["select_hint"] if node.has("choices") else ui["continue_hint"]
	ring_target = nav_first if page == "store" else null
	match view:
		"store":
			ring_target = button
		"store_ready":
			_set_button(ui["download"], true)
			button.grab_focus.call_deferred()
			ring_target = button
		"download":
			_download(float(node.get("progress", 50)))
			ring_target = button
		"review":
			_finish()
			ring_target = review_card
		"ask":
			big.text = text.get_slice("\n\n", 0)
			sub.text = text.get_slice("\n\n", 1).get_slice("\n", 0)
			tag.text = text.get_slice("\n\n", 1).get_slice("\n", 1)
			_appear(pages["ask"])
		"boring":
			big.text = ""
			pages["boring"].get_node("Text").text = text
			_appear(pages["boring"])


func _process(delta: float) -> void:
	if not visible:
		return
	var focus := get_viewport().gui_get_focus_owner()
	var target: Control = focus if focus and choice_slot.is_ancestor_of(focus) else ring_target
	if view in ["ask", "boring"] and not (focus and choice_slot.is_ancestor_of(focus)):
		target = null
	ring.visible = target != null and target.is_visible_in_tree()
	if ring.visible:  # the selection glides, it never jumps
		var k := 1.0 - exp(-14.0 * delta)
		var rect := target.get_global_rect().grow(5)
		ring.global_position = ring.global_position.lerp(rect.position, k)
		ring.size = ring.size.lerp(rect.size, k)
		ring.modulate.a = 0.75 + 0.25 * sin(Time.get_ticks_msec() / 220.0)
	if view == "boring":  # a tired tube
		pages["boring"].modulate.a = 0.82 if randf() < 0.04 else 1.0


func _set_button(text: String, live: bool) -> void:
	button.text = "[E / Click]  " + Lang.t(text) if live else text
	button.disabled = not live
	if not live:
		button.release_focus()
		button.scale = Vector2.ONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP if live else Control.MOUSE_FILTER_IGNORE


func _download(to: float) -> void:
	_set_button(ui["downloading"], false)
	bar.show()
	status.text = ui["downloading"]
	if progress_tween:
		progress_tween.kill()
	progress_tween = create_tween()
	progress_tween.tween_property(bar, "value", to, 1.4).set_trans(Tween.TRANS_SINE)


## 100% -> Installing -> Ready, then the screen tears for a moment.
func _finish() -> void:
	if done:
		return
	done = true
	_download(100.0)
	progress_tween.tween_callback(func(): status.text = ui["installing"])
	progress_tween.tween_interval(0.8)
	progress_tween.tween_callback(func():
		status.text = ui["ready"]
		_set_button(ui["ready"], false)
		Fx.sfx("chime", -6.0, 1.3)
		Fx.sfx("static", -10.0, 1.6)
		installed.emit())
	progress_tween.tween_method(func(v: float): glass.set_shader_parameter("glitch", v), 1.0, 0.0, 0.22)


func _appear(page: Control) -> void:
	page.modulate.a = 0.0
	create_tween().tween_property(page, "modulate:a", 1.0, 0.35)
	glass.set_shader_parameter("glitch", 0.0)
	if view == "boring":
		Fx.sfx("static", -14.0, 0.8)


func _build_top_bar() -> void:
	var w := screen.size.x
	var top := ColorRect.new()
	top.color = Color(0, 0, 0, 0.35)
	_place(screen, top, Rect2(0, 0, w, 36))
	clock = _label(top, "", 15, Color.WHITE, Rect2(16, 8, 80, 22), BOLD)
	_label(top, ui["store_tab"], 15, WARM, Rect2(96, 8, 200, 22), BOLD)
	var chip := _label(top, ui["profile"], 13, Color.WHITE, Rect2(w - 290, 6, 180, 24), BOLD)
	chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.add_theme_stylebox_override("normal", _box(Color("322c3f"), 12))
	var icons := Control.new()  # signal bars and battery
	_place(top, icons, Rect2(w - 96, 0, 80, 36))
	icons.draw.connect(func():
		for i in 4:
			icons.draw_rect(Rect2(8 + i * 7, 23 - i * 4, 4, 4 + i * 4), Color.WHITE)
		icons.draw_rect(Rect2(46, 12, 26, 14), Color.WHITE, false, 1.5)
		icons.draw_rect(Rect2(73, 16, 3, 6), Color.WHITE)
		icons.draw_rect(Rect2(49, 15, 13, 8), WARM))


func _build_store() -> void:
	var page := Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(screen, page, Rect2(0, 36, screen.size.x, screen.size.y - 60))
	pages["store"] = page
	var names: Array = ui["nav"]
	for i in names.size():
		var item := Control.new()
		_place(page, item, Rect2(12, 14 + i * 48, 122, 38))
		var on := i == 0
		item.draw.connect(_draw_nav.bind(item, i, on))
		_label(item, names[i], 15, Color.WHITE if on else DIM, Rect2(40, 8, 80, 22), BOLD if on else REGULAR)
		if on:
			nav_first = item

	var hero := Control.new()
	hero.clip_contents = true
	_place(page, hero, Rect2(146, 10, 500, 354))
	hero.draw.connect(_draw_art.bind(hero))
	var title := _label(hero, ui["title"], 42, Color("fff4dc"), Rect2(0, 22, 500, 56), SERIF)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("outline_size", 12)
	title.add_theme_color_override("font_outline_color", Color(1.0, 0.55, 0.25, 0.55))
	var blurb := _label(hero, ui["blurb"], 18, Color("fff4dc"), Rect2(0, 316, 500, 28), ITALIC)
	blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	blurb.add_theme_stylebox_override("normal", _box(Color(0.06, 0.03, 0.08, 0.72), 0))

	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 9)
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(page, side, Rect2(662, 10, 298, 354))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	side.add_child(chips)
	for text in ui["chips"]:
		var c := _label(chips, text, 11, Color("e9e2f2"), Rect2(), BOLD)
		c.add_theme_stylebox_override("normal", _box(Color("342e42"), 9, 9))
	var price := _label(side, ui["price"], 17, Color("241408"), Rect2(), BOLD)
	price.add_theme_stylebox_override("normal", _box(WARM, 16, 16))
	price.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

	review_card = PanelContainer.new()
	var card_style := _box(Color("23202e"), 10, 12)
	card_style.content_margin_top = 8
	card_style.content_margin_bottom = 10
	review_card.add_theme_stylebox_override("panel", card_style)
	side.add_child(review_card)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 4)
	review_card.add_child(rows)
	var head := HBoxContainer.new()
	rows.add_child(head)
	var face := VisualSpec.texture("ui/review_avatar")
	if face:
		var avatar := TextureRect.new()
		avatar.texture = face
		avatar.custom_minimum_size = Vector2(28, 28)
		avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		head.add_child(avatar)
	_label(head, ui["review_name"], 13, Color.WHITE, Rect2(), BOLD).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var stars := Control.new()
	stars.custom_minimum_size = Vector2(90, 18)
	head.add_child(stars)
	stars.draw.connect(func():
		for i in 5:
			var pts := PackedVector2Array()
			for p in 10:
				pts.append(Vector2(9 + i * 18, 9) + Vector2.from_angle(p * PI / 5 - PI / 2) * (8.0 if p % 2 == 0 else 3.5))
			stars.draw_colored_polygon(pts, WARM if i == 0 else Color("55505f")))
	var quote := _label(rows, ui["review_text"], 14, Color("d8d2e4"), Rect2(), ITALIC)
	quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quote.custom_minimum_size.x = 270

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(spacer)
	status = _label(side, "", 13, DIM, Rect2())
	bar = ProgressBar.new()
	bar.custom_minimum_size.y = 14
	bar.add_theme_font_size_override("font_size", 10)
	bar.add_theme_stylebox_override("background", _box(Color("2b2735"), 7))
	bar.add_theme_stylebox_override("fill", _box(WARM, 7))
	side.add_child(bar)
	button = Button.new()
	button.custom_minimum_size.y = 46
	button.add_theme_font_override("font", BOLD)
	button.add_theme_font_size_override("font_size", 17)
	UiStyle.style_button(button)
	button.add_theme_stylebox_override("disabled", _box(Color("2b2735"), 12))
	button.add_theme_color_override("font_disabled_color", DIM)
	button.pressed.connect(func(): download_pressed.emit())
	side.add_child(button)


## The midnight question and the "boring" screens.
func _build_prompts() -> void:
	var w := screen.size.x
	var ask := Control.new()
	ask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(screen, ask, Rect2(0, 36, w, 250))
	pages["ask"] = ask
	ask.draw.connect(func():  # an eerie warm glow behind the words
		for i in 14:
			ask.draw_circle(Vector2(w / 2, 150), 70 + i * 22, Color(1.0, 0.55, 0.22, 0.016)))
	big = _centred(ask, 29, Color("fff1de"), Rect2(30, 34, w - 60, 90), SERIF)
	sub = _centred(ask, 44, WARM, Rect2(30, 128, w - 60, 60), SERIF)
	tag = _centred(ask, 14, DIM, Rect2(30, 190, w - 60, 24), BOLD)
	tag.add_theme_font_override("font", _spaced(BOLD, 4))
	var boring := Control.new()
	boring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(screen, boring, Rect2(0, 36, w, 250))
	pages["boring"] = boring
	var text := _centred(boring, 30, Color("e9e4f0"), Rect2(100, 40, w - 200, 200), SERIF)
	text.name = "Text"
	text.add_theme_constant_override("line_spacing", 10)
	choice_slot = VBoxContainer.new()
	choice_slot.alignment = BoxContainer.ALIGNMENT_END
	choice_slot.add_theme_constant_override("separation", 14)
	choice_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(screen, choice_slot, Rect2((w - 520) / 2, 280, 520, 114))


# --- procedural art -----------------------------------------------------------------------------

func _draw_nav(c: Control, kind: int, on: bool) -> void:
	if on:
		c.draw_style_box(_box(Color("3a3148"), 10), Rect2(Vector2.ZERO, c.size))
	var col := WARM if on else DIM
	var o := Vector2(20, 19)
	match kind:
		0:  # featured: a diamond
			c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -9), o + Vector2(9, 0), o + Vector2(0, 9), o + Vector2(-9, 0)]), col)
		1:  # free: a tag
			c.draw_arc(o, 8, 0, TAU, 20, col, 2.0)
			c.draw_circle(o, 2.5, col)
		2:  # library: spines
			for i in 3:
				c.draw_rect(Rect2(o.x - 9 + i * 7, o.y - 9, 4, 18), col)
		_:  # settings: a cog
			c.draw_arc(o, 5, 0, TAU, 16, col, 3.0)
			for i in 6:
				var d := Vector2.from_angle(i * TAU / 6)
				c.draw_line(o + d * 6, o + d * 10, col, 3.0)


## Key art: peach sky, the sleeping sun, the Spire and sunflowers in silhouette.
func _draw_art(c: Control) -> void:
	var banner := VisualSpec.texture("ui/store_banner")
	if banner:
		var have := banner.get_size()
		var crop := c.size * minf(have.x / c.size.x, have.y / c.size.y)  # fill the space without squashing
		c.draw_texture_rect_region(banner, Rect2(Vector2.ZERO, c.size), Rect2((have - crop) / 2.0, crop))
		return
	var w := c.size.x
	var h := c.size.y
	var sky := PackedColorArray([Color("3b2350"), Color("3b2350"), Color("e98a6a"), Color("e98a6a")])
	c.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h * 0.55), Vector2(0, h * 0.55)]), sky)
	c.draw_polygon(PackedVector2Array([Vector2(0, h * 0.55), Vector2(w, h * 0.55), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([Color("e98a6a"), Color("e98a6a"), Color("ffcf7a"), Color("ffcf7a")]))
	var sun := Vector2(w * 0.3, h * 0.55)
	for i in 8:
		c.draw_circle(sun, 34 + i * 12, Color(1.0, 0.86, 0.55, 0.07))
	c.draw_circle(sun, 34, Color("ffe6ae"))
	for side in [-12.0, 12.0]:  # closed eyes
		c.draw_arc(sun + Vector2(side, -4), 6, 0.2, PI - 0.2, 8, Color("a5603f"), 2.0)
	var spire := Color("2a1538")
	var x := w * 0.72
	c.draw_colored_polygon(PackedVector2Array([Vector2(x - 26, h * 0.76), Vector2(x - 7, h * 0.42), Vector2(x, h * 0.2),
		Vector2(x + 7, h * 0.42), Vector2(x + 26, h * 0.76)]), spire)
	for side in [-1.0, 1.0]:
		c.draw_colored_polygon(PackedVector2Array([Vector2(x + side * 10, h * 0.56), Vector2(x + side * 34, h * 0.36), Vector2(x + side * 14, h * 0.64)]), spire)
	c.draw_colored_polygon(PackedVector2Array([Vector2(0, h * 0.74), Vector2(w * 0.3, h * 0.68), Vector2(w * 0.62, h * 0.76),
		Vector2(w, h * 0.7), Vector2(w, h), Vector2(0, h)]), Color("5a2f4a"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var flowers := [[24, 190, 30], [78, 245, 22], [120, 285, 16], [468, 172, 34], [420, 250, 24], [368, 292, 15], [210, 300, 13], [285, 305, 12]]
	for f in flowers:
		var head := Vector2(f[0], f[1])
		var r: float = f[2]
		var dark := Color("2b1426")
		c.draw_line(head, Vector2(head.x + rng.randf_range(-14, 14), h), dark, r * 0.18)
		for p in 12:
			var d := Vector2.from_angle(p * TAU / 12 + rng.randf() * 0.2)
			var side := d.orthogonal() * r * 0.24
			c.draw_colored_polygon(PackedVector2Array([head + side, head + d * r, head - side]), dark)
		c.draw_circle(head, r * 0.48, Color("4a2030"))


# --- small builders -----------------------------------------------------------------------------

func _place(parent: Node, c: Control, rect: Rect2) -> void:
	parent.add_child(c)
	c.position = rect.position
	c.size = rect.size


func _label(parent: Node, text: String, size: int, color: Color, rect: Rect2, font: Font = REGULAR) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	_place(parent, l, rect)
	return l


func _centred(parent: Node, size: int, color: Color, rect: Rect2, font: Font) -> Label:
	var l := _label(parent, "", size, color, rect, font)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = rect.size  # autowrap needs the width first
	return l


func _spaced(base: Font, spacing: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = base
	f.spacing_glyph = spacing
	return f


func _box(color: Color, radius: int, pad := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = 3 if pad else 0
	s.content_margin_bottom = 3 if pad else 0
	return s


func _panel(parent: Node, color: Color, radius: int, border: Color, width: int) -> Panel:
	var p := Panel.new()
	var s := _box(color, radius)
	s.border_color = border
	s.set_border_width_all(width)
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p
