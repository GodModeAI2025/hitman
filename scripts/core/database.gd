extends Node

const M = preload("res://data/missions/opening.tres")
const V = preload("res://data/venues/variete.tres")
var missions = {"opening":M}
var venues = {"variete":V}
var arts = M.get_meta("arts")
var spells = M.get_meta("spells")
var props = M.get_meta("props")
var traces = M.get_meta("traces")
var score = M.get_meta("score")
var disguises := {}
var npcs := {}
var opportunities := {}

func _ready():
	for k in ["arts","spells","props","traces","score","timers","choices","catalogue"]:
		assert(M.has_meta(k),"Fehlende Missionsdaten "+k)
	for i in V.get_meta("disguises").size(): disguises[i] = V.get_meta("disguises")[i]
	for i in V.get_meta("home").size(): npcs[i] = V.get_meta("home")[i]
	for i in V.get_meta("opportunities").size(): opportunities[i] = V.get_meta("opportunities")[i]
	for key in M.get_meta("choices"):
		assert(key in spells or key in props,"Unbekannte Ausrüstung "+key)

func selection_valid(items):
	if items.size()!=8 or not items[7] in ["grosse_hand","grosser_vorhang"]: return false
	for i in 8:
		var id = items[i]
		if items.count(id)!=1: return false
		if i<4 and (not spells.has(id) or spells[id][1]>=100 or arts[spells[id][5]]>1): return false
		if i in [4,5,6] and (not props.has(id) or props[id][1]>1): return false
	return true
