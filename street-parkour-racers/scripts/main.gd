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


func _process(delta: float) -> void:
	if state == State.PAUSED:
		if Input.is_action_just_pressed("pause_menu"):
			_toggle_pause(false)
		return
	elif state == State.MENU:
		menu_camera_ang += delta * 0.25
		var radius := 130.0
		camera.global_position = Vector3(cos(menu_camera_ang) * radius, 42.0, sin(menu_camera_ang) * radius)
		camera.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)
		lap_label.text = ""
		pos_label.text = ""
		time_label.text = ""
		speed_label.text = ""
		nitro_bar.value = 0.0
	elif state == State.COUNTDOWN:
		countdown_time -= delta
		if countdown_time > 0.5:
			countdown_label.text = str(ceil(countdown_time - 0.5))
		elif countdown_time > 0.0:
			countdown_label.text = "GO!"
		else:
			countdown_label.text = ""
			state = State.RACING
			for r in racers:
				r.is_racing = true
		_apply_player_inputs()
		for r in racers:
			r.update(delta)
		_follow_camera(delta, false)
	elif state == State.RACING:
		_apply_player_inputs()
		for r in racers:
			r.update(delta)
		_update_hud()
		_follow_camera(delta, true)
		_check_race_end()
	elif state == State.FINISHED:
		_apply_coast_inputs()
		for r in racers:
			r.update(delta)
		_follow_camera(delta, true)


func _apply_player_inputs() -> void:
	if player == null or not is_instance_valid(player):
		return
	var v := player.vehicle
	var throttle := 0.0
	if Input.is_action_pressed("accelerate"):
		throttle += 1.0
	if Input.is_action_pressed("brake"):
		throttle -= 1.0
	v.throttle_input = throttle
	var steer := 0.0
	if Input.is_action_pressed("steer_left"):
		steer -= 1.0
	if Input.is_action_pressed("steer_right"):
		steer += 1.0
	v.steer_input = steer
	v.handbrake_input = 1.0 if Input.is_action_pressed("handbrake") else 0.0
	v.nitro_input = 1.0 if Input.is_action_pressed("nitro") else 0.0
	if Input.is_action_just_pressed("respawn"):
		player.respawn()
	if Input.is_action_just_pressed("switch_vehicle"):
		_switch_player_vehicle()
	if Input.is_action_just_pressed("touch_toggle"):
		touch_enabled = not touch_enabled
		touch.set_layer_enabled(touch_enabled and state != State.MENU)
	if Input.is_action_just_pressed("pause_menu"):
		_toggle_pause(true)


func _apply_coast_inputs() -> void:
	if player == null or not is_instance_valid(player):
		return
	player.vehicle.throttle_input = 0.0
	player.vehicle.steer_input = 0.0
	player.vehicle.handbrake_input = 0.0
	player.vehicle.nitro_input = 0.0


func _switch_player_vehicle() -> void:
	if player == null or not is_instance_valid(player):
		return
	var old := player.vehicle
	var new_mode: Vehicle.Mode = Vehicle.Mode.BIKE if old.mode == Vehicle.Mode.CAR else Vehicle.Mode.CAR
	var nv := Vehicle.new(new_mode)
	var tr := old.global_transform
	var vel := old.linear_velocity
	var nit := old.nitro
	old.get_parent().remove_child(old)
	old.queue_free()
	player.add_child(nv)
	nv.global_transform = tr
	nv.linear_velocity = vel
	nv.nitro = nit
	player.vehicle = nv


func _follow_camera(delta: float, with_fov: bool) -> void:
	if player == null or not is_instance_valid(player):
		return
	var v := player.vehicle
	var fwd := -v.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length() < 0.01:
		return
	fwd = fwd.normalized()
	var speed_ratio := clampf(v.linear_velocity.length() / Vehicle.MAX_SPEED, 0.0, 1.0)
	var back_dist := 8.5 + speed_ratio * 3.5
	var up_dist := 4.0 + speed_ratio * 1.5
	var target := v.global_position - fwd * back_dist + Vector3(0.0, up_dist, 0.0)
	var weight := 1.0 - exp(-delta * 7.0)
	camera.global_position = camera.global_position.lerp(target, weight)
	var look := v.global_position + fwd * 8.0 + Vector3(0.0, 1.5, 0.0)
	camera.look_at(look, Vector3.UP)
	if with_fov:
		camera.fov = lerpf(camera.fov, 72.0 + speed_ratio * 16.0, weight)
	else:
		camera.fov = 72.0


func _update_hud() -> void:
	if player == null or not is_instance_valid(player):
		return
	lap_label.text = "LAP " + str(mini(player.lap + 1, player.total_laps)) + "/" + str(player.total_laps)
	time_label.text = _fmt(player.race_time)
	var speed_kmh := int(player.vehicle.linear_velocity.length() * 3.6)
	speed_label.text = str(speed_kmh) + " km/h"
	nitro_bar.value = player.vehicle.nitro
	pos_label.text = "POS " + _ordinal(_player_position())


func _player_position() -> int:
	var pos := 1
	for r in racers:
		if r == player:
			continue
		if r.finished and not player.finished:
			pos += 1
		elif r.finished and player.finished and r.finish_time < player.finish_time:
			pos += 1
		elif not r.finished and not player.finished:
			if r.lap > player.lap:
				pos += 1
			elif r.lap == player.lap and r.passed_wp > player.passed_wp:
				pos += 1
	return pos


func _ordinal(n: int) -> String:
	var suffix := "th"
	if n % 100 >= 11 and n % 100 <= 13:
		suffix = "th"
	elif n % 10 == 1:
		suffix = "st"
	elif n % 10 == 2:
		suffix = "nd"
	elif n % 10 == 3:
		suffix = "rd"
	return str(n) + suffix


func _check_race_end() -> void:
	if not player.finished:
		return
	for r in racers:
		if r != player and not r.finished:
			r.finished = true
			r.finish_time = r.race_time + randf_range(2.0, 9.0)
	state = State.FINISHED
	touch.set_layer_enabled(false)
	_show_results()
	_save_best_if_better(player.finish_time)


func _show_results() -> void:
	var sorted := racers.duplicate()
	sorted.sort_custom(func(a: Racer, b: Racer) -> bool: return a.finish_time < b.finish_time)
	var txt := ""
	var place := 1
	for r in sorted:
		txt += str(place) + ". " + r.display_name + "  " + _fmt(r.finish_time) + "\n"
		place += 1
	standings_label.text = txt
	finish_time_label.text = "YOUR TIME  " + _fmt(player.finish_time)
	finish_root.show()


func _toggle_pause(on: bool) -> void:
	if state == State.MENU or state == State.FINISHED:
		return
	if on:
		state = State.PAUSED
		get_tree().paused = true
		pause_root.show()
		touch.set_layer_enabled(false)
	else:
		state = State.RACING
		get_tree().paused = false
		pause_root.hide()
		touch.set_layer_enabled(touch_enabled)


func _quit_to_menu() -> void:
	get_tree().paused = false
	state = State.MENU
	for r in racers:
		if is_instance_valid(r):
			r.queue_free()
	racers.clear()
	player = null
	menu_root.show()
	finish_root.hide()
	pause_root.hide()
	touch.set_layer_enabled(false)
	countdown_label.text = ""


func _save_best_if_better(t: float) -> void:
	var key := _best_key()
	if not best_times.has(key) or t < float(best_times[key]):
		best_times[key] = t
		_save_best()
	best_label.text = _best_text()


func _load_best() -> void:
	var path := "user://best_times.json"
	if not FileAccess.file_exists(path):
		best_times = {}
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		best_times = {}
		return
	var txt := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if parsed is Dictionary:
		best_times = parsed
	else:
		best_times = {}


func _save_best() -> void:
	var path := "user://best_times.json"
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(best_times))
	f.close()
