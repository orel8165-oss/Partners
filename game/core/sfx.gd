extends Node
## Sounds by name. Loops fade towards the volume they were last asked for.

const A := "res://assets/audio/"
var loops := {}
var pool: Array[AudioStreamPlayer] = []
var pool3: Array[AudioStreamPlayer3D] = []
var song := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b: String in ["Music", "Effects"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "Effects"
		add_child(p)
		pool.append(p)
		var q := AudioStreamPlayer3D.new()
		q.bus = "Effects"
		q.unit_size = 7.0
		q.max_distance = 90.0
		add_child(q)
		pool3.append(q)
	Settings.apply()


func play(n: String, volume := 1.0, pitch := 1.0) -> void:
	for p in pool:
		if not p.playing:
			p.stream = load(A + n + ".ogg")
			p.volume_linear = volume
			p.pitch_scale = pitch
			p.play()
			return


func play_at(n: String, at: Vector3, volume := 1.0, pitch := 1.0) -> void:
	for p in pool3:
		if not p.playing:
			p.stream = load(A + n + ".ogg")
			p.global_position = at
			p.volume_linear = volume
			p.pitch_scale = pitch
			p.play()
			return


func loop(n: String, volume: float, pitch := 1.0, speed := 1.2, bus := "Effects") -> void:
	if not loops.has(n):
		if volume <= 0.0:
			return
		var p := AudioStreamPlayer.new()
		var s: AudioStreamOggVorbis = load(A + n + ".ogg")
		s.loop = true
		p.stream = s
		p.bus = bus
		p.volume_linear = 0.0
		add_child(p)
		loops[n] = [p, 0.0, 1.0]
	loops[n][1] = volume
	loops[n][2] = speed
	(loops[n][0] as AudioStreamPlayer).pitch_scale = maxf(pitch, 0.05)


func music(n: String) -> void:
	if song == n:
		return
	if song != "":
		loop(song, 0.0, 1.0, 0.35, "Music")
	song = n
	if n != "":
		loop(n, 0.55, 1.0, 0.25, "Music")


func quiet() -> void:
	for n: String in loops:
		loops[n][1] = 0.0


func _process(delta: float) -> void:
	for n: String in loops:
		var p: AudioStreamPlayer = loops[n][0]
		p.volume_linear = move_toward(p.volume_linear, loops[n][1], loops[n][2] * delta)
		if p.volume_linear > 0.001 and not p.playing:
			p.play()
		elif p.volume_linear <= 0.001 and p.playing and loops[n][1] <= 0.0:
			p.stop()
