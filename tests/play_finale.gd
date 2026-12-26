extends "res://tests/play_tour.gd"

func run():
	if profile or s.args.has("--moment"):
		await super.run()
		return
	var train=s.hall.train
	var index = ["zug","kasse","seil","pass"].find(route)
	if index<0 or index>=s.run.progress.size(): return abort("Route")
	if visual:
		for i in 12: await get_tree().process_frame
		await shot("01_einlass")
		s.hud.choose("prep")
		for i in 5: await get_tree().process_frame
		await shot("02_auftrag")
		s.hud.choose("go")
	else: s.begin()
	print("ROUTE ",s.db.current," ",route)
	running=true
	var note=s.hall.places["note"+str(index)]
	await walk(-.45,note.z) if train else await walk(note.x,7.53)
	await face(PI/2 if train else 0.)
	press()
	if s.run.progress[index]!=1: return abort("Hinweis")
	await shot("03_anschlag")
	if not train:
		await walk(0,7.56)
		await walk(0,6.99)
		press()
		await wait_until(s.seconds+1)
		await walk(0,4)
	var rig=s.hall.places["rig"+str(index)]
	if not train: await walk(rig.x*.77,4)
	var approach=Vector3(-.5,0,rig.z) if train else Vector3(rig.x*.8,0,rig.z+.22)
	await walk(approach.x,approach.z)
	await face(PI/2 if train else 0.)
	press()
	if s.run.progress[index]!=2: return abort("Auslöser")
	await wait_until(92.,60.)
	await shot("04_hebel")
	if not train:
		await walk(approach.x,4)
		await walk(0,4)
	else: await walk(0,1.58)
	await face(0)
	await wait_until(277.,60.)
	await shot("05_raum")
	await walk(s.hall.places.stage.x,s.hall.places.stage.z)
	await face(0)
	press()
	if not s.hall.joined: return abort("Platz")
	await wait_until(512.,60.)
	await shot("06_blick")
	await wait_until(700.,60.)
	await wait_until(717.,4.)
	await shot("07_auftakt")
	await showtime()
	if s.args.has("--proof"): return report()
	await wait_until(724.,2.)
	await wait_until(910.,60.)
	await walk(0,1.58 if train else 4)
	await face(0)
	await shot("10_rueckweg")
	var event=s.V.get_meta("deadlines")[index]
	await wait_until(event-17.,60.)
	if index!=0:
		if not train: await walk(approach.x,4)
		await walk(approach.x,approach.z)
	else: await walk(.27,3.5) if train else await walk(-2.2,3.96)
	if (train and index==3) or (not train and index==1):
		press()
		if s.game.costume!=s.db.disguises.size()-1: return abort("Verkleidung")
	await face(.45 if train else .63)
	for i in 1200:
		if s.run.progress[index]==3 or not s.running: break
		Engine.time_scale=3
		await get_tree().physics_frame
	Engine.time_scale=1
	if s.run.progress[index]!=3: return abort("Zeitfenster")
	await wait_until(s.seconds+.65,1.)
	await shot("11_ziel")
	if index==2: press()
	if index%2==1:
		var goal=s.stations["route"+str(index)]
		if index==3:
			await walk(0,-31.95)
			press()
			await wait_until(s.seconds+1)
			await walk(0,-31.95)
		await walk(goal.x,goal.z+.81)
		if s.ask: press("spell_1")
		press()
		await wait_until(s.seconds+1.6,1)
	if not s.run.victim: return abort("Ziel")
	if not train:
		await walk(s.player.position.x,4)
		await walk(0,4)
	if index==3: await walk(0,-31.95)
	await walk(0,11.86 if train else 8.86)
	if s.ask: press("spell_1")
	press()
	if s.screen!="score": return abort("Ausgang")
	for i in 5: await get_tree().process_frame
	await shot("12_bilanz")
	report()
