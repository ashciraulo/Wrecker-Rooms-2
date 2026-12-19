extends Node3D
## R. checks a salvaged serial against payroll. A successful check recovers
## the local time card exactly as if the player had found the paper copy.
var worker: Player
var card: AuditorClue
var director: HorrorDirector
var remaining := 38.0
var checked := false
var introduced := false


func setup(p: Player, clue: AuditorClue, at: Vector3, manager: HorrorDirector) -> void:
	worker = p
	card = clue
	director = manager
	global_position = at
	preload("res://scripts/visual/figures.gd").auditor(self)
	var hit := StaticBody3D.new()
	hit.collision_layer = Greybox.LAYER_BOLTS # targetable without trapping the player
	hit.collision_mask = 0
	hit.set_meta(&"interact_target",self)
	add_child(hit)
	Greybox.box_shape(hit, Vector3(0,1,0), Vector3(.73,2,.5))
	_face()
	ScareSpot.draw_attention(self,p.global_position,at)
	Sfx.play_3d(&"clock_punch",at + Vector3.UP,-1,.72,0)


func _face() -> void:
	var point := worker.global_position
	point.y = global_position.y
	if point.distance_to(global_position) > .2:
		look_at(point)


func _process(delta: float) -> void:
	remaining -= delta
	if checked or remaining <= 0 or director.is_quiet() or card.is_found() or Workshop.area_id_at(worker.global_position) != StringName(card.area):
		queue_free()
		return
	_face()
	var aim := global_position + Vector3.UP * 1.4
	if not introduced and not Prop.is_speaking() and worker.camera.is_position_in_frustum(aim):
		introduced = true
		Prop.event("auditor_serial")


func matches(p: Player) -> bool:
	for part in p.held:
		if String(part.get_meta(&"area",&"workshop")) == card.area and part.def.category != &"prop":
			return true
	return false


func get_prompt(p: Player) -> String:
	return "[E] Show the serial number" if matches(p) else "Bring a part from this floor"


func interact(p: Player) -> void:
	if checked or director.is_quiet() or card.is_found() or not matches(p):
		return
	checked = true
	GameState.shift_time_left += 30.0
	Sfx.play_3d(&"clock_punch",global_position + Vector3.UP,1,.92,0)
	card.interact(p,true)
	Greybox.float_text(get_parent(), "+30 s", global_position + Vector3.UP*1.9)
	queue_free()
