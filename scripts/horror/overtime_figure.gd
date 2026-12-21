class_name OvertimeFigure
extends Node3D
## "The Overtime": what comes onto the floor when you stay past the bell. Too tall, too thin,
## in work overalls and a hi-vis vest that catches what little light there is, with a blank
## time card where its face should be. It walks through cars and benches as if they
## weren't there, and it gets faster the longer you stay.
##
## It never runs the first few seconds, so the player always sees it coming.

signal caught

const HEIGHT := 2.3
const CATCH_RADIUS := 0.95

## Metres per second: start, top speed, and seconds to reach the top.
var speed_range := Vector2(1.3, 3.9)
var ramp_time := 28.0
var target: Node3D
var hunting := false
var age := 0.0

var _step_dist := 0.0
var _body: Node3D
var _limbs: Array[Node3D]
var _stride := 0.0
var _eye_light: OmniLight3D


func _ready() -> void:
	_body = Node3D.new()
	add_child(_body)
	_limbs = preload("res://scripts/visual/figures.gd").overtime(_body)
	_eye_light = OmniLight3D.new()
	_eye_light.position = Vector3(0, 2.1, -0.6)
	_eye_light.light_color = Color(1.0, 0.3, 0.15)
	_eye_light.light_energy = 0.08
	_eye_light.omni_range = 2.2
	add_child(_eye_light)
	# Faces -Z like the player; look_at points it at its target.
	for m in _body.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func stride(step: float) -> void:
	_stride += step * 3.7
	for i in 4:
		_limbs[i].rotation.x = sin(_stride) * (.43 if i % 2 == 0 else -.31) * (1 if i < 2 else -1)


func current_speed() -> float:
	return lerpf(speed_range.x, speed_range.y, clampf(age / ramp_time, 0.0, 1.0))


func _physics_process(delta: float) -> void:
	if not hunting or target == null or not is_instance_valid(target):
		return
	age += delta
	var to := target.global_position - global_position
	to.y = 0.0
	var d := to.length()
	if d <= CATCH_RADIUS:
		hunting = false
		caught.emit()
		return
	var step := minf(current_speed() * delta, d)
	global_position += to / d * step
	_face(target.global_position)
	# A slight lurch as it walks.
	stride(step)
	_step_dist += step
	_body.position.y = absf(sin(_step_dist * 2.4)) * 0.05
	_body.rotation.z = sin(_step_dist * 2.4) * 0.05
	if _step_dist >= 1.3:
		_step_dist -= 1.3
		Sfx.play_3d(&"step", global_position, 6.0, 0.55, 0.05)
		if randf() < 0.3:
			Sfx.play_3d(&"ratchet_click", global_position + Vector3.UP * 1.2, -4.0, 0.5, 0.1)


func _face(p: Vector3) -> void:
	var flat := Vector3(p.x, global_position.y, p.z)
	if flat.distance_to(global_position) > 0.01:
		look_at(flat, Vector3.UP)


## Tilts the whole body sideways from the feet, so the head comes out round a corner.
## Positive leans towards the figure's own left (local -X).
func set_lean(angle: float) -> void:
	if _body:
		_body.rotation.z = angle


func get_lean() -> float:
	return _body.rotation.z if _body else 0.0


## Turns to face a point (on the floor plane).
func face(p: Vector3) -> void:
	_face(p)


## Turns up at a spot, facing the target.
func appear(at: Vector3, face: Vector3) -> void:
	global_position = Vector3(at.x, 0.0, at.z)
	_face(face)
	visible = true


func start_hunt(t: Node3D) -> void:
	target = t
	age = 0.0
	hunting = true


## Gone between one frame and the next.
func vanish() -> void:
	hunting = false
	visible = false
	queue_free()
