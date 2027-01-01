extends Node
## Sounds and recorded lines by name. Loops fade towards the volume they were last asked for.

const A := "res://assets/audio/"
const V := "res://assets/voice/%s/%s.ogg"
## How far music and effects step back while someone speaks.
const DUCK_DB := -5.0
var loops := {}
var pool: Array[AudioStreamPlayer] = []
var pool3: Array[AudioStreamPlayer3D] = []
var song := ""
var voice := AudioStreamPlayer.new()
var duck: Array[AudioEffectAmplify] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b: String in ["Music", "Effects", "Voices", "Radio"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	for b: String in ["Music", "Effects"]:
		var e := AudioEffectAmplify.new()
		AudioServer.add_bus_effect(AudioServer.get_bus_index(b), e)
		duck.append(e)
	_radio()
	voice.process_mode = Node.PROCESS_MODE_PAUSABLE
	voice.bus = "Voices"
	add_child(voice)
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


## A narrow, slightly rough band, for people heard over the radio. Runs into Voices, so one slider covers both.
func _radio() -> void:
	var i := AudioServer.get_bus_index("Radio")
	AudioServer.set_bus_send(i, "Voices")
	var low := AudioEffectHighPassFilter.new()
	low.cutoff_hz = 420.0
	low.db = AudioEffectFilter.FILTER_12DB
	var high := AudioEffectLowPassFilter.new()
	high.cutoff_hz = 3200.0
	high.db = AudioEffectFilter.FILTER_12DB
	var rough := AudioEffectDistortion.new()
	rough.mode = AudioEffectDistortion.MODE_OVERDRIVE
	rough.drive = 0.12
	var gain := AudioEffectAmplify.new()
	gain.volume_db = 3.0
	for e: AudioEffect in [low, high, rough, gain]:
		AudioServer.add_bus_effect(i, e)


## Plays the recording of a line and returns its length, or 0 when the line has none in this language.
func speak(key: String, radio: bool) -> float:
	hush()
	var path := V % [Settings.values.language, key]
	if not ResourceLoader.exists(path):
		return 0.0
	voice.stream = load(path)
	voice.bus = "Radio" if radio else "Voices"
	voice.play()
	return voice.stream.get_length()


func hush() -> void:
	voice.stop()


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
	var down := DUCK_DB if voice.playing and not get_tree().paused else 0.0
	for e in duck:
		e.volume_db = move_toward(e.volume_db, down, 24.0 * delta)
	for n: String in loops:
		var p: AudioStreamPlayer = loops[n][0]
		p.volume_linear = move_toward(p.volume_linear, loops[n][1], loops[n][2] * delta)
		if p.volume_linear > 0.001 and not p.playing:
			p.play()
		elif p.volume_linear <= 0.001 and p.playing and loops[n][1] <= 0.0:
			p.stop()
