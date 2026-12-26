extends Node

const C = preload("res://data/missions/opening.tres")
var noise = [0.0,0.0,0.0,0.0]
var level := 0
var peak := 0
var quiet := 0.0
var remaining := 0.0
var scene := Vector3.ZERO
var sector := 0
var outcome := ""
var cases := 0
var search := false
var witnesses := []
var investigator := 3
var locked := -1
var next_witness := 0
var statements := []
var stop := Vector3.ZERO

func destination():
	return stop

func reset():
	locked=-1
	witnesses.clear()
	statements.clear()
	noise.resize(Database.V.get_meta("rooms").size())
	noise.fill(0.0)
	level = 0
	peak = 0
	quiet = 0
	remaining = 0
	outcome = ""
	cases = 0
	search = false

func change(value):
	if level==value: return
	level = clampi(value,0,2)
	peak = maxi(peak,level)
	EventBus.alarm_changed.emit(level)

func raise_area(area, amount, check=true):
	noise[area] = clampf(noise[area]+amount,0,100)
	var b = C.get_meta("bounds")
	if check:
		var next = int(noise[area]>=b[0])+int(noise[area]>=b[1])
		if next>level: change(next)
		quiet = 0

func investigate(p, area):
	quiet = 0
	if remaining>0: return
	sector = area
	scene = p
	stop = p
	witnesses.clear()
	statements.clear()
	next_witness=0
	investigator=3
	remaining = C.get_meta("investigation")[0]
	cases += 1
	outcome = ""
	EventBus.investigation_started.emit()
	print("UNTERSUCHUNG Start ",area," ",p)

func tick(dt, actors):
	if remaining>0:
		remaining = maxf(0,remaining-dt)
		raise_area(sector,dt)
		if witnesses.is_empty():
			for id in [3,4,2,1]:
				if not actors[id].down:
					investigator=id
					break
			for npc in actors:
				if not npc.down and npc.position.distance_to(scene)<=C.get_meta("investigation")[1]: witnesses.append(npc)
			witnesses.sort_custom(func(a,b): return a.position.distance_squared_to(scene)<b.position.distance_squared_to(scene))
		var limit=ceili(witnesses.size()*clampf(1.-remaining/68.,0.,1.))
		while next_witness<limit:
			var witness=witnesses[next_witness]
			next_witness+=1
			if witness.down: continue
			stop=witness.position
			statements.append(witness.memories.duplicate(true))
		if remaining==0:
			interview(actors)
			witnesses.clear()
	else:
		quiet += dt
		if quiet>=C.get_meta("bounds")[2]:
			quiet = 0
			search = false
			locked=-1
			change(maxi(level-1,0))
	for area in noise.size():
		if remaining<=0 or area!=sector: noise[area] = maxf(noise[area]-dt*2,0)

func interview(actors):
	var settings = C.get_meta("investigation")
	var evidence = []
	var vague := 0
	var identity := false
	var local := false
	for memories in statements:
		var hint = false
		for record in memories:
			evidence.append(record)
			if record.confidence>=settings[2]:
				if record.kind in ["face","spell","disguise"]: identity = true
				else: local = true
			elif record.kind in ["face","disguise"]: hint = true
		if hint: vague += 1
	for npc in actors:
		if npc.guard:
			for record in evidence: Perception.remember(npc,record.kind,record.confidence,record.time,record.subject)
	search = identity or vague>=3
	outcome = "Person" if search else ("Bereich" if local else "Nichts")
	if search: change(maxi(level,1))
	elif local:
		locked=sector
		change(2)
	print("UNTERSUCHUNG Ende ",outcome," · Aussagen ",evidence.size())
	EventBus.investigation_ended.emit(outcome)
