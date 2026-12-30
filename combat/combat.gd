class_name Combat
extends Node
## One fight: the brothers vs a list of enemies (M4). Hands both sides a reference to itself, draws the fight
## HUD (health bars, controls, telegraph legend, hints), lets one enemy attack at a time, pauses during
## dialogue, and ends with ended(won): won = every enemy is out, lost = both brothers are knocked out.
## No game over here: whoever started the fight decides what losing means. Frees itself when done.

signal ended(won: bool)

const LEGEND := "[color=#%s]![/color] attack: block / parry / dodge    [color=#%s]?[/color] feint: don't block early    [color=#%s]!![/color] grab: dodge or hit it"
const CONTROLS := {
	"Amoras": "[b]Amoras[/b]  {light} jab-cross   {heavy} elbow (breaks guard)   {special} round kick   {grab} clinch & throw   {guard} block   {dodge} lean",
	"Momoras": "[b]Momoras[/b]  {light} spear jab   {heavy} charged thrust   {special} spear sweep   {grab} dash   {guard} parry (tap, on the hit)   {dodge} phase",
}

var brothers: Array = []
var enemies: Array = []
var hint := ""             # big centre hint set by the scene, e.g. "[I] Grab: throw it off Momoras!"
var done := false
var suspended := false     # a scripted beat is running: everyone waits, HUD hidden
var no_loss := false       # both brothers down doesn't end the fight (the scene picks them up)
var weak_at := 0           # when "Too weak" last popped up (ms)
var hold_attacks := false  # true: enemies circle but don't attack (a scripted beat is coming)
var ui: CanvasLayer
var bars := {}             # fighter -> [ProgressBar, Label]
var controls: RichTextLabel
var hint_box: PanelContainer
var hint_label: Label
var dialogue: Node  # the DialogueManager autoload (looked up at runtime so tests can compile this early)


func _init(bros: Array, foes: Array) -> void:
	brothers = bros
	enemies = foes


func _ready() -> void:
	dialogue = get_node("/root/DialogueManager")
	for b in brothers:
		b.combat = self
	for e in enemies:
		e.combat = self
	_build_ui()


func paused() -> bool:
	return done or suspended or dialogue.is_active() or get_tree().paused


## One enemy attacks at a time, so every telegraph can be read.
func may_attack(e: Node) -> bool:
	if hold_attacks:
		return false
	for other in enemies:
		if other != e and other.state in [Enemy.S.WINDUP, Enemy.S.LEAP]:
			return false
	return true


func anyone_latched() -> bool:
	return brothers.any(func(b): return b.state == Brother.S.LATCHED)


func _physics_process(_delta: float) -> void:
	if paused():
		return
	if enemies.all(func(e): return e.is_out()):
		finish(true)
	elif not no_loss and brothers.all(func(b): return b.is_out()):
		finish(false)


## Also called by a scene to end a fight that nobody can win (the Greywether).
func finish(won: bool) -> void:
	done = true
	for b in brothers:
		b.combat = null
	for e in enemies:
		e.combat = null
	ended.emit(won)
	queue_free()


## A small burst of particles where a hit lands.
func spark(pos: Vector3, color: Color, power := 1.0) -> void:
	Fx.burst(get_parent(), pos, color, power)
	Fx.pop(get_parent(), pos, color, 1.2 * power, 3.0, 0.15)


## "Too weak" floating up from an enemy that ordinary hits can't hurt.
func too_weak(pos: Vector3, text := "Too weak") -> void:
	if Time.get_ticks_msec() - weak_at < 700:
		return  # one at a time, or a combo turns into a wall of text
	weak_at = Time.get_ticks_msec()
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = 80
	l.outline_size = 24
	l.position = pos + Vector3(1.4, 0, 0)  # beside him, not over his face
	add_child(l)  # ours, so it goes when the fight does
	var t := l.create_tween().set_parallel()
	t.tween_property(l, "position:y", pos.y + 0.9, 0.9)
	t.tween_property(l, "modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN)
	t.tween_property(l, "outline_modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(l.queue_free)


func _process(_delta: float) -> void:
	ui.visible = not suspended and not dialogue.is_active()
	var you: Node = null
	for f in bars:
		bars[f][0].value = f.hp
		if f.has_meta("reserve"):  # a summon that isn't on the field has no bar
			bars[f][0].get_parent().visible = not f.is_out()
		if f in brothers:
			bars[f][1].text = (("P1  " if f.controlled else "P2  ") if Pad.coop() else "▶ " if f.controlled else "   ") + f.who
			if f.controlled:
				you = f
	if you:
		var lines := _controls_for(you, Pad.names())
		if Pad.coop():
			lines += "\n" + _controls_for(you.partner, Pad.names(Pad.p2))
		controls.text = lines + "\n" + LEGEND % ["red", "yellow", "blue"].map(func(k): return Enemy.telegraph(k)[1].to_html(false))
	if you and you.state == Brother.S.LATCHED:
		hint_label.text = "Mash any fight key to shake it off!"
	elif hint != "":
		hint_label.text = Pad.text(hint)
	elif brothers.any(func(b): return b.is_out()):
		hint_label.text = "Your brother is down. Keep going!"
	else:
		hint_label.text = ""
	hint_box.visible = hint_label.text != ""


func _controls_for(b: Brother, names: Dictionary) -> String:
	var line: String = CONTROLS[b.who] + ("" if Pad.coop() else "   {swap} swap")
	if b.awakened:
		line += "   [color=#ffd166]{surge} %s[/color]" % Brother.MOVES[b.who]["surge"]["name"]
	if get_node("/root/GameState").flags.get("dreamflower", false):
		line += "   [color=#%s]{heal} Dreamflower[/color]" % VisualSpec.color("ui.success", Color("a8f0c6")).to_html(false)
	return line.format(names)


func _build_ui() -> void:
	ui = CanvasLayer.new()
	ui.layer = 7
	add_child(ui)
	var left := VBoxContainer.new()
	left.anchor_top = 1.0
	left.anchor_bottom = 1.0
	left.offset_left = 40
	left.offset_top = -190
	ui.add_child(left)
	for b in brothers:
		left.add_child(_bar_row(b, b.who, b.max_hp, VisualSpec.color("combat.health_" + b.who.to_lower(), Color("ff7a2e") if b.who == "Amoras" else Color("7c5cff")), 260))
	var right := VBoxContainer.new()
	right.anchor_left = 1.0
	right.anchor_right = 1.0
	right.offset_left = -370
	right.offset_top = 84
	ui.add_child(right)
	for e in enemies:
		if e.has_meta("no_bar"):  # a reflection: a bar would tell which one is real
			continue
		right.add_child(_bar_row(e, e.kind, e.max_hp, VisualSpec.color("combat.health_enemy", Color("f3e3c3") if e.kind == "Tallow" else Color("a7a39d")), 200))

	controls = RichTextLabel.new()
	controls.bbcode_enabled = true
	controls.fit_content = true
	controls.scroll_active = false
	controls.add_theme_font_size_override("normal_font_size", 14)
	controls.add_theme_font_size_override("bold_font_size", 14)
	controls.add_theme_constant_override("outline_size", 5)
	controls.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	controls.anchor_top = 1.0
	controls.anchor_bottom = 1.0
	controls.anchor_right = 1.0
	controls.offset_left = 40
	controls.offset_right = -40
	controls.offset_top = -100
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(controls)

	hint_box = PanelContainer.new()
	hint_box.add_theme_stylebox_override("panel", UiStyle.pill())
	hint_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hint_box)
	hint_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	hint_box.offset_top = 24  # above the enemies' telegraphs
	hint_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint_label = Label.new()
	hint_label.add_theme_font_size_override("font_size", 25)
	hint_label.add_theme_color_override("font_color", UiStyle.GOLD)
	hint_box.add_child(hint_label)


func _bar_row(f: Node, title: String, max_value: float, color: Color, width: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = title
	label.custom_minimum_size.x = 150 if f in enemies else 110  # "Porcelain Queen"
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	var bar := ProgressBar.new()
	bar.max_value = max_value
	bar.value = max_value
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(width, 16)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg := StyleBoxFlat.new()
	bg.bg_color = UiStyle.INK
	bg.set_corner_radius_all(8)
	bg.set_expand_margin_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(6)
	fill.border_width_top = 4  # a lighter edge on top, so the bar looks round
	fill.border_color = color.lightened(0.3)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	row.add_child(label)
	row.add_child(bar)
	bars[f] = [bar, label]
	return row
