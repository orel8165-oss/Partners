extends Node
## Checks the joints of the story: mission to mission, in and out of Lost Signal, saving, continuing and the title menu.
## godot --headless --fixed-fps 60 res://dev/story_test.tscn

var g: Node3D
var bad := 0


func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	bad += 0 if ok else 1


func _wait(t: float) -> void:
	await get_tree().create_timer(t, true, true, true).timeout


func _start() -> void:
	if g:
		g.queue_free()
		await _wait(0.2)
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _wait(0.5)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.render_loop_enabled = false
	Save.path = "user://story_test_save.json"
	Save.clear()
	Story.file = "user://story_test.json"
	DirAccess.remove_absolute(Story.file)
	await _start()
	g.play("1.3")
	await _wait(2.5)
	check(g.mission == g.story and g.story.id == "1.3", "1.3 starts")
	g.story._over()
	await _wait(3.0)
	check(g.mission == g.signal_mission and g.playing and g.resp.visible, "1.3 leads to Lost Signal, with its own car")
	check(g.story.places.is_empty(), "the rooms are gone from memory")
	g.signal_mission.finished.emit()
	await _wait(3.0)
	check(g.mission == g.story and g.story.id == "1.5", "Lost Signal leads to 1.5")
	g.play("2.5")
	await _wait(2.5)
	g.story.choices["house"] = 1
	g.story.keep()
	var at: int = g.story.steps.find(g.story.steps.filter(func(s: Dictionary) -> bool: return s.t == "scene")[1])
	g.story._enter(at)
	await _wait(1.0)
	g.story.save()
	await _start()
	check(g.story.choices.get("house") == 1 and g.story.reached == "2.5", "choices and progress are remembered")
	g._load()
	await _wait(2.0)
	check(g.mission == g.story and g.story.id == "2.5" and g.story.i >= at, "continue returns to the same scene")
	g._title()
	await _wait(1.0)
	check(g.mission == g.signal_mission and g.story.places.is_empty() and g.noah.process_mode != Node.PROCESS_MODE_DISABLED, "the title menu gives everything back")
	g.play("1.4")
	await _wait(2.5)
	g.signal_mission._enter(g.signal_mission._ix("walk"))
	await _wait(1.0)
	g.signal_mission.save()
	await _start()
	g._load()
	await _wait(1.0)
	check(g.mission == g.signal_mission and not Save.read().now.has("mission"), "an older save still opens Lost Signal")
	g.play("5.8")
	await _wait(2.5)
	g.story.i = g.story.steps.size()
	g.story._over()
	await _wait(2.0)
	check(not g.playing and not Save.has(), "the last ending returns to the title")
	Save.clear()
	DirAccess.remove_absolute(Story.file)
	print("RESULT ", "PASS" if bad == 0 else "FAIL %d" % bad)
	get_tree().quit(mini(bad, 1))
