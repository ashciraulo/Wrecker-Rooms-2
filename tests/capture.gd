extends SceneTree

func _initialize():
	call_deferred("capture")

func shot(name):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/"+name+".png")

func capture():
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://capture.json"
	root.add_child(game)
	await shot("title")
	game.start()
	await shot("start")
	game.speech_time = 0
	game.player.position = Vector3(-1.42,.01,2.63)
	game.camera.look_at(Vector3(-2.08,.46,1.23))
	await physics_frame
	await shot("wheel")
	game.player.position = Vector3(0,.01,1.3)
	game.camera.look_at(Vector3(0,1,-6))
	await physics_frame
	await shot("hopper")
	await create_timer(2).timeout
	quit()
