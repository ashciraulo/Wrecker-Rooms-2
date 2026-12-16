extends Node3D

const Shift = preload("res://shift.gd")
const Workshop = preload("res://workshop.gd")
var world = Workshop.new()
var sound = preload("res://audio.gd").new()
var s = Shift.new()
var player := CharacterBody3D.new()
var camera := Camera3D.new()
var hud := Control.new()
var hands := []
var mode := "title"
var saved = null
var focus = null
var glow := StandardMaterial3D.new()
var progress := 0.0
var prompt := ""
var speech := ""
var speech_time := 0.0
var receipt_time := 0.0
var change_time := 0.0
var sight_time := 0.0
var preview := false
var stride := 0.0
var step := 0
var work_side := 0
var save_path := Shift.PATH
var save_error := false
var targets := []
var confirm_from := "title"
var aim_id := -1
var use_requested := false

func _ready():
	var keys := {"forward":KEY_W,"back":KEY_S,"left":KEY_A,"right":KEY_D,"use":KEY_E,
			"recover":KEY_R,"drop":KEY_Q,"manifest":KEY_TAB,"pause":KEY_ESCAPE}
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = keys[key]
		InputMap.add_action(key)
		InputMap.action_add_event(key,event)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	InputMap.add_action("strip")
	InputMap.action_add_event("strip",click)
	add_child(world)
	add_child(sound)
	world.build()
	world.details()
	add_child(player)
	var c := CollisionShape3D.new()
	c.shape = CapsuleShape3D.new()
	c.shape.radius = .32
	c.shape.height = 1.76
	player.add_child(c)
	c.position.y = .88
	player.add_child(camera)
	camera.fov = 71
	camera.near = .035
	for side in [1,-1]:
		hands.append(world.hand(camera,side))
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = Color(1,.76,.14,.33)
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.draw.connect(draw_hud)
	saved = Shift.restore(save_path)
	world.populate(s)
	player.position = Vector3(0,.01,5.8)
	player.rotation.y = .48
	camera.position.y = 1.6
	camera.rotation.x = -.19
	world.shutters[1].position.y = 4.6
	menu("title")

func menu(next):
	if next=="confirm":
		confirm_from = mode
	mode = next
	for id in s.loose:
		world.parts[id].freeze = mode!="play"
	use_requested = false
	progress = 0
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mode=="play" else Input.MOUSE_MODE_VISIBLE
	for hand in hands:
		hand.visible = mode=="play" and (hand==hands[0] or "dual" in s.bought)
	hud.queue_redraw()

func start(resume=false):
	s = saved if resume else Shift.new()
	for node in world.parts.values():
		if is_instance_valid(node) and node is RigidBody3D:
			node.queue_free()
	focus = null
	world.populate(s)
	player.position = Vector3(0,.01,5.8)
	player.rotation.y = .48
	camera.rotation.x = -.19
	world.figure.hide()
	world.shutters[0].position.y = 1.8
	world.shutters[1].position.y = 1.8
	sight_time = 0
	speech_time = 0
	receipt_time = 0
	change_time = 4 if s.changing() else 0
	menu("play")
	if not resume:
		world.shutters[1].position.y = 4.6
		sound.play("door")
		say("Entry locked. I’ve sorted your clock-in. Hold the mouse button on a wheel to strip it.",7)
	elif s.changing():
		speech_time = 3
		speech = "Lot two is already signed."
	checkpoint()

func checkpoint():
	save_error = not s.save(save_path)
	saved = s

func say(line,seconds):
	speech = line
	speech_time = seconds
	sound.play("pa")

func _input(event):
	if mode!="play" and event is InputEventMouseMotion:
		hud.queue_redraw()
	if event is InputEventMouseMotion and mode=="play":
		player.rotate_y(-event.relative.x*.0023)
		camera.rotation.x = clampf(camera.rotation.x-event.relative.y*.0023,-1.48,1.42)
	if event.is_action_pressed("pause"):
		if mode=="play":
			checkpoint()
			menu("pause")
		elif mode in ["pause","store","confirm"]:
			menu("play" if mode!="confirm" else confirm_from)
	elif mode=="play":
		if event.is_action_pressed("use"):
			use_requested = true
		if event.is_action_pressed("recover"):
			for id in s.loose:
				recover(id)
		if event.is_action_pressed("drop") and not s.cargo.is_empty():
			var id = s.drop()
			world.release(id,false,player.position+Vector3.UP)
			checkpoint()
	elif event is InputEventMouseButton and event.pressed and event.button_index==1:
		for item in targets:
			if item[0].has_point(event.position):
				action(item[1])
				return
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ENTER:
			action({"title":"resume" if saved else "new","confirm":"new"}.get(mode,"back"))
		if mode=="store" and event.keycode in [KEY_1,KEY_2]:
			action("dual" if event.keycode==KEY_1 else "trolley")

func action(key):
	match key:
		"new": start()
		"resume": start(true)
		"quit": get_tree().quit()
		"confirm": menu("confirm")
		"cancel": menu(confirm_from)
		"back": menu("play")
		"dual","trolley":
			if s.purchase(key):
				sound.play("cash")
				checkpoint()
			else:
				sound.play("tyre")
			hud.queue_redraw()

func trace(from,to,mask=3):
	var q := PhysicsRayQueryParameters3D.create(from,to,mask,[player.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q).get("collider")

func mark(node,on):
	if is_instance_valid(node):
		for child in node.get_children():
			if child is MeshInstance3D:
				child.material_overlay = glow if on else null

func nearest():
	var best = null
	var dist := 2.55
	for id in s.loose:
		var b = world.parts[id]
		var d = camera.global_position.distance_to(b.position)
		if d<dist and trace(camera.global_position,b.position)==b:
			dist = d
			best = b
	return best

func interact(dt):
	var inspect = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if inspect!=preview:
		preview = inspect
		for id in world.parts:
			if s.attached(id) and not s.requires_part(id):
				mark(world.parts[id],preview)
	var origin := camera.global_position
	var hit = trace(origin,origin-camera.global_basis.z*2.65)
	if hit != focus:
		if not preview:
			mark(focus,false)
		focus = hit
		progress = 0
		if hit and (hit.has_meta("id") or hit.has_meta("loose")):
			mark(hit,true)
	prompt = ""
	aim_id = -1
	var tag = hit.get_meta("tag","") if hit else ""
	var use = use_requested
	use_requested = false
	if tag=="hopper":
		prompt = "E    Bank load    /    %d parts" % s.cargo.size() if s.cargo else "Hopper    /    Empty load"
		if use and s.deposit()>0:
			receipt_time = 4
			for i in s.receipt.count("+$10"):
				get_tree().create_timer(.14*i).timeout.connect(sound.play.bind("clank"))
			sound.play("cash")
			if s.changing():
				change_time = 5
				say("I saw you were busy, so I said yes for us. Lot two is signed.",4)
			elif s.bank.size()==48:
				say("Floor clear. Fleet Service is ready for you.",4)
			elif s.bank.size()==3:
				say("That’s enough for a second spanner. Try the tool store beside the hopper.",5)
			checkpoint()
		return
	if tag=="desk":
		prompt = "E    Tool store"
		if use:
			menu("store")
		return
	if tag=="door" and "door" not in s.bought:
		prompt = "Fleet Service    /    Clear both lots" if s.bank.size()<48 else "E    Open Fleet Service    $200"
		if use and s.purchase("door"):
			checkpoint()
			sound.play("door")
		return
	if tag=="entry" or tag=="clock":
		prompt = "Shift active    /    Entry locked"
	if hit and hit.has_meta("id"):
		aim_id = hit.get_meta("id")
		var need = s.requires_part(aim_id)
		prompt = Shift.PARTS[aim_id%12]+"    /    "+("Remove "+need+" first" if need else "Hold LMB")
		if not need and Input.is_action_pressed("strip"):
			var old = progress
			progress += dt/s.duration()
			if int(old*3+.7)!=int(progress*3+.7):
				sound.play("contact")
			if progress>=1 and s.strip(aim_id,progress*s.duration()):
				mark(hit,false)
				var body = world.release(aim_id)
				body.contact_monitor = true
				body.max_contacts_reported = 4
				body.body_entered.connect(sound_on_hit.bind(aim_id),CONNECT_ONE_SHOT)
				sound.play("release")
				work_side = 1-work_side
				progress = 0
				if s.loose.size()==1 and s.bank.is_empty() and s.cargo.is_empty():
					say("Press E near loose parts. Take them to the yellow hopper behind the bays.",6)
				checkpoint()
		else:
			progress = 0
	var loose = hit if hit and hit.has_meta("loose") else nearest()
	if loose:
		var id = loose.get_meta("loose")
		if progress==0:
			prompt += ("      •      " if prompt else "")+("Load full" if s.cargo.size()==s.capacity() else "E    Pick up "+Shift.PARTS[id%12])
		if use and s.collect(id):
			world.parts.erase(id)
			loose.queue_free()
			sound.play("pickup")
			checkpoint()

func sound_on_hit(_body,id):
	sound.play("tyre" if id%12<4 else "clank")

func recover(id):
	var b = world.parts[id]
	b.position = world.tray(id)
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	b.sleeping = false

func _physics_process(dt):
	if mode!="play":
		return
	var axis := Input.get_vector("left","right","forward","back")
	var move := player.basis*Vector3(axis.x,0,axis.y)*4
	player.velocity = move+Vector3.DOWN*2
	player.move_and_slide()
	stride += player.get_position_delta().length()
	if int(stride/1.8)!=step:
		step = int(stride/1.8)
		sound.play("step",-18)
	for id in s.loose:
		var b = world.parts[id]
		if b.position.y < -.5 or abs(b.position.x)>5.85 or abs(b.position.z)>8.9 or (b.sleeping and b.position.y>.55):
			recover(id)
	interact(dt)
	for i in 2:
		var hand = hands[i]
		var t = progress if (i==work_side or not "dual" in s.bought) else 0.0
		var swing = sin(t*TAU*3)*min(1,t*10)
		var side = 1 if i==0 else -1
		hand.scale = Vector3.ONE*.47
		hand.position = .47*Vector3(side*(.266-.11*sin(t*PI)),-.235+.065*sin(t*PI)+.007*sin(stride*3.49),-.46-.06*swing)
		hand.rotation.z = side*swing*.48
	speech_time -= dt
	receipt_time -= dt
	world.shutters[1].position.y = move_toward(world.shutters[1].position.y,1.8,dt*2)
	if "door" in s.bought:
		var door = world.shutters[0]
		door.position.y = move_toward(door.position.y,5.5,dt*2)
		if door.position.y>5.4:
			menu("end")
	if s.changing():
		change_time -= dt
		if change_time<=0:
			s.advance()
			world.populate(s)
			if abs(abs(player.position.x)-2.95)<1.6 and abs(player.position.z)<2.6:
				player.position.x = 0
			checkpoint()
	if s.signed_order and not s.witnessed and speech_time<=0:
		var point = world.figure.position+Vector3.UP*1.4
		if camera.is_position_in_frustum(point) and not trace(camera.global_position,point):
			world.figure.show()
			sight_time = .82
			s.witnessed = true
			checkpoint()
	if sight_time>0:
		sight_time -= dt
		if sight_time<=0:
			world.figure.hide()
	hud.queue_redraw()

const PAPER = Color("f7ecd2")
const GOLD = Color("ffbc35")
const DARK = Color("101e22ef")
const FADE = Color("acc2bb")
var font = ThemeDB.fallback_font

func rect(x,y,w,h,c=DARK):
	hud.draw_rect(Rect2(x,y,w,h),c)

func label(msg,x,y,size=18,col=PAPER,centre=false):
	if centre:
		x -= font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2
	hud.draw_string(font,Vector2(x,y),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)

func button(msg,y,key,bright=false):
	var area = Rect2(96,y,350,49)
	var hot = area.has_point(hud.get_local_mouse_position())
	targets.append([area,key])
	hud.draw_rect(area,PAPER if hot else (GOLD if bright else Color("294044")))
	label(msg,115,y+32,19,DARK if bright or hot else PAPER)
	label("›",412,y+32,22,DARK if bright or hot else GOLD)

func draw_hud():
	targets.clear()
	if mode!="play":
		rect(0,0,1280,720,Color("09142050"))
		rect(60,63,424,594)
		rect(60,63,424,6,GOLD)
		label("01    /    RECEIVING",96,119,17,GOLD)
		label("WRECKER",93,181,54)
		label("ROOMS",93,234,54)
		var sub = {"title":"You can leave when the floor is clear.","pause":"Shift paused   /   Autosaved",
			"confirm":"Replace the saved shift?","store":"TOOL STORE     /     $%d"%s.cash,
			"end":"Fleet Service unlocked   /   $%d left"%s.cash}
		label(sub[mode],96,281,17,FADE)
		match mode:
			"title","pause":
				if saved:
					button("Continue shift" if mode=="title" else "Resume",324,"resume" if mode=="title" else "back",true)
				button("New shift",386 if saved else 324,"confirm" if saved else "new",not saved)
				button("Quit",448,"quit")
			"confirm":
				button("Start over",324,"new",true)
				button("Cancel",386,"cancel")
			"store":
				button("1    Dual spanners     "+("Owned" if "dual" in s.bought else "$30"),324,"dual",s.cash>=30)
				button("2    Trolley                 "+("Owned" if "trolley" in s.bought else "$90"),386,"trolley",s.cash>=90)
				button("Back to floor",448,"back")
				label("Half strip time   /   Four cargo slots",96,540,16,GOLD)
			"end":
				label("48 PARTS    /    4 SHELLS    /    $600",96,339,18,GOLD)
				label("End of the Receiving prototype",96,380)
				button("New shift",422,"confirm")
				button("Quit",484,"quit")
		label("WASD    Move      /      Mouse    Look",96,586,16,FADE)
		label("E    Use      Q    Drop      Tab    Manifest",96,615,16,FADE)
		return
	rect(32,28,292,78)
	rect(32,28,5,78,GOLD)
	label("RECEIVING     /     LOT  0%d"%s.lot,53,59,19)
	label("%02d left in lot    •    %02d / 48 banked"%[s.lot*24-s.bank.size(),s.bank.size()],53,87,16,FADE)
	rect(1000,28,248,78)
	label("$%d"%s.cash,1019,77,28,GOLD)
	label("LOAD   %d / %d"%[s.cargo.size(),s.capacity()],1120,60,16)
	for i in s.capacity():
		rect(1120+i*27,74,22,9,GOLD if i<s.cargo.size() else Color("536664"))
	var hint = "Strip a part    /    Hold LMB"
	if s.loose: hint = "E    Collect loose parts    /    R    Recover"
	if s.cargo: hint = "E    Bank at the yellow hopper"
	if s.changing(): hint = "Next lot signed by Relief"
	elif s.bank.size()==48: hint = "Open Fleet Service    /    $200"
	elif s.bank.size()>=3 and not s.cargo and not s.loose and "dual" not in s.bought: hint = "Dual spanners available    /    Tool store"
	rect(32,645,412,43)
	label(hint,48,673,17,GOLD)
	hud.draw_circle(Vector2(640,360),5,DARK)
	hud.draw_circle(Vector2(640,360),3,PAPER)
	if prompt:
		var w = font.get_string_size(prompt,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+44
		rect(640-w/2,400,w,47)
		label(prompt,640,430,18,PAPER,true)
		rect(640-w/2,445,w*progress,4,GOLD)
	if speech_time>0:
		rect(94,535,1092,55)
		label("RELIEF     /     "+speech,640,569,18,PAPER,true)
	if receipt_time>0:
		rect(974,122,274,200,PAPER)
		label("DEPOSIT    /    PAID",994,154,18,DARK)
		var y = 184
		for line in s.receipt.split("\n",false):
			label(line,994,y,16,DARK)
			y += 24
	if Input.is_action_pressed("manifest"):
		rect(370,108,540,492)
		label("MANIFEST     /     LOT  0%d"%s.lot,400,151,24,GOLD)
		for i in 2:
			label("BAY "+("A" if i==0 else "B"),400+255*i,189,18,FADE)
			for j in 12:
				var id = (s.lot-1)*24+12*i+j
				var state = "paid" if id in s.bank else ("load" if id in s.cargo else ("floor" if id in s.loose else "–"))
				label(Shift.PARTS[j],400+255*i,221+j*26,16)
				label(state,574+255*i,221+j*26,15,GOLD)
		label("R    Return loose parts to the marked recovery zone",400,565,16,FADE)
	if save_error:
		label("Save failed    /    Check disk space",640,125,19,GOLD,true)
