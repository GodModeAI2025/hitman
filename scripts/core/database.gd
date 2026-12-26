extends Node

const M = preload("res://data/missions/opening.tres")
const TOUR = preload("res://data/missions/tour.tres")
var venues = {"opening":preload("res://data/venues/variete.tres"),"opera":preload("res://data/venues/opera.tres"),"circus":preload("res://data/venues/circus.tres"),
	"salon":preload("res://data/venues/salon.tres"),"train":preload("res://data/venues/train.tres")}
var missions = {"opening":M}
var current := "opening"
var V: Resource = venues.opening
var rehearsal := false
var arts = M.get_meta("arts")
var spells = M.get_meta("spells").duplicate()
var props = M.get_meta("props")
var traces = M.get_meta("traces")
var score = M.get_meta("score")
var disguises := {}
var npcs := {}
var opportunities := {}

func _ready():
	for k in ["arts","spells","props","traces","score","timers","choices","catalogue"]:
		assert(M.has_meta(k),"Fehlende Missionsdaten "+k)
	spells.merge(TOUR.get_meta("spells"))
	for id in venues:
		if id=="opening": continue
		var data = venues[id]
		for k in TOUR.get_meta_list():
			if not data.has_meta(k): data.set_meta(k,TOUR.get_meta(k))
		missions[id] = data
	activate("opening")
	for arg in OS.get_cmdline_user_args():
		if not OS.get_cmdline_user_args().has("--dev"): break
		if arg.begins_with("--venue=") and arg.get_slice("=",1) in venues: activate(arg.get_slice("=",1))
		if arg in ["--way","--still"]: rehearsal = true

func activate(id):
	current = id
	V = venues[id]
	disguises.clear()
	npcs.clear()
	opportunities.clear()
	for i in V.get_meta("disguises").size(): disguises[i] = V.get_meta("disguises")[i]
	for i in V.get_meta("home").size(): npcs[i] = V.get_meta("home")[i]
	for i in V.get_meta("opportunities").size(): opportunities[i] = V.get_meta("opportunities")[i]
	for key in M.get_meta("choices"):
		assert(key in spells or key in props,"Unbekannte Ausrüstung "+key)

func selection_valid(items):
	if items.size()!=8 or not items[7] in (["grosse_hand","grosser_vorhang","grosse_reise","grosse_stille"] if rehearsal else ["grosse_hand","grosser_vorhang"]): return false
	for i in 8:
		var id = items[i]
		if items.count(id)!=1: return false
		if i<4 and (not spells.has(id) or spells[id][1]>=100 or arts[spells[id][5]]>(2 if rehearsal else 1)): return false
		if i in [4,5,6] and (not props.has(id) or props[id][1]>1): return false
	return true
