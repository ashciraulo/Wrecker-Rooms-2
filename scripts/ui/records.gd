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
var paper: VBoxContainer
var tabs: HBoxContainer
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
	var frame := PanelContainer.new()
	veil.add_child(frame)
	frame.set_anchors_preset(Control.PRESET_CENTER)
	frame.offset_left = -263
	frame.offset_top = -179
	frame.offset_right = 263
	frame.offset_bottom = 179
	var stock := StyleBoxFlat.new()
	stock.bg_color = Color("e4d7b6")
	stock.border_color = Color("4899a2")
	stock.border_width_left = 9
	stock.shadow_size = 10
	stock.set_content_margin_all(18)
	frame.add_theme_stylebox_override("panel", stock)
	var file := VBoxContainer.new()
	frame.add_child(file)
	tabs = HBoxContainer.new()
	file.add_child(tabs)
	_button(tabs, "Time cards", _turn.bind(0))
	_button(tabs, "Wash Bay letters", _turn.bind(8))
	_button(tabs, "PA log", _turn.bind(16))
	paper = VBoxContainer.new()
	paper.add_theme_constant_override("separation", 9)
	paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	file.add_child(paper)
	var row := HBoxContainer.new()
	file.add_child(row)
	_button(row, "Previous", _flip.bind(-1))
	_button(row, "Next", _flip.bind(1))
	action = _button(row, "Track", _action)
	close = _button(row, "Close", dismiss)
	_display()
	close.grab_focus()


func _button(parent: Control, title: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = title
	b.add_theme_font_size_override("font_size", 13)
	b.custom_minimum_size.y = 29
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(callback)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("30393b")
	style.border_color = Color("594839")
	style.border_width_bottom = 2
	b.add_theme_stylebox_override("normal",style)
	var selected := style.duplicate() as StyleBoxFlat
	selected.bg_color = Color("873f2b")
	b.add_theme_stylebox_override("disabled",selected)
	b.add_theme_color_override("font_disabled_color", Color("ffefcd"))
	parent.add_child(b)
	return b


func _line(value: String, size: int, colour: Color) -> void:
	var l := Label.new()
	l.text = value
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	paper.add_child(l)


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
	tabs.get_child(0).disabled = page < 8
	tabs.get_child(1).disabled = page >= 8 and page < 16
	tabs.get_child(2).disabled = page >= 16
	action.hide()
	if page >= 16:
		var i := page - 16
		var area: String = AuditorClue.RECORDS.keys()[i]
		_line("INTERCOM     /     EXTRACTS     •     %02d of 08" % (i+1), 12, RED)
		_line(area.capitalize(), 20, INK)
		var log := PackedStringArray()
		if i == 7 and GameState.flags.get("assembly.revealed", false):
			log.append_array(Prop.lines["as_reveal"])
		else:
			for key in PA[i]:
				if GameState.flags.get("said." + key, false):
					log.append(" ".join(Prop.lines[key]))
		_line("No recording on file." if log.is_empty() else "\n".join(log), 14, INK)
	elif page < 8:
		var area: String = AuditorClue.RECORDS.keys()[page]
		var data: Array = AuditorClue.RECORDS[area]
		var found: bool = GameState.flags.get(AuditorClue.flag_key(area), false)
		var stamp := "    /    +30 SEC RETURNED" if page == audited_page else ""
		_line("R. BELL     /     PAYROLL     •     %02d of 08%s" % [page + 1, stamp], 12, RED)
		_line(area.capitalize(), 21, INK)
		if found:
			_line(data[1], 15, INK)
			_line(data[2], 14, RED)
		else:
			_line("COPY MISSING", 13, RED)
			_line(data[0], 16, INK)
			_line("Look for a blue tab. If Rob visits, show him a part from this area for his copy.", 14, FADED)
			action.text = "Stop tracking" if hud.tracked == area else "Track card"
			action.show()
	else:
		var i := page - 8
		var note: Dictionary = WorkerNote.NOTES[i]
		var read: bool = page == opened or GameState.flags.get("note.%d.read" % i, false)
		_line("WASH BAY     /     LOST PROPERTY     •     %02d of 08" % (i+1), 12, RED)
		if read:
			_line("Filed by the Proprietor" if corrected else note.by, 20, INK)
			_line(note.prop[0] if corrected else note.text[0], 17, RED if corrected else INK)
			action.text = "Original" if corrected else "Prop’s copy"
			action.show()
		else:
			_line("Letter missing", 20, INK)
			_line("Check the passenger windows of the Wash Bay cars for paper with a blue tab. Lost letters come round again.", 16, FADED)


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
