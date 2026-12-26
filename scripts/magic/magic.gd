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

func reset():
	breath = C.get_meta("breath")
	lock = 0
	casts = 0
	used = false
	active.clear()
	cooldown.clear()
	traces.clear()
	dark = -1

func residue(kind, p, area):
	traces.append({"kind":kind,"at":p,"area":area,"life":Database.traces[kind],"found":false})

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

func reason(id, mission=1):
	if mission==14: return "Heute nicht."
	if GameState.carrying: return "Beide Hände sind belegt."
	if not Database.spells.has(id) or not id in GameState.loadout: return "Nicht vorbereitet."
	if Database.spells[id][1]==100 and used: return "Die große Nummer ist verbraucht."
	if breath<Database.spells[id][1]: return "Der Atem reicht nicht"
	return ""

func cast(id, area, pos, mission=1):
	if reason(id,mission): return false
	break_face(area,pos)
	var cost = Database.spells[id][1]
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
	return true
