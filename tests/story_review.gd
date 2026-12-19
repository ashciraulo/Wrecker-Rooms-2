extends Node

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	run.call_deferred()

func shot(label):
	if DisplayServer.get_name() == "headless":
		return
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/"+label+".png")

func click_button(button: Button):
	var click := InputEventMouseButton.new()
	click.position = button.get_global_rect().get_center()
	click.button_index = MOUSE_BUTTON_LEFT
	for pressed in [true, false]:
		click.pressed = pressed
		get_viewport().push_input(click, true)
		await get_tree().process_frame

func check_paper(file: Records):
	for field in file.paper.get_children():
		if not field is Label:
			continue
		assert(field.position.x + field.size.x <= 602, field.text)
		assert(field.position.y + field.size.y <= 321, field.text)
		if field.has_meta("rows"):
			assert(field.get_line_count() <= field.get_meta("rows"), field.text)
			assert(field.size.x <= field.get_meta("width_limit"),field.text)


func run():
	GameState.reset()
	GameState.autosave_enabled = false
	var ws := Workshop.new()
	ws.use_save = false
	get_tree().root.add_child(ws)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var tree := get_tree()
	ws.hud.toggle_pause()
	await shot("story-pause")
	ws.hud._records()
	var file := tree.root.get_node("NoteReader") as Records
	await tree.create_timer(.3).timeout
	check_paper(file)
	await shot("missing")
	await click_button(file.action)
	assert(ws.hud.tracked == "workshop")
	await click_button(file.tabs.get_child(2))
	assert(file.paper.get_child(-1).text == "No recording on file.")
	for i in 8:
		for key in Records.PA[i]:
			GameState.flags["said." + key] = true
		file._turn(i+16)
		await tree.process_frame
		await tree.process_frame
		check_paper(file)
	GameState.flags["assembly.revealed"] = true
	file._turn(23)
	await tree.process_frame
	await tree.process_frame
	check_paper(file)
	await shot("story-log")
	GameState.flags.erase("assembly.revealed")
	file.dismiss()
	assert(tree.paused and ws.hud.pause.visible)
	ws.hud.toggle_pause()
	ws.player.global_position = Vector3(1.45,.05,6.55)
	ws.player.rotation.y = PI
	await tree.physics_frame
	await shot("story-notice")
	ws.get_node("TimeClock/MissingNotice").interact(ws.player)
	file = tree.root.get_node("NoteReader")
	assert(file.page == 0 and GameState.get_stat(&"clues_found") == 0)
	file.dismiss()
	for card in tree.get_nodes_in_group(&"auditor_clues") + tree.get_nodes_in_group(&"wash_letters"):
		var point: Vector3 = card.global_position
		var dir: Vector3 = card.global_basis.z if card is AuditorClue else card.global_basis.y
		var eye := point + dir * 1.6
		eye.y = 1.58
		var hit := ws.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye,point))
		var ok: bool = hit.has("collider") and hit.collider.get_meta("interact_target",null) == card
		print(card.name," ",point," ",eye," accessible ",ok," ",hit.get("collider"))
		assert(ok)
		if card is AuditorClue:
			card.interact(ws.player, card.area == "undercroft")
			file = tree.root.get_node("NoteReader")
			assert(tree.paused)
			await tree.process_frame
			await tree.process_frame
			check_paper(file)
			if card.area == "workshop":
				await shot("story")
			if card.area == "undercroft":
				await shot("card-audited")
			if card.area == "assembly":
				await shot("story-last")
			file.dismiss()
		elif card.index == 0:
			card.interact(ws.player)
			file = tree.root.get_node("NoteReader")
			await shot("letter")
			file._action()
			assert(file.corrected)
			await shot("revised")
			for i in 8:
				GameState.flags["note.%d.read" % i] = true
				file._turn(8+i)
				await tree.process_frame
				await tree.process_frame
				check_paper(file)
				file._action()
				await tree.process_frame
				await tree.process_frame
				check_paper(file)
			file.dismiss()
		assert(not tree.paused)
	assert(GameState.get_stat(&"clues_found") == 8)
	var area := ws.get_area(&"assembly") as Assembly
	ws.player.global_position = area.to_global(Vector3(18,.05,19))
	ws.sync_areas()
	GameState.start_shift()
	var car := area.head_car()
	ws.player.global_position = car.global_position + Vector3(0,.05,-2.5)
	area._process(0)
	assert(car.get_meta("name_tag") == "ANA BELL")
	await shot("story-ana")
	area.finale.screen.skip()
	await tree.create_timer(2).timeout
	print("Story review complete")
	ws.queue_free()
	await tree.create_timer(3).timeout
	tree.quit()
