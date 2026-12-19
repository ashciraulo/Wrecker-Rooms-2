class_name AssemblyHorror
extends AreaHorror
## The Assembly's horror: the keep-the-line-moving rule (LineRule), the reveal set piece,
## the Overtime's ways in, and the area's scares (only while the player is in the Assembly).
##
##   from the first day here  the line stops dead and everything goes quiet; a horn in the
##                            fog at the entry; Prop reads a roll call off the name tags
##   after a couple of days   the wreckers stop and turn to watch you
##   after three              the next car's tag reads YOU
##
## The reveal plays when the second-to-last Assembly set is done: the line stops, the light
## goes red, and Prop says what the cars are.

var rule: LineRule
var assembly: Assembly


func _init(p_workshop: Workshop = null, p_area: WreckArea = null) -> void:
	super(p_workshop, p_area)
	name = "AssemblyHorror"


func _setup() -> void:
	assembly = area as Assembly
	rule = LineRule.new()
	add_child(rule)
	rule.setup(assembly, workshop.player)
	rule.backlog_changed.connect(assembly.set_backlog)
	for e in Assembly.OVERTIME_ENTRIES:
		add_entry(e)
	register(&"line_stops", _line_stops, 1.0, 1, 180.0)
	register(&"entry_horn", _entry_horn, 0.8, 1)
	register(&"roll_call", _roll_call, 0.6, 1, 600.0)
	register(&"arms_watch", _arms_watch, 1.0, 1, 300.0)
	register(&"tag_reads_you", _tag_reads_you, 0.7, 1, 600.0)
	GameState.quota_set_completed.connect(_on_set_completed)
	GameState.clocked_out.connect(func(_d, _s): _count_day())
	_rule_sign()


func _inside() -> bool:
	return in_area()


## Days the player has worked in the Assembly (the rule and scares escalate on these).
func _count_day() -> void:
	if _inside() or GameState.get_stat(&"line_shipped") > 0 and GameState.area_reached("assembly"):
		GameState.bump_stat(&"line_days")


func _days_here() -> int:
	return GameState.get_stat(&"line_days")


## The rule, posted on the island's back panel beside the board.
func _rule_sign() -> void:
	var base := Vector3(-5.6, 2.3, Assembly.ISLAND_Z + 1.5)
	var paper := Greybox.mat(Color(0.9, 0.88, 0.8), 0.0, false)
	Art.box(assembly, base, Vector3(1.3, 0.9, 0.01), paper)
	var lines := ["RULE OF THE LINE", "KEEP THE LINE MOVING.", "When the backlog passes", "the red mark, SHIP A CAR.", "Strip it, or SEND it."]
	for k in lines.size():
		var l := Greybox.label(assembly, lines[k], base + Vector3(0, 0.3 - k * 0.15, -0.01), 0.0028 if k > 0 else 0.0035,
			Color(0.6, 0.08, 0.05) if k <= 1 else Color(0.15, 0.15, 0.15), 32)
		l.rotation.y = PI


# --- The reveal ------------------------------------------------------------------------------

func _on_set_completed(index: int) -> void:
	if index == Finale.final_index() - 1:
		reveal()


func reveal() -> void:
	if GameState.flags.get("assembly.revealed", false):
		return
	GameState.flags["assembly.revealed"] = true
	GameState.flags["said.as_quota_4_done"] = true
	var view: EndingScreen = assembly.finale.screen
	var subject: Car = assembly.head_car()
	if is_instance_valid(subject) and subject.def.id != &"speaker_box":
		assembly.finale.inspect(subject, Prop.lines["as_reveal"])
	else:
		view.stage(assembly.workshop,assembly,Vector3(2,3,5),Vector3(0,1,0),Prop.lines["as_reveal"])
	HorrorSounds.play_2d(&"dread_swell",-10)


# --- Scares# --- Scares ---------------------------------------------------------------------------------

## The line stops. The hum cuts out. Nothing moves for a few seconds. Then it carries on.
func _line_stops() -> bool:
	if not _inside() or assembly.line.moving > 0:
		return false
	var line: AssemblyLine = assembly.line
	var hum: AudioStreamPlayer3D = line.get_node_or_null("BeltHum")
	Sfx.play_3d(&"clunk", line.to_global(Vector3(0, 1, 0)), 2.0, 0.5, 0.0)
	if hum:
		hum.stream_paused = true
	for arm in _crew():
		arm.set_physics_process(false)
	var tw := create_tween()
	tw.tween_interval(_rng.randf_range(4.0, 7.0))
	tw.tween_callback(func():
		Sfx.play_3d(&"clunk", line.to_global(Vector3(0, 1, 0)), 0.0, 0.7, 0.0)
		if hum and is_instance_valid(hum):
			hum.stream_paused = false
		for arm in _crew():
			if is_instance_valid(arm):
				arm.set_physics_process(true))
	return true


## A horn from out in the fog where the cars come from.
func _entry_horn() -> bool:
	if not _inside():
		return false
	var at: Vector3 = assembly.to_global(Vector3(AssemblyLine.ENTRY_X - 8.0, 1.0, _rng.randf_range(-6.0, 6.0)))
	var h := HorrorSounds.play(&"car_horn", at, -1.0, _rng.randf_range(0.8, 0.92))
	if h:
		h.max_distance = 90.0
		var tw := create_tween()
		tw.tween_interval(_rng.randf_range(0.6, 1.4))
		tw.tween_callback(func(): if is_instance_valid(h): h.stop())
	return true


## Prop reads the names off the tags on the line, one by one. The last one is yours.
func _roll_call() -> bool:
	if not _inside() or Prop.is_speaking():
		return false
	var names: Array[String] = []
	for c in assembly.cars:
		if c != null and is_instance_valid(c) and c.has_meta(&"name_tag"):
			names.append(String(c.get_meta(&"name_tag")).capitalize())
	if names.is_empty():
		return false
	Prop.say("Roll call. %s." % ". ".join(names))
	Prop.say("And you. Present." if _days_here() >= 2 else "Everyone's here. Lovely.")
	return true


## The wrecker arms stop work and turn, slowly, to look at you.
func _arms_watch() -> bool:
	if not _inside() or _days_here() < 2 or _crew().is_empty():
		return false
	_arms_look(true)
	Sfx.play_3d(&"building_creak", player().global_position + Vector3(0, 2, 3), 0.0, 1.4, 0.1)
	later(_rng.randf_range(4.0, 6.0), func(): _arms_look(false))
	return true


func _crew() -> Array:
	return workshop.gofers.filter(func(unit): return workshop.area_at(unit.global_position) == &"assembly")


func _arms_look(on: bool) -> void:
	for unit in _crew():
		unit.set_physics_process(not on)
		if on:
			var delta_pos: Vector3 = player().global_position - unit.global_position
			unit.create_tween().tween_property(unit, "rotation:y", atan2(-delta_pos.x, -delta_pos.z), 1.2)


## The next car out of the fog has your name on its tag.
func _tag_reads_you() -> bool:
	if not _inside() or _days_here() < 3:
		return false
	assembly.line.set_meta(&"next_name", "YOU")
	return true
