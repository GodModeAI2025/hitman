extends Node3D
var V:Resource
var mission:Resource
var tour := false
var finale := false
var homes: Array
var patrols: Array
var stations: Dictionary
var schedule: Array
var ask_until := 0.
var waiting := false
var target_seen := false
var story: Array
var walk_speed: float
var visibility=C.get_meta("visibility")
var target_name := "Kessel"
var camera_blend := 0.0
var moment_time := 1320.0
var hall
@onready var player = $Player
var actors := []
var args := OS.get_cmdline_user_args()
var dev := args.has("--dev")
var seconds := 0.0
var running := false
var ticks := 0
var station := ""
var seen := 0
var rays := 0
const C = preload("res://data/missions/opening.tres")
@onready var game = $"/root/GameState"
@onready var run = $"/root/MissionRunner"
@onready var alarm = $"/root/Alarm"
@onready var magic = $"/root/Magic"
@onready var sense = $"/root/Perception"
@onready var db = $"/root/Database"
var area := 0
var booked := false
var season := false
var action := ""
var left := 0.0
var message := ""
var message_until := 0.0
var ask = null
var outcome := ""
var spell_target := Vector3.ZERO
var costume := 0
var finder = null
var arrest := 0.0
var hud = preload("res://scripts/ui/playbill.gd").new()
var cash_closed := false
var hidden := ""
var screen := ""
var last_pos := Vector2.ZERO
var tick_started := 0
var peek := 0
var current := ""
var raised := 0.0

func _ready():
	V = db.V
	mission = db.missions[db.current]
	tour = db.current!="opening"
	finale = db.current in ["salon","train"]
	homes=V.get_meta("home")
	patrols=V.get_meta("patrol")
	stations=V.get_meta("stations")
	schedule=V.get_meta("schedule")
	story=V.get_meta("story")
	walk_speed=V.get_meta("walk")
	if tour:
		hall = preload("res://scripts/world/finale.gd").new() if finale else preload("res://scripts/world/tour.gd").new()
		target_name = V.get_meta("surname")
		moment_time = V.get_meta("applause")
	else: hall = preload("res://scripts/world/theatre.gd").new()
	if db.rehearsal:
		game.loadout = ["schritt","marke","mitnahme","stimme","karten","muenze","handschuh","grosse_stille" if args.has("--still") else "grosse_reise"]
	seed(V.get_meta("seed"))
	player.mission = true
	player.floor_snap_length = 0.45
	player.set_physics_process(false)
	player.set_process_unhandled_input(false)
	game.reset()
	alarm.reset()
	run.reset()
	magic.reset()
	var nav = get_world_3d().navigation_map
	var mesh = $Corridor.navigation_mesh
	NavigationServer3D.map_set_cell_size(nav,mesh.cell_size)
	NavigationServer3D.map_set_cell_height(nav,mesh.cell_height)
	hall.layout($Corridor)
	$Corridor.bake_navigation_mesh(false)
	for i in 120:
		await get_tree().physics_frame
		if NavigationServer3D.map_get_iteration_id(nav)>0 and NavigationServer3D.map_get_closest_point_owner(nav,V.get_meta("start"))==$Corridor.get_rid(): break
	for door in ["stage","portal","desk","hatch"]:
		if not hall.places.has(door): continue
		var path = NavigationServer3D.map_get_path(nav,V.get_meta("start"),hall.places[door],true)
		print("NAV ",door," ",path.size()," Ende ",path[-1] if path.size() else "fehlt")
	hall.fittings()
	hall.auditorium()
	hall.drapes()
	hall.lighting($World)
	for i in (120 if dev and args.has("--bench") else V.get_meta("count",45)):
		var npc = preload("res://scripts/actors/company.gd").new()
		add_child(npc)
		npc.setup(i,hall)
		actors.append(npc)
	print("ENSEMBLE ",actors.size())
	# Der erste Kostümwechsel soll keine Textur laden.
	for style in [0,2,4,5,actors[0].body.style_id]: player.body.model_for(style)
	if db.current=="salon": player.body.model_for(20)
	player.position = V.get_meta("start")
	player.yaw = 0 if tour else PI
	player.body.rotation.y = player.yaw
	if finale: player.viewpoint.x=-.75 if hall.train else -.62
	player.orbit = player.yaw
	player._place_camera()
	reset_physics_interpolation()
	if dev and (args.has("--moment") or args.has("--bench") or args.has("--normal")):
		seconds = moment_time-4
		player.position = V.get_meta("show")
		player.yaw = 0
		player.body.rotation.y = 0
		player._place_camera()
		if tour:
			actors[0].position = stations.cue
			hall.cue=true
			if finale:
				hall.joined=true
				if not hall.train: actors[1].position=homes[1]
		else:
			actors[0].position = stations.bow
			for i in range(5,11): actors[i].position = actors[i].seat
		reset_physics_interpolation()
	hall.animate(self,0)
	var canvas = CanvasLayer.new()
	add_child(canvas)
	hud.s = self
	canvas.add_child(hud)
	if dev and (args.has("--moment") or args.has("--bench") or args.has("--normal")):
		begin()
	elif game.get_meta("prepare",false):
		game.remove_meta("prepare")
		menu("prep")
	else: menu("main")

	if dev and (args.has("--play") or args.has("--bench") or args.has("--normal")):
		add_child(load("res://tests/play_finale.gd" if finale else ("res://tests/play_tour.gd" if tour else "res://tests/play_opening.gd")).new())

func begin():
	if screen=="prep": say(story[1],11)
	if tour:
		for label in hall.signs_3d: label.visible=true
	screen = ""
	hud.queue_redraw()
	player.set_physics_process(true)
	player.set_process_unhandled_input(true)
	running = true

func _physics_process(dt):
	if not running: return
	tick_started = Time.get_ticks_usec()
	rays = 0
	player.camera_rays = 0
	ticks += 1
	seconds += dt
	if waiting and (not Input.is_key_pressed(KEY_T) or ask or left>0. or alarm.level>0 or arrest>0 or player.velocity.slide(Vector3.UP).length()>.1 or absf(seconds-moment_time)<5.):
		stop_waiting()
	area = hall.area(player.position)
	season = not tour and seconds>=V.get_meta("show_start") and seconds<V.get_meta("applause")
	booked = season and area==1 and player.position.z>=0 and player.position.z<7.8
	routine(dt)
	rules(dt)


func task(at):
	var job = "desk"
	for point in schedule:
		if at<point[0]: break
		job = point[1]
	return job

func routine(dt):
	var next_job = task(seconds)
	if tour and next_job.begins_with("route") and run.progress[int(next_job[-1])]<2: next_job="rest"
	if tour and db.current=="circus" and seconds>=717 and seconds<719: next_job="bow"
	if run.victim: next_job = "dead"
	elif alarm.search or actors[0].suspicion>=90 or station=="escape": next_job = "escape"
	if next_job!=station:
		station = next_job
		print("STATION ",int(seconds)," ",station," von ",actors[0].position)
	if tour: return tour_routine(dt)
	var target = stations.get(station,actors[0].position)
	var stage = V.get_meta("show")
	for n in actors:
		if n.down: continue
		var goal = n.seat
		var face = stage
		var speed = walk_speed
		if n.id==0:
			goal = target
			if station=="cash": face = hall.places.listen
			if station in ["desk","phone","visitor"]: face = hall.places.desk
		elif n.id==1:
			match station:
				"box": goal = Vector3(9.1,0,-6.1)
				"cash": goal = Vector3(4,0.65,7)
				"wash": goal = Vector3(-4,0.65,7)
				_: goal = actors[0].position+Vector3(-1,0,0.7)
		elif n.id<11 and (n.guard or seconds<1040 or seconds>1340):
			goal = n.post(self,seconds)
			if n.guard: face = homes[n.id] if goal!=homes[n.id] else patrols[n.id]
		if n.id==1 and station=="visitor" and run.progress[1]>=2: goal = Vector3(11,0,-3)
		if n.id==alarm.investigator and alarm.remaining>0:
			goal = alarm.destination()
			face = goal
		elif n.guard and (sense.state(n.suspicion)>=2 or (alarm.search and n.sees)):
			goal = n.last_seen
			face = goal
			speed = 3.8
		elif n.id!=0 and sense.state(n.suspicion)>=1: face = player.position
		if n.id==0 and station=="escape": speed = 3
		n.body.sitting = move_toward(n.body.sitting,float(n.seated),dt*2.5)
		n.body.clap = move_toward(n.body.clap,float(seconds>=1320 and seconds<1325 and not n.guard and n.id>0),dt*3)
		n.body.bow = move_toward(n.body.bow,float(n.bend_until>seconds),dt*2.5)
		if n.id==11 and seconds<1020:
			face = player.position if n.position.distance_to(player.position)<4 else hall.places.complaint
		n.advance(goal,face,speed,dt,hall)
		n.seated = (n.follower!=null and (n.id!=11 or seconds>=1020)) or (n.id==0 and station in ["desk","box"] and n.position.distance_to(goal)<0.4)

func say(s, span=4):
	message = s
	message_until = seconds+span

func trace(a,b,mask=65):
	rays += 1
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,mask))

func clear(a,b):
	return trace(a+Vector3.UP*1.35,b+Vector3.UP*1.35).is_empty()

func visible_to(n,p,reach):
	var origin = n.position+Vector3.UP*(1.16 if n.seated else 1.61)
	if origin.distance_squared_to(p)>reach*reach: return false
	return sense.cone(n.basis.transposed()*(p-origin),reach) and trace(origin,p).is_empty()

func path_near(k,dist=-1):
	if not hall.places.has(k): return false
	var p = hall.places[k]
	return player.position.distance_to(p)<(V.get_meta("radius") if dist<0 else dist) and (k in ["cashdoor","window","hatch"] or clear(player.position,p))

func rules(dt):
	var pos = player.position
	var target = actors[0]
	if db.current=="train" and seconds>=V.get_meta("arrival"):
		hall.animate(self,dt)
		if not run.victim: return finish("Marenz. Gries hat den Zug verlassen.")
		run.escaped="portal"
		return finish("")
	var reached = station!="dead" and target.position.distance_to(stations[station])<0.7
	run.opportunities(seconds,station,reached)
	if station=="escape" and reached: return finish(target_name+" ist entkommen.")
	if tour: performance(dt)
	if not tour and station=="stage" and reached and run.progress[3]==3 and not run.victim:
		strike("Unfall")
	if station=="box" and run.progress[2]==1 and area==1 and pos.x>9.7 and game.allowed(1) and season:
		run.step(2,2)
		alarm.raise_area(1,10)
		say("Der Leibwächter wartet draußen. Ihr Platz auf der Bühne ist leer.")
	if station=="cash" and run.progress[0]==1 and cash_closed and pos.z>8 and reached:
		run.step(0,2)
		say("Die Kasse ist offen. Sie sind allein.")
	if game.carrying:
		target.position = pos+player.body.basis.z*0.32+Vector3.UP*0.88
	player.speed_scale = 0.6 if game.carrying else 1.0
	game.concealed = maxf(0,game.concealed-dt)
	game.look = maxf(0,game.look-dt)
	if db.current=="train": player.body.sway=.018*sin(seconds*1.63)
	if not tour and seconds>=1080 and seconds<1322 and pos.distance_to(hall.places.stage)<1.25 and player.velocity.slide(Vector3.UP).length()<0.1:
		player.body.rotation.y = rotate_toward(player.body.rotation.y,0,dt*3)
	var permitted = game.allowed(area,booked)
	var vis = visibility
	var brightness = vis[3] if not tour and seconds>=1320 and seconds<1321 else (vis[2] if not tour and area==3 and not game.lit else 1.0)
	finder = null
	var eye = pos+Vector3.UP*(1.6-0.21*player.crouch)
	var alarmed := false
	seen = 0
	for n in actors:
		if n.down or n.dazed>0:
			if n.down: n.body.collapse(dt)
			n.sees = false
			continue
		if (ticks+n.id)%3==0:
			var reach = vis[int(n.guard)]*brightness*player.detection_scale
			if n.guard and alarm.level>0: reach *= vis[4]
			n.sees = not hidden and magic.dark!=area and (magic.dark<0 or magic.dark!=hall.area(n.position)) and visible_to(n,eye,reach)
			if n.guard and n.sees: n.last_seen=pos
		if n.sees: seen += 1
		if n.follower and (run.victim!="floor" or run.discovery): continue
		var distance = n.position.distance_to(pos)
		sense.inspect(n,area,permitted,booked,player,dt,seconds)
		if n.sees and distance<4 and not n.challenged and sense.state(n.suspicion)==2 and not ask:
			n.challenged = true
			magic.break_face(area,pos)
			ask = n
			ask_until=seconds+30
			if dev: print("ANSPRACHE ",n.id," t=",seconds," ",n.position)
			say("Was machen Sie hier?     1   Ich bin auf dem Spielplan.     2   Das geht Sie nichts an.",30)
		if n.guard and n.sees and distance<1.6 and sense.state(n.suspicion)==3:
			if dev and not arrest: print("ZUGRIFF ",n.id," ",n.position," bei ",pos)
			alarmed=true
		if run.victim=="floor" and run.discovery==0:
			var nearby_body = n.position.distance_to(target.position)<6 and magic.dark!=hall.area(target.position)
			if nearby_body and rays<45 and visible_to(n,target.position+Vector3.UP*0.32,6.3):
				n.body_seen += dt
				if n.body_seen>=C.get_meta("timers").body: finder = n
			else: n.body_seen = 0
		if n.guard and ticks%6==n.id:
			for mark in magic.traces:
				if not mark.found and rays<48 and n.position.distance_to(mark.at)<5 and clear(n.position,mark.at):
					magic.discover(mark)
	if alarmed and arrest==0: say("Halt. Sie kommen mit uns.")
	if alarmed or arrest>0:
		arrest += dt
		player.hands_busy = true
		if arrest>=C.get_meta("timers").arrest: return finish("Festgenommen")
	if not run.discovery and ((run.impact and seconds>=run.impact) or finder):
		if finder: sense.remember(finder,"body",0.7,seconds)
		run.discovery = seconds
		EventBus.body_found.emit()
		alarm.investigate(target.position,hall.area(target.position))
		say("Jemand hat "+target_name+" gefunden.")
	var investigating=alarm.remaining>0
	alarm.tick(dt,actors)
	if investigating and alarm.remaining==0:
		say({"Nichts":"Keine belastbare Aussage. Die Befragung ist vorbei.","Bereich":"Die Wache sperrt den Bereich ab.","Person":"Die Wachen kennen Ihre Beschreibung."}[alarm.outcome])
	magic.tick(dt,seen>0,area,pos)
	if ask and seconds>=ask_until:
		answer(false)
	if left>0:
		left -= dt
		if left<=0:
			var cmd = action
			action = ""
			player.hands_busy = false
			complete(cmd)
	if costume!=game.costume:
		costume = game.costume
		player.body.outfit.mesh = player.body.model_for([0,2,4,5,actors[0].body.style_id][costume])
	if ticks%4==0: current = nearby()
	if not target_seen and not run.victim and ticks%12==0 and seconds>=message_until and not ask and absf(seconds-moment_time)>5.:
		var head=target.position+Vector3.UP*1.35
		if pos.distance_squared_to(target.position)<49. and player.camera.is_position_in_frustum(head) and clear(pos,target.position):
			target_seen=true
			say(story[2],8)
	hall.mechanisms(dt,self)
	hall.animate(self,dt)
	raised = maxf(0,raised-dt)
	player.body.flourish = move_toward(player.body.flourish,float(raised>0 or action in ["stage","big"] or (booked and seconds>1317)),dt*2)
	player.body.bow = move_toward(player.body.bow,float(area==1 and seconds>1320.7 and seconds<1322),dt*3)
	player.body.reach = move_toward(player.body.reach,float(game.carrying or left>0 and action!="stage"),dt*4)

func nearby():
	if hidden: return hidden
	if game.carrying:
		for k in ["window","closet","desk","crate","trunk","coal"]:
			if path_near(k,2): return k
		return "drop"
	if run.victim=="floor" and actors[0].position.distance_to(player.position)<1.9 and clear(player.position,actors[0].position): return "body"
	if finale and not hall.joined and path_near("stage",.88): return "stage"
	if finale and run.progress[2]>=2 and path_near("rig2",1.3): return "rig2"
	if not run.victim and actors[0].position.distance_to(player.position)<1.6 and clear(player.position,actors[0].position): return "finish"
	if actors[2].position.distance_to(player.position)<1.7 and clear(player.position,actors[2].position): return "guard" if actors[2].down else "subdue"
	var nearest = ""
	var dist = V.get_meta("radius")
	for k in hall.places:
		var d = player.position.distance_to(hall.places[k])
		if d<dist and (k in hall.moving or path_near(k)):
			dist = d
			nearest = k
	return nearest

func delay(id):
	action = id
	left = C.get_meta("trick")[0] if id=="stage" else C.get_meta("timers")[id]
	player.hands_busy = true

func complete(cmd):
	match cmd:
		"stage": say("Beifall   ·   +30 Atem" if magic.perform(area,seen) else "Drei Zuschauer nötig. Eine Minute Pause je Bereich.")
		"big": cast(game.loadout[7])
		"finish":
			if nearby()=="finish": strike("Hand")
		"crate":
			if run.progress[3]==1:
				run.step(3,2)
				magic.residue("Kiste",hall.places.trap,1)
				say("Die Kiste hält die Falltür offen. Kessel dankt um 24:00.")
		"subdue":
			if nearby()=="subdue":
				game.knockout = true
				fall(actors[2])
				say("Die Wache ist bewusstlos.")
		_:
			magic.break_face(area,player.position)
			var change = {"suit":3,"staff":1,"guard":2,"kessel":db.disguises.size()-1}[cmd]
			game.stained=false
			game.costume = 0 if cmd in ["suit","staff"] and game.costume==change else change
			say("Kostüm   ·   "+db.disguises[game.costume])

func fall(n):
	n.down = true
	n.sees = false
	n.body.set_process(false)
	n.body.outfit.set_instance_shader_parameter("expression",Vector2(1,0))

func strike(method):
	var count = 0
	for n in actors:
		if n.id==0 or n.down: continue
		if n.sees and method!="Unfall":
			sense.remember(n,"face",0.3 if game.concealed>0 else 0.9,seconds,game.costume)
			sense.add(n,90)
			count += 1
		elif n.id==1 and method!="Unfall" and n.position.distance_to(player.position)<3: sense.add(n,40)
	if method=="Hand" and not game.gloved: game.stained=true
	run.kill(seconds,method,count)
	fall(actors[0])
	if method=="Unfall" and not tour:
		actors[0].position.y -= 2
		run.victim = "below"
		run.impact = seconds+C.get_meta("timers").drop
	elif method!="Unfall" and not game.gloved: magic.residue("Abdruck",actors[0].position,area)
	if count>0:
		alarm.raise_area(area,75)
		if game.concealed<=0: alarm.investigate(player.position,area)
	say(target_name+" ist tot. Verlassen Sie den Ort.",7)

func interact(k):
	if tour and tour_interact(k): return
	if k in hall.moving:
		var leaf=hall.moving[k]
		player.body.touch(leaf.to_global(Vector3(absf(leaf.position.x)*2.-.18 if k!="cashdoor" else 1.81,1.08,0)))
		hall.opened[k] = not hall.opened[k]
		if k=="cashdoor":
			cash_closed = not hall.opened[k]
			if cash_closed: sense.remember(actors[7],"disguise",0.5,seconds,game.costume)
		return say("Tür geöffnet." if hall.opened[k] else "Tür geschlossen.")
	if k in hall.lid and not game.carrying:
		if hidden: return hide_in(k)
		player.body.touch(hall.lid[k].to_global(Vector3(0,-.09,-1.01)))
		if k==run.victim:
			actors[0].visible = true
			run.victim = "floor"
		hall.opened[k] = not hall.opened[k]
		return
	match k:
		"portal","yard","hatch":
			if run.can_exit(k):
				run.escaped = k
				run.silent = k=="yard" and seen==0
				finish("")
			else: say(target_name+" lebt." if not run.victim else ("Nur Personal bei freiem Ausgang." if k=="yard" else "Nur bei Ruhe und gelöstem Riegel."))
		"body":
			game.carrying = true
			run.victim = "carried"
			for n in actors: n.body_seen = 0
		"drop","closet","window","desk","crate","trunk","coal":
			if game.carrying:
				game.carrying = false
				actors[0].position = player.position
				run.victim = "floor" if k=="drop" else k
				actors[0].visible = k=="drop"
				if k in hall.lid: hall.opened[k] = false
				if k=="window":
					run.impact = seconds+C.get_meta("timers").drop
					sound(player.position,25)
			elif k=="crate" and run.progress[3]==1: delay(k)
			elif k==run.victim:
				actors[0].visible = true
				run.victim = "floor"
			else: say("Eine Stelle, an der niemand nachsieht.")
		"trap":
			run.step(3,1)
			say("Falltür und Seilzug. Die Kiste links könnte die Klappe offen halten.",6)
		"listen":
			run.step(0,1)
			say("»Um zwölf zählt er die zweite Kasse. Neunzig Sekunden. Dann schließen wir wieder auf.«",7)
		"complaint":
			if run.progress[1]==0:
				run.step(1,1)
				ask = actors[11]
				ask_until=seconds+30
				say("»Um 15:00 empfängt er mich. Was raten Sie?«    1   Schriftlich verlangen.    2   Vergessen Sie es.",30)
		"box":
			run.step(2,1)
			say("Der Leibwächter bleibt vor der Loge. Personal darf hinein. Kessel kommt um 18:00.",6)
		"ledger":
			game.found = true
			say(mission.get_meta("ledger"),12)
		"case": menu("case")
		"mirror": say("Im Spiegel   ·   "+db.disguises[game.costume])
		"stage","finish","guard","staff","suit","subdue": delay(k)
		_: say("Gehen Sie näher heran.")

func answer(good):
	if not tour and ask==actors[11]:
		run.step(1,2 if good else -1)
		if good:
			alarm.raise_area(area,10)
			sense.remember(ask,"face",0.7,seconds,game.costume)
		say("Er wird ohne Begleitung kommen." if good else "Der Gast schweigt.")
	else:
		sense.add(ask,-45 if good else 30)
		say("Die Sache ist erledigt." if good else "Das hätte ich lassen sollen.")
	ask = null


func sound(p, distance):
	if distance==0 or (tour and hall.audible(seconds)): return
	for n in actors:
		if n.down: continue
		var d = n.position.distance_to(p)
		if d>=distance or not sense.cone(n.basis.inverse()*(p-n.position),distance): continue
		var from = n.position+Vector3.UP
		var q = PhysicsRayQueryParameters3D.create(from,p+Vector3.UP,512)
		var excluded: Array[RID] = []
		var doors := 0
		while excluded.size()<3:
			q.exclude = excluded
			rays += 1
			var hit = get_world_3d().direct_space_state.intersect_ray(q)
			if not hit: break
			excluded.append(hit.rid)
			if hit.collider.collision_layer&64: doors += 1
		if d<sense.radius(distance,excluded.size(),doors,db.current=="salon" and area==3): sense.hear(n,p,seconds)

func distract(p, duration, distance):
	for n in actors:
		if not n.down and n.position.distance_to(p)<=distance and clear(n.position,p):
			n.focus = p
			n.distraction = duration

func aim(reach):
	var p = player.position+Vector3.UP*1.35
	var end = p-player.camera.global_basis.z.slide(Vector3.UP).normalized()*reach
	var hit = trace(p,end)
	if hit: end = hit.position+hit.normal*0.25
	end.y = hall.floor_y(end)
	return end

func cast(id):
	var reason = magic.reason(id,1,player.position)
	if reason: return say(reason)
	if id in ["marke","schritt","mitnahme","grosse_reise"]: return short_way(id)
	var s = db.spells[id]
	var p = player.position
	var distance = s[4]
	var pick
	if id=="handgriff":
		for n in actors:
			if n.position.distance_to(p)<distance and clear(n.position,p) and n.pocket!=game.key:
				pick = n
				break
		if not pick: return say("Keine passende Tasche in Reichweite.")
	if id=="tausch" and not path_near("desk",distance): return say("Glas und Dose stehen am Schreibtisch.")
	if id=="knoten" and not path_near("hatch",distance): return say("Der Riegel ist zu weit weg.")
	if not magic.cast(id,area,p): return
	if tour and hall.opera and absf(seconds-moment_time)<=1: hall.cue=true
	match id:
		"handgriff":
			game.key = not game.key
			pick.pocket = not game.key
		"tausch": hall.exchange()
		"knoten": run.unlocked = not run.unlocked
		"stimme","kulisse","doppel":
			spell_target = aim(distance)
			if id!="kulisse": distract(spell_target,magic.active[id],distance)
			hall.place_effect(id,spell_target,player.yaw)
		"grosse_stille": magic.silence(p,seconds,actors)
		"grosse_hand":
			for n in actors:
				if n.position.distance_to(p)<distance and n.pocket:
					n.pocket = false
					game.key = true
					sense.add(n,10)
			hall.collect(p,distance)
	for n in actors:
		if n.sees: sense.observe_spell(n,id,area,p,seconds)
	sound(p,s[2])
	say(s[0]+"   ·   −"+str(s[1])+" Atem")

func prop(i):
	if game.carrying: return
	peek = i
	var id = game.loadout[4+i]
	var duration = db.props[id][2]
	match id:
		"karten":
			for n in actors:
				if n.sees:
					n.focus = player.position
					n.distraction = duration
			raised = duration
		"seide": game.concealed = duration
		"muenze":
			var p = aim(5)
			var closest = null
			var dist = 5.0
			for n in actors:
				var d = n.position.distance_to(p)
				if d<dist and not n.down and clear(p,n.position):
					closest = n
					dist = d
			if closest:
				closest.distraction = duration
				closest.focus = p
				closest.bend_until = seconds+duration
		"kerze": game.lit = not game.lit
		"handschuh": game.gloved = not game.gloved
	say(db.props[id][0]+(" abgelegt" if (id=="handschuh" and not game.gloved) or (id=="kerze" and not game.lit) else ""))

func stop_waiting():
	if waiting:
		Engine.time_scale=1.
		waiting=false

func _unhandled_input(e):
	if e is InputEventKey and e.echo: return
	if e.is_action_pressed("pause"):
		if screen in ["pause","map","case"]: return begin()
		if running: return menu("pause")
		if screen=="prep": return menu("main")
	if e.is_action_pressed("map") and screen=="map": return begin()
	if not running: return
	if e.is_action_pressed("map"): return menu("map")
	if e is InputEventKey and e.pressed and e.keycode==KEY_T and not ask and left<=0 and arrest<=0 and alarm.level==0 and absf(seconds-moment_time)>=5.:
		waiting=true
		Engine.time_scale=12.
		return
	if left>0 or arrest>0: return
	if ask:
		if e.is_action_pressed("spell_1"): answer(true)
		elif e.is_action_pressed("spell_2"): answer(false)
		return
	if e.is_action_pressed("interact"): return interact(nearby())
	if hidden: return
	if e.is_action_pressed("disguise_quick"):
		if nearby() in hall.lid and not game.carrying:
			var k = nearby()
			if k=="crate" and run.progress[3]==1 and not hall.opened[k]: delay(k)
			elif hall.opened[k]: hide_in(k)
			else: say("Zuerst den Deckel öffnen.")
		if nearby()=="body" and not finale: delay("kessel")
		elif nearby() in ["suit","staff","guard"]: interact(nearby())
		elif game.carrying: interact("drop")
	if e.is_action_pressed("drop") and game.carrying: interact("drop")
	if e.is_action_pressed("blick") and game.charges>0 and game.look<=0:
		game.charges -= 1
		game.look = C.get_meta("timers").look
	for i in 4:
		if e.is_action_pressed("spell_"+str(i+1)): cast(game.loadout[i])
	for i in 3:
		if e.is_action_pressed("prop_"+str(i+1)): prop(i)
	if e.is_action_pressed("big_number"):
		var reason = magic.reason(game.loadout[7],1,player.position)
		if reason: say(reason)
		else: delay("big")
	if e.is_action_pressed("prop_previous"): peek = (peek+2)%3
	if e.is_action_pressed("prop_next"): peek = (peek+1)%3
	if e.is_action_pressed("use_or_throw"): last_pos = e.position
	if e.is_action_released("use_or_throw") and e.position.distance_to(last_pos)<5: prop(peek)

func finish(reason):
	outcome = reason
	EventBus.mission_ended.emit(reason=="")
	print("ENDE %.2f · %s · %s · %s" % [seconds,reason,run.escaped,run.progress])
	if reason: return menu("fail")
	var result = run.evaluate(seconds)
	if not dev and not game.save(result[2],run.tasks()): outcome = "Spielstand konnte nicht gespeichert werden."
	menu("score")

func menu(kind):
	stop_waiting()
	if tour:
		for label in hall.signs_3d: label.visible=false
	screen = kind
	hud.queue_redraw()
	running = false
	player.set_physics_process(false)
	player.set_process_unhandled_input(false)

func hide_in(k):
	hidden = k if not hidden else ""
	hall.opened[k] = not hidden
	player.body.visible = not hidden
	player.hands_busy = hidden!=""
	say("Versteckt. E zum Aussteigen." if hidden else "Zurück im Raum.")

func tour_routine(dt):
	var goal = stations.get(station,actors[0].position)
	var music = hall.audible(seconds)
	var pulse=seconds*TAU/hall.beat.pulse
	var pace=walk_speed
	for n in actors:
		if n.down: continue
		var dest=n.seat
		var face=Vector3(0,0,-.55) if hall.opera else Vector3(0,0,3)
		var speed=pace
		if finale:
			var job=hall.assignment(n,self,goal)
			dest=job[0]
			face=job[1]
			if n.id==0 and station=="escape": speed=3.
			n.body.sitting=move_toward(n.body.sitting,float(n.seated),dt*1.68)
			n.body.table=n.body.sitting if not hall.train else 0.
			if hall.train: n.body.sway=.018*sin(seconds*1.63+.028*n.position.z)
		elif n.id==0:
			dest=goal
			face=Vector3(0,0,6)
			if station=="escape": speed=3.
		elif n.id==1:
			dest=homes[1] if station in ["route0","route1","route2","route3","cue","bow"] else actors[0].position+Vector3(1.3,0,.7)
			# Die umgeleitete Abrechnung lässt den Leibwächter am Personalausgang warten.
			if station=="route1":
				dest=patrols[3]
				face=hall.places.yard
		elif n.id<11:
			dest=n.post(self,seconds)
			if n.guard: face=homes[n.id] if dest!=homes[n.id] else patrols[n.id]
			if n.id==5 and hall.opera: face=Vector3(0,0,-7)
		else:
			if not hall.opera: face.x=5.*sin(n.id*1.5)
			n.seated=hall.opera and n.id<60
			n.body.sitting=float(n.seated)
			n.body.playing=move_toward(n.body.playing,float(n.seated and music),dt*4.)
		if n.id==alarm.investigator and alarm.remaining>0:
			dest=alarm.destination()
			face=dest
		elif n.guard and (sense.state(n.suspicion)>=2 or (alarm.search and n.sees)):
			dest=n.last_seen
			face=dest
			speed=3.8
			n.seated=false
			n.body.sitting=move_toward(n.body.sitting,0.,dt*4.)
		elif n.id>0 and n.suspicion>=25: face=player.position
		if hall.opera: n.body.pulse=pulse
		n.body.bow=move_toward(n.body.bow,float(n.dazed>0 or n.bend_until>seconds),dt*2.5)
		n.advance(dest,face,speed,dt,hall)

func performance(dt):
	if station=="route0" and run.progress[0]==3 and not run.victim: strike("Unfall")
	if finale: return hall.attend(self,dt)
	var t=seconds-moment_time
	var at=player.position.distance_to(hall.places.stage)<1.9
	var mix_in = smoothstep(-3.,-.3,t)*(1.-smoothstep(1.12,2.7,t)) if at else 0.
	camera_blend = move_toward(camera_blend,mix_in,dt*2)
	player.viewpoint=Vector3(-.94,1.3 if hall.opera else -1.32,.2)*camera_blend
	player.pitch_adjust=(3. if hall.opera else 16.)*camera_blend
	var fov=player.P.get_meta("camera_fov")+(2. if hall.opera else 5.)*camera_blend
	if not is_equal_approx(fov,player.camera.fov): player.camera.fov=fov
	if at and t>=0 and t<1 and hall.cue: raised=.48
	if not hall.opera:
		var auto_open=player.position.distance_to(hall.flap.position-Vector3.UP*3.85)<2.2 or actors[0].position.distance_to(Vector3(0,0,-3))<2.1
		hall.lifted=auto_open and (t< -1. or t>2)
		if hall.lifted:
			hall.flap.rotation.x=-1.38
			hall.flap.get_child(0).collision_layer=0

func tour_interact(k):
	if finale and k=="stage":
		hall.joined=true
		say("Gries kommt um 12:00 ans Fenster." if hall.train else "Voss ruft um 12:00 die Toten. Bewegen zum Aufstehen.")
		return true
	if k in hall.shields:
		var panel=hall.shields[k]
		panel.visible=not panel.visible
		panel.get_child(0).collision_layer=(64|512) if panel.visible else 0
		say("Das Tuch versperrt die Sicht." if panel.visible else "Die Sicht ist frei.")
		return true
	if k=="stage" and hall.opera and seconds<moment_time:
		hall.cue=true
		say("Beim Tutti um 12:00 folgt der Kartentrick.")
		return true
	if k.begins_with("note") or k.begins_with("rig"):
		var i=int(k[-1])
		if run.progress[i]<0: say(V.get_meta("fail_state")[i])
		elif k.begins_with("note"):
			if run.progress[i]==0: run.step(i,1)
			say(V.get_meta("hints")[i],12)
		elif run.progress[i]==0: say("Dazu fehlt der Ablauf. Am Eingang liegen Anschläge.")
		elif run.progress[i]==1:
			player.body.touch(hall.rigs[i].to_global(Vector3.UP*.4))
			run.step(i,2)
			alarm.raise_area(area,V.get_meta("price")[i])
			if i==1 and not game.gloved: magic.residue("Abdruck",player.position,area)
			sound(player.position,7)
			say("Vorbereitet   ·   "+db.opportunities[i]+"   ·   "+str(V.get_meta("deadlines")[i]/60)+":00",7)
		elif i==3 or (db.current=="salon" and i==1):
			magic.break_face(area,player.position)
			game.costume=0 if game.costume==db.disguises.size()-1 else db.disguises.size()-1
			game.stained=false
			say("Kostüm   ·   "+db.disguises[game.costume])
		elif i==2 and station=="route2" and run.progress[i]==3 and not run.victim: strike("Unfall")
		else: say("Der Hebel ist umgelegt.")
		return true
	return false

func short_way(id):
	var slot=-1
	var p=player.position
	var dest=aim(db.spells.schritt[4])
	if id=="grosse_reise" or (id=="marke" and Input.is_key_pressed(KEY_SHIFT)):
		slot=int(Input.is_key_pressed(KEY_ALT))
		if slot>=magic.marks.size(): return say("Keine Marke.")
		dest=magic.marks[slot]
	elif id=="marke": dest=p
	var snap=NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map,dest)
	if snap.distance_to(dest)>db.TOUR.get_meta("travel").snap: return say("Keine begehbare Fläche.")
	for n in actors:
		if n.position.distance_to(dest)<db.TOUR.get_meta("travel").spacing: return say("Der Platz ist besetzt.")
	var item
	if id=="mitnahme":
		for obj in hall.glassware:
			if obj.visible and p.distance_to(obj.position)<1.85 and clear(p,obj.position-Vector3.UP):
				item=obj
				break
	var probe=PhysicsShapeQueryParameters3D.new()
	probe.shape=player.get_node("Shape").shape
	probe.transform=player.get_node("Shape").global_transform
	probe.transform.origin+=dest-p+Vector3.UP*.06
	probe.collision_mask=65
	if not get_world_3d().direct_space_state.intersect_shape(probe,1).is_empty(): return say("Der Platz ist besetzt.")
	var fail=magic.travel(id,area,p,dest,clear(p,dest),slot,item!=null)
	if fail: return say(fail)
	for n in actors:
		if n.sees: sense.observe_spell(n,id,area,p,seconds)
	if id=="marke" and slot<0: return say("Marke "+str(magic.marks.size())+" gesetzt.")
	player.position=dest
	player._place_camera()
	player.reset_physics_interpolation()
	if item: item.position=dest+Vector3(.4,.1,0)
	sound(dest,db.spells.grosse_reise[2] if id=="grosse_reise" else db.TOUR.get_meta("travel").noise)
	say("Am Ziel.")
