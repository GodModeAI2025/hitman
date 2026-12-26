extends RefCounted

func run(t):
	var d=t.root.get_node("Database")
	var m=t.root.get_node("Magic")
	var g=t.root.get_node("GameState")
	var a=t.root.get_node("Alarm")
	var p=t.root.get_node("Perception")
	var original=g.completed.duplicate(true)
	var loadout=g.loadout.duplicate()
	var file="user://tour_%d.json"%Time.get_ticks_usec()
	g.completed.clear()
	g.reset()
	t.check(g.unlocked("opening") and not g.unlocked("opera") and not g.unlocked("circus"),"Kampagne beginnt im Varieté")
	t.check(g.save("Laut",["Original"],file) and g.unlocked("opera") and not g.unlocked("circus"),"Oper nach erstem Abschluss unabhängig vom Rang")
	var radii={"handgriff":0,"tausch":2,"knoten":1,"doppel":3,"kulisse":5,"stimme":0,"gesicht":0,"schritt":8,"marke":0,"mitnahme":0,"ablenkung":0,"befehl":0,"luecke":0}
	for id in radii:
		var r=d.spells[id][2]
		t.check(r==radii[id] and is_equal_approx(p.radius(r,0),float(r)) and is_equal_approx(p.radius(r,1),r*.6) and is_equal_approx(p.radius(r,2),r*.36),"Radius und zwei Wände · "+id)
	var o=Vector3.ZERO
	var end=Vector3(8,0,0)
	g.loadout=["schritt","marke","mitnahme","gesicht","karten","muenze","handschuh","grosse_reise"]
	t.check(not d.selection_valid(g.loadout) and m.travel("schritt",0,o,end,true)!="","Weg bleibt in Akt I gesperrt")
	d.rehearsal=true
	m.reset()
	t.check(m.travel("schritt",0,o,end,false)!="" and m.travel("schritt",0,o,end*1.01,true)!="" and m.travel("schritt",0,o,null,true)!="" and m.breath==100,"Ungesehen, zu weit oder ohne Boden")
	m.zones.append(AABB(Vector3(2,-1,-1),Vector3(3,3,3)))
	t.check(m.travel("schritt",0,o,end,true)!="" and m.travel("marke",0,end*.5,end*.5,true)!="" and m.marks.is_empty(),"Nullzone sperrt Start und Durchquerung")
	for id in g.loadout:
		if id in d.spells: t.check(m.reason(id,1,end*.5)!="","Nullzone sperrt "+id)
	t.check(m.cast("gesicht",0,o),"Gesicht außerhalb der Sperre")
	m.tick(.01,true,0,end*.5)
	t.check(not m.active.has("gesicht") and g.costume==0,"Nullzone beendet Illusion")
	m.reset()
	m.barriers.append(AABB(Vector3(2,-1,-1),Vector3(1,2,2)))
	t.check(m.travel("schritt",0,o,end,true)!="" and m.breath==100,"Magische Wand ohne Kosten")
	m.barriers.clear()
	t.check(m.travel("schritt",0,o,end,true)=="" and m.breath==70 and m.traces.size()==2,"Schritt 8 m, 30 Atem und zwei Spuren")
	m.tick(180,true,0,o)
	t.check(m.traces.is_empty() and m.travel("mitnahme",0,o,end,true)!="" and m.breath==70,"Spuren 180 s und keine Person als Gepäck")
	g.carrying=true
	t.check(m.travel("mitnahme",0,o,end,true,-1,true)!="","Kein Körper beim Schritt")
	g.carrying=false
	t.check(m.travel("mitnahme",0,o,end,true,-1,true)=="" and m.breath==30,"Mitnahme kostet 30 plus 10")
	m.reset()
	for pt in [o,end]: t.check(m.travel("marke",0,pt,pt,true)=="","Marke "+str(m.marks.size()))
	t.check(m.marks.size()==2 and m.travel("marke",0,end*2,end*2,true)!="" and m.breath==70,"Keine dritte Marke")
	t.check(m.travel("marke",0,end*3,o,false,0)=="" and m.breath==45,"Rücksprung ohne Sichtlinie kostet 25")
	m.tick(180,false,0,o)
	m.zones.append(AABB(Vector3(2,-1,-1),Vector3(1,2,2)))
	t.check(m.travel("grosse_reise",0,end*3,o,false,0)!="" and m.breath==100,"Große Reise scheitert an Nullgrenze")
	m.zones.clear()
	a.reset()
	t.check(m.travel("grosse_reise",0,end*3,o,false,0)=="" and m.breath==0 and a.level==1 and m.used,"Große Reise, 100 Atem, eine Alarmstufe")
	m.tick(299.5,false,0,o)
	t.check(m.traces.size()==2 and m.traces[0].at==end*3 and m.traces[1].at==o,"Beide Spuren vor 300 s")
	m.tick(.5,false,0,o)
	t.check(m.traces.is_empty() and m.travel("grosse_reise",0,end*3,o,false,0)!="","300 s und einmalige Große Nummer")
	g.loadout=loadout.duplicate()
	d.rehearsal=false
	for id in ["opera","circus"]:
		d.activate(id)
		var s=load("res://scenes/venues/variete.tscn").instantiate()
		t.root.add_child(s)
		for f in 180:
			await t.physics_frame
			if s.screen=="main": break
		var world=s.get_world_3d().navigation_map
		t.check(NavigationServer3D.map_get_closest_point_owner(world,d.V.get_meta("start"))==s.get_node("Corridor").get_rid(),id+" · eigenes Navigationsnetz nach Szenenwechsel")
		t.check(s.screen=="main" and s.actors.size()==(60 if id=="opera" else 40),id+" · Besetzung")
		t.check(s.actors[12].body.sitting==float(id=="opera"),id+" · Besetzung beginnt in ihrer Ruhepose")
		var v=d.V
		for suit in 5:
			g.costume=suit
			for zone in v.get_meta("rooms").size():
				t.check(g.allowed(zone)==(zone==0 or suit in [2,4] or (suit==1 and zone<4)),id+" Zutritt %d/%d"%[suit,zone])
		g.costume=0
		s.player.position=v.get_meta("places").note2+Vector3(0,0,1.1)
		t.check(s.nearby()=="note2",id+" · der dritte Anschlag ist vor der Garderobe lesbar")
		s.player.position=v.get_meta("start")
		for i in 4:
			s.interact("note"+str(i))
			s.interact("rig"+str(i))
			s.run.opportunities(v.get_meta("deadlines")[i],"route"+str(i),true)
			t.check(s.run.progress[i]==3,id+" · "+d.opportunities[i])
			s.run.reset()
		s.run.opportunities(1900,"rest",false)
		t.check(s.run.progress==[-1,-1,-1,-1],id+" · alle vier Zeitfenster können verfallen")
		s.run.reset()
		a.reset()
		g.costume=0
		s.run.kill(1250,"Hand",0)
		t.check(s.run.can_exit("portal") and not s.run.can_exit("hatch") and not s.run.can_exit("yard"),id+" · Hauptausgang")
		s.run.unlocked=true
		g.costume=1
		t.check(s.run.can_exit("yard") and s.run.can_exit("hatch"),id+" · Seitentor und Personalweg")
		if id=="opera":
			t.check(s.hall.audible(720) and not s.hall.audible(736) and s.hall.audible(744),"Tutti und Pause")
			var npc=s.actors[2]
			npc.position=Vector3(0,0,10)
			npc.rotation.y=0
			s.seconds=720.33
			s.station="bow"
			s.hall.cue=true
			s.hall.animate(s,0)
			t.check(s.actors[0].body.conducting>.99 and s.actors[5].body.conducting>.99 and s.hall.flash.visible,"Roth gibt den Einsatz, das Pult folgt im selben Takt")
			s.seconds=720
			s.sound(Vector3(0,0,9),5)
			t.check(npc.memories.is_empty(),"Orchester maskiert den Lärm")
			s.seconds=738
			s.sound(Vector3(0,0,9),5)
			t.check(npc.memories.size()==1,"In der Pause wird das Geräusch gehört")
			s.player.position=Vector3(0,0,11)
			var near=s.actors[3]
			near.position=Vector3(0,0,-4)
			var far=s.actors[4]
			far.position=Vector3(0,0,-4.1)
			for n in [npc,near,far]:
				n.memories.clear()
				p.remember(n,"face",.9,677)
				p.remember(n,"spell",.9,678)
			d.rehearsal=true
			g.loadout[7]="grosse_stille"
			s.cast("grosse_stille")
			t.check(near.memories.size()==1 and npc.memories.size()==1 and near.dazed==10 and far.memories.size()==2 and far.dazed==0,"Große Stille · 15 m, 60 s und 10 s Benommenheit")
			g.loadout=["schritt","marke","mitnahme","stimme","karten","muenze","handschuh","grosse_reise"]
			a.reset()
			m.reset()
			s.player.position=Vector3(0,0,15)
			s.player.yaw=0
			s.cast("marke")
			print("MARKE ",s.message," ",m.breath," ",g.loadout)
			t.check(m.marks.size()==1 and s.player.position.z==15,"Marke auf dem begehbaren Boden")
			s.cast("schritt")
			print("SCHRITT ",s.message," ",s.player.position)
			t.check(absf(s.player.position.z-7)<.03 and m.breath==55,"Schritt versetzt die Spielfigur")
			d.rehearsal=false
			g.loadout=loadout.duplicate()
			g.loadout[7]="grosser_vorhang"
		else:
			t.check(s.hall.moving.is_empty(),"Zeltwiese ohne Türen")
			var guest=s.actors[12]
			var start=guest.position
			for j in 120: guest.advance(start,Vector3(0,0,3),1.65,1./60.,s.hall)
			t.check(guest.position==start and guest.body.stride==0.,"Stehende Gäste gleiten nicht über die Wiese")
			var x=Vector3(-5,0,4)
			var y=Vector3(-5,0,6)
			t.check(s.clear(x,y),"Freie Sicht am Wagen")
			s.interact("screen0")
			await t.physics_frame
			t.check(not s.clear(x,y),"Aufgespanntes Tuch unterbricht Sichtlinie")
			s.interact("screen0")
			await t.physics_frame
			t.check(s.clear(x,y),"Tuch wieder einrollen")
		a.reset()
		m.reset()
		s.seconds=1250
		s.station="dead"
		s.player.position=v.get_meta("start")
		s.actors[0].position=Vector3(0,0,10)
		s.fall(s.actors[0])
		s.actors[2].position=Vector3(0,0,13.8)
		s.actors[2].rotation.y=0
		for npc in s.actors:
			npc.dazed=0
			npc.memories.clear()
		for j in 122:
			s.rays=0
			s.ticks+=1
			s.rules(1./60)
		t.check(s.run.discovery>0 and a.cases==1 and a.remaining>89,id+" · Fund löst eine Untersuchung aus")
		for j in 91: a.tick(1,s.actors)
		t.check(a.outcome=="Bereich" and a.level==2 and a.remaining==0,id+" · Befragung und Bereichssperre")
		t.check(g.save("Sauber",["Probe"],file),id+" speichern")
		g.completed.clear()
		g.restore(file)
		t.check(g.completed.opening.tasks==["Original"] and g.completed[id].rank=="Sauber" and g.unlocked("circus"),"Ergebnisse bleiben erhalten")
		s.queue_free()
		await t.process_frame
	DirAccess.remove_absolute(file)
	g.completed=original
	g.loadout=loadout
	d.activate("opening")
	return true
