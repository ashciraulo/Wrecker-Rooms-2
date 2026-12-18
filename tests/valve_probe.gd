extends Node
## Record the real Pipeworks warning near the edge of its selection range.
func _ready() -> void:
	run.call_deferred()


func run() -> void:
	GameState.autosave_enabled = false
	Prop.muted = true
	seed(342)
	var ws: Workshop = load("res://scenes/main.tscn").instantiate()
	ws.use_save = false
	add_child(ws)
	await get_tree().physics_frame
	var room := ws.get_area(&"pipeworks") as Pipeworks
	var rule := (ws.get_node("PipeworksHorror") as PipeworksHorror).rule
	var player := ws.player
	player.global_position = room.to_global(Vector3(Pipeworks.ENTRY_X,.1,Pipeworks.OUTER - 1.5))
	ws.sync_areas()
	ws.get_node("Horror").director.auto_scares = false
	GameState.start_shift()
	await get_tree().create_timer(.8).timeout
	var chosen: PipeValve
	var dist := 0.0
	for v in room.valves:
		var d := player.global_position.distance_to(v.global_position)
		if d <= PressureRule.FAR and d > dist:
			chosen = v
			dist = d
	assert(chosen)
	var offset := chosen.global_position - player.global_position
	player.rotation.y = atan2(-offset.x,-offset.z) - PI/3.0
	print("Valve distance ", dist, " offset ",player.to_local(chosen.global_position))
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 9
	AudioServer.add_bus_effect(0,capture)
	var rate := AudioServer.get_mix_rate()
	for i in 70:
		while capture.get_frames_available() < rate*i/10.0:
			await get_tree().process_frame
		if i == 10:
			rule.start_knock(chosen)
		if i < 28:
			var bolt := player.camera.global_position - player.global_basis.z * 1.5
			Sfx.play_3d(&"ratchet_click",bolt,-9,1.6,.1)
			if i % 4 == 0:
				Sfx.play_3d(&"pop",bolt,-4)
	var data := capture.get_buffer(capture.get_frames_available())
	print(data.size()," frames at ",rate," dropped ",capture.get_discarded_frames()," active ",rule.active)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	var file := FileAccess.open("res://build/valve.f32",FileAccess.WRITE)
	file.store_buffer(data.to_byte_array())
	file.close()
	ws.queue_free()
	await get_tree().create_timer(1.6).timeout
	get_tree().quit()
