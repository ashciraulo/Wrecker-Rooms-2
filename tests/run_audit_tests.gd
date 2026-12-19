extends Node

var checks := 0
var failures := 0


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)


func _ready() -> void:
	run.call_deferred()


func run() -> void:
	GameState.reset()
	GameState.autosave_enabled = false
	GameState.day = 3
	Prop.muted = true
	var ws := Workshop.new()
	ws.use_save = false
	add_child(ws)
	await get_tree().physics_frame
	var area := ws.get_area(&"assembly") as Assembly
	var player := ws.player
	var h := ws.get_node("Horror") as WorkshopHorror
	h.director.auto_scares = false
	player.global_position = area.to_global(Vector3(18,.05,19))
	player.rotation.y = 0
	ws.sync_areas()
	GameState.start_shift()
	await get_tree().physics_frame
	check(area.finale.clue_areas().size() == 8,"one card in each area")
	check(not h._audit(),"no encounter without a part")
	var car := area.head_car()
	var evidence := Part.create(car.def.get_part(&"engine"),Color.GRAY,car.def.id)
	GameState.owned[&"engine_hoist"] = 1
	area.add_child(evidence)
	evidence.make_loose()
	check(player.pick_up(evidence),"lift engine")
	check(not h._audit(),"part from another floor rejected")
	evidence.set_meta(&"area",&"assembly")
	GameState.shift_time_left = 38
	check(not h._audit(),"no late visit")
	GameState.shift_time_left = 130
	check(h._audit(),"inspection opens on a clear stretch")
	var visit = ws.get_node_or_null("Auditor")
	if visit:
		var dist := player.global_position.distance_to(visit.global_position)
		check(dist >= 6.5 and dist <= 12.1,"comfortable distance")
		check(not h._audit(),"only one auditor")
		player.global_position = visit.global_position + Vector3(0,.05,1.55)
		await get_tree().physics_frame
		player._update_target()
		check(player.get_target() == visit,"normal interaction ray hits R.")
		var left := GameState.shift_time_left
		player._interact()
		visit.interact(player)
		check(GameState.shift_time_left == left+30,"credit time only once")
		check(GameState.get_stat(&"clues_found")==1 and visit.card.is_found(),"same record as the wall card")
		check(evidence in player.held and not evidence.consumed,"part kept")
		GameState.day += 1
		GameState.flags.erase("clue.assembly")
		check(not h._audit(),"next shift skipped")
		GameState.day += 1
		GameState.flags["clue.assembly"] = true
		check(not h._audit(),"already recovered")
		for note in get_tree().get_nodes_in_group(&"clue_note"):
			note.queue_free()
	# Check the actual live players synchronously before the first chime ends.
	Prop.clear()
	Prop.muted = false
	var before := int(Sfx._live.get(&"pa_chime",0))
	var screen := area.finale.screen
	screen.stage(ws,area,Vector3(0,2,3),Vector3(0,1,0),["One","Two","Three"])
	check(Sfx._live.get(&"pa_chime",0) == before+1,"first line opens the PA")
	screen._next_beat()
	screen._next_beat()
	check(Sfx._live.get(&"pa_chime",0) == before+1,"one chime across three lines")
	check(screen._caption.text == "Three" and ws.hud.subtitle_panel.get_script() == screen._caption.get_script(),"same caption component")
	screen._next_beat()
	await get_tree().create_timer(1.5).timeout
	check(not get_tree().paused and not ws.hud.subtitle_panel.visible,"no duplicate caption on return")
	ws.queue_free()
	await get_tree().create_timer(4.5).timeout
	print(checks," checks, ",failures," failed")
	get_tree().quit(int(failures>0))
