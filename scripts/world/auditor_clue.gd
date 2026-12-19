class_name AuditorClue
extends Node3D
## One of the Auditor's notes: an optional clue, one per area, for the Clock Out ending.
## The Auditor was a worker who tried to leave. The notes are scratched on a time card left
## somewhere out of the way. Reading one sets GameState flag "clue.<area>".
##
## Place one per area with AuditorClue.place(parent, area_id, position, yaw).
## Finale counts the clues that exist in the world, so an area without one never blocks
## the ending.

signal read(area: String)

# Location, carbon copy, handwritten lead. Filing order is progression order.
const RECORDS := {
	"workshop": [
		"By the left roller door. Look low on the back wall.",
		"My sister Ana missed the bus home. I waited through three more.\n\nI do payroll. I know she started at 7:58. I can't tell you when she left. The clock stamped IN on both sides.",
		"Her last job was in the yard. Try the containers by the gate."
	],
	"back_lot": [
		"Check the yard side of the container wall near the gate.",
		"Ana and I used to ride in the back of Dad's van. Two knocks on the cab meant pull over. Usually because I was going to be sick.\n\nHeard it today from a saloon hanging off the crane. I made them put it down.",
		"Copied the lot number. Left a page from the register by the Showroom entrance."
	],
	"showroom": [
		"Just inside the Showroom. Check the wall beside the entrance.",
		"Lot 0417. I know that number. Ana used to write the seven with a bar through it so I wouldn't pay the wrong bloke again.\n\nI've checked six more against wages. Six more people who missed their bus.",
		"They send the paperwork through the wash. Check the lockers and the cars."
	],
	"wash_bay": [
		"Last locker against the end wall. Loose letters ride on the cars.",
		"Prop can change the top sheet. I watched the word MISSING turn into TRANSFERRED while the ink was wet.\n\nThe carbon underneath still says MISSING. I've pinned a blue copy in each department. Eight in all. Keep them.",
		"In Quarters, face the way you came in. Walk backwards down the repeating locker hall."
	],
	"quarters": [
		"Walk backwards down the repeating locker corridor. Keep going until the bunk.",
		"I tried walking backwards the way Ana did when we were kids, stepping in my footprints in the snow. Got to the end that way.\n\nAt roll call they read out 0417. I almost answered for her. A horn beat me to it.",
		"She kept a spare blanket in the car park. Look by the mattress in the Deep."
	],
	"undercroft": [
		"Beyond the chargers, by the mattress at the dark end of the Deep.",
		"Found a deduction on Ana's last payslip. They charged her for the time between the bell and the punch. Thirty seconds.\n\nThat's when Overtime took her. If you see me, hold up a part from that floor. I can put those seconds back on your clock.",
		"Follow the long hall in Pipeworks to the boiler room. Keep going past the same lights."
	],
	"pipeworks": [
		"Take the long hall off the north wall all the way to the boiler room.",
		"Two knocks. I shut the valve and heard her again, further along. I followed the sound all the way to the press.\n\nI asked Prop to stop the line. He said he couldn't reach the switch any more. I thought he was taking the piss.",
		"One last copy beside the Assembly crusher."
	],
	"assembly": [
		"Beside the crusher on the Assembly line.",
		"The old clock can still stamp OUT. I tried it with seven copies. It spat the lot back at me. You'll need all eight.\n\nWhen the last quota goes up, follow the floor lamps to the end of the walkway. Feed your card in backwards.",
		"Go on. I'll wait for the next bus with Ana."
	]
}

var area := ""
var text := ""
var _tab: MeshInstance3D
var _card: MeshInstance3D


static func place(parent: Node3D, p_area: String, pos: Vector3, yaw := 0.0) -> AuditorClue:
	var c := AuditorClue.new()
	c.area = p_area
	c.text = RECORDS[p_area][1]
	c.name = "AuditorClue_" + p_area
	parent.add_child(c)
	c.position = pos
	c.rotation.y = yaw
	return c


static func flag_key(p_area: String) -> String:
	return "clue." + p_area


func is_found() -> bool:
	return GameState.flags.get(flag_key(area), false)


func _ready() -> void:
	add_to_group(&"auditor_clues")
	# A time card pinned at an angle, with scratched tally marks round it.
	var body := StaticBody3D.new()
	body.collision_layer = Greybox.LAYER_WORLD
	body.collision_mask = 0
	body.set_meta(&"interact_target", self)
	add_child(body)
	Greybox.box_shape(body, Vector3(0, 0, 0.02), Vector3(0.3, 0.36, 0.06))
	_card = Art.box(body, Vector3(0, 0, 0.012), Vector3(0.18, 0.26, 0.004), Greybox.mat(Color(0.86, 0.8, 0.62), 0.38, false))
	_tab = Art.box(body, Vector3(-.042,.127,.013), Vector3(.097,.063,.006), Greybox.mat(Color("50dffa"),1.7))
	_tab.rotation.z = .18
	_card.rotation.z = 0.18
	Art.box(body, Vector3(0.01, 0.07, 0.016), Vector3(0.03, 0.03, 0.004), Art.surface("steel_dark"))  # the pin
	var scratch := Greybox.mat(Color(0.75, 0.73, 0.68), 0.15, false)
	for i in 5:
		Art.box(body, Vector3(-0.13 + i * 0.012, -0.12, 0.004), Vector3(0.004, 0.07, 0.003), scratch)
	Art.box(body, Vector3(-0.106, -0.12, 0.005), Vector3(0.07, 0.004, 0.003), scratch).rotation.z = 0.6
	var l := Greybox.label(body, "R.", Vector3(0.005, -0.04, 0.016), 0.0025, Color(0.25, 0.08, 0.05), 32)
	l.rotation.z = 0.18
	_refresh()


func _refresh() -> void:
	if _card:
		_tab.visible = not is_found()
		_card.transparency = 0.35 if is_found() else 0.0


func get_prompt(_player) -> String:
	return "[E] Read the time card" if not is_found() else "[E] Read the time card again"


func interact(_player, audited := false) -> void:
	var first := not is_found()
	GameState.flags[flag_key(area)] = true
	Sfx.play_3d(&"pickup", global_position, -6.0, 0.7, 0.05)
	Records.open(get_tree(), area, -1, audited)
	_refresh()
	var world := get_tree().get_first_node_in_group(&"world") as Workshop
	if world.hud.tracked == area:
		world.hud.tracked = ""
	if first:
		GameState.bump_stat(&"clues_found")
		read.emit(area)
		if GameState.get_stat(&"clues_found") == RECORDS.size():
			Prop.say("Eight copies. Rob, you stubborn old sod. You kept the whole set.")
