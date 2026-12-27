class_name Hud
extends CanvasLayer
## A place's name when you arrive, and the keys at the bottom until you press H.

var world: World
var _title := Label.new()
var _help := Label.new()
var _note := Label.new()
var _place := ""
var _show := 0.0
var _note_show := 0.0
var _help_show := 14.0
var _close := false


func setup(w: World, rig: CameraRig) -> void:
	world = w
	layer = 2
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	for l: Label in [_title, _help, _note]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_color_override("font_color", Color(0.86, 0.91, 0.95))
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
		root.add_child(l)
	_title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 64)
	_title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_title.add_theme_font_size_override("font_size", 30)
	_note.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 108)
	_note.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_note.add_theme_font_size_override("font_size", 16)
	_help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 28)
	_help.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_help.add_theme_font_size_override("font_size", 15)
	_help.text = "Arrows or WASD  walk      Shift  run      Space  hop      E  hold up your light, and people come with theirs\nX  sit      F  dance      C  change camera      drag  look round      wheel  nearer or further\n1 to 0  jump to a place      F12  dials      G  picture detail, if it runs slowly      H  hide this"
	rig.changed.connect(func(name: String): say("Camera: " + name))


func say(text: String) -> void:
	_note.text = text
	_note_show = 2.6


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("help"):
		_help_show = 0.0 if _help_show > 0.0 else 9999.0


func _process(dt: float) -> void:
	if world.here:
		if world.focus.under and _place != "under":
			say("Space: back up")
		var gap: float = 0.0 - 1.0 if world.focus.under else world.focus.global_position.distance_to(Vector3(world.here.center.x, world.focus.global_position.y, world.here.center.y)) - world.here.radius
		if gap < 0.0 and world.here.id != _place:
			_place = world.here.id
			_title.text = world.here.title
			_show = 5.0
	var close: bool = world.focus.at_well()
	if close and not _close:
		say("Space: dive into the Star Well")
	_close = close
	_show -= dt
	_note_show -= dt
	_help_show -= dt
	_title.modulate.a = smoothstep(0.0, 1.2, _show) * smoothstep(5.0, 4.2, _show)
	_note.modulate.a = smoothstep(0.0, 0.6, _note_show)
	_help.modulate.a = smoothstep(0.0, 1.5, _help_show) * 0.75
