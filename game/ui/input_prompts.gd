# The keys the HUD shows (card #103, docs/hud.md, sections 5 and 6): the name of
# an action for the device that sent the last event, keyboard and mouse or a
# controller, read from the InputMap each time, so a key moved in the options is
# told right. The screens only ask this module; none of them names a key.
#
# One node of it lives in Main and watches every event, even in the pause: a key
# or a click is the keyboard, a controller's button or an axis past the dead zone
# is the controller. When the device changes, every node of the GROUP is told,
# and redraws its keys. The game starts on the keyboard. The device is kept in a
# static variable, not in an autoload (docs/arquitetura.md, section 15): it is
# the screen's, never the run's, and a scene tested alone reads the keyboard.
#
# On the keyboard the name is the key's label on the player's layout (on AZERTY,
# W A S D reads Z Q S D); the keys that are no letter (Space, Escape, Enter,
# the arrows) and the mouse are translation keys. On a controller the names are
# the Xbox ones for any pad (A, B, X, Y, LB, RB, LT, RT, View, Start), what is
# printed on the pad, and the sticks and the d-pad are translation keys.
# Left out on purpose: the PlayStation names by Input.get_joy_name, until there
# is art for the pad's icons (docs/hud.md, section 6); a mouse that only moves,
# which a player on a controller jostles without meaning to.
class_name InputPrompts
extends Node

enum Device { KEYBOARD, PAD }

## The nodes told when the device changes, through DEVICE_CHANGED.
const GROUP := &"input_prompts"
const DEVICE_CHANGED := &"_on_input_device_changed"
## How far any axis must go to count as the controller in use. Not an action's
## dead zone (each action has its own in project.godot): a stick resting a
## little off its middle must not take the HUD from a player on the keyboard.
const AXIS_DEAD_ZONE := 0.5
## The intentions of two axes (docs/arquitetura.md, section 11), each made of
## four actions, named as one.
const MOVE: Array[StringName] = [&"move_forward", &"move_left", &"move_back", &"move_right"]
const LOOK: Array[StringName] = [&"look_up", &"look_left", &"look_down", &"look_right"]
const HOOK_AIM: Array[StringName] = [&"hook_aim_up", &"hook_aim_left", &"hook_aim_down", &"hook_aim_right"]

const PAD_BUTTONS := {
	JOY_BUTTON_A: "A",
	JOY_BUTTON_B: "B",
	JOY_BUTTON_X: "X",
	JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "View",
	JOY_BUTTON_START: "Start",
	JOY_BUTTON_LEFT_SHOULDER: "LB",
	JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_LEFT_STICK: "LS",
	JOY_BUTTON_RIGHT_STICK: "RS",
}
## The pad's buttons named by words, not by what is printed on them; arrows are
## not in the font (review of #103).
const PAD_BUTTON_KEYS := {
	JOY_BUTTON_DPAD_UP: "ui.key.dpad_up",
	JOY_BUTTON_DPAD_DOWN: "ui.key.dpad_down",
	JOY_BUTTON_DPAD_LEFT: "ui.key.dpad_left",
	JOY_BUTTON_DPAD_RIGHT: "ui.key.dpad_right",
}
const PAD_TRIGGERS := {JOY_AXIS_TRIGGER_LEFT: "LT", JOY_AXIS_TRIGGER_RIGHT: "RT"}
const LEFT_STICK_KEY := "ui.key.left_stick"
const RIGHT_STICK_KEY := "ui.key.right_stick"
const MOUSE_KEY := "ui.key.mouse"
const MOUSE_BUTTON_KEYS := {
	MOUSE_BUTTON_LEFT: "ui.key.click",
	MOUSE_BUTTON_RIGHT: "ui.key.right_click",
}
## The keys that are no letter nor number: the engine names them in English
## (docs/arquitetura.md, section 10: every text a player reads is a key).
const KEY_NAME_KEYS := {
	KEY_SPACE: "ui.key.space",
	KEY_ESCAPE: "ui.key.escape",
	KEY_ENTER: "ui.key.enter",
	KEY_KP_ENTER: "ui.key.enter",
	KEY_TAB: "ui.key.tab",
	KEY_SHIFT: "ui.key.shift",
	KEY_CTRL: "ui.key.ctrl",
	KEY_ALT: "ui.key.alt",
	KEY_BACKSPACE: "ui.key.backspace",
	KEY_UP: "ui.key.up",
	KEY_DOWN: "ui.key.down",
	KEY_LEFT: "ui.key.left",
	KEY_RIGHT: "ui.key.right",
}

## The device whose keys the HUD shows.
static var device := Device.KEYBOARD


func _init() -> void:
	# The pause stops the tree; a player who picks up the controller there must
	# see its buttons in the list of controls.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	note(event, get_tree())


## Takes the device from this event; when it changed, tells every node of the
## GROUP in this tree. Answers whether it changed.
static func note(event: InputEvent, tree: SceneTree) -> bool:
	var from := device_of(event)
	if from < 0 or from == device:
		return false
	device = from as Device
	if tree != null:
		tree.call_group(GROUP, DEVICE_CHANGED)
	return true


## The device this event comes from, or -1 when it tells nothing (a mouse that
## only moves, a key let go, an axis resting in its dead zone).
static func device_of(event: InputEvent) -> int:
	if event is InputEventKey or event is InputEventMouseButton:
		return Device.KEYBOARD if event.is_pressed() else -1
	if event is InputEventJoypadButton:
		return Device.PAD if event.is_pressed() else -1
	if event is InputEventJoypadMotion:
		return Device.PAD if absf((event as InputEventJoypadMotion).axis_value) >= AXIS_DEAD_ZONE else -1
	return -1


## The name of this action for the device in use, or "" when the device has
## nothing for it.
static func name_of(action: StringName) -> String:
	return name_for(action, device)


## The name of this action for this device, or "" when it has nothing for it.
## The intentions of two axes take their four actions (MOVE, LOOK, HOOK_AIM).
static func name_for(action: StringName, on: Device) -> String:
	match action:
		&"move":
			return _name_of_axes(MOVE, on)
		&"look":
			return _name_of_axes(LOOK, on)
		&"hook_aim":
			return _name_of_axes(HOOK_AIM, on)
	if not InputMap.has_action(action):
		return ""
	var events := InputMap.action_get_events(action)
	if on == Device.KEYBOARD:
		# A key before a click: "E" says more than "Click" for interact, whose
		# click is the one that lands on what the cursor points at.
		for event: InputEvent in events:
			if event is InputEventKey:
				return key_name(event as InputEventKey)
		for event: InputEvent in events:
			if event is InputEventMouseButton:
				return _mouse_name((event as InputEventMouseButton).button_index)
		return ""
	for event: InputEvent in events:
		var name := pad_name(event)
		if name != "":
			return name
	return ""


## The name of a key on the player's layout.
static func key_name(key: InputEventKey) -> String:
	var code := key.keycode
	# With no display (the tests run headless) there is no layout to ask.
	if code == KEY_NONE and DisplayServer.get_name() != "headless":
		code = DisplayServer.keyboard_get_label_from_physical(key.physical_keycode)
	if code == KEY_NONE:
		code = key.physical_keycode
	if KEY_NAME_KEYS.has(code):
		return TranslationServer.translate(KEY_NAME_KEYS[code])
	return OS.get_keycode_string(code)


# Four keys are named one by one ("W A S D"); four mouse or stick directions
# are one mouse or one stick.
static func _name_of_axes(actions: Array[StringName], on: Device) -> String:
	if on == Device.PAD:
		for action: StringName in actions:
			for event: InputEvent in InputMap.action_get_events(action):
				var motion := event as InputEventJoypadMotion
				if motion != null:
					return TranslationServer.translate(LEFT_STICK_KEY if motion.axis <= JOY_AXIS_LEFT_Y else RIGHT_STICK_KEY)
		return ""
	var keys := PackedStringArray()
	for action: StringName in actions:
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventKey:
				keys.append(key_name(event as InputEventKey))
				break
	if keys.size() == actions.size():
		return " ".join(keys)
	# The looks have no key: the mouse turns the eyes and aims the hook.
	return TranslationServer.translate(MOUSE_KEY) if keys.is_empty() else ""


static func _mouse_name(button: MouseButton) -> String:
	return TranslationServer.translate(MOUSE_BUTTON_KEYS.get(button, MOUSE_KEY))


## The name of a controller's button or axis, or "" for any other event.
static func pad_name(event: InputEvent) -> String:
	var button := event as InputEventJoypadButton
	if button != null:
		if PAD_BUTTON_KEYS.has(button.button_index):
			return TranslationServer.translate(PAD_BUTTON_KEYS[button.button_index])
		return PAD_BUTTONS.get(button.button_index, "")
	var motion := event as InputEventJoypadMotion
	if motion == null:
		return ""
	if PAD_TRIGGERS.has(motion.axis):
		return PAD_TRIGGERS[motion.axis]
	return TranslationServer.translate(LEFT_STICK_KEY if motion.axis <= JOY_AXIS_LEFT_Y else RIGHT_STICK_KEY)
