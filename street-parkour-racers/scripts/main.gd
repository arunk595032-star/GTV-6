extends Node

enum State { MENU, COUNTDOWN, RACING, PAUSED, FINISHED }

const AI_NAMES: Array[String] = ["BLAZE", "NOVA", "REX"]
const AI_SKILLS: Array[float] = [1.0, 1.3, 1.6]

var state: State = State.MENU
var track_idx := 0
var vehicle_idx := 0
var laps_idx := 1
var lap_options := [1, 3, 5]
var track: TrackData
var racers: Array[Racer] = []
var player: Racer
var world: WorldBuilder
var camera: Camera3D
var countdown_time := 0.0
var menu_camera_ang := 0.0
var best_times := {}
var touch_enabled := false
var hud: CanvasLayer
var lap_label: Label
var pos_label: Label
var time_label: Label
var speed_label: Label
var countdown_label: Label
var nitro_bar: ProgressBar
var best_label: Label
var menu_root: Control
var pause_root: Control
var finish_root: Control
var standings_label: Label
var finish_time_label: Label
var track_btns: Array[Button] = []
var vehicle_btns: Array[Button] = []
var lap_btns: Array[Button] = []
var touch: TouchControls


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	randomize()
	_register_inputs()
	_load_best()
	_build_environment()
	world = WorldBuilder.new()
	add_child(world)
	camera = Camera3D.new()
	add_child(camera)
	camera.current = true
	_build_hud()
	_build_menu()
	_build_pause_menu()
	_build_finish_screen()
	touch = TouchControls.new()
	add_child(touch)
	touch_enabled = DisplayServer.is_touchscreen_available() or OS.get_name() == "Android" or OS.get_name() == "iOS"
	touch.set_layer_enabled(false)
	track = TrackData.create_harbor_loop()
	world.build_world(track)
	world.add_scenery(track)
	world.add_static_ramps(track)
	_refresh_menu_selection()


func _register_inputs() -> void:
	_add_key_action("accelerate", [KEY_W, KEY_UP])
	_add_key_action("brake", [KEY_S, KEY_DOWN])
	_add_key_action("steer_left", [KEY_A, KEY_LEFT])
	_add_key_action("steer_right", [KEY_D, KEY_RIGHT])
	_add_key_action("handbrake", [KEY_SPACE])
	_add_key_action("nitro", [KEY_SHIFT])
	_add_key_action("switch_vehicle", [KEY_V])
	_add_key_action("respawn", [KEY_R])
	_add_key_action("pause_menu", [KEY_ESCAPE, KEY_P])
	_add_key_action("touch_toggle", [KEY_T])


func _add_key_action(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var pm := ProceduralSkyMaterial.new()
	pm.sky_top_color = Color(0.25, 0.50, 0.90)
	pm.sky_horizon_color = Color(0.70, 0.80, 0.92)
	pm.ground_bottom_color = Color(0.15, 0.16, 0.17)
	pm.ground_horizon_color = Color(0.55, 0.54, 0.52)
	sky.sky_material = pm
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.2
	env.fog_enabled = true
	env.fog_light_color = Color(0.75, 0.80, 0.90)
	env.fog_density = 0.002
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
	sun.shadow_enabled = true
	sun.light_energy = 1.2
	add_child(sun)


func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var root := Control.new()
	root.name = "HUDRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(root)
	var f := ThemeDB.fallback_font
	lap_label = _mk_label(root, f, 26, Vector2(30, 20), Color.WHITE)
	pos_label = _mk_label(root, f, 30, Vector2(30, 62), Color(1.0, 0.9, 0.3))
	time_label = _mk_label(root, f, 22, Vector2(30, 108), Color.WHITE)
	speed_label = _mk_label(root, f, 34, Vector2(30, 142), Color(0.6, 0.9, 1.0))
	best_label = _mk_label(root, f, 18, Vector2(30, 190), Color(0.7, 0.8, 0.9))
	countdown_label = _mk_label(root, f, 120, Vector2(0, 0), Color(1.0, 0.85, 0.1))
	countdown_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown_label.text = ""
	nitro_bar = ProgressBar.new()
	nitro_bar.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	nitro_bar.offset_left = -260
	nitro_bar.offset_top = 40
	nitro_bar.offset_right = -30
	nitro_bar.offset_bottom = 62
	nitro_bar.min_value = 0.0
	nitro_bar.max_value = 100.0
	nitro_bar.show_percentage = false
	nitro_bar.modulate = Color(0.3, 0.8, 1.0)
	root.add_child(nitro_bar)


func _mk_label(parent: Control, f: Font, size: int, pos: Vector2, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", size)
	l.position = pos
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.7))
	l.add_theme_constant_override("outline_size", 6)
	parent.add_child(l)
	return l


func _build_menu() -> void:
	menu_root = Control.new()
	menu_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(menu_root)
	var title := _mk_label(menu_root, ThemeDB.fallback_font, 60, Vector2(0, 40), Color(1.0, 0.85, 0.2))
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.offset_left = -560
	title.offset_right = 560
	title.offset_top = 30
	title.offset_bottom = 110
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = "STREET PARKOUR RACERS"
	var t1 := _mk_text(menu_root, 0.30, "SELECT TRACK")
	t1.offset_top = 170
	track_btns = _mk_option_row(menu_root, 0.37, ["HARBOR LOOP", "SKY RAMP"], 0)
	var t2 := _mk_text(menu_root, 0.45, "SELECT VEHICLE")
	t2.offset_top = 260
	vehicle_btns = _mk_option_row(menu_root, 0.52, ["CAR", "BIKE"], 1)
	var t3 := _mk_text(menu_root, 0.60, "SELECT LAPS")
	t3.offset_top = 350
	lap_btns = _mk_option_row(menu_root, 0.67, ["1", "3", "5"], 2)
	var start := _mk_button(menu_root, 0.84, "START RACE", 280, 70)
	start.pressed.connect(_start_race)
	var hint := _mk_text(menu_root, 0.93, "W/S gas  A/D steer  SPACE drift  SHIFT nitro  V swap  R respawn  ESC pause")
	hint.offset_top = 520


func _mk_text(parent: Control, ay: float, text: String) -> Label:
	var l := _mk_label(parent, ThemeDB.fallback_font, 22, Vector2(0, 0), Color(0.9, 0.95, 1.0))
	l.set_anchors_preset(Control.PRESET_CENTER_TOP)
	l.anchor_top = ay
	l.anchor_bottom = ay
	l.offset_left = -430
	l.offset_right = 430
	l.offset_top = 0
	l.offset_bottom = 34
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.text = text
	return l


func _mk_option_row(parent: Control, ay: float, options: Array, group: int) -> Array[Button]:
	var btns: Array[Button] = []
	var step := 190
	var total := options.size() * step
	for i in options.size():
		var b := _mk_button(parent, ay, str(options[i]), 160, 62)
		b.offset_left = -total * 0.5 + i * step + 15
		b.offset_right = b.offset_left + 160
		b.pressed.connect(_option_pressed.bind(group, i))
		btns.push_back(b)
	return btns


func _mk_button(parent: Control, ay: float, text: String, w: int, h: int) -> Button:
	var b := Button.new()
	b.set_anchors_preset(Control.PRESET_CENTER_TOP)
	b.anchor_top = ay
	b.anchor_bottom = ay
	b.offset_left = -w * 0.5
	b.offset_right = w * 0.5
	b.offset_top = 0
	b.offset_bottom = h
	b.text = text
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_color_override("font_color", Color.WHITE)
	parent.add_child(b)
	return b


func _build_pause_menu() -> void:
	pause_root = Control.new()
	pause_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(pause_root)
	var bg := ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0, 0.55)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_root.add_child(bg)
	var title := _mk_label(pause_root, ThemeDB.fallback_font, 54, Vector2(0, 0), Color(1.0, 0.85, 0.2))
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.offset_left = -300
	title.offset_right = 300
	title.offset_top = 120
	title.offset_bottom = 200
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = "PAUSED"
	var resume := _mk_button(pause_root, 0.40, "RESUME", 260, 62)
	resume.pressed.connect(_resume_pressed)
	var restart := _mk_button(pause_root, 0.50, "RESTART RACE", 260, 62)
	restart.pressed.connect(_restart_pressed)
	var quit := _mk_button(pause_root, 0.60, "QUIT TO MENU", 260, 62)
	quit.pressed.connect(_quit_to_menu)
	pause_root.hide()


func _resume_pressed() -> void:
	_toggle_pause(false)


func _restart_pressed() -> void:
	_toggle_pause(false)
	_start_race()


func _build_finish_screen() -> void:
	finish_root = Control.new()
	finish_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(finish_root)
	var bg := ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0, 0.6)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	finish_root.add_child(bg)
	var title := _mk_label(finish_root, ThemeDB.fallback_font, 58, Vector2(0, 0), Color(1.0, 0.85, 0.2))
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.offset_left = -320
	title.offset_right = 320
	title.offset_top = 90
	title.offset_bottom = 170
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = "RACE COMPLETE"
	standings_label = _mk_label(finish_root, ThemeDB.fallback_font, 24, Vector2(0, 0), Color.WHITE)
	standings_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	standings_label.anchor_left = 0.5
	standings_label.anchor_right = 0.5
	standings_label.offset_left = -280
	standings_label.offset_right = 280
	standings_label.offset_top = 200
	standings_label.offset_bottom = 360
	standings_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	finish_time_label = _mk_label(finish_root, ThemeDB.fallback_font, 28, Vector2(0, 0), Color(0.6, 0.9, 1.0))
	finish_time_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	finish_time_label.offset_left = -300
	finish_time_label.offset_right = 300
	finish_time_label.offset_top = 380
	finish_time_label.offset_bottom = 430
	finish_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var again := _mk_button(finish_root, 0.70, "RACE AGAIN", 260, 62)
	again.pressed.connect(_start_race)
	var menu := _mk_button(finish_root, 0.80, "MAIN MENU", 260, 62)
	menu.pressed.connect(_quit_to_menu)
	finish_root.hide()


func _option_pressed(group: int, idx: int) -> void:
	if group == 0:
		track_idx = idx
	elif group == 1:
		vehicle_idx = idx
	elif group == 2:
		laps_idx = idx
	_refresh_menu_selection()


func _refresh_menu_selection() -> void:
	for i in track_btns.size():
		track_btns[i].modulate = Color(1.0, 0.85, 0.2) if i == track_idx else Color(0.7, 0.7, 0.7)
	for i in vehicle_btns.size():
		vehicle_btns[i].modulate = Color(1.0, 0.85, 0.2) if i == vehicle_idx else Color(0.7, 0.7, 0.7)
	for i in lap_btns.size():
		lap_btns[i].modulate = Color(1.0, 0.85, 0.2) if i == laps_idx else Color(0.7, 0.7, 0.7)


func _start_race() -> void:
	for r in racers:
		if is_instance_valid(r):
			r.queue_free()
	racers.clear()
	if track_idx == 0:
		track = TrackData.create_harbor_loop()
	else:
		track = TrackData.create_sky_ramp()
	world.build_world(track)
	world.add_scenery(track)
	world.add_static_ramps(track)
	var start_pos := track.points[0]
	var start_dir := (track.points[1] - track.points[0]).normalized()
	var x_axis := Vector3.UP.cross(start_dir)
	var mode := Vehicle.Mode.CAR if vehicle_idx == 0 else Vehicle.Mode.BIKE
	var pv := Vehicle.new(mode)
	pv.audio_enabled = true
	player = Racer.new()
	player.setup(track, pv, "YOU", true, 1.0)
	add_child(player)
	player.global_transform = Transform3D(Basis(x_axis, Vector3.UP, start_dir), start_pos + Vector3(0.0, 1.0, 0.0))
	pv.global_transform = player.global_transform
	pv.reset_nitro()
	racers.push_back(player)
	for i in AI_NAMES.size():
		var v := Vehicle.new(Vehicle.Mode.CAR)
		var ai := Racer.new()
		ai.setup(track, v, AI_NAMES[i], false, AI_SKILLS[i])
		add_child(ai)
		var lateral := (float(i) - 1.0) * 3.2
		var ai_pos := start_pos - start_dir * (5.0 + float(i) * 5.0) + x_axis * lateral
		ai.global_transform = Transform3D(Basis(x_axis, Vector3.UP, start_dir), ai_pos + Vector3(0.0, 1.0, 0.0))
		v.global_transform = ai.global_transform
		racers.push_back(ai)
	for r in racers:
		r.total_laps = lap_options[laps_idx]
		r.is_racing = false
	countdown_time = 3.6
	state = State.COUNTDOWN
	menu_root.hide()
	finish_root.hide()
	pause_root.hide()
	touch.set_layer_enabled(touch_enabled)
	best_label.text = _best_text()
	countdown_label.text = ""


func _best_text() -> String:
	if best_times.has(_best_key()):
		return "BEST  " + _fmt(best_times[_best_key()])
	return "BEST  --:--.-"


func _best_key() -> String:
	return str(track_idx) + "/" + str(lap_options[laps_idx])


func _fmt(t: float) -> String:
	var m := int(t) / 60
	var s := int(t) % 60
	var c := int(fmod(t, 1.0) * 10.0)
	return str(m) + ":" + str(s).pad_zeros(2) + "." + str(c)
