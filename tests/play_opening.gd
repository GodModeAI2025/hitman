extends Node

# Automatisierte Eingaben, beschleunigte Wege und Wartezeiten. Keine Positions- oder Missionssprünge.
var s
var folder := ""
var pass_id := "1"
var route := "trap"
var previous := 0
var images := {}
var frames := 0
var total := 0
var worst := 0
var moment := 0
var calls := 0
var rays := 0
var logic := 0
var late := 0
var stalls := 0
var gpu := 0.0
var in_moment := 0
var span := 0
var over := []
var timings := PackedInt32Array()
var start := 0
var running := false
var visual := true
var profile := false

func _ready():
	s = get_parent()
	if s.args.has("--uhd") and s.args.has("--moment"):
		get_window().content_scale_size=Vector2i(3840,2160)
		get_window().content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	process_physics_priority = 12
	folder = OS.get_environment("M1_OUT")
	if not folder:
		var area = "M1" if s.db.current=="opening" else ("M3/" if s.finale else "M2/")+s.db.current
		folder = ProjectSettings.globalize_path("user://selfcheck/"+area+"/")
	DirAccess.make_dir_recursive_absolute(folder)
	for a in s.args:
		if a.begins_with("--pass="): pass_id = a.get_slice("=",1)
		if a.begins_with("--route="): route = a.get_slice("=",1)
	profile = s.args.has("--bench") or s.args.has("--normal")
	visual = not profile and DisplayServer.get_name()!="headless"
	run.call_deferred()

func _physics_process(_dt):
	if not running or not s.running: return
	logic = maxi(logic,Time.get_ticks_usec()-s.tick_started)
	rays = maxi(rays,s.rays+s.player.camera_rays)

func _process(_dt):
	if not running: return
	var now = Time.get_ticks_usec()
	if previous:
		var us = now-previous
		if us>16666:
			late += 1
			if over.size()<10: over.append([snappedf(s.seconds,0.01),us])
		if us>33000: stalls += 1
		if us>worst:
			worst = us
			start = s.ticks
		timings.append(us)
		total += us
		frames += 1
		if s.seconds>=s.moment_time and s.seconds<s.moment_time+1:
			moment = maxi(moment,us)
			in_moment += 1
			span += us
		if profile: gpu = maxf(gpu,RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
		calls = maxi(calls,int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	previous = now

func shot(label):
	if not visual or (s.args.has("--proof") and label not in ["01_einlass","09_buehne","moment_a","moment_b"]): return
	var name_id = label if label.begins_with("moment") else "p"+pass_id+"_"+label
	var num = 0
	for n in s.actors:
		if n.visible and s.player.camera.is_position_in_frustum(n.position+Vector3.UP): num += 1
	await RenderingServer.frame_post_draw
	images[name_id] = get_viewport().get_texture().get_image()
	print("BILD %s · %.3f s · im Frustum %d · %s · %s %s" % [name_id,s.seconds,num,s.player.position,s.target_name,s.actors[0].position])

func abort(reason):
	running = false
	print("ABBRUCH ",reason," t=",s.seconds," Spieler ",s.player.position," Ziel ",s.actors[0].position," Interaktion ",s.nearby()," ",s.screen," ",s.run.progress)
	get_tree().quit(2)

func walk(x,z,pace=2.0):
	Engine.time_scale = pace
	var p = s.player
	var count = 0
	while true:
		var v = Vector3(x-p.position.x,0,z-p.position.z)
		if v.length()<0.105: break
		p.yaw = atan2(-v.x,-v.z)
		Input.action_press("move_forward")
		await get_tree().physics_frame
		count += 1
		if count>560 or not s.running:
			abort("Weg "+str(Vector2(x,z)))
			return
	Input.action_release("move_forward")
	Engine.time_scale = 1
	await get_tree().physics_frame

func wait_until(t,rate=30.0):
	while s.seconds<t and s.running:
		Engine.time_scale = clampf((t-s.seconds)*60,1,rate)
		await get_tree().physics_frame
	Engine.time_scale = 1
	if not s.running: abort("Mission vorzeitig beendet")

func face(yaw):
	s.player.yaw = yaw
	for i in 6: await get_tree().physics_frame

func press(id="interact"):
	var ev = InputEventAction.new()
	ev.action = id
	ev.pressed = true
	print("AKTION %.2f · %s %s · %s" % [s.seconds,id,s.nearby(),s.player.position])
	s._unhandled_input(ev)

func run():
	if profile:
		if DisplayServer.get_name()=="headless": return abort("Kein Renderfenster")
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)
		for i in 90: await get_tree().process_frame
		print("TEST ",RenderingServer.get_video_adapter_name()," ",get_viewport().size," · ",s.actors.size()," Figuren")
		running = true
		while frames<300 or s.seconds<s.moment_time+1.2: await get_tree().process_frame
		if s.args.has("--long"):
			var first=(-5 if s.hall.train else -.31) if s.finale else (4 if s.tour else -1.7)
			var last=(10 if s.hall.train else 5.13) if s.finale else (15 if s.tour else -16)
			await walk(0,first,1)
			for i in 3:
				await walk(0,last,1)
				await walk(0,first,1)
			print("LANGZEIT ",s.seconds-s.moment_time+4," Sekunden · langsame Bilder [Spielzeit, µs] ",over)
		return report()
	if visual:
		for i in 12: await get_tree().process_frame
		await shot("01_einlass")
		s.hud.choose("prep")
		for i in 8: await get_tree().process_frame
		await shot("02_auftrag")
		s.hud.choose("go")
	else: s.begin()
	print("ROUTE ",route)
	running = true
	await walk(0,-12)
	await face(PI)
	await shot("03_saal")
	await walk(-9,-11.2)
	await face(PI/2)
	await shot("04_gast")
	press()
	if route=="loge": press("spell_1")
	else: press("spell_2")
	await walk(0,-2.4)
	await face(PI)
	await wait_until(1082)
	await shot("05_loge")
	await walk(-6.25,1.3)
	await walk(-6.25,6.45)
	await face(PI)
	if route!="trap":
		press()
		await wait_until(s.seconds+2,3)
		if s.game.costume!=1: return abort("Arbeitsjacke")
	await shot("06_personal")
	await walk(-6.25,3.8)
	await walk(0,4.7)
	await face(0)
	if route=="trap": press()
	await walk(-3.1,4.6)
	await face(1.95)
	if route=="trap":
		press("disguise_quick")
		await wait_until(s.seconds+4,3)
		if s.run.progress[3]!=2: return abort("Kiste")
	else:
		press()
		await wait_until(s.seconds+1,2)
	await shot("07_kiste")
	await walk(-2.2,6.85)
	await walk(-4,7.2)
	await face(PI)
	press()
	await walk(-2,6.7)
	await walk(-1,1.2)
	await walk(0,-2.45)
	await face(PI)
	await wait_until(1120)
	await shot("08_fundus")
	await wait_until(1190)
	if route=="wash":
		await walk(-2.2,5.9)
		await walk(-4,7)
		if not s.hall.opened.wings: press()
		await walk(-4,10.7)
		await walk(-7.3,10)
		await wait_until(1284)
		press("prop_3")
		press()
		await wait_until(s.seconds+1.6,2)
		if not s.run.victim: return abort("Ziel im Fundus")
		await walk(-4,10.7)
		await walk(-4,6.6)
		await walk(8.7,6)
		press()
		if s.screen!="score": return abort("Bühnentür")
		return report()
	await walk(-0.88,1.58)
	await face(0)
	await wait_until(1316)
	await shot("09_buehne")
	await wait_until(1320.49,1)
	await shot("moment_a")
	await wait_until(1320.83,1)
	await shot("moment_b")
	if s.args.has("--proof"): return report()
	await wait_until(1321.09,1)
	if route=="loge":
		await walk(9.4,-5.7)
		await walk(10.5,-7.65)
		await wait_until(1348)
		press()
		await wait_until(s.seconds+1.6,2)
	else:
		await walk(0,-2.4)
		await face(PI)
		await wait_until(1456)
		if route!="trap":
			await walk(0.65,3.8)
			press()
			await wait_until(s.seconds+1.5,2)
	if not s.run.victim: return abort("Ziel lebt")
	if s.ask: press("spell_1")
	await walk(0,-18.95)
	if s.ask: press("spell_1")
	await face(0)
	press()
	if s.screen!="score": return abort("Ausgang")
	for i in 6: await get_tree().process_frame
	await shot("12_bilanz")
	report()

func report():
	running = false
	timings.sort()
	if total>0 and DisplayServer.get_name()!="headless":
		print("FPS min %.2f Ø %.2f | Moment min %.2f Ø %.2f | Frames %d | Spitze %.3f ms bei %d" % [1e6/worst,1e6*frames/total,1e6/maxi(1,moment),1e6*in_moment/maxi(1,span),frames,worst/1000.,start])
		print("ZEITEN p99 %.3f ms | >16,67 ms %d | >33 ms %d | Logik max %.3f ms | Draw Calls %d | Rays %d" % [timings[ceili(0.99*frames)-1]/1000.,late,stalls,logic/1000.,calls,rays])
	if profile: print("GPU max %.3f ms · im Moment %d Bilder"%[gpu,in_moment])
	for label in images:
		if images[label].save_png(folder.path_join(label+".png"))!=OK: return abort("PNG")
	if not profile: print("ROUTE ENDE ",route," · ",s.run.escaped," · Zauber ",s.magic.casts," · Bilder ",images.size())
	get_tree().quit()
