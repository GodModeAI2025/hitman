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

func reset():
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
	remaining = C.get_meta("investigation")[0]
	cases += 1
	outcome = ""
	EventBus.investigation_started.emit()
	print("UNTERSUCHUNG Start ",area," ",p)

func tick(dt, actors):
	if remaining>0:
		remaining = maxf(0,remaining-dt)
		raise_area(sector,dt)
		if remaining==0: interview(actors)
	else:
		quiet += dt
		if quiet>=C.get_meta("bounds")[2]:
			quiet = 0
			search = false
			change(maxi(level-1,0))
	for area in noise.size():
		if remaining<=0 or area!=sector: noise[area] = maxf(noise[area]-dt*2,0)

func interview(actors):
	var settings = C.get_meta("investigation")
	var evidence = []
	var vague := 0
	var identity := false
	var local := false
	for npc in actors:
		if npc.down or npc.position.distance_to(scene)>settings[1]: continue
		var hint = false
		for record in npc.memories:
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
	elif local: change(2)
	print("UNTERSUCHUNG Ende ",outcome," · Aussagen ",evidence.size())
	EventBus.investigation_ended.emit(outcome)
