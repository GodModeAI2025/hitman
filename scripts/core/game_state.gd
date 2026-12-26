extends Node
const SAVE = "user://kampagne.json"
var completed := {}
var loadout = preload("res://data/missions/opening.tres").get_meta("choices").duplicate()
var costume = 0
var carrying = false
var found = false
var knockout = false
var gloved = false
var concealed = 0.0
var lit = false
var charges = 3
var look = 0.0
var key = false

func _ready():
	restore()

func reset():
	costume = 0
	carrying = false
	found = false
	knockout = false
	gloved = false
	concealed = 0
	lit = false
	key = false
	charges = Database.M.get_meta("charges")
	look = 0

func allowed(area, booked=false):
	return Database.V.get_meta("levels")[costume]>=Database.V.get_meta("access")[area] or (booked and costume==0 and area==1)

func restore(path=SAVE):
	if not FileAccess.file_exists(path): return
	var saved = JSON.parse_string(FileAccess.get_file_as_string(path))
	if saved is Dictionary and saved.get("opening") is Dictionary: completed = saved

func save(rank, tasks, path=SAVE):
	var last = completed.get("opening",{})
	var earned = last.get("tasks",[]).duplicate()
	for t in tasks:
		if not t in earned: earned.append(t)
	var record = {"opening":{"rank":rank,"tasks":earned,"found":found or last.get("found",false),"act":1}}
	var file = FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file: return false
	file.store_string(JSON.stringify(record))
	file.flush()
	var ok = file.get_error()==OK
	file.close()
	if not ok or DirAccess.rename_absolute(path+".tmp",path)!=OK: return false
	completed = record
	return true
