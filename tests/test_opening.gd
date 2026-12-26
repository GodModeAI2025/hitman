extends RefCounted

func run(t):
	var s = load("res://scenes/venues/variete.tscn").instantiate()
	t.root.add_child(s)
	for i in 200:
		await t.physics_frame
		if s.screen=="main": break
	t.check(s.screen=="main" and s.actors.size()==45,"Varieté · Hauptmenü und 45 Figuren")
	if s.actors.size()!=45: return
	var g=s.game
	var m=s.magic
	var a=s.alarm
	var d=s.db
	var p=s.sense
	var r=s.run
	var n=s.actors[3]
	var visitor=s.actors[11]
	t.check(s.actors[12].body.sitting==1. and not visitor.seated,"Publikum sitzt bereits vor Beginn, der Gast am Eingang steht")
	var start=g.loadout.duplicate()
	var face=s.actors[0].body
	t.check(face.expression(4.0).x>0.99 and face.expression(4.1).x<0.4 and face.expression(4.2).x==0,"Kessels Lidschlag schließt und öffnet die Augen")
	visitor.body.clap=1
	t.check(visitor.body.expression(4.2).y>0.2 and face.expression(4.2).y<0.05,"Beim Applaus lächelt der Gast, Kessel bleibt ernst")
	visitor.body.clap=0
	t.check(s.actors.filter(func(w): return w.follower!=null).size()==34,"34 Gäste auf festen Bahnen")
	t.check(s.task(0)=="desk" and s.task(360)=="box" and s.task(720)=="cash" and s.task(900)=="visitor" and s.task(1080)=="box" and s.task(1440)=="stage","Sechs Stationen des Ziels")
	t.check(s.task(540)=="phone" and s.task(600)=="box" and s.task(1260)=="wash" and s.task(1300)=="bow","Anruf, Rückkehr, Abweichung und Beifall")
	t.check(d.selection_valid(start) and not d.selection_valid(start+["ring"]),"Vier Zauber, drei Requisiten und eine Große Nummer")
	for id in ["ring","taube","rauch","kiste","fessel","dietrich","spiegel","karten","schritt"]:
		var other=start.duplicate()
		other[6]=id
		t.check(not d.selection_valid(other),"Auswahl begrenzt · "+id)
	var totals=[0,0,0]
	var catalog=d.M.get_meta("catalogue")
	for row in catalog:
		for i in 3: totals[i]+=row[i]
	t.check(catalog.size()==20 and totals==[86,64,106] and catalog[0]==[d.opportunities.size(),3,d.disguises.size()],"Soll-Matrix und Ist-Zahlen im Varieté")
	var arts=[["sleight","illusion"],["way"],["mind"],[]]
	var props=[["karten","seide","muenze","kerze","handschuh"],["spiegel","rauch","dietrich"],["taube","ring"],["kiste","fessel"]]
	t.check(d.arts.size()==4 and d.props.size()==12,"Vollständiger Vorrat nach D04")
	for i in 4:
		t.check(arts[i].all(func(id): return d.arts.get(id)==i+1),"Akt %d · neue Künste"%(i+1))
		t.check(props[i].all(func(id): return d.props.has(id) and d.props[id][1]==i+1),"Akt %d · neue Requisiten"%(i+1))
	for outfit in 5:
		g.costume=outfit
		for sector in 4:
			t.check(g.allowed(sector)==bool([[1,0,0,0],[1,1,0,0],[1,1,1,1],[1,0,0,0],[1,1,1,1]][outfit][sector]),"Zutritt %s · %s"%[d.disguises[outfit],s.V.get_meta("rooms")[sector]])
	g.costume=0
	t.check(g.allowed(1,true) and not g.allowed(1),"Bühne nur zum gebuchten Auftritt")
	m.breath=40
	m.tick(5,false,0,Vector3.ZERO)
	t.check(m.breath==45,"Atem +1/s")
	m.tick(5,true,0,Vector3.ZERO)
	t.check(m.breath==45,"Keine Regeneration unter Beobachtung")
	t.check(not m.perform(0,2) and m.perform(0,3) and m.breath==75 and a.noise[0]==8 and not m.perform(0,3),"Trick · Publikum, 30 Atem und Sperrzeit")
	m.breath=4
	t.check(not m.cast("handgriff",0,Vector3.ZERO) and m.breath==4,"Kein negativer Atem")
	m.breath=99
	t.check(not m.cast("grosser_vorhang",0,Vector3.ZERO),"Große Nummer braucht 100")
	a.reset()
	m.breath=100
	t.check(m.cast("grosser_vorhang",1,Vector3.ZERO) and m.breath==0 and a.level==1 and a.noise[1]==60 and m.dark==1,"Große Nummer · Dunkelheit und Alarm")
	m.tick(20,false,1,Vector3.ZERO)
	t.check(m.breath==0 and m.dark==-1,"20 Sekunden Atemblockade und Dunkelheit")
	m.tick(120,false,1,Vector3.ZERO)
	t.check(m.breath==100 and not m.cast("grosser_vorhang",1,Vector3.ZERO),"Obergrenze und einmalige Große Nummer")
	m.reset()
	for id in d.spells:
		var noise = d.spells[id][2]
		t.check(is_equal_approx(p.radius(noise,0),float(noise)) and is_equal_approx(p.radius(noise,1),noise*0.6) and is_equal_approx(p.radius(noise,2),noise*0.36),"Schall frei und hinter einer bzw. zwei Wänden · "+id)
		t.check(m.reason(id,14)=="Heute nicht." and not m.cast(id,0,Vector3.ZERO,14) and m.breath==100,"Nullnacht · "+id)
	t.check(p.radius(10,1,1)==4.5 and p.radius(10,3)==0 and p.radius(10,0,0,true)==7,"Tür, dritte Wand und Regen")
	t.check(p.cone(Vector3(0,0,-9.99),10) and not p.cone(Vector3(0,0,1),10),"Vorderer Kegel")
	t.check(p.is_trick(0.9,0.05) and not p.is_trick(0.7,0.35) and not p.is_trick(0.2,0.05),"Glaube · drei Referenzfälle")
	t.check(p.is_trick(0.9,0.1) and not p.is_trick(0.9,0.9) and not p.is_trick(1,0.5),"Glaube · 0,1 / 0,9 und exakte Grenze")
	var belief=n.belief
	for example in [[0.1,5,3,0],[0.9,40,25,1]]:
		a.reset()
		n.belief=example[0]
		p.observe_spell(n,"doppel",0,Vector3.ZERO,1)
		t.check(n.suspicion==example[1] and a.noise[0]==example[2] and a.cases==example[3] and n.memories.size()==example[3],"Doppel · Glaube %.1f, Verdacht und Meldung"%n.belief)
		n.memories.clear()
		n.suspicion=0
	n.belief=belief
	a.reset()
	p.observe_spell(n,"doppel",0,Vector3.ZERO,2)
	t.check(n.suspicion==5 and a.noise[0]==3 and a.level==0,"Trick vor Wache")
	p.observe_spell(n,"kulisse",0,Vector3.ZERO,3)
	t.check(n.suspicion==45 and a.noise[0]==28 and n.memories.back().confidence==0.9 and a.cases==1,"Zwischenfall und Meldung")
	n.suspicion=0
	for i in 5:
		p.build(n,2,12 if i<3 else 0)
		t.check(n.suspicion==[24,48,72,72,67][i],"Verdacht nach %d Sekunden"%(2*i+2))
	for v in [24,25,59,60,89,90]: t.check(p.state(v)==[0,1,1,2,2,3][[24,25,59,60,89,90].find(v)],"Schwelle "+str(v))
	p.hear(visitor,Vector3.ZERO,3)
	t.check(visitor.memories.size()==1 and visitor.suspicion==0,"Gast speichert Zeugenaussage ohne eigenen Verdacht")
	for i in 5: p.remember(n,"face",0.9,i+4)
	t.check(n.memories.size()==3 and n.memories[0].time==6,"Höchstens drei Erinnerungen")
	a.reset()
	a.investigate(n.position,0)
	for i in 90: a.tick(1,s.actors)
	t.check(a.outcome=="Person" and s.actors[2].memories.size()==3 and a.level==2,"90 Sekunden Untersuchung mit Weitergabe an Wachen")
	a.tick(120,s.actors)
	t.check(a.level==1 and not a.search,"Alarm fällt nach 120 Sekunden")
	for pair in [["body",0.8,"Bereich"],["sound",0.3,"Nichts"]]:
		for w in s.actors: w.memories.clear()
		p.remember(n,pair[0],pair[1],1)
		a.reset()
		a.investigate(n.position,0)
		a.tick(90,s.actors)
		t.check(a.outcome==pair[2],"Ermittlungsergebnis "+pair[2])
	a.reset()
	m.residue("Scheinrest",Vector3.ZERO,0)
	m.residue("Wegspur",Vector3.ZERO,0)
	m.residue("Brandspur",Vector3.ZERO,0)
	m.discover(m.traces[0])
	m.discover(m.traces[0])
	t.check(a.cases==1,"Pro Fund eine Untersuchung")
	m.residue("Kiste",Vector3.ZERO,0)
	m.residue("Abdruck",Vector3.ZERO,0)
	m.tick(59.5,false,0,Vector3.ZERO)
	t.check(m.traces.size()==5,"Alle Spuren nach 59,5 s")
	m.tick(0.5,false,0,Vector3.ZERO)
	t.check(m.traces.size()==4 and m.traces[0].kind=="Wegspur","Scheinrest 60 s")
	m.tick(119.5,false,0,Vector3.ZERO)
	t.check(m.traces.size()==4,"Wegspur nach 179,5 s")
	m.tick(0.5,false,0,Vector3.ZERO)
	t.check(m.traces.map(func(mark): return mark.kind)==["Brandspur","Kiste","Abdruck"],"Wegspur 180 s, übrige Spuren dauerhaft")
	m.reset()
	g.loadout[0]="gesicht"
	m.cast("gesicht",0,Vector3.ZERO)
	t.check(g.costume==2,"Illusionskostüm gewährt Stufe 3")
	m.tick(120,false,0,Vector3.ZERO)
	t.check(g.costume==0 and m.traces.size()==1,"Illusion läuft aus")
	g.loadout=start
	g.carrying=true
	t.check(not m.cast("doppel",0,Vector3.ZERO),"Beide Hände belegt")
	g.reset()
	a.reset()
	m.reset()
	t.check(not r.can_exit("portal") and not r.can_exit("hatch") and not r.can_exit("yard"),"Kein Ausgang vor dem Ziel")
	r.kill(1100,"Unfall",0)
	t.check(r.can_exit("portal") and not r.can_exit("yard") and not r.can_exit("hatch"),"Nur Portal offen")
	r.unlocked=true
	g.costume=1
	t.check(r.can_exit("hatch") and r.can_exit("yard"),"Kohlenklappe und Hof")
	var score = r.evaluate(1200)
	t.check(score[0]==[200,150,100,150,100,75,0,100] and score[1]==875 and score[2]=="Schatten","Acht Kategorien · 875 Schatten")
	r.method="Hand"
	r.on_stage=false
	t.check(r.evaluate(1200)[1]==675 and r.evaluate(1200)[2]=="Sauber" and r.evaluate(600)[2]=="Schleier","675 Sauber und 725 Schleier")
	a.change(2)
	t.check(not r.can_exit("yard") and not r.can_exit("hatch") and r.can_exit("portal"),"Gesperrt · lauter Ausgang bleibt offen")
	r.witnesses=3
	t.check(r.evaluate(1200)[2]=="Laut","425 Laut")
	r.method="Magie"
	for i in 4: m.residue("Abdruck",Vector3.ZERO,1)
	t.check(r.evaluate(1200)[2]=="Schlächter","225 Schlächter")
	g.found=true
	var path="user://m1_test_%d.json"%Time.get_ticks_usec()
	var original=g.completed.duplicate(true)
	var saved=g.save("Sauber",["Probe"],path)
	g.completed.clear()
	g.restore(path)
	t.check(saved and g.completed.opening.found and g.completed.opening.rank=="Sauber" and g.completed.opening.tasks==["Probe"],"Spielstand in getrenntem Testprofil")
	g.completed=original
	DirAccess.remove_absolute(path)
	g.reset()
	a.reset()
	r.reset()
	m.reset()
	for i in 4:
		r.step(i,1)
		r.step(i,2)
		r.opportunities([735,915,1100,1456][i],["cash","visitor","box","stage"][i],true)
		t.check(r.progress[i]==3,"Gelegenheit · "+d.opportunities[i])
	r.reset()
	r.opportunities(1500,"stage",false)
	t.check(r.progress==[-1,-1,-1,-1],"Verpasste Zeitfenster scheitern separat")
	r.reset()
	for k in s.hall.moving:
		var old=s.hall.opened[k]
		s.interact(k)
		t.check(s.hall.opened[k]!=old,"Tür umschalten · "+k)
		s.interact(k)
	for k in s.hall.lid:
		s.interact(k)
		s.hide_in(k)
		t.check(s.hidden==k and not s.player.body.visible and not s.hall.opened[k],"Versteck · "+k)
		s.interact(k)
		t.check(not s.hidden and s.player.body.visible and s.hall.opened[k],"Kiste verlassen · "+k)
		s.interact(k)
	s.player.position=Vector3(-4,0.65,7.2)
	t.check(s.nearby()=="wings" and not s.clear(Vector3(-4,0.65,7),Vector3(-4,0.65,9)),"Geschlossene Fundustür verdeckt den Raum")
	s.interact("wings")
	for i in 45: s.hall.mechanisms(1.0/60,s)
	await t.physics_frame
	t.check(s.clear(Vector3(-4,0.65,7),Vector3(-4,0.65,9)),"Geöffnete Tür gibt Sicht frei")
	s.interact("wings")
	for i in 45: s.hall.mechanisms(1.0/60,s)
	await t.physics_frame
	t.check(not s.clear(Vector3(-4,0.65,7),Vector3(-4,0.65,9)),"Erneut geschlossene Tür sperrt Sicht")
	s.interact("trunk")
	for i in 45: s.hall.mechanisms(1.0/60,s)
	t.check(s.hall.lid.trunk.rotation.x>1.8,"Truhendeckel hebt sich")
	s.interact("trunk")
	for i in 45: s.hall.mechanisms(1.0/60,s)
	t.check(is_zero_approx(s.hall.lid.trunk.rotation.x),"Truhendeckel liegt wieder auf")
	s.player.position=Vector3(-22.8,-2,-4)
	s.cast("knoten")
	t.check(r.unlocked and m.casts==1 and m.breath==92,"Knoten auf den Kellerriegel")
	s.cast("doppel")
	t.check(m.active.get("doppel")==8 and not r.victim,"Doppel öffnet keinen Ausgang")
	m.tick(8,true,3,s.player.position)
	t.check(not m.active.has("doppel"),"Doppel endet nach acht Sekunden")
	s.cast("stimme")
	t.check(m.active.has("stimme"),"Stimme wirkt an einem anderen Punkt")
	var original_spells=g.loadout.duplicate()
	g.loadout[0]="tausch"
	s.player.position=s.hall.places.desk
	var before=s.hall.glassware[0].position
	s.cast("tausch")
	t.check(before==s.hall.glassware[1].position,"Glas und Dose wechseln ihre Plätze")
	g.loadout[0]="kulisse"
	s.cast("kulisse")
	s.hall.animate(s,0)
	t.check(s.hall.backdrop.visible and m.active.kulisse==12,"Kulisse zwölf Sekunden")
	g.loadout=original_spells
	m.reset()
	g.reset()
	r.reset()
	a.reset()
	s.seconds=1326
	s.player.position=Vector3(0,0,-13)
	s.actors[0].position=Vector3(0,0,-9)
	s.fall(s.actors[0])
	r.kill(s.seconds,"Hand",0)
	s.station="dead"
	n.position=Vector3(0,0,-12.8)
	n.rotation.y=PI
	for who in s.actors:
		who.suspicion=0
		who.sees=false
	s.ticks=0
	for i in 119:
		s.rays=0
		s.ticks+=1
		s.rules(1.0/60)
	t.check(r.discovery==0,"Kein Fund unter zwei Sekunden")
	for i in 3:
		s.rays=0
		s.ticks+=1
		s.rules(1.0/60)
	t.check(r.discovery>0 and a.cases==1 and a.remaining>89,"Sichtbarer Körper startet eine Untersuchung")
	for i in 91: a.tick(1,s.actors)
	t.check(a.cases==1 and a.outcome=="Bereich" and a.level==2,"Fund bis zur Befragung und Bereichssperre")
	s.queue_free()
	await t.process_frame
	return true
