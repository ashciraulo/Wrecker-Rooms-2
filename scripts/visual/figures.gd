extends RefCounted
## Shared low-poly shapes. Local -Z faces the observer.
static func oval(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, roll := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radial_segments = 12
	mesh.rings = 7
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.rotation.z = roll
	m.scale = Vector3(size.x,size.y*2,size.z)
	parent.add_child(m)
	return m


static func auditor(fig: Node3D) -> void:
	var coat := Greybox.mat(Color("92bcbd"),.55)
	var ink := Greybox.mat(Color("0e1521"))
	var paper := Greybox.mat(Color("ffe9b2"),1.35,false)
	var tape := Greybox.mat(Color("4ad4ff"),1.6,false)
	for s in [-1,1]:
		oval(fig,Vector3(.105*s,.43,0),Vector3(.145,.46,.16),ink)
		oval(fig,Vector3(.105*s,.065,-.065),Vector3(.17,.075,.31),ink)
		oval(fig,Vector3(.26*s,1.24,0),Vector3(.145,.34,.185),coat,.12*s)
		oval(fig,Vector3(.235*s,1.02,-.15),Vector3(.135,.21,.16),coat,-.5*s)
		Art.box(fig,Vector3(.06*s,1.45,-.245),Vector3(.027,.36,.024),tape).rotation.z = -.3*s
	Art.cylinder(fig,Vector3(0,1.11,0),.24,1.01,coat,10)
	oval(fig,Vector3(0,1.52,0),Vector3(.63,.175,.43),coat)
	oval(fig,Vector3(0,1.82,-.04),Vector3(.29,.23,.31),ink)
	Art.box(fig,Vector3(0,1.84,-.179),Vector3(.22,.035,.03),tape)
	Art.box(fig,Vector3(0,1.31,-.25),Vector3(.105,.14,.014),paper)
	Art.box(fig,Vector3(0,1.08,-.31),Vector3(.34,.36,.035),ink)
	Art.box(fig,Vector3(0,1.08,-.334),Vector3(.29,.315,.01),paper)
	for i in 6:
		Art.box(fig,Vector3(0,1.18-i*.04,-.342),Vector3(.235,.012,.008),ink)
	for s in [-1,1]:
		oval(fig,Vector3(.171*s,1.03,-.314),Vector3(.09,.08,.105),ink)
	fig.add_to_group("auditor_visit")


static func overtime(body: Node3D) -> Array[Node3D]:
	var cloth := Greybox.mat(Color("232322"),.15)
	var hide := Greybox.mat(Color("91765a"),.19)
	var vest := Greybox.mat(Color("aa630e"),.45)
	var reflect := Greybox.mat(Color("ffee94"),1.2,false)
	var joints: Array[Node3D] = []
	oval(body,Vector3(0,1.08,0),Vector3(.34,.25,.25),cloth)
	oval(body,Vector3(0,1.42,-.04),Vector3(.41,.42,.31),cloth)
	oval(body,Vector3(0,1.74,-.09),Vector3(.71,.18,.37),cloth)
	for s in [-1,1]:
		var hip := Node3D.new()
		body.add_child(hip)
		joints.append(hip)
		hip.position = Vector3(.105*s,1.04,0)
		oval(hip,Vector3(0,-.24,-.045),Vector3(.165,.31,.18),cloth,.05*s)
		oval(hip,Vector3(.01*s,-.7,0),Vector3(.113,.29,.14),cloth,-.08*s).rotation.x = -.19
		oval(hip,Vector3(0,-.97,-.036),Vector3(.17,.085,.33),cloth)
		Art.cylinder(hip,Vector3(0,-.82,.02),.072,.043,reflect,10)
		oval(body,Vector3(.135*s,1.49,-.13),Vector3(.217,.37,.26),vest,-.14*s)
		for y in [1.34,1.57]:
			Art.box(body,Vector3(.14*s,y,-.255),Vector3(.19,.034,.015),reflect).rotation.z = s*.15
		var arm := Node3D.new()
		body.add_child(arm)
		joints.append(arm)
		arm.position = Vector3(.292*s,1.74,-.09)
		oval(arm,Vector3(.064*s,-.24,.025),Vector3(.176,.35,.2),cloth,.22*s)
		oval(arm,Vector3(.129*s,-.74,-.05),Vector3(.115,.34,.142),hide).rotation.x = .28
		Art.cylinder(arm,Vector3(.13*s,-.51,.02),.086,.058,reflect,10)
		oval(arm,Vector3(.126*s,-1.1,-.148),Vector3(.136,.125,.113),hide)
		for i in 5:
			oval(arm,Vector3((.067+i*.03)*s,-1.245+abs(i-2)*.024,-.19),Vector3(.025,.135,.032),hide,(i-2)*s*.09).rotation.x = .27
	oval(body,Vector3(0,1.94,-.16),Vector3(.143,.235,.145),hide).rotation.x = -.45
	var head := Node3D.new()
	body.add_child(head)
	head.position = Vector3(.035,2.096,-.29)
	head.rotation.z = -.22
	oval(head,Vector3.ZERO,Vector3(.29,.211,.32),cloth)
	Art.box(head,Vector3(0,0,-.157),Vector3(.237,.36,.021),Greybox.mat(Color("d9bc88"),.58))
	for i in 8:
		Art.box(head,Vector3(0,.14-i*.04,-.17),Vector3(.209,.008,.004),hide)
	for s in [-1,1]:
		oval(head,Vector3(.056*s,.047,-.18),Vector3(.077,.048,.012),cloth)
		oval(head,Vector3(.056*s,.047,-.19),Vector3(.022,.027,.01),Greybox.mat(Color("ff4112"),4,false))
	for i in 6:
		Art.box(head,Vector3(-.076+i*.03,-.099,-.18),Vector3(.016,.055,.012),cloth)
	return joints
