## InputSetup: adds the game's input actions at startup (GDD §3 controls table):
## WASD / left stick move, mouse / right stick camera, Space / A jump, Ctrl / B
## slide, Shift / RB Grave Step, E / X interact, Esc releases the mouse. Kept as one readable list
## here instead of serialized events in project.godot.
class_name InputSetup
extends RefCounted

## Stick deadzone for every axis action, 0..1.
const DEADZONE: float = 0.2


static func ensure() -> void:
	_add("move_forward", [KEY_W], [], [[JOY_AXIS_LEFT_Y, -1.0]])
	_add("move_back", [KEY_S], [], [[JOY_AXIS_LEFT_Y, 1.0]])
	_add("move_left", [KEY_A], [], [[JOY_AXIS_LEFT_X, -1.0]])
	_add("move_right", [KEY_D], [], [[JOY_AXIS_LEFT_X, 1.0]])
	_add("look_left", [], [], [[JOY_AXIS_RIGHT_X, -1.0]])
	_add("look_right", [], [], [[JOY_AXIS_RIGHT_X, 1.0]])
	_add("look_up", [], [], [[JOY_AXIS_RIGHT_Y, -1.0]])
	_add("look_down", [], [], [[JOY_AXIS_RIGHT_Y, 1.0]])
	_add("jump", [KEY_SPACE], [JOY_BUTTON_A], [])
	_add("slide", [KEY_CTRL, KEY_C], [JOY_BUTTON_B], [])
	_add("grave_step", [KEY_SHIFT], [JOY_BUTTON_RIGHT_SHOULDER], [])
	_add("interact", [KEY_E], [JOY_BUTTON_X], [])
	_add("release_mouse", [KEY_ESCAPE], [], [])


static func _add(action: String, keys: Array, buttons: Array, axes: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, DEADZONE)
	for k: int in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k as Key
		InputMap.action_add_event(action, e)
	for b: int in buttons:
		var j := InputEventJoypadButton.new()
		j.button_index = b as JoyButton
		InputMap.action_add_event(action, j)
	for a: Array in axes:
		var m := InputEventJoypadMotion.new()
		m.axis = a[0] as JoyAxis
		m.axis_value = a[1]
		InputMap.action_add_event(action, m)
