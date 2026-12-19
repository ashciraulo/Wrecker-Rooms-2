class_name Records
extends CanvasLayer
## Payroll copies and loose correspondence share a reader. Only field
## interactions grant credit. Browsing the file never advances a flag.
const INK := Color("233647")
const RED := Color("893528")
const FADED := Color("645442")
# Selected PA exchanges in the same order as the cards. One-shot event
# flags also recover the trail for saves made before the file existed.
const PA := [
	["intro", "quota_1_done"], ["enter_back_lot", "bl_quota_1_done", "bl_quota_4_done"],
	["show_quota_1_done", "show_quota_2_done", "show_quota_3_done"],
	["wash_quota_2_done", "wash_quota_3_done", "wash_quota_4_done"],
	["quarters_quota_1_done", "quarters_quota_2_done", "quarters_quota_3_done"],
	["uc_quota_2_done", "uc_quota_3_done", "uc_quota_4_done"],
	["pipe_quota_1_done", "pipe_quota_2_done", "pipe_quota_3_done"],
	["as_quota_1_done", "as_quota_2_done", "as_quota_3_done"]
]
var hud: Hud
var was_paused: bool
var mouse: Input.MouseMode
var page := 0
var audited_page := -1
var corrected := false
var opened := -1
const HEAD := preload("res://assets/records/oswald.ttf")
const HAND := preload("res://assets/records/kalam.ttf")
const TYPE := preload("res://assets/records/special-elite.ttf")
const FORMS := [preload("res://assets/records/clock.png"), preload("res://assets/records/letter.png"),
	preload("res://assets/records/log.png"), preload("res://assets/records/revision.png")]
const CARDS := [FORMS[0],
	preload("res://assets/records/clock1.png"),
	preload("res://assets/records/clock2.png"),
	preload("res://assets/records/clock3.png"),
	preload("res://assets/records/clock4.png"),
	preload("res://assets/records/clock5.png"),
	preload("res://assets/records/clock6.png"),
	preload("res://assets/records/clock7.png")]
const STUBS := [preload("res://assets/records/stub0.png"),
	preload("res://assets/records/stub1.png"),
	preload("res://assets/records/stub2.png"),
	preload("res://assets/records/stub3.png"),
	preload("res://assets/records/stub4.png"),
	preload("res://assets/records/stub5.png"),
	preload("res://assets/records/stub6.png"),
	preload("res://assets/records/stub7.png")]
var paper: Control
var tabs: Control
var sheet: TextureRect
var active_tab: ColorRect
var counter: Label
var close: Button
var action: Button
var age := 0.0


static func open(tree: SceneTree, area: String, letter := -1, audit := false, edited := false) -> void:
	var old := tree.root.get_node_or_null("NoteReader") as Records
	if old:
		old.dismiss()
	var r := Records.new()
	r.name = "NoteReader"
	r.page = AuditorClue.RECORDS.keys().find(area) if letter < 0 else 8 + letter
	r.page = maxi(0, r.page) # In transit between departments.
	r.opened = r.page if letter >= 0 else -1
	r.corrected = edited
	if audit:
		r.audited_page = r.page
	r.add_to_group(&"clue_note")
	tree.root.add_child(r)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 6
	var world := get_tree().get_first_node_in_group(&"world") as Workshop
	hud = world.hud
	mouse = Input.mouse_mode
	was_paused = get_tree().paused
	get_tree().paused = true
	hud.hide()
	hud.set_process_unhandled_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var veil := ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.color = Color("070c11ce")
	add_child(veil)
	var folder := TextureRect.new()
	folder.texture = preload("res://assets/records/folder.png")
	veil.add_child(folder)
	folder.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	sheet = TextureRect.new()
	folder.add_child(sheet)
	paper = Control.new()
	paper.position = Vector2(0,60)
	paper.size = Vector2(640,275)
	folder.add_child(paper)
	tabs = Control.new()
	tabs.position = Vector2(45,5)
	tabs.size = Vector2(435,32)
	folder.add_child(tabs)
	for i in 3:
		_button(tabs, ["TIME CARDS","WASH BAY LETTERS","PA LOG"][i], _turn.bind(i*8), 145*i, 0, 130)
	active_tab = ColorRect.new()
	active_tab.color = Color("7d291c")
	active_tab.size = Vector2(107,3)
	active_tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	folder.add_child(active_tab)
	_button(folder, "<   PREV", _flip.bind(-1), 39, 392, 94)
	_button(folder, "NEXT   >", _flip.bind(1), 237, 392, 89)
	counter = _print(folder,"",156,400,15,TYPE,Color("e1c894"))
	action = _button(folder, "TRACK CARD", _action, 335, 392, 144)
	close = _button(folder, "CLOSE", dismiss, 500, 392, 94)
	_display()
	close.grab_focus()


func _button(parent: Control, title: String, callback: Callable, x: int, y: int, width: int) -> Button:
	var b := Button.new()
	b.text = title
	b.position = Vector2(x,y)
	b.size = Vector2(width,32)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", HEAD)
	b.add_theme_font_size_override("font_size", 14)
	var base := Color("282319") if parent == tabs else Color("f5dfb6")
	for state in ["font_color","font_focus_color","font_pressed_color","font_disabled_color"]:
		b.add_theme_color_override(state,base)
	b.add_theme_color_override("font_hover_color", Color("802218") if parent == tabs else Color("ffbc50"))
	for state in ["normal","pressed","hover","disabled"]:
		b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_width_bottom = 2
	focus.border_color = Color("773a22") if parent == tabs else Color("ebae53")
	b.add_theme_stylebox_override("focus",focus)
	b.pressed.connect(callback)
	parent.add_child(b)
	return b


func _print(parent: Control, value: String, x: int, y: int, pt: int, font: Font, colour: Color) -> Label:
	var l := Label.new()
	l.text = value
	l.position = Vector2(x,y)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font",font)
	l.add_theme_font_size_override("font_size",pt)
	l.add_theme_color_override("font_color",colour)
	parent.add_child(l)
	return l


# Set the baseline against preprinted lines, even when the text needs
# a smaller point size. Keep the text as live labels for the reader.
func _write(value: String, font: Font, pt: int, colour: Color, x: int, baseline: int, pitch: int, rows: int) -> void:
	var l := _print(paper,"",x,0,pt,font,colour)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size = Vector2(598-x,0)
	l.text = value
	while pt > 11 and l.get_line_count() > rows:
		pt -= 1
		l.add_theme_font_size_override("font_size",pt)
	l.add_theme_constant_override("line_spacing",pitch-l.get_line_height())
	l.position.y = baseline - 60 - ceilf(font.get_ascent(pt))
	l.set_meta("rows",rows)
	l.set_meta("width_limit",598-x)


func _heading(title: String) -> void:
	_print(paper,title.to_upper(),122,23,24,HEAD,Color("292c28"))


func _flip(step: int) -> void:
	_turn(page - page % 8 + posmod(page + step, 8))


func _turn(index: int) -> void:
	page = index
	corrected = false
	_display()


func _display() -> void:
	for child in paper.get_children():
		paper.remove_child(child)
		child.queue_free()
	var section := page / 8
	var i := page % 8
	var area: String = AuditorClue.RECORDS.keys()[i]
	for index in 3:
		tabs.get_child(index).disabled = index == section
	active_tab.position = Vector2(57 + section*145,33)
	counter.text = "%02d / 08" % (i+1)
	sheet.texture = CARDS[i] if section == 0 else FORMS[3 if corrected else section]
	action.hide()
	if section == 2:
		_heading(area.capitalize())
		var log := PackedStringArray()
		if i == 7 and GameState.flags.get("assembly.revealed", false):
			log.append_array(Prop.lines["as_reveal"])
		else:
			for key in PA[i]:
				if GameState.flags.get("said." + key, false):
					log.append(" ".join(Prop.lines[key]))
		_write("No recording on file." if log.is_empty() else "\n".join(log),TYPE,15,INK,69,156,21,10)
	elif section == 0:
		var data: Array = AuditorClue.RECORDS[area]
		var found: bool = GameState.flags.get(AuditorClue.flag_key(area), false)
		_heading(area.capitalize())
		if found:
			_write(data[1],HAND,19,INK,80,156,24,5)
			var stub := TextureRect.new()
			stub.texture = STUBS[i]
			stub.position = Vector2(437,204)
			stub.pivot_offset = Vector2(73,22)
			stub.rotation_degrees = [-4, 3, -2, -5, 2, 4, -4, 3][i]
			paper.add_child(stub)
			_write(data[2],HAND,18,RED,97,337,24,2)
			if page == audited_page:
				_print(paper,"+30 SEC",308,41,15,TYPE,RED).rotation = -.09
		else:
			_print(paper,"COPY MISSING",81,80,18,TYPE,RED).rotation = -.04
			_write(data[0],HAND,20,INK,80,204,24,4)
			_write("Look for a blue tab. If Rob visits, show him a part from this area for his copy.",HAND,17,FADED,97,337,24,2)
			action.text = "STOP TRACKING" if hud.tracked == area else "TRACK CARD"
			action.show()
	else:
		var note: Dictionary = WorkerNote.NOTES[i]
		var read: bool = page == opened or GameState.flags.get("note.%d.read" % i, false)
		if read:
			if corrected:
				_heading("Filed by Prop")
				_write(note.prop[0],TYPE,18,RED,83,180,24,6)
			else:
				_heading(note.by)
				_write(note.text[0],HAND,21,INK,94,180,24,7)
			action.text = "ORIGINAL" if corrected else "PROP’S COPY"
			action.show()
		else:
			_heading("Letter missing")
			_write("Check the passenger windows of the Wash Bay cars for paper with a blue tab. Lost letters come round again.",HAND,19,FADED,94,180,24,6)


func _action() -> void:
	if page < 8:
		var area: String = AuditorClue.RECORDS.keys()[page]
		hud.tracked = "" if hud.tracked == area else area
	else:
		corrected = not corrected
	_display()
	close.grab_focus()


func _process(delta: float) -> void:
	age += delta


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		if age > .22:
			dismiss()


func dismiss() -> void:
	if is_inside_tree():
		get_parent().remove_child(self)
	queue_free()


func _exit_tree() -> void:
	if is_instance_valid(hud):
		hud.show()
		hud.set_process_unhandled_input(true)
		if was_paused and hud.pause.visible:
			hud._show_controls(false)
	get_tree().paused = was_paused
	Input.mouse_mode = mouse
