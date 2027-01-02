extends Node
## Touch, keyboard and controller, all turned into the same few values.

signal device_changed

var device := "keys"
var touch_move := Vector2.ZERO
var touch_look := Vector2.ZERO
var touch_gas := 0.0
var touch_brake := 0.0
var touch_sprint := false
var mouse_look := Vector2.ZERO
var held := {}
var bot := false
var bot_move := Vector2.ZERO
var bot_run := false
var bot_sprint := false
var bot_gas := 0.0
var bot_brake := 0.0

const KEYS := {
	"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN],
	"run": [KEY_SHIFT], "act": [KEY_E, KEY_SPACE], "switch": [KEY_TAB], "sense": [KEY_Q], "pause": [KEY_ESCAPE], "map": [KEY_M],
	"pick1": [KEY_1], "pick2": [KEY_2], "pick3": [KEY_3], "pick4": [KEY_4], "pick5": [KEY_5], "pick6": [KEY_6], "pick7": [KEY_7], "pick8": [KEY_8],
}
const PAD := {"act": JOY_BUTTON_A, "switch": JOY_BUTTON_Y, "sense": JOY_BUTTON_LEFT_SHOULDER, "run": JOY_BUTTON_LEFT_STICK, "pause": JOY_BUTTON_START, "map": JOY_BUTTON_BACK}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("mobile"):
		device = "touch"
	for a: String in KEYS:
		InputMap.add_action(a, 0.3)
		for k: Key in KEYS[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
		if PAD.has(a):
			var b := InputEventJoypadButton.new()
			b.button_index = PAD[a]
			InputMap.action_add_event(a, b)


func _input(e: InputEvent) -> void:
	var d := device
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		d = "touch"
	elif e is InputEventKey or (e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION and e.relative.length() > 2.0):
		d = "keys"
	elif e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4):
		d = "pad"
	if d != device:
		device = d
		device_changed.emit()
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		mouse_look += e.relative


func axis(a: JoyAxis) -> float:
	var v := Input.get_joy_axis(0, a)
	return 0.0 if absf(v) < 0.15 else v


func move() -> Vector2:
	if bot:
		return bot_move
	var v := touch_move + Input.get_vector("left", "right", "up", "down") + Vector2(axis(JOY_AXIS_LEFT_X), axis(JOY_AXIS_LEFT_Y))
	return v.limit_length(1.0)


func running() -> bool:
	return bot_run if bot else move().length() > 0.7


func sprinting() -> bool:
	return bot_sprint if bot else touch_sprint or Input.is_action_pressed("run")


func gas() -> float:
	if bot:
		return bot_gas
	return clampf(touch_gas + Input.get_action_strength("up") + axis(JOY_AXIS_TRIGGER_RIGHT), 0.0, 1.0)


func brake() -> float:
	if bot:
		return bot_brake
	return clampf(touch_brake + Input.get_action_strength("down") + axis(JOY_AXIS_TRIGGER_LEFT), 0.0, 1.0)


## Camera turn in radians since the last call.
func take_look(delta: float) -> Vector2:
	var s: float = Settings.values.camera_speed
	var v := mouse_look * 0.0026 + touch_look * 0.0052 + Vector2(axis(JOY_AXIS_RIGHT_X), axis(JOY_AXIS_RIGHT_Y)) * 2.6 * delta
	mouse_look = Vector2.ZERO
	touch_look = Vector2.ZERO
	if Settings.values.invert:
		v.y = -v.y
	return v * s


func press(a: String, on: bool) -> void:
	held[a] = on


func down(a: String) -> bool:
	return held.get(a, false) or (not bot and Input.is_action_pressed(a))


func key_name(a: String) -> String:
	if device == "pad":
		return {"act": "A", "switch": "Y", "sense": "LB", "map": "Back"}.get(a, "")
	return {"act": "E", "switch": "Tab", "sense": "Q", "map": "M"}.get(a, "")


signal action(name: String)


func tap(a: String) -> void:
	action.emit(a)


func _unhandled_input(e: InputEvent) -> void:
	if get_tree().paused and not e.is_action_pressed("pause") and not e.is_action_pressed("map"):
		return
	for a: String in KEYS:
		if not a in ["left", "right", "up", "down", "run"] and e.is_action_pressed(a, false, true):
			action.emit(a)
