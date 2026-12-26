extends Node

const C = preload("res://data/missions/opening.tres")
var breath := 100.0
var lock := 0.0
var casts := 0
var used := false
var previous := 0
var active := {}
var cooldown := {}
var traces := []
var dark := -1
var marks: Array[Vector3] = []
var zones: Array[AABB] = []
var barriers: Array[AABB] = []
const D = preload("res://data/missions/tour.tres")

func reset():
	breath = C.get_meta("breath")
	lock = 0
	casts = 0
	used = false
	active.clear()
	cooldown.clear()
	traces.clear()
	marks.clear()
	zones.clear()
	barriers.clear()
	dark = -1

func residue(kind, p, area, life=null):
	traces.append({"kind":kind,"at":p,"area":area,"life":Database.traces[kind] if life==null else life,"found":false})

func discover(trace):
	if trace.found: return
	trace.found = true
	EventBus.trace_found.emit(trace.kind)
	Alarm.investigate(trace.at,trace.area)

func break_face(area,p):
	if active.erase("gesicht"):
		GameState.costume = previous
		residue("Scheinrest",p,area)
		Alarm.raise_area(area,15)

func tick(dt, observed, area, pos):
	if active.has("gesicht") and protected_point(pos): break_face(area,pos)
	var free = maxf(0,dt-lock)
	lock = maxf(0,lock-dt)
	if not observed: breath = minf(C.get_meta("breath"),breath+free)
	for a in cooldown: cooldown[a] = maxf(0,cooldown[a]-dt)
	for index in range(traces.size()-1,-1,-1):
		var r = traces[index]
		if r.life>0:
			r.life -= dt
			if r.life<=0: traces.remove_at(index)
	for id in active.keys():
		active[id] -= dt
		if active[id]<=0:
			if id=="gesicht": break_face(area,pos)
			elif id=="grosser_vorhang": dark = -1
			active.erase(id)

func perform(area, count):
	var t = C.get_meta("trick")
	if count<t[4] or cooldown.get(area,0)>0: return false
	cooldown[area] = t[3]
	breath = minf(C.get_meta("breath"),breath+t[1])
	Alarm.raise_area(area,t[2])
	return true

func reason(id, mission=1, pos=null):
	if mission==14: return "Heute nicht."
	if pos!=null and protected_point(pos): return "Hier wirkt keine Magie."
	if GameState.carrying: return "Beide Hände sind belegt."
	if not Database.spells.has(id) or not id in GameState.loadout: return "Nicht vorbereitet."
	if id in ["ablenkung","befehl","luecke"]: return "Noch nicht freigeschaltet."
	if Database.arts[Database.spells[id][5]]>1 and not Database.rehearsal: return "Noch nicht freigeschaltet."
	if Database.spells[id][1]==100 and used: return "Die große Nummer ist verbraucht."
	if breath<Database.spells[id][1]: return "Der Atem reicht nicht"
	return ""

func cast(id, area, pos, mission=1):
	if id in ["marke","schritt","mitnahme","grosse_reise"] or reason(id,mission,pos): return false
	if id=="grosse_stille" and not Database.rehearsal: return false
	spend(id,area,pos,Database.spells[id][1])
	return true

func spend(id,area,pos,cost):
	break_face(area,pos)
	breath -= cost
	casts += 1
	if cost==100:
		lock = C.get_meta("lock")
		used = true
		Alarm.raise_area(area,60,false)
		Alarm.change(Alarm.level+1)
		Alarm.quiet = 0
	if id=="grosser_vorhang": dark = area
	if id=="gesicht":
		previous = GameState.costume
		GameState.costume = 2
	if id in C.get_meta("durations"): active[id] = C.get_meta("durations")[id]
	EventBus.spell_cast.emit(id)

func protected_point(p):
	for box in zones:
		if box.has_point(p): return true
	return false

func blocked(a,b):
	for box in zones:
		if box.intersects_segment(a,b)!=null: return true
	for wall in barriers:
		if wall.intersects_segment(a,b)!=null: return true
	return false

# Der Aufrufer prüft die Fläche mit der Physik und übergibt nur ein freies Navigationsziel.
func travel(id,area,origin,point,visible,slot=-1,small=false,mission=1):
	var fail = reason(id,mission,origin)
	if fail: return fail
	var rules = D.get_meta("travel")
	var placing = id=="marke" and slot==-1
	var recall = id=="grosse_reise" or (id=="marke" and not placing)
	if not id in ["schritt","marke","mitnahme","grosse_reise"]: return "Kein Weg."
	if point==null or protected_point(point) or blocked(origin,point): return "Der Weg ist versperrt."
	if recall:
		if slot<0 or slot>=marks.size() or marks[slot].distance_to(point)>0.01: return "Keine Marke."
	elif not visible or point.distance_to(origin)>Database.spells.schritt[4]+.001: return "Kein sichtbares Ziel in Reichweite."
	if placing:
		if marks.size()>=rules.marks: return "Beide Marken sind gesetzt."
		for other in marks:
			if other.distance_to(point)<rules.spacing: return "Hier liegt schon eine Marke."
	var cost = Database.spells[id][1]
	if id=="marke" and recall: cost = rules.recall
	if id=="mitnahme":
		if not small or not "schritt" in GameState.loadout: return "Ein kleiner Gegenstand und Schritt sind nötig."
		cost += Database.spells.schritt[1]
	if breath<cost: return "Der Atem reicht nicht."
	spend(id,area,origin,cost)
	if placing: marks.append(point)
	else:
		var life = rules.long_trace if id=="grosse_reise" else Database.traces.Wegspur
		for p in [origin,point]: residue("Wegspur",p,area,life)
	return ""

func silence(pos,time,people):
	var rule = D.get_meta("travel")
	for n in people:
		if n.down or n.position.distance_to(pos)>Database.spells.grosse_stille[4]: continue
		n.memories = n.memories.filter(func(m): return m.time<time-rule.amnesia)
		n.dazed = rule.daze
		n.sees = false
		n.distraction = 0
