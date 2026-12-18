class_name PressureRule
extends AreaRule
## The Pipeworks' rule: IF A PIPE KNOCKS, TURN ITS VALVE BEFORE IT BURSTS.
##
## Once or twice a shift (while the player is in the Pipeworks) a pipe starts knocking:
## heavy clanks from one valve somewhere down the corridors, its red lamp flashing and its
## gauge climbing to the red. The player has WINDOW seconds to find it and hold E on the
## wheel. If it reaches the red, the pipe bursts and the steam takes you.
## Leaving the Pipeworks while it knocks lets it vent on its own: nobody's there to scald.

const WINDOW := 25.0
const FIRST_WINDOW := 35.0
const SETTLE_TIME := 15.0
## The knocking valve is this far away (straight line) when one can be.
const NEAR := 12.0
const FAR := 32.0

var pipeworks: Pipeworks
var player: Node3D
var valve: PipeValve
var time_left := 0.0
var window := WINDOW
var _alert: Label
var _pulse := 0.0
var _knock_t := 0.0
var _inside_time := 0.0


func _init() -> void:
	name = "PressureRule"
	reason_id = &"steam"
	fail_text = "The pipe knocked and knocked, and then it didn't. The steam takes you."
	first_day = 1
	min_delay = 50.0
	end_margin = 40.0
	rearm_gap = 90.0


func setup(p_pipeworks: Pipeworks, p_player: Node3D) -> void:
	var hud := CanvasLayer.new()
	hud.layer = 4
	add_child(hud)
	_alert = Label.new()
	hud.add_child(_alert)
	_alert.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_alert.offset_left = -131
	_alert.offset_right = 131
	_alert.offset_top = 80
	_alert.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_alert.add_theme_font_size_override("font_size", 13)
	_alert.add_theme_constant_override("outline_size", 5)
	_alert.add_theme_color_override("font_outline_color", Color.BLACK)
	_alert.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_alert.hide()
	pipeworks = p_pipeworks
	player = p_player
	for v in pipeworks.valves:
		v.bled.connect(_on_bled)


func _count_for_day(day: int) -> int:
	return 2 if day >= 3 and _rng.randf() < 0.6 else 1


func _in_pipeworks() -> bool:
	return player != null and pipeworks.owns_point(player.global_position)


func _can_trigger() -> bool:
	return pipeworks != null and _in_pipeworks() and _inside_time >= SETTLE_TIME


func pick_valve() -> PipeValve:
	var good: Array = []
	var best: PipeValve = null
	var best_d := INF
	for v in pipeworks.valves:
		var d: float = v.global_position.distance_to(player.global_position)
		if d >= NEAR and d <= FAR:
			good.append(v)
		if absf(d - (NEAR + FAR) / 2.0) < best_d:
			best_d = absf(d - (NEAR + FAR) / 2.0)
			best = v
	return good[_rng.randi() % good.size()] if not good.is_empty() else best


func _trigger() -> void:
	start_knock(pick_valve())


func start_knock(v: PipeValve) -> void:
	var first: bool = not GameState.flags.get("pressure_rule.seen", false)
	GameState.flags["pressure_rule.seen"] = true
	valve = v
	window = FIRST_WINDOW if first else WINDOW
	time_left = window
	_knock_t = 0.0
	valve.start_knocking()
	_pulse = 0.0
	Sfx.play_2d(&"terminal_beep", -3.0, 0.72)
	_signal_knock(0.0)
	warn()
	if first:
		Prop.event("pressure_rule_intro")


func _process(delta: float) -> void:
	_inside_time = _inside_time + delta if _in_pipeworks() else 0.0
	super(delta)
	if not active or not is_instance_valid(valve):
		_alert.hide()
		return
	if not _in_pipeworks():
		valve.stop()
		_alert.hide()
		valve = null
		Sfx.tension = 0.0
		resolve()
		return
	time_left -= delta
	_signal_knock(delta)
	var urgency := 1.0 - time_left / window
	valve.set_pressure(urgency)
	Sfx.tension = maxf(Sfx.tension, clampf(urgency * 0.85, 0.0, 0.85))
	_knock_t -= delta
	if _knock_t <= 0.0:
		_knock_t = lerpf(1.4, 0.35, urgency)
		Sfx.play_3d(&"clang", valve.global_position, lerpf(-6.0, 4.0, urgency), lerpf(0.55, 0.8, urgency), 0.05)
	if time_left <= 0.0:
		_burst()


# Bearing is relative to the player, not the pitched camera. Distance is direct.
func _signal_knock(delta: float) -> void:
	var offset := player.to_local(valve.global_position)
	var angle := rad_to_deg(atan2(offset.x, -offset.z))
	var bearing := "AHEAD"
	if absf(angle) > 145.0:
		bearing = "BEHIND"
	elif absf(angle) > 18.0:
		bearing = "RIGHT" if angle > 0 else "LEFT"
	var metres := Vector2(offset.x, offset.z).length()
	_alert.show()
	_alert.text = "PIPE KNOCK   /   %ds\n%s   %dm   /   HOLD E AT VALVE" % [maxi(0, ceili(time_left)), bearing, ceili(metres)]
	_alert.modulate = Color("ff9174") if time_left <= 8 else Color("ffdc84")
	_pulse -= delta
	if _pulse <= 0:
		_pulse = 1.2 if time_left <= 8 else 3.0
		Sfx.play_2d(&"clang", -9.0, 0.63)


func _on_bled(v: PipeValve) -> void:
	if not active or v != valve:
		return
	_alert.hide()
	valve = null
	Sfx.tension = 0.0
	GameState.bump_stat(&"valves_bled")
	resolve()
	if not Prop.is_speaking():
		Prop.event_random("pressure_bled")


## The pipe bursts: a roar and the screen goes white.
func _burst() -> void:
	var v := valve
	_alert.hide()
	valve = null
	v.stop()
	Sfx.tension = 0.0
	Sfx.play_3d(&"far_clang", v.global_position, 8.0, 0.5, 0.0)
	HorrorSounds.play_2d(&"stinger", -2.0)
	var steam := ColorRect.new()
	steam.color = Color(0.95, 0.95, 0.93, 0.0)
	steam.set_anchors_preset(Control.PRESET_FULL_RECT)
	steam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var layer := CanvasLayer.new()
	layer.layer = 3
	layer.add_child(steam)
	add_child(layer)
	if player and player.has_method(&"add_shake"):
		player.add_shake(0.8)
	var tw := create_tween()
	tw.tween_property(steam, "color:a", 0.97, 0.9)
	tw.tween_callback(func():
		layer.queue_free()
		break_rule())


func _cancel() -> void:
	if valve:
		valve.stop()
	_alert.hide()
	valve = null
	Sfx.tension = 0.0
	super()
