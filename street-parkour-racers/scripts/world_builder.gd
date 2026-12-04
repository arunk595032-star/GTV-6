class_name WorldBuilder
extends Node3D

const BUILDING_COLORS: Array[Color] = [
	Color(0.55, 0.55, 0.60), Color(0.70, 0.62, 0.50),
	Color(0.45, 0.50, 0.58), Color(0.60, 0.45, 0.42)
]


func build_world(track: TrackData) -> void:
	for c in get_children():
		remove_child(c)
		c.free()
	var ground_body := StaticBody3D.new()
	ground_body.position = Vector3(0.0, -0.5, 0.0)
	add_child(ground_body)
	var ground := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(1400.0, 1.0, 1400.0)
	ground.mesh = gm
	ground.position = Vector3(0.0, -0.5, 0.0)
	ground.material_override = _mat(Color(0.16, 0.20, 0.15))
	add_child(ground)
	var gshape := CollisionShape3D.new()
	var gbox := BoxShape3D.new()
	gbox.size = Vector3(1400.0, 1.0, 1400.0)
	gshape.shape = gbox
	ground_body.add_child(gshape)
	var barrier_body := StaticBody3D.new()
	add_child(barrier_body)
	var road_mat := _mat(Color(0.13, 0.13, 0.15))
	var barrier_mat := _mat(Color(0.90, 0.75, 0.10))
	var count := track.points.size()
	for i in count:
		var p0 := track.points[i]
		var p1 := track.points[(i + 1) % count]
		var dir := (p1 - p0).normalized()
		var seg_len := p0.distance_to(p1)
		var center := (p0 + p1) * 0.5
		var x_axis := Vector3.UP.cross(dir)
		var basis := Basis(x_axis, Vector3.UP, dir)
		var road := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(track.width, 0.08, seg_len + track.width * 0.6)
		road.mesh = rm
		road.material_override = road_mat
		road.transform = Transform3D(basis, center + Vector3(0.0, -0.02, 0.0))
		add_child(road)
		for side: float in [-1.0, 1.0]:
			var bpos := center + x_axis * side * (track.width * 0.5 + 0.35) + Vector3(0.0, 0.45, 0.0)
			var bar := MeshInstance3D.new()
			var bmesh := BoxMesh.new()
			bmesh.size = Vector3(0.30, 0.90, seg_len + 0.5)
			bar.mesh = bmesh
			bar.material_override = barrier_mat
			bar.transform = Transform3D(basis, bpos)
			add_child(bar)
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = bmesh.size
			cs.shape = bs
			cs.transform = Transform3D(basis, bpos)
			barrier_body.add_child(cs)
	var sl := MeshInstance3D.new()
	var slb := BoxMesh.new()
	slb.size = Vector3(track.width, 0.06, 2.2)
	sl.mesh = slb
	sl.material_override = _mat(Color(0.95, 0.95, 0.95))
	var sdir := (track.points[1] - track.points[0]).normalized()
	sl.transform = Transform3D(Basis(Vector3.UP.cross(sdir), Vector3.UP, sdir), track.points[0] + Vector3(0.0, 0.02, 0.0))
	add_child(sl)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	return m


func _build_city(track: TrackData) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	var count := track.points.size()
	for i in count:
		var p := track.points[i]
		var dir := (track.points[(i + 1) % count] - p).normalized()
		var x_axis := Vector3.UP.cross(dir)
		for side: float in [-1.0, 1.0]:
			var dist := track.width * 0.5 + 8.0 + rng.randf() * 8.0
			var bpos := p + x_axis * side * dist
			if bpos.length() < 30.0:
				continue
			var h := rng.randf_range(6.0, 34.0)
			var w := rng.randf_range(4.0, 9.0)
			var d := rng.randf_range(4.0, 9.0)
			var b := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(w, h, d)
			b.mesh = bm
			b.position = bpos + Vector3(0.0, h * 0.5, 0.0)
			var ci := rng.randi() % BUILDING_COLORS.size()
			b.material_override = _mat(BUILDING_COLORS[ci])
			add_child(b)
			if rng.randf() < 0.45:
				var win := MeshInstance3D.new()
				var wm := BoxMesh.new()
				wm.size = Vector3(w * 0.7, h * 0.8, d * 0.7)
				win.mesh = wm
				win.position = bpos + Vector3(0.0, h * 0.55, 0.0)
				var wmat := StandardMaterial3D.new()
				wmat.albedo_color = Color(0.30, 0.45, 0.65)
				wmat.emission_enabled = true
				wmat.emission = Color(0.35, 0.55, 0.80)
				wmat.emission_energy_multiplier = 0.25
				win.material_override = wmat
				add_child(win)
			if rng.randf() < 0.5:
				var mast := MeshInstance3D.new()
				var mm := CylinderMesh.new()
				mm.top_radius = 0.12
				mm.bottom_radius = 0.12
				mm.height = 4.0
				mast.mesh = mm
				mast.position = bpos + Vector3(0.0, h + 2.0, 0.0)
				mast.material_override = _mat(Color(0.9, 0.9, 0.9))
				add_child(mast)
				var lamp := MeshInstance3D.new()
				var lm := SphereMesh.new()
				lm.radius = 0.35
				lm.height = 0.7
				lamp.mesh = lm
				lamp.position = bpos + Vector3(0.0, h + 4.0, 0.0)
				var lmat := StandardMaterial3D.new()
				lmat.albedo_color = Color(1.0, 0.9, 0.4)
				lmat.emission_enabled = true
				lmat.emission = Color(1.0, 0.85, 0.4)
				lmat.emission_energy_multiplier = 1.5
				lamp.material_override = lmat
				add_child(lamp)


func _build_lane_lines(track: TrackData) -> void:
	var count := track.points.size()
	for i in count:
		var p0 := track.points[i]
		var p1 := track.points[(i + 1) % count]
		var dir := (p1 - p0).normalized()
		var x_axis := Vector3.UP.cross(dir)
		var seg_len := p0.distance_to(p1)
		var dashes := int(seg_len / 6.0)
		for j in dashes:
			var t := (float(j) + 0.5) / float(dashes)
			var dpos := p0.lerp(p1, t) + Vector3(0.0, 0.05, 0.0)
			var dash := MeshInstance3D.new()
			var dm := BoxMesh.new()
			dm.size = Vector3(0.25, 0.04, 2.4)
			dash.mesh = dm
			dash.material_override = _mat(Color(0.85, 0.85, 0.75))
			dash.transform = Transform3D(Basis(x_axis, Vector3.UP, dir), dpos)
			add_child(dash)


func _build_ramps(track: TrackData) -> void:
	if not track.has_ramps:
		return
	var count := track.points.size()
	for i in range(0, count, 4):
		var p := track.points[i]
		var dir := (track.points[(i + 1) % count] - p).normalized()
		var x_axis := Vector3.UP.cross(dir)
		var side: float = -1.0 if i % 8 == 0 else 1.0
		var bpos := p + x_axis * side * (track.width * 0.5 + 5.0)
		var ramp_body := StaticBody3D.new()
		var ramp := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(6.0, 0.5, 10.0)
		ramp.mesh = rm
		ramp.material_override = _mat(Color(0.55, 0.30, 0.15))
		var pitch := -0.32
		ramp.rotation = Vector3(pitch, atan2(dir.x, dir.z), 0.0)
		ramp.position = bpos + Vector3(0.0, 2.0, 0.0)
		ramp_body.position = ramp.position
		ramp_body.rotation = ramp.rotation
		add_child(ramp)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = rm.size
		cs.shape = bs
		ramp_body.add_child(cs)
		add_child(ramp_body)


func add_scenery(track: TrackData) -> void:
	_build_city(track)
	_build_lane_lines(track)


func add_static_ramps(track: TrackData) -> void:
	_build_ramps(track)
