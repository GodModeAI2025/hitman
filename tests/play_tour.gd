extends "res://tests/play_opening.gd"

func showtime():
	await wait_until(720.31,1)
	await shot("moment_a")
	await wait_until(720.77,1)
	await shot("moment_b")

func run():
	if profile:
		await super.run()
		return
	if s.args.has("--moment"):
		await showtime()
		return report()
	var index = ["zug","kasse","seil","pass"].find(route)
	if index<0: return abort("Route")
	if visual:
		for i in 8: await get_tree().process_frame
		await shot("01_einlass")
		s.hud.choose("prep")
		for i in 5: await get_tree().process_frame
		await shot("02_auftrag")
		s.hud.choose("go")
	else: s.begin()
	print("ROUTE ",s.db.current," ",route)
	running=true
	await walk(-2.78,15.46)
	press()
	await wait_until(3,2)
	if s.game.costume!=1: return abort("Kostüm")
	var note=s.hall.places["note"+str(index)]
	await walk(note.x,13.69)
	await face(0)
	press()
	if s.run.progress[index]!=1: return abort("Hinweis")
	await shot("03_anschlag")
	var rig=s.hall.places["rig"+str(index)]
	await walk(rig.x,11.02)
	await walk(rig.x,rig.z+.94)
	await face(0)
	press()
	if s.run.progress[index]!=2: return abort("Auslöser")
	await wait_until(110)
	await shot("04_hebel")
	await walk(rig.x,10.5)
	await walk(0,10.5)
	await face(0)
	await wait_until(310)
	await shot("05_raum")
	await walk(0,5)
	await face(0)
	if s.hall.opera: press()
	await wait_until(524)
	await shot("06_blick")
	await wait_until(695)
	await wait_until(717,2)
	await shot("07_auftakt")
	await showtime()
	if s.args.has("--proof"): return report()
	await wait_until(727,2)
	await wait_until(900)
	await walk(0,10.5)
	await face(0)
	await shot("10_rueckweg")
	var event=s.V.get_meta("deadlines")[index]
	await wait_until(event-7)
	await walk(rig.x,10.48)
	await walk(rig.x,rig.z+.94)
	await face(0)
	if index==3:
		press()
		if s.game.costume!=4: return abort("Verkleidung")
	for i in 600:
		if s.run.progress[index]==3 or not s.running: break
		Engine.time_scale=2
		await get_tree().physics_frame
	Engine.time_scale=1
	if s.run.progress[index]!=3: return abort("Zeitfenster")
	await shot("11_ziel")
	if index==2: press()
	if index%2==1:
		var goal=s.V.get_meta("stations")["route"+str(index)]
		await walk(goal.x,goal.z+.81)
		press()
		await wait_until(s.seconds+1.6,1)
	if not s.run.victim: return abort("Ziel")
	await walk(rig.x,10.45)
	if index==2 and s.run.can_exit("yard"):
		await walk(16.8,11.21)
		await walk(16.8,12.32)
	else:
		if index%2==1:
			await walk(10.3,14.61)
			if index==3 and s.hall.opera:
				await walk(8.9,17.26)
				await walk(4.5,17.36)
			else: await walk(4.5,15.36)
			await walk(0,16.81)
		else:
			await walk(0,10.49)
			await walk(0,16.81)
	if s.ask: press("spell_1")
	press()
	if s.screen!="score": return abort("Ausgang")
	for i in 5: await get_tree().process_frame
	await shot("12_bilanz")
	report()
