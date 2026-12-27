class_name Keys
## The keys and pad buttons, set in one place.

static func make() -> void:
	var map := {
		"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN],
		"run": [KEY_SHIFT], "hop": [KEY_SPACE], "light": [KEY_E], "sit": [KEY_X], "dance": [KEY_F], "camera": [KEY_C, KEY_TAB], "help": [KEY_H],
		"look_left": [], "look_right": [], "look_up": [], "look_down": []}
	var sticks := {"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0], "up": [JOY_AXIS_LEFT_Y, -1.0], "down": [JOY_AXIS_LEFT_Y, 1.0],
		"look_left": [JOY_AXIS_RIGHT_X, -1.0], "look_right": [JOY_AXIS_RIGHT_X, 1.0], "look_up": [JOY_AXIS_RIGHT_Y, -1.0], "look_down": [JOY_AXIS_RIGHT_Y, 1.0], "run": [JOY_AXIS_TRIGGER_RIGHT, 1.0]}
	var buttons := {"hop": JOY_BUTTON_A, "light": JOY_BUTTON_X, "sit": JOY_BUTTON_B, "dance": JOY_BUTTON_Y, "camera": JOY_BUTTON_BACK}
	for name: String in map:
		if not InputMap.has_action(name):
			InputMap.add_action(name, 0.2)
		for k: int in map[name]:
			var e := InputEventKey.new()
			e.physical_keycode = k as Key
			InputMap.action_add_event(name, e)
		if sticks.has(name):
			var m := InputEventJoypadMotion.new()
			m.axis = sticks[name][0]
			m.axis_value = sticks[name][1]
			InputMap.action_add_event(name, m)
		if buttons.has(name):
			var b := InputEventJoypadButton.new()
			b.button_index = buttons[name]
			InputMap.action_add_event(name, b)
