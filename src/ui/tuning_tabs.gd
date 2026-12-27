extends Node
## Puts the running level's numbers into GDTuner, one tab for each kind.
##
## GDTuner's own AutoTunable reads variables off a node, but this game keeps its
## numbers in resources such as RunnerTuning. So this looks through the level for
## any resource whose class name ends in "Tuning". A new level needs no wiring.
##
## Nothing here runs in a release build, and nothing is ever written to a file.

const LOOK_EVERY := 0.25  ## seconds between checks for numbers changed elsewhere
const FINGERS := 3        ## a tap with this many opens the sheet on a phone
const STEPS: Array[float] = [5.0, 1.0, 0.5, 0.1, 0.05, 0.01]

var _tuner: Node
var _shown: Dictionary = {}     # section id to its Resource
var _defaults: Dictionary = {}  # full key to the value the level started with
var _down: Dictionary = {}      # fingers on the screen
var _wait := 0.0


func _ready() -> void:
	_tuner = get_node_or_null(^"/root/DebugTuner")
	if not OS.is_debug_build() or not _tuner:
		queue_free()
		return
	process_mode = PROCESS_MODE_ALWAYS
	_tuner.value_changed.connect(_on_dial)
	get_tree().scene_changed.connect(func(): show_level.call_deferred(get_tree().current_scene))
	show_level.call_deferred(null)
	watch_panel()


## Swap the tabs for those of this level. Each starts from the level's own numbers.
func show_level(level: Node) -> void:
	if not level:
		level = get_tree().current_scene
	var found := find_numbers(level) if level else {}
	for id: String in _shown.keys():
		if not found.has(id):
			_tuner.unregister_section(id)
			_shown.erase(id)
	for id: String in found:
		var numbers: Resource = found[id]
		for prop in _dials_of(numbers):
			_defaults[id + "/" + prop.name] = numbers.get(prop.name)
		var is_new := not _shown.has(id)
		_shown[id] = numbers
		if is_new:
			_add_tab(id)
	_catch_up()


## The numbers a level is playing with, by section id. Some levels play with a
## copy so that the file stays as it was. The copy is the one that matters.
static func find_numbers(level: Node) -> Dictionary:
	var found: Dictionary = {}
	for node: Node in [level] + level.find_children("*", "", true, false):
		for value in _objects_in(node):
			_offer(found, value)
			if value is RefCounted and not value is Resource:
				for inner in _objects_in(value):
					_offer(found, inner)
	return found


static func _objects_in(from: Object) -> Array[Object]:
	var out: Array[Object] = []
	if from.get_script():
		for prop in from.get_property_list():
			if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and prop.type == TYPE_OBJECT:
				var value: Variant = from.get(prop.name)
				if is_instance_valid(value):
					out.append(value)
	return out


static func _offer(found: Dictionary, value: Object) -> void:
	if not value is Resource or not value.get_script():
		return
	var kind: String = value.get_script().get_global_name()
	if not kind.ends_with("Tuning"):
		return
	var id := kind.to_snake_case()
	if not found.has(id) or (found[id].resource_path != "" and value.resource_path == ""):
		found[id] = value


static func _dials_of(numbers: Resource) -> Array[Dictionary]:
	return numbers.get_property_list().filter(func(p: Dictionary):
		return p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.usage & PROPERTY_USAGE_STORAGE \
			and p.type in [TYPE_FLOAT, TYPE_INT, TYPE_BOOL])


## GDTuner's own window and sheet keep showing what a number was when its tab was
## made. Make the tabs again on opening, in case the level has moved some since.
func watch_panel() -> void:
	var panel: Node = _tuner._overlay if _tuner._overlay else _tuner._window
	if panel:
		panel.visibility_changed.connect(func():
			if panel.visible:
				for id: String in _shown:
					_tuner._sections[id].container.name = "closing"  # frees the tab's title
					_tuner.unregister_section(id)
					_add_tab(id))
	fit_sheet()


func _add_tab(id: String) -> void:
	var numbers: Resource = _shown[id]
	_tuner.register_section(id, id.trim_suffix("_tuning").capitalize())
	for prop in _dials_of(numbers):
		var key: String = id + "/" + prop.name
		var old: Variant = _tuner.get_value(key)
		var now: Variant = numbers.get(prop.name)
		_tuner._values[key] = now
		_tuner.register_control(id, prop.name, dial(prop, _defaults[key]))
		if old != null and old != now:
			_tuner._set_value(key, now)  # the editor's panel remembers the last visit
	fit_sheet()


## How far a dial goes and how finely. Fine enough to land on the default.
static func dial(prop: Dictionary, default: Variant) -> Dictionary:
	var out := {"label": str(prop.name).capitalize(), "default": default}
	if prop.type == TYPE_BOOL:
		return out.merged({"type": "bool"})
	if prop.type == TYPE_INT:
		return out.merged({"type": "int", "min": mini(1, default), "max": maxi(default * 3, 10), "step": 1})
	var size := absf(default)
	out.merge({"type": "float", "min": minf(0.0, default * 3.0), "max": size * 3.0 if size > 0.0 else 1.0, "step": 0.01})
	for step in STEPS:
		if step <= size / 15.0 and is_equal_approx(snappedf(default, step), default):
			out.step = step
			break
	if prop.hint == PROPERTY_HINT_RANGE:
		var hint: PackedStringArray = prop.hint_string.split(",")
		out.min = hint[0].to_float()
		out.max = hint[1].to_float()
	return out


func _on_dial(key: String, value: Variant) -> void:
	var numbers: Resource = _shown.get(key.get_slice("/", 0))
	if numbers and numbers.get(key.get_slice("/", 1)) != value:
		numbers.set(key.get_slice("/", 1), value)


func _process(dt: float) -> void:
	_wait -= dt / maxf(Engine.time_scale, 0.01)
	if _wait <= 0.0:
		_wait = LOOK_EVERY
		_catch_up()


## A level's own dials may have moved something, so that Copy All Values is right.
func _catch_up() -> void:
	for id: String in _shown:
		for prop in _dials_of(_shown[id]):
			var key: String = id + "/" + prop.name
			var now: Variant = _shown[id].get(prop.name)
			if _tuner.get_value(key) != now:
				_tuner._set_value(key, now)


# --- The sheet on a phone -----------------------------------------------------

## GDTuner opens on a shake. This is a second way in, in case that is not read.
func _input(event: InputEvent) -> void:
	if not _tuner._overlay or not event is InputEventScreenTouch:
		return
	if event.pressed:
		_down[event.index] = true
	else:
		_down.erase(event.index)
	if _down.size() == FINGERS and event.pressed:
		_down.clear()
		get_viewport().set_input_as_handled()
		_tuner.toggle_window.call_deferred()


## GDTuner sizes its sheet for an upright phone at full resolution. This game is
## drawn 720 high and shrunk to fit, so everything on it has to be larger.
func fit_sheet() -> void:
	var sheet: Control = _tuner._sheet
	if not sheet:
		return
	if not sheet.theme:
		sheet.theme = Theme.new()
		sheet.theme.default_font_size = 26
	if OS.has_feature("mobile"):  # keep clear of the notch
		var screen := DisplayServer.screen_get_size()
		var safe := DisplayServer.get_display_safe_area()
		if screen.x > 0 and safe.size.x > 0:
			var wide := get_viewport().get_visible_rect().size.x / screen.x
			sheet.offset_left = safe.position.x * wide
			sheet.offset_right = (safe.end.x - screen.x) * wide
	for b: Button in sheet.find_children("*", "Button", true, false):
		b.custom_minimum_size = b.custom_minimum_size.max(Vector2(80, 72))
		b.focus_mode = Control.FOCUS_NONE
