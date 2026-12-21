extends Node3D

# The menu and poster share a design canvas, including on ultrawide displays.
var choices := VBoxContainer.new()
var prompt := VBoxContainer.new()

var pending := false
var resume: Button
var new_run: Button

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Prop.clear()
	Sfx.tension = 0
	var layer := CanvasLayer.new()
	add_child(layer)
	var black := ColorRect.new()
	layer.add_child(black)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.color = Color("070403")
	var page := Control.new()
	black.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	page.size = Vector2(854,480)
	page.position = (black.size-page.size)*.5
	var print_art := TextureRect.new()
	page.add_child(print_art)
	print_art.texture = preload("res://assets/workshop_title.png")
	print_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	print_art.size = page.size
	print_art.material = ShaderMaterial.new()
	print_art.material.shader = preload("res://scripts/ui/title.gdshader")
	for menu in [choices,prompt]:
		page.add_child(menu)
		menu.position = Vector2(31,321)
		menu.custom_minimum_size.x = 221
		menu.add_theme_constant_override("separation",3)
	var saved = JSON.parse_string(FileAccess.get_file_as_string(GameState.SAVE_PATH)) if GameState.has_save() else null
	var active: bool = saved is Dictionary and not saved.get("flags",{}).get("entered",false)
	if active:
		resume = _button(choices,"CONTINUE   /   DAY %02d" % int(saved.get("day",1)),_start.bind(false))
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
	b.text = "       " + caption
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = 39
	var lettering := FontVariation.new()
	lettering.base_font = ThemeDB.fallback_font
	lettering.variation_embolden = .7
	lettering.variation_transform = Transform2D(Vector2(1,0),Vector2(-.21,1),Vector2.ZERO)
	b.add_theme_font_override("font", lettering)
	b.add_theme_font_size_override("font_size",16)
	b.add_theme_color_override("font_color",Color("f8cb90"))
	for state in ["normal","pressed","focus","hover","hover_pressed"]:
		b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		if state != "normal":
			b.add_theme_color_override("font_"+state+"_color",Color("160802"))
	b.draw.connect(func():
		if not b.has_focus() and not b.is_hovered():
			return
		var ink := Color("ff5a16")
		b.draw_colored_polygon(PackedVector2Array([Vector2(8,4),Vector2(222,1),
				Vector2(209,10),Vector2(217,10),Vector2(203,34),Vector2(-2,37)]),ink)
		var rng := RandomNumberGenerator.new()
		rng.seed = 173
		for i in 130:
			b.draw_rect(Rect2(rng.randi_range(6,205),rng.randi_range(5,34),rng.randi_range(1,4),1),Color("14080154"))
		b.draw_colored_polygon(PackedVector2Array([Vector2(11,11),Vector2(27,19),Vector2(9,29),Vector2(15,19)]),Color("190907"))
		b.draw_string(lettering,Vector2(34,26),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("190907")))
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
