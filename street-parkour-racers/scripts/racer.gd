class_name Racer
extends Node3D

var display_name := "RACER"
var is_player := false
var ai_skill := 1.0
var track: TrackData
var vehicle: Vehicle
var total_laps := 3
var lap := 0
var next_wp := 1
var passed_wp := 0
var finished := false
var finish_time := 0.0
var race_time := 0.0
var is_racing := false
var _stuck_time := 0.0
var _noise_seed := 0.0


func setup(p_track: TrackData, p_vehicle: Vehicle, p_name: String, p_is_player: bool, p_skill: float) -> void:
	track = p_track
	vehicle = p_vehicle
	display_name = p_name
	is_player = p_is_player
	ai_skill = p_skill
	_noise_seed = randf() * 10.0
	add_child(vehicle)


func update(delta: float) -> void:
	if finished:
		vehicle.throttle_input = -0.3
		vehicle.steer_input = 0.0
		vehicle.handbrake_input = 0.0
		vehicle.nitro_input = 0.0
		return
	if not is_racing:
		vehicle.throttle_input = 0.0
		vehicle.steer_input = 0.0
		vehicle.handbrake_input = 0.0
		vehicle.nitro_input = 0.0
		return
	race_time += delta
	_advance_checkpoints()
	if finished:
		return
	if not is_player:
		_drive_ai()
	_check_stuck(delta)


func _advance_checkpoints() -> void:
	var count := track.points.size()
	var advances := 0
	while advances < 2:
		var wp := track.points[next_wp]
		if vehicle.global_position.distance_to(wp) <= track.hit_radius:
			passed_wp += 1
			next_wp = (next_wp + 1) % count
			advances += 1
			if next_wp == 0:
				lap += 1
				if lap >= total_laps:
					finished = true
					finish_time = race_time
					return
		else:
			break


func _drive_ai() -> void:
	var count := track.points.size()
	var wp := track.points[next_wp]
	var to_wp := wp - vehicle.global_position
	to_wp.y = 0.0
	var local := vehicle.global_transform.basis.inverse() * to_wp
	var steer := clampf(local.x / 10.0, -1.0, 1.0)
	steer += sin(race_time * 1.7 + _noise_seed) * 0.04
	var far := track.points[(next_wp + 3) % count]
	var to_far := far - vehicle.global_position
	to_far.y = 0.0
	var fwd := -vehicle.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length() > 0.01:
		fwd = fwd.normalized()
	var angle := fwd.angle_to(to_far.normalized())
	var throttle := 1.0
	if angle > 0.85:
		throttle = 0.25
	elif angle > 0.45:
		throttle = 0.6
	var cap := Vehicle.MAX_SPEED * (0.72 + 0.14 * ai_skill)
	if vehicle.linear_velocity.length() > cap:
		throttle = 0.0
	vehicle.throttle_input = throttle
	vehicle.steer_input = clampf(steer, -1.0, 1.0)
	vehicle.handbrake_input = 0.0
	vehicle.nitro_input = 1.0 if angle < 0.2 else 0.0


func _check_stuck(delta: float) -> void:
	if vehicle.linear_velocity.length() < 2.0:
		_stuck_time += delta
	else:
		_stuck_time = 0.0
	if _stuck_time > 2.5 or vehicle.flipped_time > 1.5:
		respawn()
		_stuck_time = 0.0


func respawn() -> void:
	var count := track.points.size()
	var prev_idx := (next_wp - 1 + count) % count
	var prev := track.points[prev_idx]
	var dir := (track.points[next_wp] - prev).normalized()
	vehicle.respawn(prev, dir)
