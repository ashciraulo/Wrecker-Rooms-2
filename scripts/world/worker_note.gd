class_name WorkerNote
extends Node3D
## A note from a past worker, caught in the window of a Wash Bay car. Press E to read it.
## The first time you read a note you see what the worker wrote. Prop doesn't like that: the
## next time you find the same note, Prop has "corrected" it, and says so on the PA.
## Read state lives in GameState.flags ("note.<n>.read"); stat "notes_read" counts them.

## Each note: the worker's lines, then Prop's corrected version.
const NOTES := [
	{
		"by": "Ana  /  0417",
		"text": [
			"Rob, save me the window seat on the bus. If I’m late, give the driver two knocks for me. He’ll know."
		],
		"prop": [
			"Seat reserved for A. Bell, 0417. Transport arranged on site."
		]
	},
	{
		"by": "Mick  /  wash crew",
		"text": [
			"Ana’s red mug is still on the draining board. Leave it there. She goes spare if you use it for brushes."
		],
		"prop": [
			"One red mug, washed, dried and returned to its owner."
		]
	},
	{
		"by": "Jo  /  lost property",
		"text": [
			"Pair of boots, size five. Still tied. How do you get your feet out of boots done up that tight?"
		],
		"prop": [
			"Boots collected by a member of staff. A little tight, she said."
		]
	},
	{
		"by": "Kev  /  maintenance",
		"text": [
			"Can somebody come and listen to this horn? I’ve got the bloody thing on the bench and the car’s still doing it."
		],
		"prop": [
			"Tested horn on bench. No fault found."
		]
	},
	{
		"by": "Priya  /  wages",
		"text": [
			"Rob, I’ve put fresh carbon in your drawer. Use a biro and press hard. If he changes the figures again we’ll have both sets."
		],
		"prop": [
			"Please use the top sheet for all enquiries. The copy underneath may show an earlier rate."
		]
	},
	{
		"by": "Shaz  /  nights",
		"text": [
			"We’ve been leaving the radio on for the bloke on the tannoy. Last night he sang along. He’s got a nice voice when he forgets we’re here."
		],
		"prop": [
			"The radio must stay on throughout the shift. Please."
		]
	},
	{
		"by": "Ana  /  back of a payslip",
		"text": [
			"Rob, it’s me. I’m in the wash again. I can feel the brushes go over my back. I’ve tried shouting. Can you hear the tapping?"
		],
		"prop": [
			"Rob, it’s me. I’m fine. Go home."
		]
	},
	{
		"by": "R.  /  returned with wages",
		"text": [
			"You can stop sending me that last one. My sister’s never told me to go home in her life. She’d say wait for me."
		],
		"prop": [
			"Rob, wait for me."
		]
	}
]
## Chance a new Wash Bay car has a note in it, while there are notes left unread.
const CHANCE := 0.3

var index := 0


static func maybe_place(car: Car, rng: RandomNumberGenerator) -> WorkerNote:
	var existing := car.get_node_or_null("WorkerNote") as WorkerNote
	if existing and not existing.is_queued_for_deletion():
		return existing
	if GameState.get_stat(&"notes_read") >= NOTES.size() and rng.randf() > CHANCE:
		return null
	var b: Dictionary = car.def.body
	if b.is_empty():
		return null
	var n := WorkerNote.new()
	n.index = _pick(rng)
	n.name = "WorkerNote"
	car.add_child(n)
	# Tucked under the passenger window seal, accessible before stripping.
	n.position = Vector3(float(b.cabin_front) - 0.24, float(b.belt_y) + 0.07, float(b.width) * 0.5 + 0.045)
	n.rotation.x = PI / 2
	return n


# Replace lost letters on later cars, skipping copies still circulating.
static func _pick(rng: RandomNumberGenerator) -> int:
	var busy := {}
	for letter in Engine.get_main_loop().get_nodes_in_group(&"wash_letters"):
		if not letter.is_queued_for_deletion():
			busy[letter.index] = true
	var fallback := -1
	for i in NOTES.size():
		if not GameState.flags.get("note.%d.read" % i, false):
			if not busy.has(i):
				return i
			if fallback < 0:
				fallback = i
	return fallback if fallback >= 0 else rng.randi() % NOTES.size()


func _ready() -> void:
	add_to_group(&"wash_letters")
	Art.box(self, Vector3(.045,.01,-.088),Vector3(.055,.009,.043), Greybox.mat(Color("50dffa"),1.7))
	var body := Art.solid(self, Vector3(0, 0.004, 0), Vector3(0.14, 0.008, 0.18), Art.make("note_paper", Color.WHITE, {"uv": true}))
	body.set_meta(&"interact_target", self)
	# A bigger, invisible pick box so it's easy to aim at through the door gap.
	var shape := body.get_child(body.get_child_count() - 1) as CollisionShape3D
	if shape and shape.shape is BoxShape3D:
		(shape.shape as BoxShape3D).size = Vector3(0.24, 0.08, 0.28)


func is_corrected() -> bool:
	return GameState.flags.get("note.%d.read" % index, false)


func lines() -> Array:
	var n: Dictionary = NOTES[index]
	return n.prop if is_corrected() else n.text


func get_prompt(_player) -> String:
	return "[E] Read the note"


func interact(_player) -> void:
	var corrected := is_corrected()
	Records.open(get_tree(), "wash_bay", index, false, corrected)
	Sfx.play_3d(&"pickup", global_position, -14.0, 1.6)
	if corrected:
		Prop.event_random("note_corrected")
	else:
		GameState.flags["note.%d.read" % index] = true
		GameState.bump_stat(&"notes_read")
		var count := GameState.get_stat(&"notes_read")
		if count == 1:
			Prop.event("first_note")
		elif count == 3:
			Prop.event("third_note")
		elif not Prop.is_speaking():
			Prop.event_random("note_read")
	queue_free()
