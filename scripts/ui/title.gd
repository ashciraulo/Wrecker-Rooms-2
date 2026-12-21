extends Node3D
## A static display bay with its own camera. No player, shift, save or scare processing.
class Bay extends Workshop:
	func _ready() -> void:
		_build_environment()
		_build_room()
		_build_props()
		var car := Car.new()
		add_child(car)
		car.build(car_def(&"old_ute"), [], Color("97412b"))
		car.position = Vector3(0,0,-3)
		car.rotation.y = -PI/2
		for light in get_children():
			if light is OmniLight3D:
				light.light_energy *= .42
		var red := OmniLight3D.new()
		add_child(red)
		red.position = Vector3(-2,1.7,-1.5)
		red.light_color = Color("ff4317")
		red.light_energy = 3.
		red.omni_range = 6.

class Ink extends Control:
	const GLYPHS := {
		"W":[17,17,17,21,21,31,10], "R":[30,17,17,30,20,18,17],
		"E":[31,16,16,30,16,16,31], "C":[15,16,16,16,16,16,15],
		"K":[17,18,20,24,20,18,17], "O":[14,17,17,17,17,17,14],
		"M":[17,27,31,21,17,17,17],"S":[15,16,16,14,1,1,30]}
	func _draw() -> void:
		for line in 2:
			var word := "WRECKER" if not line else "ROOMS"
			var pitch := 8 if not line else 11
			var color := Color("efdfb9") if not line else Color("f4a233")
			var top := 90 if not line else 163
			for i in word.length():
				for y in 7:
					for x in 5:
						if GLYPHS[word[i]][y] & (16 >> x):
							draw_rect(Rect2(52+(i*6+x)*pitch,top+y*9,pitch,9),color)
			for y in [18,43]:
				draw_rect(Rect2(52,top+y,328,1),Color("150e09cb"))
		var rng := RandomNumberGenerator.new()
		rng.seed = 193
		for i in 3500:
			draw_rect(Rect2(rng.randi_range(52,375),rng.randi_range(88,226),rng.randi_range(1,4),1),Color(0,0,0,rng.randf_range(.14,.61)))
		for i in 27:
			var a := Vector2(52+i*12,243)
			draw_line(a,a+Vector2(6,-8),Color("d19032"),6)

var camera := Camera3D.new()
var choices := VBoxContainer.new()
var prompt := VBoxContainer.new()
var elapsed := 0.
var pending := false
var resume: Button
var new_run: Button

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Prop.clear()
	Sfx.tension = 0
	add_child(Bay.new())
	add_child(camera)
	camera.fov = 53
	_process(0)
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	root.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/ui/title.gdshader")
	shade.material = mat
	var page := Control.new()
	root.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	page.position = (root.size-Vector2(854,480))*.5
	page.add_child(Ink.new())
	var label := Label.new()
	label.text = "T H E    W O R K S H O P"
	label.add_theme_color_override("font_color",Color("e3bb81"))
	label.position = Vector2(53,56)
	page.add_child(label)
	for menu in [choices,prompt]:
		page.add_child(menu)
		menu.position = Vector2(52,279)
		menu.custom_minimum_size.x = 235
		menu.add_theme_constant_override("separation",6)
	var saved = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH)) if GameState.has_save() else null
	var active: bool = saved is Dictionary and not saved.get("flags",{}).get("entered",false)
	if active:
		resume = _button(choices,"CONTINUE    /    DAY %02d" % int(saved.get("day",1)),_start.bind(false))
	new_run = _button(choices,"NEW GAME",_confirm if active else _start.bind(true))
	_button(choices,"QUIT",get_tree().quit)
	var question := Label.new()
	question.text = "Replace your current save?"
	prompt.add_child(question)
	_button(prompt,"KEEP SAVE",_cancel)
	_button(prompt,"START OVER",_start.bind(true))
	prompt.hide()
	(resume if active else new_run).grab_focus()
	var music := AudioStreamPlayer.new()
	add_child(music)
	music.stream = preload("res://assets/score/DeadRelay.ogg")
	music.volume_db = -6. + linear_to_db(Sfx.get_volume(&"Music"))
	music.play()


func _button(menu: VBoxContainer, caption: String, action: Callable) -> Button:
	var b := Button.new()
	menu.add_child(b)
	b.text = "   " + caption
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = 34
	b.add_theme_font_size_override("font_size",14)
	for state in ["normal","pressed","focus","hover"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("171611c9") if state == "normal" else Color("68401c")
		style.border_width_left = 4
		style.border_color = Color("866644") if state == "normal" else Color("ffbf54")
		b.add_theme_stylebox_override(state,style)
	b.mouse_entered.connect(b.grab_focus)
	b.pressed.connect(action)
	return b


func _confirm() -> void:
	choices.hide()
	prompt.show()
	prompt.get_child(1).grab_focus()


func _cancel() -> void:
	prompt.hide()
	choices.show()
	new_run.grab_focus()


func _start(fresh: bool) -> void:
	if pending:
		return
	pending = true
	if fresh:
		GameState.delete_save()
	GameState.reset()
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _process(delta: float) -> void:
	elapsed += delta
	camera.position = Vector3(3.75+.27*sin(elapsed*.14),1.28,2.38)
	camera.look_at(Vector3(-3.1,1.35,-2.35))
