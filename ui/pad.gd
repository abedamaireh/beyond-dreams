class_name Pad
extends RefCounted
## Everything about devices: the walking / menu actions, which kind of device was used last (so prompts name the right
## button), rumble, and which controller belongs to player 2. Fight actions are in combat/brother.gd (KEYS and PADS).
## Solo: every device plays the controlled brother. Co-op: `p2` is Momoras's controller, everything else is player 1.

const NAMES := {
	"keys": {"light": "J / LMB", "heavy": "K / RMB", "special": "L", "grab": "I", "guard": "Shift", "dodge": "O",
		"surge": "U", "heal": "H", "swap": "Q", "interact": "E", "again": "R"},
	"xbox": {"light": "X", "heavy": "Y", "special": "RB", "grab": "A", "guard": "LT", "dodge": "B",
		"surge": "RT", "heal": "D-pad up", "swap": "LB", "interact": "A", "again": "A"},
	"playstation": {"light": "Square", "heavy": "Triangle", "special": "R1", "grab": "Cross", "guard": "L2",
		"dodge": "Circle", "surge": "R2", "heal": "D-pad up", "swap": "L1", "interact": "Cross", "again": "Cross"},
}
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


## Called with every event (DialogueManager._input), so prompts can follow the device in use.
static func note(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		if event.device != p2:
			using = true
			last_device = event.device
	elif event is InputEventKey or event is InputEventMouseButton:
		using = false


static func pads() -> Array:
	return Input.get_connected_joypads() + pretend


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
	return Input.is_physical_key_pressed(KEY_SHIFT) \
		or _player1_pads().any(func(d): return Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT) > 0.4)


static func skip_held() -> bool:
	return Input.is_physical_key_pressed(KEY_TAB) \
		or pads().any(func(d): return Input.is_joy_button_pressed(d, JOY_BUTTON_BACK))


static func names(device := -1) -> Dictionary:
	if device < 0:
		if not using:
			return NAMES["keys"]
		device = last_device
	var called := Input.get_joy_name(device).to_lower()
	for word in ["playstation", "ps3", "ps4", "ps5", "dualsense", "dualshock", "sony"]:
		if word in called:
			return NAMES["playstation"]
	return NAMES["xbox"]


## A hint written with keyboard keys, for the device in use.
static func text(hint: String) -> String:
	if coop():
		hint = hint.replace("[Q]  Swap to ", "")  # both brothers have a player: it's their job
	if not using:
		return hint
	var n := names()
	for key in HINT_KEYS:
		hint = hint.replace(key, "[%s]" % n[HINT_KEYS[key]])
	return hint


static func rumble(second_player: bool, weak: float, strong: float, seconds: float) -> void:
	if not rumble_on:
		return
	if second_player:
		Input.start_joy_vibration(p2, weak, strong, seconds)
	elif using:
		Input.start_joy_vibration(last_device, weak, strong, seconds)
