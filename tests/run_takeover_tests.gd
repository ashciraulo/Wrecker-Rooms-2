extends Node

var checks := 0
var failures := 0


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",msg)


func _ready() -> void:
	run.call_deferred()


func run() -> void:
	GameState.reset()
	GameState.autosave_enabled = false
	Prop.muted = true
	var ws := Workshop.new()
	ws.use_save = false
	add_child(ws)
	await get_tree().physics_frame
	var takeover := ws.get_node("Takeover")
	check(ws.areas.is_empty() and ws.passages.is_empty() and not ws.back_lot,"one room")
	check(takeover.stage == 0 and get_tree().get_nodes_in_group("roots").is_empty(),"no roots")
	for mesh in takeover.get_child(0).get_children():
		check(not mesh.visible,"no early growth")
	ws.get_node("Horror").director.auto_scares = false
	GameState.start_shift()
	var previous := -1
	for n in 110:
		if GameState.all_quotas_done():
			break
		if previous != GameState.quota_index:
			previous = GameState.quota_index
			print("Lot ",previous+1," shell ",n," cash ",GameState.cash)
			check(GameState.shop_items().all(func(item): return not String(item.id).ends_with("_key")), "no travel unlocks")
		for item in GameState.shop_items():
			if item.id in [&"dual_spanners",&"engine_hoist",&"crowbar",&"angle_grinder"] and GameState.can_buy(item.id):
				GameState.buy(item.id)
		var bay := n % 3
		var car: Car = ws.cars[bay]
		for pass_index in 16:
			for part: Part in car.parts.values():
				if not part.blocked_by().is_empty():
					continue
				for bolt in part.remaining_bolts():
					if bolt.is_workable() and bolt.needs_tool() == &"":
						bolt.work(1.)
				if not part.attached:
					if part.can_carry():
						ws.chute.consume(part)
					part.queue_free()
			if car.parts.is_empty():
				break
		check(car.parts.is_empty(),"strip %s in lot %d" % [car.def.id,previous+1])
		if not car.parts.is_empty():
			break
		car.crush()
		# Accelerate only the press animation and the delay between cars.
		car.queue_free()
		ws.spawn_car(bay, [], null, false)
		await get_tree().physics_frame
		check(takeover.stage == mini(8,(GameState.quota_index+1)/2),"correct stage")
	check(GameState.all_quotas_done(),"all lots achievable")
	check(GameState.fleet_limit()==8 and GameState.can_fit("Wreck"),"full fleet")
	check(takeover.stage == 8,"full takeover")
	for mesh in takeover.get_child(0).get_children():
		check(mesh.visible,"all waves revealed")
	GameState.clock_out()
	await get_tree().process_frame
	check(get_tree().paused and takeover.finale.visible and not ws.player.input_enabled,"ending stops work")
	takeover.finale._next_beat()
	takeover.finale.skip()
	takeover.finale._close()
	await get_tree().create_timer(1.4).timeout
	check(ws.player.input_enabled and not get_tree().paused,"play resumes")
	var state := ws.get_save_state()
	var model: StringName = ws.cars[0].def.id
	ws.queue_free()
	await get_tree().process_frame
	ws = Workshop.new()
	ws.use_save = false
	add_child(ws)
	for car in ws.cars:
		car.queue_free()
	ws._restore_world(state)
	check(ws.cars[0].def.id == model and ws.get_node("Takeover").stage == 8,"restores cars and takeover")
	await get_tree().physics_frame
	var p := ws.player
	var radio: RadioRule = ws.get_node("Horror").radio_rule
	for pair in [[Vector3(7.7,.04,1.6),Vector3(9.5,1.05,1.6),radio],
			[Vector3(6.5,.04,5.55),Vector3(6.5,1.15,7.45),ws.shop_terminal],
			[Vector3(1.8,.04,6),Vector3(1.8,1.45,7.88),ws.get_node("TimeClock")],
			[Vector3(-6.5,.04,5.42),Vector3(-6.5,.6,6.75),ws.chute]]:
		p.global_position = pair[0]
		await get_tree().physics_frame
		p.camera.look_at(pair[1])
		p._update_target()
		check(p.get_target() == pair[2],"accessible after takeover " + str(pair[2]))
	ws.queue_free()
	await get_tree().create_timer(3.).timeout
	print(checks," checks, ",failures," failed")
	get_tree().quit(int(failures > 0))
