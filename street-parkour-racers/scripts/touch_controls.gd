class_name TouchControls
extends CanvasLayer


class TouchButton extends Control:
	var action := ""
	var label := ""
	var pressed_state := false
	var _touch_index := -1

	func _init(p_label: String, p_action: String) -> void:
		label = p_label
		action = p_action

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			if event.pressed and _touch_index == -1:
				_touch_index = event.index
				_set(true)
			elif not event.pressed and event.index == _touch_index:
				_touch_index = -1
				_set(false)
			accept_event()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_set(event.pressed)
			accept_event()

	func _set(v: bool) -> void:
		if v == pressed_state:
			return
		pressed_state = v
		if action != "":
			if v:
				Input.action_press(action)
			else:
				Input.action_release(action)
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5
		draw_circle(c, r, Color(1.0, 1.0, 1.0, 0.10))
		var border := Color(1.0, 1.0, 1.0, 0.95 if pressed_state else 0.55)
		draw_arc(c, r - 3.0, 0.0, TAU, 48, border, 3.0)
		var f := ThemeDB.fallback_font
		var fs := maxf(12.0, r * 0.45)
		var w := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs)).x
		draw_string(f, c + Vector2(-w * 0.5, r * 0.25), label, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs), border)


var _buttons: Array[TouchButton] = []


func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.name = "TouchRoot"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	_mk(root, "steer_left", "<", 0.0, 1.0, 0.0, 1.0, 20, -170, 140, -50)
	_mk(root, "steer_right", ">", 0.0, 1.0, 0.0, 1.0, 160, -170, 280, -50)
	_mk(root, "accelerate", "GAS", 1.0, 1.0, 1.0, 1.0, -150, -170, -30, -50)
	_mk(root, "brake", "BRK", 1.0, 1.0, 1.0, 1.0, -290, -170, -170, -50)
	_mk(root, "nitro", "NITRO", 1.0, 1.0, 1.0, 1.0, -160, -290, -40, -190)
	_mk(root, "handbrake", "DRIFT", 1.0, 1.0, 1.0, 1.0, -310, -290, -190, -190)
	_mk(root, "pause_menu", "| |", 0.0, 0.0, 0.0, 0.0, 20, 20, 100, 80)
	_mk(root, "switch_vehicle", "SWAP", 0.0, 0.0, 0.0, 0.0, 120, 20, 240, 80)
	_mk(root, "respawn", "RESET", 1.0, 0.0, 1.0, 0.0, -110, 20, -20, 80)


func _mk(parent: Control, action: String, label: String, al: float, at: float, ar: float, ab: float, ol: int, ot: int, orr: int, ob: int) -> void:
	var b := TouchButton.new(label, action)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.anchor_left = al
	b.anchor_top = at
	b.anchor_right = ar
	b.anchor_bottom = ab
	b.offset_left = ol
	b.offset_top = ot
	b.offset_right = orr
	b.offset_bottom = ob
	parent.add_child(b)
	_buttons.append(b)


func set_layer_enabled(v: bool) -> void:
	visible = v
	if not v:
		for b in _buttons:
			if b.pressed_state:
				b._set(false)
