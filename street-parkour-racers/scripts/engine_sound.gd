class_name EngineSound
extends Node

const MIX_RATE := 44100

var player: AudioStreamPlayer
var playback: AudioStreamGeneratorPlayback = null
var phase := 0.0
var freq := 60.0


func _init() -> void:
	player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = MIX_RATE
	gen.buffer_length = 0.25
	player.stream = gen
	player.volume_db = -30.0
	add_child(player)


func _ready() -> void:
	player.play()
	var pb := player.get_stream_playback()
	if pb is AudioStreamGeneratorPlayback:
		playback = pb


func update(delta: float, speed: float, throttle: bool, boosting: bool) -> void:
	var target := 55.0 + speed * 5.0
	if throttle:
		target += 35.0
	if boosting:
		target += 45.0
	freq = lerpf(freq, target, 1.0 - exp(-delta * 3.0))
	player.volume_db = lerpf(-30.0, -13.0, clampf((freq - 55.0) / 260.0, 0.0, 1.0))


func _process(_delta: float) -> void:
	if playback == null:
		return
	var to_fill := playback.get_frames_available()
	for _i in to_fill:
		phase += TAU * freq / float(MIX_RATE)
		var v := sin(phase) * 0.32 + sin(phase * 2.0) * 0.14 + sin(phase * 0.5) * 0.10
		playback.push_frame(Vector2(v, v))
