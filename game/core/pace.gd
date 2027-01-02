extends Node
## Keeps the game smooth. The 3D picture gets a fixed number of pixels whatever the screen has, and fewer while the phone cannot keep up.
## Text and buttons always stay at the full resolution of the screen.

## Pixels of the 3D picture at each graphics level
const PIXELS := [0.6e6, 1.05e6, 2.4e6]
## What is left of them at each step down
const STEPS := [1.0, 0.82, 0.66, 0.52]
const GOOD := 55.0          ## frames a second that are fast enough on a 60 Hz game
const LOOK := 1.5           ## seconds between looks

var step := 0
var held := false           ## the speed test sets the steps itself
var report := "FPS"
var times: PackedFloat32Array = []
var last := 0
var clock := 0.0
var wait := 0.0             ## seconds before the next try to go back up
var before := 0.0           ## frames a second before the last step down
var fps := 0.0
var gpu := 0.0
var cpu := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	get_viewport().size_changed.connect(apply)
	apply()


func restart() -> void:
	step = 0
	before = 0.0
	wait = 0.0
	apply()


func apply() -> void:
	var v := get_viewport()
	var full := Vector2(get_window().size)
	var scale := clampf(sqrt(PIXELS[Settings.quality()] * STEPS[step] / maxf(full.x * full.y, 1.0)), 0.3, 1.0)
	if absf(v.scaling_3d_scale - scale) > 0.004:
		v.scaling_3d_scale = scale


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var took := (now - last) / 1000.0
	last = now
	if took > 400.0:
		return  # loading, or back from another app
	times.append(took)
	clock += took / 1000.0
	if clock >= LOOK:
		_look()
		clock = 0.0
		times.clear()


func _look() -> void:
	var v := get_viewport()
	var id := v.get_viewport_rid()
	times.sort()
	# the middle one, so that a single hitch does not count
	fps = 1000.0 / maxf(times[times.size() / 2], 0.01)
	gpu = RenderingServer.viewport_get_measured_render_time_gpu(id)
	cpu = RenderingServer.viewport_get_measured_render_time_cpu(id) + RenderingServer.get_frame_setup_time_cpu()
	var code := (Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0
	var full := Vector2(get_window().size) * v.scaling_3d_scale
	report = "FPS %d  G %.0f  R %.0f  C %.0f  %dx%d" % [roundi(fps), gpu, cpu, code, full.x, full.y]
	if held or Controls.bot or get_tree().paused:
		return
	wait -= LOOK
	if before > 0.0:
		# did fewer pixels help? If not, something else is the limit, so the picture gets them back.
		if fps < before * 1.04:
			step -= 1
			wait = 60.0
			apply()
		before = 0.0
	elif fps < GOOD - 5.0 and step < STEPS.size() - 1 and (wait <= 0.0 or gpu > 15.0):
		before = fps
		step += 1
		wait = 20.0
		apply()
	elif fps > GOOD and step > 0 and wait <= 0.0 and (gpu <= 0.0 or gpu < 11.0):
		step -= 1
		wait = 20.0
		apply()
