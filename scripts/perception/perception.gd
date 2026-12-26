extends Node
const C = preload("res://data/missions/opening.tres")
const P = preload("res://data/venues/toolchain_test.tres")

var horizontal=cos(deg_to_rad(P.get_meta("horizontal_fov")/2))
var vertical=tan(deg_to_rad(P.get_meta("vertical_fov")/2))

func is_trick(plausibility, belief):
	return plausibility*(1.0-belief)>0.5

func radius(m, walls, doors=0, rain=false):
	var damp = C.get_meta("noise")
	return 0 if walls>2 else m*pow(damp[0],walls)*pow(damp[1],doors)*(damp[2] if rain else 1)

func cone(local: Vector3, reach):
	if local.z>0 or local.length_squared()>reach*reach: return false
	var flat=Vector2(local.x,local.z).length()
	return -local.z>=flat*horizontal and absf(local.y)<=flat*vertical

func remember(n, kind, confidence, time, subject=-1):
	for r in n.memories:
		if r.kind==kind and r.subject==subject and r.time==time: return
	if n.memories.size()>=3: n.memories.pop_front()
	n.memories.append({"kind":kind,"confidence":confidence,"time":time,"subject":subject})

func add(n, amount):
	if n.follower: return
	if amount>0: n.idle = 0
	var prior = n.suspicion
	n.suspicion = clampf(prior+amount,0,100)
	if prior!=n.suspicion: EventBus.npc_suspicion_changed.emit(n)

func state(v):
	var s = C.get_meta("limits")
	return int(v>=s[0])+int(v>=s[1])+int(v>=s[2])

func observe_spell(n, id, area, p, time):
	var trick = is_trick(Database.spells[id][3],n.belief)
	add(n,5 if trick else 40)
	Alarm.raise_area(area,3 if trick else 25,not trick)
	if not trick:
		remember(n,"spell",0.9,time,GameState.costume)
		Alarm.investigate(p,area)
	EventBus.spell_seen.emit(id,n,trick)

func hear(n,p,time):
	n.focus = p
	n.distraction = 2
	remember(n,"sound",0.3,time)
	add(n,10)
	EventBus.spell_heard.emit(n)

func build(n,dt,rate):
	if rate>0:
		add(n,rate*dt)
	else:
		var wait = C.get_meta("timers").decay
		n.idle += dt
		if n.idle>wait: add(n,-5*minf(n.idle-wait,dt))

func inspect(n,area,permitted,booked,player,dt,t):
	if n.follower or (not n.sees and n.suspicion==0): return
	var rate = 0
	if n.sees:
		var r = C.get_meta("suspicion")
		var outfit = GameState.costume
		var level=Database.V.get_meta("levels")[outfit]
		var needed=Database.V.get_meta("access")[area]
		if not permitted: rate += r[1] if level>=needed else r[0]
		if GameState.stained: rate+=r[4]
		if (needed>1 or Alarm.locked==area) and not booked:
			if player.crouch>0.5: rate += r[2]
			elif player.detection_scale>1: rate += r[6]
		if GameState.carrying: rate += r[3]
		if GameState.lit: rate += r[5]
		var knows = (outfit==1 and n.id==5) or (outfit==2 and n.duty==2) or (level==4 and n.id in [0,1])
		if knows and n.position.distance_to(player.position)<4 and t>=n.examine:
			n.examine = t+C.get_meta("timers").inspect
			remember(n,"disguise",0.7,t,outfit)
			add(n,r[7])
		if Alarm.search and n.guard: rate += r[7]
	build(n,dt,rate)
	if state(n.suspicion)==3 and Alarm.level==0: Alarm.raise_area(area,75)
