extends RefCounted
## Four independent joints rig the Gullet's striding legs and dragging forelimbs.
const COLORS := {"muscle":"973031","bruise":"3c1230","bone":"e2c397","sinew":"b94d39",
	"void":"0e030d","amber":"ff9021","pupil":"160319","enamel":"fae6c6"}

static func overtime(host: Node3D) -> Array[Node3D]:
	var model := preload("res://assets/takeover/gullet.glb").instantiate()
	host.add_child(model)
	var limbs: Array[Node3D] = []
	for side in [-1,1]:
		for joint in [Vector3(.142*side,1.074,0),Vector3(.38*side,1.71,.01)]:
			var pivot := Node3D.new()
			host.add_child(pivot)
			pivot.position = joint
			limbs.append(pivot)
	for mesh in model.get_children():
		var fields := String(mesh.name).split("_")
		var joint := int(fields[0].substr(1))
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(COLORS[fields[1]])
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = .27
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = 3.5 if fields[1] == "amber" else .16
		mesh.material_override = mat
		if joint:
			mesh.reparent(limbs[joint-1],false)
			mesh.position = -limbs[joint-1].position
	return limbs
