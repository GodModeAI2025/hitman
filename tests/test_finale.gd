extends RefCounted

func run(t):
	var d=t.root.get_node("Database")
	var g=t.root.get_node("GameState")
	var a=t.root.get_node("Alarm")
	var p=t.root.get_node("Perception")
	var saved=g.completed.duplicate(true)
	var temp="user://akt1_%s.json"%Time.get_ticks_usec()
	g.completed.clear()
	g.reset()
	for id in d.venues:
		d.activate(id)
		var m=d.missions[id]
		t.check(m.get_meta("letter").length()<=900 and m.get_meta("brief").length()<=900 and m.get_meta("ledger").length()<=600,"Brief und Blatt · "+id)
		t.check(g.next_chapter()==id and g.unlocked(id),"Nächster Auftrag · "+id)
		g.found=id=="salon"
		t.check(g.save("Sauber",["Test"],temp),"Akt I speichern · "+id)
		g.completed.clear()
		g.restore(temp)
	t.check(g.next_chapter()=="end" and g.completed.salon.found and not g.completed.train.found,"Fünf Briefe und ein gesichertes Blatt")
	DirAccess.remove_absolute(temp)
	for id in ["salon","train"]:
		d.activate(id)
		var train=id=="train"
		var s=load("res://scenes/venues/variete.tscn").instantiate()
		t.root.add_child(s)
		s.dev=true
		for i in 200:
			await t.physics_frame
			if s.screen=="main": break
		t.check(s.screen=="main" and s.actors.size()==(35 if train else 11),"Besetzung · "+id)
		for screen in ["chapters","page_salon","chapters","main","prologue","end","main",id]:
			s.hud.choose(screen)
			await t.process_frame
			t.check(s.screen==("prep" if screen==id else ("dossier" if screen=="page_salon" else screen)),"Menü · "+screen)
		var matrix=["111000","111100","111110","111000","111111"] if train else ["1010","1110","1111","1111"]
		t.check(d.disguises.size()==matrix.size() and d.opportunities.size()==(4 if train else 3),"Wechsel entfernt alte Kostüme und Wege")
		for suit in matrix.size():
			g.costume=suit
			for zone in matrix[suit].length():
				t.check(g.allowed(zone)==(matrix[suit][zone]=="1"),"%s · Zutritt %d/%d"%[id,suit,zone])
		for door in s.hall.moving:
			s.interact(door)
			s.hall.mechanisms(1.,s)
			t.check(s.hall.opened[door] and s.hall.moving[door].rotation.y< -1.5,id+" · Tür "+door)
			s.interact(door)
		var wait=InputEventKey.new()
		wait.keycode=KEY_T
		wait.pressed=true
		s.begin()
		s._unhandled_input(wait)
		t.check(s.waiting and Engine.time_scale==12.,"Warten beschleunigt die Spieluhr")
		s.menu("pause")
		t.check(not s.waiting and Engine.time_scale==1.,"Pause setzt das Tempo zurück")
		s.seconds=718
		s.begin()
		s._unhandled_input(wait)
		t.check(not s.waiting,"Kein Vorspulen während des Moments")
		s.menu("prep")
		s.seconds=0
		var r=s.run
		for i in r.progress.size():
			s.interact("note"+str(i))
			s.interact("rig"+str(i))
			t.check(r.progress[i]==2 and s.task(s.V.get_meta("deadlines")[i])=="route"+str(i),id+" · "+d.opportunities[i])
		r.reset()
		r.opportunities(1900,"rest",true)
		t.check(r.progress.count(-1)==d.opportunities.size(),"Fristen · "+id)
		g.reset()
		a.reset()
		var worker=s.actors[6]
		if train:
			t.check(worker.post(s,1.)==s.homes[6],"Steward beginnt am Dienstplatz")
			s.station="pit"
			t.check(worker.post(s,175.)==s.patrols[6],"Steward bedient während des Essens")
		s.station="desk"
		r.kill(720,"Unfall",0)
		t.check(r.can_exit("portal") and not r.can_exit("yard") and not r.can_exit("hatch"),"Nur Haupteingang in Zivil")
		g.costume=1
		r.unlocked=true
		t.check(r.can_exit("yard") and r.can_exit("hatch")==train,"Personalweg und Gepäcktür")
		a.raise_area(0,75)
		t.check(not r.can_exit("yard") and not r.can_exit("hatch") and r.can_exit("portal"),"Ausgänge bei Alarm")
		g.reset()
		a.reset()
		r.reset()
		var n=s.actors[3]
		n.sees=true
		n.position=s.player.position+Vector3.RIGHT
		# Bereich, Sperre, Hocke, Tragen, Blut, Gesamtwert
		for test in [[0,0,0,0,0,0],[1,0,0,0,0,12],[0,1,0,0,0,6],[1,0,1,0,0,16],[0,0,0,1,0,30],[0,0,0,0,1,15]]:
			n.suspicion=0
			a.locked=0 if test[1] else -1
			s.player.crouch=test[2]
			g.carrying=test[3]!=0
			g.stained=test[4]!=0
			var zone=3 if train and test[0] else test[0]
			p.inspect(n,zone,g.allowed(zone),false,s.player,1.,1.)
			t.check(n.suspicion==test[5],"Verdacht je Sekunde · %d"%test[5])
		g.reset()
		n.suspicion=0
		g.lit=true
		s.player.detection_scale=1.3
		p.inspect(n,3,false,false,s.player,1.,1.)
		t.check(n.suspicion==30,"Requisit, Rennen und falsche Kleidung addieren sich")
		g.reset()
		s.player.detection_scale=1.
		g.costume=2
		n.suspicion=0
		for time in [2.,2.5,3.]: p.inspect(n,0,true,false,s.player,.5,time)
		t.check(n.suspicion==40,"Wache erkennt Kostüm einmal pro Sekunde")
		n.position=s.player.position+Vector3.RIGHT*4.1
		p.inspect(n,0,true,false,s.player,1.,4.)
		t.check(n.suspicion==40,"Keine Rollenprüfung außerhalb von vier Metern")
		for ok in [true,false]:
			n.suspicion=65
			s.ask=n
			s.answer(ok)
			t.check(not s.ask and n.suspicion==(20 if ok else 95),"Antwort · "+str(ok))
		g.reset()
		a.reset()
		n.suspicion=0
		for npc in s.actors: npc.memories.clear()
		for i in 3:
			var witness=s.actors[5+i]
			witness.position=s.player.position+Vector3(i+1,0,0)
			p.remember(witness,"face",.3,i,1)
		s.actors[3].down=true
		a.investigate(s.player.position,0)
		a.tick(45,s.actors)
		t.check(a.investigator==4 and a.next_witness>0 and a.remaining==45,"Ersatzermittler befragt Zeugen")
		a.tick(45,s.actors)
		t.check(a.search and a.outcome=="Person" and s.actors[2].memories.size()==3,"Drei vage Aussagen identifizieren Aurel")
		a.reset()
		for npc in s.actors: npc.memories.clear()
		p.remember(n,"body",.8,1)
		n.down=false
		a.investigate(n.position,0)
		a.tick(90,s.actors)
		t.check(a.outcome=="Bereich" and not g.allowed(0),"Bereichssperre nach Fund")
		a.tick(119,s.actors)
		t.check(not g.allowed(0),"Sperre hält 119 Sekunden")
		a.tick(1,s.actors)
		t.check(g.allowed(0) and a.level==1,"Sperre endet nach 120 Sekunden")
		a.reset()
		s.station="desk"
		if train:
			s.seconds=1919.99
			s.rules(.01)
			t.check(s.screen=="prep","Zug fährt bis 32 Minuten")
			s.seconds=1920
			s.rules(.01)
			t.check(s.screen=="fail" and "Marenz" in s.outcome,"Ankunft mit lebendem Gries")
			r.kill(1720,"Hand",0)
			s.rules(.01)
			t.check(s.screen=="score" and r.escaped=="portal" and r.evaluate(s.seconds)[0].size()==8,"Ankunft nach Auftrag mit acht Wertungen")
		else:
			t.check(s.actors[6].seated and s.actors[6].body.table==1.,"Tischgesellschaft im Salon")
			s.seconds=720
			s.hall.assignment(s.actors[7],s,s.stations.cue)
			t.check(not s.actors[7].seated,"Ein Gast steht nach dem Lichtwechsel")
		s.queue_free()
		await t.process_frame
	d.activate("opening")
	g.completed=saved
	g.reset()
	a.reset()
	return true
