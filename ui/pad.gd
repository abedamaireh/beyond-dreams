class_name Pad
extends RefCounted
## Everything about devices: the walking / menu actions, which kind of device was used last (so prompts name the right
## button), rumble, and which controller belongs to player 2. Fight buttons are DEFAULTS plus `binds`.
## Solo: every device plays the controlled brother. Co-op: `p2` is Momoras's controller, everything else is player 1.

## The fight actions ("fight_light", ...) and what they start out on. A binding is "key:", "mouse:", "joy:" or "axis:"
## and Godot's code. Changes made on the Controls page are in `binds` and saved with the settings.
const DEFAULTS := {
	"keys": {"light": ["key:74", "mouse:1"], "heavy": ["key:75", "mouse:2"], "special": ["key:76"], "grab": ["key:73"],
		"guard": ["key:4194325"], "dodge": ["key:79"], "surge": ["key:85"], "heal": ["key:72"], "swap": ["key:81", "key:4194306"]},
	"pad": {"light": ["joy:2"], "heavy": ["joy:3"], "special": ["joy:10"], "grab": ["joy:0"], "guard": ["axis:4"],
		"dodge": ["joy:1"], "surge": ["axis:5"], "heal": ["joy:11"], "swap": ["joy:9"]},
}
const PAD_NAMES := {
	"xbox": {"joy:0": "A", "joy:1": "B", "joy:2": "X", "joy:3": "Y", "joy:7": "LS", "joy:8": "RS", "joy:9": "LB", "joy:10": "RB",
		"joy:11": "D-pad up", "joy:12": "D-pad down", "axis:4": "LT", "axis:5": "RT"},
	"playstation": {"joy:0": "Cross", "joy:1": "Circle", "joy:2": "Square", "joy:3": "Triangle", "joy:7": "L3", "joy:8": "R3",
		"joy:9": "L1", "joy:10": "R1", "joy:11": "D-pad up", "joy:12": "D-pad down", "axis:4": "L2", "axis:5": "R2"},
}
## Keys that walk, talk, jump, zoom or pause: a fight action can't take them.
const TAKEN := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_E, KEY_SPACE, KEY_ENTER, KEY_BACKSPACE,
	KEY_EQUAL, KEY_MINUS, KEY_M]
## The key as written in hints ("[U]  Hearth Surge") -> the action it stands for.
const HINT_KEYS := {"[E]": "interact", "[U]": "surge", "[I]": "grab", "[Q]": "swap", "[H]": "heal", "[L]": "special",
	"[O]": "dodge", "[Shift]": "guard", "[R]": "again"}
const STICK_DEADZONE := 0.22
const LOOK_SPEED := 2.6       # radians per second at full tilt

static var using := false     # the last input came from a controller
static var last_device := 0
static var p2 := -1           # player 2's controller, -1 = solo
static var rumble_on := true
static var pretend: Array = []  # controllers the tests plug in
static var real := true         # the tests ignore whatever is plugged into this computer
static var binds := {"keys": {}, "pad": {}}  # action -> binding, only the changed ones
static var sensitivity := 1.0
static var invert_y := false
static var zoom := 1.0        # times the camera's distance
static var settings_path := "user://settings.cfg"  # the tests write somewhere else


static func setup() -> void:
	if InputMap.has_action("move_up"):
		return
	for a in ["move_up", "move_down", "move_left", "move_right"]:
		InputMap.add_action(a)
	for pair in [["move_up", KEY_W], ["move_up", KEY_UP], ["move_down", KEY_S], ["move_down", KEY_DOWN],
			["move_left", KEY_A], ["move_left", KEY_LEFT], ["move_right", KEY_D], ["move_right", KEY_RIGHT]]:
		var e := InputEventKey.new()
		e.physical_keycode = pair[1]
		InputMap.action_add_event(pair[0], e)
	var a_button := InputEventJoypadButton.new()  # Godot only gives ui_accept keys: without this no menu or line can be confirmed
	a_button.device = -1
	a_button.button_index = JOY_BUTTON_A
	InputMap.action_add_event("ui_accept", a_button)
	for pair in [["zoom_in", "mouse:4"], ["zoom_in", "key:%d" % KEY_EQUAL], ["zoom_in", "joy:14"],
			["zoom_out", "mouse:5"], ["zoom_out", "key:%d" % KEY_MINUS], ["zoom_out", "joy:13"]]:
		if not InputMap.has_action(pair[0]):
			InputMap.add_action(pair[0])
		InputMap.action_add_event(pair[0], event_for(pair[1]))
	apply_binds()


# --- bindings -------------------------------------------------------------------------------------------

static func apply_binds() -> void:
	for a in DEFAULTS["keys"]:
		var action: String = "fight_" + a
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)
		else:
			InputMap.add_action(action, 0.4)
		for kind in DEFAULTS:
			for code in bound(kind, a):
				InputMap.action_add_event(action, event_for(code))


## The bindings of an action on the keyboard and mouse ("keys") or a controller ("pad").
static func bound(kind: String, a: String) -> Array:
	return [binds[kind][a]] if binds[kind].has(a) else DEFAULTS[kind][a]


## Puts an action on a new button. If another action was on it, the two trade places.
static func rebind(kind: String, a: String, code: String) -> void:
	for other in DEFAULTS[kind]:
		if other != a and code in bound(kind, other):
			binds[kind][other] = bound(kind, a)[0]
	binds[kind][a] = code
	apply_binds()


## Only takes over saved bindings that make sense, each button once.
static func load_binds(from: Dictionary) -> void:
	binds = {"keys": {}, "pad": {}}
	for kind in binds:
		var wanted: Variant = from.get(kind, {})
		if wanted is Dictionary:
			for a in wanted:
				if DEFAULTS[kind].has(a) and wanted[a] is String and event_for(wanted[a]) != null:
					binds[kind][a] = wanted[a]
		var seen := []
		for a in DEFAULTS[kind]:
			for code in bound(kind, a):
				if code in seen:
					binds[kind] = {}  # two actions on one button: a damaged file
				seen.append(code)
	apply_binds()


static func event_for(code: String) -> InputEvent:
	var number := code.get_slice(":", 1).to_int()
	var e: InputEvent
	match code.get_slice(":", 0):
		"key":
			e = InputEventKey.new()
			e.physical_keycode = number
		"mouse":
			e = InputEventMouseButton.new()
			e.button_index = number
		"joy":
			e = InputEventJoypadButton.new()
			e.button_index = number
		"axis":
			e = InputEventJoypadMotion.new()
			e.axis = number
			e.axis_value = 1.0
		_:
			return null
	e.device = -1  # any keyboard, mouse or controller
	return e


## The binding a press stands for on the Controls page, or "" if it can't be used.
static func code_of(event: InputEvent, kind: String) -> String:
	if kind == "keys":
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode not in TAKEN:
			return "key:%d" % event.physical_keycode
		if event is InputEventMouseButton and event.pressed and event.button_index not in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			return "mouse:%d" % event.button_index
	elif event is InputEventJoypadButton and event.pressed and PAD_NAMES["xbox"].has("joy:%d" % event.button_index):
		return "joy:%d" % event.button_index
	elif event is InputEventJoypadMotion and event.axis_value > 0.6 and event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		return "axis:%d" % event.axis
	return ""


static func code_name(code: String, family := "xbox") -> String:
	var number := code.get_slice(":", 1).to_int()
	if code.begins_with("key:"):
		return OS.get_keycode_string(number)
	if code.begins_with("mouse:"):
		return {1: "LMB", 2: "RMB", 3: "MMB"}.get(number, "Mouse %d" % number)
	return PAD_NAMES[family].get(code, code)


# --- camera ---------------------------------------------------------------------------------------------

## A turn of the camera, with the player's sensitivity and up / down preference.
static func turned(by: Vector2) -> Vector2:
	return Vector2(by.x, -by.y if invert_y else by.y) * sensitivity


static func zoom_by(step: float) -> void:
	zoom = clampf(zoom + step, 0.55, 1.7)


## Called with every event (DialogueManager._input), so prompts can follow the device in use.
static func note(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		if event.device != p2:
			using = true
			last_device = event.device
	elif event is InputEventKey or event is InputEventMouseButton:
		using = false


static func pads() -> Array:
	return (Input.get_connected_joypads() if real else []) + pretend


## A controller was plugged in or pulled out (connected by DialogueManager: a lambda here outlives the script and crashes on quit).
static func connection_changed(device: int, connected: bool) -> void:
	if not connected and device == p2:
		p2 = -1  # the AI takes Momoras over again


static func is_pad(event: InputEvent) -> bool:
	return event is InputEventJoypadButton or event is InputEventJoypadMotion


static func pressed(event: InputEvent, button: JoyButton) -> bool:
	return event is InputEventJoypadButton and event.pressed and event.button_index == button


static func is_p2(event: InputEvent) -> bool:
	return p2 >= 0 and is_pad(event) and event.device == p2


static func coop() -> bool:
	return p2 >= 0


## Two players on or off. With one controller, player 1 keeps the keyboard; with more, player 2 gets the last one.
static func toggle_coop() -> bool:
	if coop():
		p2 = -1
		return true
	var all := pads()
	if all.is_empty():
		return false
	p2 = all[-1]
	if last_device == p2:
		using = false
	return true


static func _player1_pads() -> Array:
	return pads().filter(func(d): return d != p2)


static func _stick(device: int, x: JoyAxis, y: JoyAxis) -> Vector2:
	var v := Vector2(Input.get_joy_axis(device, x), Input.get_joy_axis(device, y))
	var size := v.length()
	return Vector2.ZERO if size < STICK_DEADZONE else v / size * minf((size - STICK_DEADZONE) / (0.95 - STICK_DEADZONE), 1.0)


static func walk(second_player := false) -> Vector2:
	if second_player:
		return _stick(p2, JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	for d in _player1_pads():
		v += _stick(d, JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	return v.limit_length(1.0)


static func look() -> Vector2:
	var v := Vector2.ZERO
	for d in _player1_pads():
		v += _stick(d, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	return v.limit_length(1.0)


## Space, or the bottom face button of player 1 (`second_player`: of player 2).
static func jump_held(second_player := false) -> bool:
	if second_player:
		return Input.is_joy_button_pressed(p2, JOY_BUTTON_A)
	return Input.is_physical_key_pressed(KEY_SPACE) or _player1_pads().any(func(d): return Input.is_joy_button_pressed(d, JOY_BUTTON_A))


static func guard_held() -> bool:
	if not coop():
		return Input.is_action_pressed("fight_guard")
	for code in bound("keys", "guard") + bound("pad", "guard"):
		var number: int = code.get_slice(":", 1).to_int()
		if code.begins_with("key:") and Input.is_physical_key_pressed(number) \
				or code.begins_with("mouse:") and Input.is_mouse_button_pressed(number) \
				or code.begins_with("joy:") and _player1_pads().any(func(d): return Input.is_joy_button_pressed(d, number)) \
				or code.begins_with("axis:") and _player1_pads().any(func(d): return Input.get_joy_axis(d, number) > 0.4):
			return true
	return false


static func skip_held() -> bool:
	return Input.is_physical_key_pressed(KEY_TAB) \
		or pads().any(func(d): return Input.is_joy_button_pressed(d, JOY_BUTTON_BACK))


## Action -> what its button is called, for the device in use or a given controller.
static func names(device := -1) -> Dictionary:
	if device < 0:
		if not using:
			return key_names()
		device = last_device
	var called := Input.get_joy_name(device).to_lower()
	var family := "xbox"
	for word in ["playstation", "ps3", "ps4", "ps5", "dualsense", "dualshock", "sony"]:
		if word in called:
			family = "playstation"
	var out := {"interact": code_name("joy:0", family), "again": code_name("joy:0", family)}
	for a in DEFAULTS["pad"]:
		out[a] = " / ".join(bound("pad", a).map(func(c): return code_name(c, family)))
	return out


static func key_names() -> Dictionary:
	var out := {"interact": "E", "again": "R"}
	for a in DEFAULTS["keys"]:
		out[a] = " / ".join(bound("keys", a).map(func(c): return code_name(c)))
	return out


## A hint written with keyboard keys, for the device in use.
static func text(hint: String) -> String:
	hint = Lang.t(hint)
	if coop():
		hint = hint.replace("[Q]  Swap to ", "").replace("[Q]  بدّل إلى ", "")  # both brothers have a player: it's their job
	var n := names()
	for key in HINT_KEYS:  # two passes: after a swap of U and I the second would undo the first
		hint = hint.replace(key, "[<%s>]" % HINT_KEYS[key])
	for action in n:
		hint = hint.replace("[<%s>]" % action, "[%s]" % n[action].get_slice(" / ", 0))
	return hint


static func rumble(second_player: bool, weak: float, strong: float, seconds: float) -> void:
	if not rumble_on:
		return
	if second_player:
		Input.start_joy_vibration(p2, weak, strong, seconds)
	elif using:
		Input.start_joy_vibration(last_device, weak, strong, seconds)
