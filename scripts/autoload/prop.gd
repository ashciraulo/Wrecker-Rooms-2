extends Node
## The Proprietor's PA voice. Text-only for now: queues subtitle lines for the HUD.

signal line_started(text: String, duration: float)
signal queue_finished

## Prop's lines, one file per area. Later files add events (and win on clashes).
const DIALOGUE_PATHS := ["res://data/dialogue/prop_workshop.json", "res://data/dialogue/prop_back_lot.json",
	"res://data/dialogue/prop_showroom.json",
	"res://data/dialogue/prop_wash_bay.json",
	"res://data/dialogue/prop_quarters.json",
	"res://data/dialogue/prop_undercroft.json",
	"res://data/dialogue/prop_pipeworks.json",
	"res://data/dialogue/prop_assembly.json",
	"res://data/dialogue/prop_backrooms.json"]

var lines: Dictionary = {}
var muted := false
## While held (the catalogue is open over the subtitles), lines wait in the queue.
var held := false
var shopping := false
var _queue: Array[String] = []
var _current := ""
var _timer := 0.0
var _speaking := false
const QUIET_TIME := 40.0
const OPTIONAL := ["idle", "yard_idle", "wash_idle", "wrong_channel", "long_way_denial",
	"exit_hall_nag", "exit_hall_insist", "phantom_door_again", "detour_again"]
var _quiet := 0.0
var _aside := false
var _reply := ""
var _gap := 0.0
var _last := {}


func _ready() -> void:
	for path in DIALOGUE_PATHS:
		var f := FileAccess.open(path, FileAccess.READ)
		lines.merge(JSON.parse_string(f.get_as_text()), true)


## Plays the lines for an event. once=true skips events Prop has already said this run.
func event(name: String, once: bool = true) -> bool:
	if not lines.has(name):
		return false
	var key := "said." + name
	if once and GameState.flags.get(key, false):
		return false
	# Purchase chatter has one live slot. Never discard queued story dialogue.
	if shopping and name.begins_with("bought_"):
		if _speaking or not _queue.is_empty() or lines[name].is_empty():
			return false
		GameState.flags[key] = true
		say(lines[name][0])
		return true
	GameState.flags[key] = true
	for l in lines[name]:
		say(l)
	return true


func _target_close() -> bool:
	var pending := 0
	var near := false
	for task in GameState.current_quota().get("tasks", []):
		if GameState.is_task_done(task):
			continue
		pending += 1
		var goal := GameState.task_target(task)
		var progress := GameState.task_progress(task)
		if progress > 0 and (goal - progress <= 1 or progress >= goal * .9):
			if task.has("stretch") and goal == int(task.target):
				return true
			near = true
		elif goal == 1:
			near = true
	return pending == 1 and near


func _safe_for_aside() -> bool:
	var director := HorrorDirector.find(get_tree())
	return (GameState.shift_active and GameState.shift_time_left > 25 and not shopping
		and not held and not (director and director.is_quiet()) and not _target_close())


func event_random(name: String) -> bool:
	if not lines.has(name) or lines[name].is_empty():
		return false
	var optional := name in OPTIONAL
	if optional and (is_speaking() or _quiet > 0 or not _safe_for_aside()):
		return false
	if _speaking and not _aside:
		return false
	var index: int = randi() % lines[name].size()
	if index == _last.get(name,-1):
		index = (index + 1) % lines[name].size()
	_last[name] = index
	say(lines[name][index])
	if optional and not muted:
		_aside = true
		if name == "wrong_channel":
			_reply = lines["wrong_channel_reply"][index]
	return true


func say(text: String) -> void:
	if muted:
		return
	# A real event can interrupt an aside or cancel its pending correction.
	_reply = ""
	_gap = 0
	if _aside:
		_aside = false
		_speaking = false
		queue_finished.emit()
	_queue.append(text)
	if not _speaking and not held:
		Sfx.play_2d(&"pa_chime", -8.0)
		_next()


## True while Prop is talking, or has lines waiting for the catalogue to close.
func is_speaking() -> bool:
	return _speaking or (held and not _queue.is_empty())


## Holds Prop's lines (on) or lets them play again (off). A line cut off by the hold is said
## again from the start afterwards, since the player never got to read it.
func hold(on: bool) -> void:
	if on == held:
		return
	held = on
	if on:
		if _speaking:
			_queue.push_front(_current)
			_speaking = false
			_timer = 0.0
			queue_finished.emit()
	elif not _queue.is_empty() and not _speaking and not muted:
		Sfx.play_2d(&"pa_chime", -8.0)
		_next()


func line_duration(text: String) -> float:
	return 1.6 + 0.055 * text.length()


func skip() -> void:
	_timer = 0.0


func clear() -> void:
	_quiet = 0
	_aside = false
	_reply = ""
	_gap = 0
	_queue.clear()
	_current = ""
	held = false
	_speaking = false
	_timer = 0.0


func _next() -> void:
	if _queue.is_empty():
		_quiet = QUIET_TIME
		_aside = false
		if not _reply.is_empty():
			_gap = 1.25
		_speaking = false
		queue_finished.emit()
		return
	_speaking = true
	var text: String = _queue.pop_front()
	_current = text
	_timer = line_duration(text)
	line_started.emit(text, _timer)


func _process(delta: float) -> void:
	_quiet = maxf(0, _quiet - delta)
	if _gap > 0:
		_gap = maxf(0, _gap-delta)
		if _gap == 0:
			var line := _reply
			_reply = ""
			if _safe_for_aside() and not is_speaking() and not muted:
				say(line)
				_aside = true
	if _speaking:
		_timer -= delta
		if _timer <= 0.0:
			_next()
