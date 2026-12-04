class_name Vehicle
extends RigidBody3D

enum Mode { CAR, BIKE }

const MAX_SPEED := 52.0
const NITRO_MAX := 100.0

var mode: Mode = Mode.CAR
var audio_enabled := false
var throttle_input := 0.0
var steer_input := 0.0
var handbrake_input := 0.0
var nitro_input := 0.0
var nitro: float = NITRO_MAX
var grounded := false
var flipped_time := 0.0
var visual_root: Node3D
var _wheel_radius := 0.35
var _spin_nodes: Array[Node3D] = []
var _steer_pivots: Array[Node3D] = []
var _engine: EngineSound
var _lean := 0.0


func _init(p_mode: Mode = Mode.CAR) -> void:
	mode = p_mode


func _ready() -> void:
	mass = 900.0 if mode == Mode.CAR else 320.0
	linear_damp = 0.15
	angular_damp = 3.0
	contact_monitor = true
	max_contacts_reported = 4
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, -0.25, 0.0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.9, 0.7, 4.6) if mode == Mode.CAR else Vector3(0.7, 1.0, 2.1)
	shape.shape = box
	add_child(shape)
	_build_visuals()
	if audio_enabled:
		_engine = EngineSound.new()
		add_child(_engine)


func _build_visuals() -> void:
	visual_root = Node3D.new()
	add_child(visual_root)
	if mode == Mode.CAR:
		_wheel_radius = 0.35
		_add_box(visual_root, Vector3(2.0, 0.75, 4.6), Vector3(0.0, 0.05, 0.0), _mat(Color(0.82, 0.10, 0.10)))
		_add_box(visual_root, Vector3(1.7, 0.55, 2.0), Vector3(0.0, 0.62, -0.2), _mat(Color(0.10, 0.11, 0.13)))
		_add_box(visual_root, Vector3(0.45, 0.14, 0.12), Vector3(0.0, 0.25, -2.28), _mat(Color(1.0, 0.9, 0.5)))
		_add_wheel(Vector3(0.95, 0.0, -1.55), true, 0.35, 0.30)
		_add_wheel(Vector3(-0.95, 0.0, -1.55), true, 0.35, 0.30)
		_add_wheel(Vector3(0.95, 0.0, 1.55), false, 0.35, 0.30)
		_add_wheel(Vector3(-0.95, 0.0, 1.55), false, 0.35, 0.30)
	else:
		_wheel_radius = 0.42
		_add_box(visual_root, Vector3(0.5, 0.9, 1.9), Vector3(0.0, 0.30, 0.0), _mat(Color(0.15, 0.55, 0.90)))
		_add_box(visual_root, Vector3(0.95, 0.12, 0.12), Vector3(0.0, 0.90, -0.75), _mat(Color(0.10, 0.10, 0.12)))
		_add_box(visual_root, Vector3(0.42, 0.75, 0.55), Vector3(0.0, 1.05, 0.15), _mat(Color(0.95, 0.80, 0.60)))
		_add_wheel(Vector3(0.0, -0.05, -0.95), true, 0.42, 0.25)
		_add_wheel(Vector3(0.0, -0.05, 0.95), false, 0.42, 0.25)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.7
	return m


func _add_box(parent: Node3D, box_size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box_size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)


func _add_wheel(pos: Vector3, is_front: bool, radius: float, width: float) -> void:
	var pivot := Node3D.new()
	pivot.position = pos
	visual_root.add_child(pivot)
	var spin := Node3D.new()
	pivot.add_child(spin)
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = width
	mi.mesh = cyl
	mi.rotation.z = PI / 2.0
	spin.add_child(mi)
	_spin_nodes.append(spin)
	if is_front:
		_steer_pivots.append(pivot)


func _physics_process(delta: float) -> void:
	grounded = get_colliding_bodies().size() > 0
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	if fwd.length() > 0.001:
		fwd = fwd.normalized()
	var right := Vector3.UP.cross(fwd)
	if right.length() > 0.001:
		right = right.normalized()
	var speed := linear_velocity.length()
	var fwd_speed := linear_velocity.dot(fwd)
	var boosting := false
	if nitro_input > 0.5 and nitro > 0.5:
		boosting = true
		nitro = maxf(0.0, nitro - delta * 22.0)
	else:
		nitro = minf(NITRO_MAX, nitro + delta * 7.0)
	if grounded:
		var power := 4600.0 if mode == Mode.CAR else 2800.0
		if boosting:
			power *= 1.6
		if throttle_input > 0.05:
			if fwd_speed < MAX_SPEED * (1.45 if boosting else 1.0):
				apply_central_force(fwd * power * throttle_input)
		elif throttle_input < -0.05:
			if fwd_speed > -12.0:
				apply_central_force(fwd * power * 0.55 * throttle_input)
		var grip := 1.0
		if handbrake_input > 0.5:
			grip = 0.35
		var lat_speed := linear_velocity.dot(right)
		apply_central_force(-right * lat_speed * mass * 0.09 * grip)
		if speed < 34.0:
			apply_central_force(-linear_velocity * mass * 0.012 * (1.0 - grip * 0.5))
		if speed > 0.5:
			var steer_power := 2.6 if mode == Mode.CAR else 2.9
			var speed_factor := clampf(speed / 12.0, 0.25, 1.0)
			var turn := -steer_input * steer_power * speed_factor
			if fwd_speed < -0.5:
				turn = -turn
			var ang_vel_y := angular_velocity.y
			apply_torque(Vector3(0.0, (turn - ang_vel_y) * mass * 0.05, 0.0))
	if not grounded:
		angular_damp = 0.4
		if absf(global_transform.basis.y.dot(Vector3.UP)) < 0.35:
			flipped_time += delta
		else:
			flipped_time = 0.0
	else:
		angular_damp = 3.0
		flipped_time = 0.0
	if mode == Mode.BIKE and grounded and speed > 1.0:
		var target_lean := -steer_input * clampf(speed / MAX_SPEED, 0.0, 1.0) * 0.5
		_lean = lerpf(_lean, target_lean, 1.0 - exp(-delta * 6.0))
	else:
		_lean = lerpf(_lean, 0.0, 1.0 - exp(-delta * 6.0))
	visual_root.rotation.z = _lean
	if _engine != null:
		_engine.update(delta, fwd_speed, throttle_input > 0.0, boosting)
	_update_wheels(delta, fwd_speed)


func _update_wheels(delta: float, fwd_speed: float) -> void:
	var spin := fwd_speed / maxf(_wheel_radius, 0.1) * delta
	for s in _spin_nodes:
		s.rotate_x(spin)
	var steer_angle := steer_input * 0.45
	for p in _steer_pivots:
		p.rotation.y = lerpf(p.rotation.y, steer_angle, 1.0 - exp(-delta * 10.0))


func respawn(pos: Vector3, dir: Vector3) -> void:
	var up := Vector3.UP
	var dir_n := dir.normalized()
	var x_axis := up.cross(dir_n)
	if x_axis.length() < 0.001:
		x_axis = Vector3.RIGHT
	else:
		x_axis = x_axis.normalized()
	var fwd := dir_n
	global_transform = Transform3D(Basis(x_axis, up, fwd), pos + Vector3(0.0, 1.2, 0.0))
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	flipped_time = 0.0


func reset_nitro() -> void:
	nitro = NITRO_MAX
