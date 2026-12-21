extends Node3D
## Blender exports a separate mesh per material and wave. All waves share the room origin.
const SURFACES := {
	"sinew":["ac534c", .29, 1., .09], "bruise":["541d37", .32, 1., .04],
	"muscle":["812331", .29, 1., .08], "spawn":["e8ad81", .2, 1., .25],
	"vein":["481839", .25, 1., .04], "lining":["842e39", .38, 1., .05],
	"amber":["ff812b", .18, 0., 1.2], "slime":["ffcf9a", .19, 0., .28],
	"bone":["c9a389", .43, 0., .07], "enamel":["f3d3a6", .23, 0., .12],
	"void":["100711", .61, 0., 0.]
}
var stage := 0
var contraction: Tween
var finale := EndingScreen.new()
var grain := NoiseTexture2D.new()
var lamps: Array[OmniLight3D] = []


func _ready() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = .032
	noise.fractal_octaves = 5
	grain.noise = noise
	grain.seamless = true
	var body := preload("res://assets/takeover/anatomy.glb").instantiate()
	add_child(body)
	for mesh in body.get_children():
		var fields := String(mesh.name).split("_")
		var props: Array = SURFACES[fields[1]]
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scripts/visual/workshop_flesh.gdshader")
		mat.set_shader_parameter("grain", grain)
		mat.set_shader_parameter("pigment", Color(props[0]))
		mat.set_shader_parameter("wet", props[1])
		mat.set_shader_parameter("pulse", props[2])
		mat.set_shader_parameter("glow", props[3])
		mesh.material_override = mat
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.set_meta("wave", int(fields[0].substr(1)))
		mesh.hide()
	for light in get_parent().get_children():
		if light is OmniLight3D and light.position.y > 4:
			lamps.append(light)
	get_parent().chute.part_consumed.connect(_feed)
	add_child(finale)
	GameState.quota_set_completed.connect(_advance)
	GameState.clocked_out.connect(_out)
	_advance(-1)


func _advance(completed: int) -> void:
	var next := mini(8, (GameState.quota_index + 1) / 2)
	if next <= stage:
		return
	for wave in range(stage + 1, next + 1):
		# Solid backing prevents loose parts and the camera disappearing into the walls.
		if wave >= 4 and wave <= 7:
			var z := -6.0 + (wave-4)*4.0
			for side in [-1,1]:
				if wave == 6 and side == 1:
					# Keep the bench radio and its switch exposed.
					continue
				_backing(Vector3(10*side,1.8,z), Vector3(2.3,3.6,3.9), Vector3.RIGHT*side*1.2, completed)
		if wave == 7 or wave == 8:
			for x in ([-6,6] if wave == 7 else [0]):
				_backing(Vector3(x,2.5,-8), Vector3(5.85,5,3.0), Vector3.FORWARD*1.55, completed)
	stage = next
	for mesh in get_child(0).get_children():
		if mesh.visible or mesh.get_meta("wave") > stage:
			continue
		mesh.show()
		if completed >= 0:
			var mat: ShaderMaterial = mesh.material_override
			mat.set_shader_parameter("emergence", 0.)
			create_tween().tween_property(mat,"shader_parameter/emergence",1.,6.0)
	for lamp in lamps:
		lamp.light_color = Color(1,.88,.62).lerp(Color(1,.34,.28), pow(stage/8.,1.6))
	if completed >= 0:
		Sfx.play_3d(&"chute_swallow", get_parent().chute.global_position, -3., .48)


func _backing(at: Vector3, size: Vector3, offset: Vector3, completed: int) -> void:
	var body := AnimatableBody3D.new()
	body.collision_layer = Greybox.LAYER_WORLD
	body.collision_mask = 0
	body.position = at if completed < 0 else at + offset
	add_child(body)
	Greybox.box_shape(body,Vector3.ZERO,size)
	if completed >= 0:
		var movement := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		movement.tween_property(body,"position",at,5.).set_trans(Tween.TRANS_SINE)


func _animate(value: float, parameter: String) -> void:
	for mesh in get_child(0).get_children():
		if mesh.visible:
			mesh.material_override.set_shader_parameter(parameter,value)


func _feed(_part: Part, _value: int) -> void:
	if stage == 0 or (contraction and contraction.is_running()):
		return
	contraction = create_tween()
	contraction.tween_method(_animate.bind("swallow"),0.,1.,.16)
	contraction.tween_method(_animate.bind("swallow"),1.,0.,.64)


func _out(_day: int, _summary: Dictionary) -> void:
	if GameState.all_quotas_done() and not GameState.flags.get("finished", false):
		GameState.flags["finished"] = true
		_finish.call_deferred()


func _finish() -> void:
	var opening := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	opening.tween_method(_animate.bind("gape"),0.,1.,2.4)
	opening.tween_method(_animate.bind("gape"),1.,0.,3.0)
	finale.stage(get_parent(), self, Vector3(0,2.05,-.2), Vector3(0,2.62,-7),
		["I said I'd open up."], ["THE WORKSHOP", [
		"The shutters part like lips.",
		"Beyond the teeth, three empty bays.",
		"Somewhere inside, a time clock punches in."
		], Color("130609"), Color("f6dbb9")])
