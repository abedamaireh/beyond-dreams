class_name UiStyle
extends RefCounted
## The game's UI look in one place: warm dark panels, rounded corners, one accent colour per speaker or card.

static var INK := VisualSpec.color("ui.panel_bg", Color(0.11, 0.085, 0.12, 0.9))
static var CREAM := VisualSpec.color("ui.text", Color("fff3e2"))
static var GOLD := VisualSpec.color("ui.accent", Color("ffcf8a"))
static var _theme: Theme
static var _title: FontVariation


## Dark or cream text, whichever can be read on `back` (name badges, lit buttons).
static func text_on(back: Color) -> Color:
	return Color("2a1c1a") if back.get_luminance() > 0.45 else Color("fff3e2")


## A ThemeResource from the spec's "ui" for a layer's top Control: what has no override of its own picks it up.
## Without a spec nothing is assigned.
static func adopt(c: Control) -> void:
	if VisualSpec.ui_spec().is_empty():
		return
	if _theme == null:
		_theme = Theme.new()
		_theme.set_stylebox("panel", "PanelContainer", panel())
		_theme.set_color("font_color", "Label", CREAM)
		_theme.set_color("default_color", "RichTextLabel", CREAM)
		var button := Button.new()
		style_button(button)
		for state in ["normal", "hover", "focus", "pressed"]:
			_theme.set_stylebox(state, "Button", button.get_theme_stylebox(state))
		_theme.set_color("font_color", "Button", CREAM)
		button.free()
	c.theme = _theme


static func panel(accent := Color(1, 0.85, 0.65, 0.22), radius := 18, margin := Vector2(26, 18)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = INK
	s.set_corner_radius_all(radius)
	s.corner_detail = 10
	s.set_border_width_all(2)
	s.border_color = VisualSpec.color("ui.panel_border", accent) if accent.a < 0.5 else accent  # the quiet borders
	s.content_margin_left = margin.x
	s.content_margin_right = margin.x
	s.content_margin_top = margin.y
	s.content_margin_bottom = margin.y
	s.shadow_color = VisualSpec.color("ui.panel_glow", Color(0, 0, 0, 0.3))
	s.shadow_size = 10
	s.shadow_offset = Vector2(0, 4)
	return s


static func pill() -> StyleBoxFlat:
	return panel(Color(1, 0.81, 0.54, 0.6), 22, Vector2(22, 7))


## Titles: the display serif, spaced out. Everything else uses Inter (project setting gui/theme/custom_font).
static func title_font() -> FontVariation:
	if _title == null:
		_title = FontVariation.new()
		_title.base_font = load("res://fonts/DroidSerif-Bold.ttf")
		_title.spacing_glyph = 5
	return _title


## The speaker's name badge: filled with their colour.
static func badge(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(12)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 2
	s.content_margin_bottom = 3
	return s


## A choice: lights up and grows a little on hover or focus, dips when pressed.
static func style_button(b: Button) -> void:
	var normal := panel(Color(1, 0.85, 0.65, 0.3), 12, Vector2(18, 10))
	normal.bg_color = VisualSpec.color("ui.button_bg", Color("3a2c38"))
	normal.shadow_size = 0
	var lit := normal.duplicate()
	lit.bg_color = VisualSpec.color("ui.button_focus", GOLD)
	lit.border_color = CREAM
	var pressed := lit.duplicate()
	pressed.bg_color = VisualSpec.color("ui.button_focus", Color("e8a95c"))
	for state in [["normal", normal], ["hover", lit], ["focus", lit], ["pressed", pressed]]:
		b.add_theme_stylebox_override(state[0], state[1])
	b.add_theme_color_override("font_color", CREAM)
	for state in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, text_on(lit.bg_color))
	var grow := func(to: float):
		b.pivot_offset = b.size / 2.0
		b.create_tween().tween_property(b, "scale", Vector2.ONE * to, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	b.mouse_entered.connect(b.grab_focus)  # mouse and keyboard share one highlight
	b.focus_entered.connect(func():
		grow.call(1.02)
		Fx.sfx("hover", -12.0))
	b.pressed.connect(func(): Fx.sfx("confirm", -11.0))
	b.focus_exited.connect(grow.bind(1.0))
	b.button_down.connect(grow.bind(0.97))


## A small card with a coloured edge: a heading and a text. The text Label is in its meta "label".
static func card(heading: String, accent: Color, font_size: int) -> PanelContainer:
	var box := PanelContainer.new()
	var s := panel(accent, 10, Vector2(16, 8))
	s.set_border_width_all(0)
	s.border_width_left = 5
	box.add_theme_stylebox_override("panel", s)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 0)
	box.add_child(rows)
	var top := Label.new()
	top.text = heading
	top.add_theme_font_size_override("font_size", 13)
	top.add_theme_color_override("font_color", accent)
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", CREAM)
	rows.add_child(top)
	rows.add_child(label)
	box.set_meta("label", label)
	return box


## Slides a card in from the side it rests on, 36 px in from the edge (the right edge in Arabic).
static func slide_in(c: Control) -> void:
	c.reset_size()  # shrink back if the new text is shorter
	var x := c.get_viewport_rect().size.x - 36.0 - c.size.x if Lang.arabic() else 36.0
	c.position.x = x - 70.0
	c.modulate.a = 0.0
	var t := c.create_tween().set_parallel()
	t.tween_property(c, "modulate:a", 1.0, 0.45)
	t.tween_property(c, "position:x", x, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
