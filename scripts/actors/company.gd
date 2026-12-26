extends Node3D
var V: Resource
var dazed := 0.0
var body = preload("res://scripts/actors/figure.gd").new()
var id: int
var agent: NavigationAgent3D
var follower: PathFollow3D
var belief: float
var duty := 0
var suspicion := 0.0
var idle := 0.0
var memories := []
var sees := false
var down := false
var body_seen := 0.0
var examine := 0.0
var distraction := 0.0
var focus := Vector3.ZERO
var last_seen := Vector3.ZERO
var last_target := Vector3.INF
var seat := Vector3.ZERO
var pocket := true
var guard := false
var seated := false
var speed_now := 0.
var resting := false
var looking := 0.
var in_view := true
var challenged := false
var bend_until := 0.0

func setup(index, hall):
	V = Database.V
	id = index
	duty = 0 if id==0 else (1 if id==1 else (2 if id<5 else (3 if id<11 else 4)))
	guard = duty in [1,2]
	belief = V.get_meta("belief")[duty]
	add_child(body)
	var style = [1,4,4,2,3+id%13][duty]
	if id==0 and Database.current!="opening": style = {"opera":16,"circus":17,"salon":18,"train":19}[Database.current]
	if Database.current=="salon" and id>=5: style=[6,7,9,10,12,13][(id-5)%6]
	if Database.current=="opera" and id>=11: style = [6,12,10,14,7,8][id%6]
	body.setup(style)
	body.individual(id,Database.current)
	body.age += id*0.473
	if id<11:
		agent = NavigationAgent3D.new()
		agent.path_desired_distance = 0.38
		agent.target_desired_distance = 0.18
		add_child(agent)
		position = V.get_meta("home")[id]
		last_seen=position
		if Database.current=="salon" and id>=5:
			seated=true
			body.sitting=1.
			body.table=1.
			turn(hall.CENTER,1.)
		if Database.current=="opera" and id==5: body.position.y=.109
		if Database.current!="opening": return
		seat = hall.seat(4+int((id-5)/2.0),9 if id%2==0 else 0)
	else:
		var n = id-11
		seat = hall.seat(n/10 if n<30 else 3,(n%10)/2 + (9 if n%2 else 0))
		if Database.current!="opening": seat = hall.spot_for(n)
		elif n>=34:
			var slot = n-34
			seat = hall.seat(4+slot/14,1+slot%7+9*((slot/7)%2))
		var track = Path3D.new()
		track.curve = Curve3D.new()
		if id==11 and Database.current=="opening":
			track.curve.add_point(Vector3(-10.14,0,-12.1))
			track.curve.add_point(Vector3(-9.24,0,-2.62))
			track.curve.add_point(Vector3(-1,0,-2.62))
		var sway = .055 if Database.current=="opening" else 0.
		track.curve.add_point(seat-Vector3(sway,0,0))
		track.curve.add_point(seat+Vector3(maxf(0.001,sway),0,0))
		get_parent().add_child(track)
		follower = PathFollow3D.new()
		track.add_child(follower)
		follower.rotation_mode = PathFollow3D.ROTATION_NONE
		position = track.curve.get_point_position(0)
		rotation.y = PI
		seated = (Database.current=="opening" and id>11) or (Database.current=="opera" and id<60)
		if seated:
			body.sitting=1.
			body.step(0.,0.)
			turn(Vector3(0,0,-.55) if Database.current=="opera" else V.get_meta("show"),1.)

# Die Wache kontrolliert den zweiten Posten. Personal wechselt nur zur nächsten Schicht.
func post(scene,t):
	var visit=false
	if guard:
		var period=28. if scene.alarm.level>0 else 94.
		visit=fposmod(t+id*11.,period)<period*.44
	elif scene.finale:
		visit=(scene.station in ["pit","foyer","rest"] and id<=6) or (scene.station in ["cue","bow","escape"] and id>=7)
	elif scene.tour:
		visit=(id in [6,7] and scene.station in ["pit","cue","bow"]) or (id>=8 and scene.station in ["desk","foyer","route1","route3"])
	else:
		visit=(id in [5,6,9,10] and scene.station in ["wash","bow","stage"]) or (id in [7,8] and scene.station=="cash")
	return scene.patrols[id] if visit else scene.homes[id]

func turn(to: Vector3, dt):
	var v = to-position
	if v.length_squared()>0.01:
		var target_angle=atan2(-v.x,-v.z)
		looking=clampf(angle_difference(rotation.y,target_angle),-.53,.53)
		if seated and resting: return
		if absf(angle_difference(rotation.y,target_angle))>.0005:
			rotation.y = rotate_toward(rotation.y,target_angle,dt*4.5)

func advance(to: Vector3, face: Vector3, speed: float, dt, hall):
	if down: return
	var old = position
	looking=0.
	if follower and (resting or Database.current=="circus") and not close_to_action(dt): return
	if id<11:
		var working=duty==3 and not seated and position.distance_squared_to(to)<.23 and not distraction and not dazed
		var cycle=fposmod(body.age,12.+id*.71)
		body.reach=move_toward(body.reach,.54 if working and cycle<1.6 else 0.,dt*1.1)
	var heading := rotation.y
	if dazed>0:
		dazed = maxf(0,dazed-dt)
	elif distraction>0:
		distraction -= dt
		turn(focus,dt)
	elif follower and (seated or Database.current=="circus"):
		turn(face,dt)
	elif follower:
		follower.progress_ratio = smoothstep(1000,1020,get_parent().seconds) if id==11 and Database.current=="opening" else 0.5+0.5*sin(body.age*0.77)
		position = follower.global_position
		turn(face,dt)
	else:
		if to.distance_squared_to(last_target)>0.09:
			agent.target_position = to
			last_target = to
		var gap=position.distance_to(to)
		if not agent.is_navigation_finished() and gap>.17 and body.sitting<.45:
			var next = agent.get_next_path_position()
			next.y = position.y
			if next.distance_to(position)<0.02: next = to
			turn(face if body.conducting>0 else next,dt)
			var desired=minf(speed,sqrt(7.8*maxf(0.,gap-.14)))
			if body.conducting<=0. and -basis.z.dot((next-position).normalized())<.35: desired=0.
			speed_now=move_toward(speed_now,desired,dt*4.8)
			position = position.move_toward(next,dt*speed_now)
			position.y = hall.floor_y(position)
		else:
			speed_now=0.
			turn(face,dt)
	body.glance=lerpf(body.glance,looking,1.-exp(-dt*9.))
	resting=seated and body.sitting==1. and body.stride==0.
	var change: Vector3 = position-old
	var travel := Vector2(change.x,change.z).length()
	var grade := change.y/travel if travel>.002 else 0.
	body.step(travel,dt,0.,grade,angle_difference(heading,rotation.y)*6.)

func close_to_action(dt):
	if distraction>0. or dazed>0. or body.stride>0.: return true
	var scene=get_parent()
	var distance=scene.player.position.distance_squared_to(position)
	if distance<25.: return true
	var frame=scene.ticks+id
	if frame%5==0: in_view=scene.player.camera.is_position_in_frustum(position+Vector3.UP)
	# Die Bewegung naher Musiker bleibt im Takt. Abseits der Kamera laufen Zeit und Wahrnehmung weiter.
	if in_view and (distance<81. or body.playing>0. or body.clap>0.): return true
	if frame%(3 if in_view else 6)!=0:
		body.age+=dt
		return false
	return true
