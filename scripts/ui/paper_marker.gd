extends Control
## Small blue paper corners when a document is nearby. Only a requested
## bearing (or the fully unlocked clock) follows a target behind walls.
var hud: Hud


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if get_tree().paused or hud.shop.visible or not hud.player or hud._hud_hidden:
		return
	var world := hud.get_parent() as Workshop
	if not world:
		return
	var here := String(world.player_area())
	for card in get_tree().get_nodes_in_group(&"auditor_clues"):
		if card.area == here and not card.is_found():
			_mark(card.global_position, hud.tracked == here, 13)
			break
	if here == "wash_bay":
		for letter in get_tree().get_nodes_in_group(&"wash_letters"):
			if not letter.is_corrected():
				_mark(letter.global_position, false, 5)
	if here == "assembly":
		var assembly := world.get_area(&"assembly") as Assembly
		if assembly and assembly.finale and is_instance_valid(assembly.finale.auditor_clock):
			_mark(assembly.finale.auditor_clock.global_position + Vector3.UP*1.55, true, 0)


func _mark(target: Vector3, track: bool, radius: float) -> void:
	var cam := hud.player.camera
	var d := cam.global_position.distance_to(target)
	if d < 1.7 or (not track and d > radius):
		return
	var local := cam.to_local(target)
	var p := cam.unproject_position(target) if local.z < -.01 else Vector2(-1,-1)
	var colour := Color("79efff")
	if not Rect2(Vector2(20,32),size-Vector2(40,64)).has_point(p):
		if track:
			var side := 1 if local.x >= 0 else -1
			p = Vector2(size.x - 20 if side > 0 else 20, size.y*.5)
			draw_polyline(PackedVector2Array([p+Vector2(-side*5,-6),p,p+Vector2(-side*5,6)]),colour,3)
		return
	p.y -= 17
	draw_rect(Rect2(p-Vector2(5,6),Vector2(10,13)),Color("102325"))
	draw_rect(Rect2(p-Vector2(4,5),Vector2(8,11)),colour)
	draw_line(p-Vector2(3,1),p+Vector2(2,-1),Color("233344"),1)
