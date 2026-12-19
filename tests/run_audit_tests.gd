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
	var roots := get_tree().get_nodes_in_group(&"roots")
	check(roots.size()==8,"eight sites")
	check(not ws.has_node("Auditor") and not ws.get_node("Horror").has_method("_audit"),"no visitor")
	GameState.flags["clue.workshop"] = true
	check(RootKnot.cut("workshop"),"legacy progress")
	check(not area.finale.all_roots_cut(),"partial progress")
	for knot in roots:
		knot.interact(ws.player)
	check(GameState.get_stat(&"roots_cut") == 7 and area.finale.all_roots_cut(),"finish legacy route")
	check(not area.source.visible,"hidden before reveal")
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
