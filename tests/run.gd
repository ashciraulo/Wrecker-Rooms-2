extends SceneTree

const Shift = preload("res://shift.gd")
const PATH = "user://receiving-test.json"
var failures := 0
var checks := 0

func check(ok, message):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", message)

func route(upgrades):
	var s = Shift.new()
	check(not s.purchase("dual") and not s.purchase("trolley") and not s.purchase("door"),"insufficient funds")
	check(not s.strip(10,2) and not s.strip(11,2),"bonnet")
	check(not s.strip(24,2),"future lot")
	check(not s.strip(0,1.69),"short work")
	for car in [1,0,2,3]:
		for idx in 12:
			var id = car*12+idx
			if idx==10:
				check(not s.strip(id+1,2),"battery prerequisite")
			check(s.strip(id,s.duration()),"strip %s"%id)
			check(not s.strip(id,2),"duplicate strip")
			if s.cargo.size()==s.capacity():
				check(not s.collect(id),"full load")
				var pay = s.deposit()
				check(pay==10*s.capacity(),"payout")
				check(s.deposit()==0,"empty deposit")
			if id==13:
				check(s.save(PATH),"mid-car save")
				s = Shift.restore(PATH)
				check(s and s.cargo==[12] and s.loose==[13],"reload loose and cargo")
				check(s.drop()==12 and s.collect(12),"drop and recover")
			check(s.collect(id) and not s.collect(id),"claim once")
			if id==14 and upgrades:
				check(s.deposit()==30,"first payout")
				check(s.purchase("dual") and s.duration()==.85,"dual spanners")
				check(not s.purchase("dual"),"repeat purchase")
		check(s.deposit()==s.capacity()*10+30,"shell")
		check(s.deposit()==0,"no duplicate bonus")
		if car==1 and upgrades:
			check(s.purchase("trolley") and s.capacity()==4,"trolley")
		if car==0:
			check(s.changing() and not s.purchase("door"),"signed order")
			check(s.save(PATH),"save change")
			s = Shift.restore(PATH)
			check(s.changing() and s.bank.size()==24,"reload change")
			s.advance()
			s.advance()
			s.witnessed = true
			check(s.lot==2 and not s.changing(),"one change")
	check(s.purchase("door") and not s.purchase("door"),"door")
	check(s.cash==(280 if upgrades else 400),"balance")
	check(s.save(PATH) and s.save(PATH),"rotate")
	var f = FileAccess.open(PATH,FileAccess.WRITE)
	f.store_string("{")
	f.close()
	var recovered = Shift.restore(PATH)
	check(recovered and recovered.bank==s.bank and recovered.bought==s.bought and recovered.cash==s.cash and recovered.witnessed,"backup")

func _initialize():
	call_deferred("run")

func run():
	route(false)
	route(true)
	var game = load("res://main.tscn").instantiate()
	game.save_path = PATH
	root.add_child(game)
	game.start()
	await physics_frame
	await physics_frame
	check(game.sound.cues.size()==9,"audio cues")
	Input.action_press("forward")
	for i in 12:
		await physics_frame
	Input.action_release("forward")
	check(game.player.position.z<5.4,"walk")
	game.menu("pause")
	var pos = game.player.position
	await physics_frame
	check(game.player.position==pos,"pause")
	game.menu("play")
	for bay in 2:
		var x = -2.95+bay*5.9
		for idx in 12:
			var id = bay*12+idx
			var target = game.world.parts[id]
			var p = target.global_position
			var eye = Vector3(p.x,1.6,2.87 if p.z>0 else -2.87)
			if idx<6:
				eye = Vector3(x+sign(p.x-x)*2.05,1.6,p.z)
			if idx==0:
				check(game.trace(Vector3(x-1.3,1.6,p.z),p)!=target,"car occlusion")
			if idx==6:
				check(game.trace(eye,game.world.parts[bay*12+10].global_position)==target,"bonnet blocks battery")
			game.player.position = eye-Vector3.UP*1.6
			game.camera.look_at(p)
			await physics_frame
			check(game.trace(eye,p)==target,"reach %s"%id)
			Input.action_press("strip")
			if id==0:
				for frame in 99:
					await physics_frame
				check(game.s.attached(id) and game.progress>.95,"sustained work")
				for frame in 4:
					await physics_frame
			else:
				game.progress = .999
			await physics_frame
			Input.action_release("strip")
			check(id in game.s.loose,"hold to strip %s"%id)
			if id not in game.s.loose:
				continue
			var loose = game.world.parts[id]
			check(loose is RigidBody3D,"pickup physics")
			if idx==0:
				for j in 75:
					await physics_frame
				check(loose.position.y>0 and loose.position.y<.5,"lands on floor")
				loose.position.y = -1
				await physics_frame
				check(loose.position.y>=0,"out of bounds recovery")
			game.player.position = Vector3(loose.position.x,0,loose.position.z+.48)
			game.camera.look_at(loose.position)
			game.use_requested = true
			await physics_frame
			check(id in game.s.cargo,"E collect %s"%id)
			if game.s.cargo.size()==3:
				game.player.position = Vector3(0,0,-4.2)
				game.camera.look_at(Vector3(0,.8,-5.95))
				game.use_requested = true
				await physics_frame
				check(game.s.cargo.is_empty(),"E deposit")
	check(game.s.changing(),"gameplay transition")
	game.change_time = .01
	await physics_frame
	check(game.s.lot==2 and game.world.parts.has(47),"second lot spawned")
	game.player.position = Vector3(-1.65,0,-4.4)
	game.camera.look_at(game.world.figure.position+Vector3.UP*1.4)
	game.speech_time = 0
	await physics_frame
	check(game.s.witnessed and game.world.figure.visible,"sighting in view")
	game.sight_time = .001
	await physics_frame
	check(not game.world.figure.visible,"retire sighting")
	for id in range(24,48):
		game.s.strip(id,2)
		game.s.collect(id)
		if game.s.cargo.size()==3:
			game.s.deposit()
	game.player.position = Vector3(0,0,-7)
	game.camera.look_at(Vector3(0,1,-9))
	game.use_requested = true
	await physics_frame
	check(game.s.cash==400 and "door" in game.s.bought,"release door")
	await create_timer(2.1).timeout
	check(game.mode=="end","end at threshold")
	game.start()
	await physics_frame
	check(game.s.cash==0 and not game.s.witnessed and game.s.bank.is_empty(),"reset shift")
	await create_timer(1.8).timeout
	print("%d checks, %d failures"%[checks,failures])
	quit(int(failures>0))
