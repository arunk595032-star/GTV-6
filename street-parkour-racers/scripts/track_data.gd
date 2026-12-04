class_name TrackData
extends RefCounted

var track_name: String = "TRACK"
var points: Array[Vector3] = []
var width: float = 9.0
var hit_radius: float = 16.0
var has_ramps: bool = false


static func create_harbor_loop() -> TrackData:
	var t := TrackData.new()
	t.track_name = "HARBOR LOOP"
	t.width = 9.0
	var count := 26
	for i in count:
		var ang := TAU * float(i) / float(count)
		var radius := 92.0 + sin(ang * 3.0) * 10.0
		t.points.append(Vector3(cos(ang) * radius, 0.0, sin(ang) * radius))
	return t


static func create_sky_ramp() -> TrackData:
	var t := TrackData.new()
	t.track_name = "SKY RAMP"
	t.width = 10.0
	t.has_ramps = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var count := 24
	for i in count:
		var ang := TAU * float(i) / float(count)
		var radius := 128.0 + sin(ang * 5.0) * 16.0
		var p := Vector3(cos(ang) * radius, 0.0, sin(ang) * radius)
		p.x += rng.randf_range(-4.0, 4.0)
		p.z += rng.randf_range(-4.0, 4.0)
		t.points.append(p)
	return t


func size() -> int:
	return points.size()


func next_index(i: int) -> int:
	return (i + 1) % points.size()


func prev_index(i: int) -> int:
	return (i - 1 + points.size()) % points.size()
