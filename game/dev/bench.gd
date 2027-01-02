extends Node
## Runs the speed test of the settings and saves a picture of its list.
func _ready() -> void:
	Controls.device = "touch"
	Settings.values.news_seen = News.NEWS[0].version
	var g: Game = load("res://main.tscn").instantiate()
	add_child(g)
	await get_tree().create_timer(0.5).timeout
	var b := Bench.start(g)
	await b.finished
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/work/bench.jpg", 0.9)
	get_tree().quit()
