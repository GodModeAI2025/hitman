extends "res://scripts/world/tour.gd"

const CENTER = Vector3(0,0,-2)
const GLASS = -1.83
var train := false
var panes := ShaderMaterial.new()
var reflections := []
var fire := Node3D.new()
var lamps := []
var joined := false
var reveal := false
var seats := []
var train_doors := []
var cabin_facing := []

func layout(root):
	region=root
	V=Database.V
	places=V.get_meta("places").duplicate()
	train=Database.current=="train"
	beat=Database.TOUR.get_meta("beat")
	for unused in [cash_door,trap_panel,flap,flash,baton]: unused.free()
	cone.radial_segments=24
	cone.rings=1
	sphere.radial_segments=12
	sphere.rings=6
	panes.shader=preload("res://scripts/world/window.gdshader")
	panes.set_shader_parameter("rain",not train)
	region.add_child(fire)
	if train:
		wall(Vector3(1,-.12,-12),Vector3(5.8,.24,50),DECK)
		_solid(Vector3(GLASS,1.55,-12),Vector3(.1,3.2,50))
		wall(Vector3(3.83,1.6,-12),Vector3(.18,3.2,50))
		for z in [-37,13]: wall(Vector3(1,1.6,z),Vector3(5.8,3.2,.2))
		for car in 4:
			var end=2.7-9.9*car
			for i in 3:
				var z=end-3.3*i
				wall(Vector3(2.4,1.6,z),Vector3(2.9,3.2,.12))
				for side in [-1,1]:
					wall(Vector3(.97,1.6,z-1.65+side*1.14),Vector3(.11,3.2,1.02))
				train_doors.append(Vector3(.97,0,z-1.65))
	else:
		wall(Vector3(2,-.12,1.5),Vector3(15,.24,17),DECK)
		for x in [-5.5,9.5]: wall(Vector3(x,3,1.5),Vector3(.2,6,17))
		for z in [-7,10]: wall(Vector3(2,3,z),Vector3(15,6,.2))
		for side in [-1,1]: wall(Vector3(3.24*side,2.7,5.86),Vector3(4.5,5.4,.15))
		wall(Vector3(5.58,2.7,-.09),Vector3(.15,5.4,13.8))
		wall(Vector3(5.58,2.7,9.4),Vector3(.15,5.4,1.2))
		for x in [6.03,9.03]: wall(Vector3(x,2.7,1),Vector3(1,5.4,.15))
		_solid(CENTER+Vector3.UP*.38,Vector3(1.86,.76,1.86))
	_finish(region)

func floor_y(_p:Vector3) -> float: return 0.

func area(p:Vector3) -> int:
	if train:
		if p.z< -30.3 and p.x>1.: return 5
		if p.x<1. and p.z< -17.1: return 2
		return clampi(ceili((2.7-p.z)/9.9),0,4)
	if p.x>5.58: return 3 if p.z<1. else 1
	return 2 if p.z>5.86 else 0

func window(p,width,height,yaw):
	var pane=MeshInstance3D.new()
	pane.mesh=QuadMesh.new()
	pane.mesh.size=Vector2(width,height)
	pane.material_override=panes
	region.add_child(pane)
	pane.position=p
	pane.rotation.y=yaw

func fittings():
	if train:
		for i in train_doors.size():
			door("abteil"+str(i),train_doors[i],PI/2,1.26)
		for p in train_doors:
			for y in [.21,.95,2.06,2.84]:
				_block(BRASS,p+Vector3(-.072,y,1.14),Vector3(.03,.033,.96))
			_block(DECK,p+Vector3(-.075,1.63,.88),Vector3(.04,.44,.28))
			_block(IVORY,p+Vector3(-.105,1.63,.88),Vector3(.02,.24,.17))
		furnish({"portal":"Bahnsteig","yard":"Dienst","staff":"Livree","suit":"Reisende","case":"Koffer","ledger":"Frachtbrief","hatch":"Gepäck"},false)
	else:
		door("salon",Vector3(0,0,5.86),0,2.)
		door("kitchen",Vector3(5.58,0,7.8),PI/2,2.)
		door("court",Vector3(7.53,0,1),0,2.)
		furnish({"portal":"Ausgang","yard":"Hof","staff":"Garderobe","ledger":"Archiv","case":"Koffer"},false)
	for k in ["suit","staff","desk","case","ledger"]:
		if places.has(k):
			var h=1.28 if k in ["staff","suit"] else .91
			_solid(places[k]+Vector3.UP*h*.5,Vector3(1.59,h,.71))
	var load_at=V.get_meta("stations").route0
	var load_node=Node3D.new()
	region.add_child(load_node)
	load_node.position=load_at+Vector3.UP*2.7
	drops[0]=load_node
	if train:
		_block(WOOD,Vector3.ZERO,Vector3(1.44,.46,.88))
		for side in [-1,1]: _block(BRASS,Vector3(side*.48,0,0),Vector3(.068,.49,.91))
	else:
		for i in 8:
			var arm=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8.)
			rounded(BRASS,arm*.35,Vector3(.04,.74,.04),false,Vector3(0,i*TAU/8.,PI/2))
			rounded(IVORY,arm*.68,Vector3(.21,.29,.21),true)
		rounded(BRASS,Vector3.UP*.94,Vector3(.051,2,.051))
	_finish(load_node)

func spot_for(i):
	if i<seats.size(): return seats[i]
	return Vector3(1.2*(i%6)-3,0,3.6+floori(i/6)*.86)

func chair(p,yaw):
	var rot=Vector3(0,yaw,0)
	_block(VELVET,p+Vector3.UP*.455,Vector3(.52,.12,.49),rot)
	var back=p+Vector3(0,.84,.253).rotated(Vector3.UP,yaw)
	_block(WOOD,back,Vector3(.55,.78,.08),rot)
	_block(VELVET,back+Vector3(0,0,-.045).rotated(Vector3.UP,yaw),Vector3(.45,.66,.07),rot)
	for s in [-1,1]:
		for z in [-.19,.21]:
			var h=.62 if z>0 else .22
			rounded(BRASS,p+Vector3(s*.23,h,z).rotated(Vector3.UP,yaw),Vector3(.04,h*2,.04))
	rounded(TRIM,back+Vector3.UP*.39,Vector3(.052,.54,.052),false,Vector3(0,yaw,PI/2))

func auditorium():
	if train:
		for i in 12:
			if i>=10: continue
			var p=train_doors[i]+Vector3(1.56,0,0)
			_block(DECK,p+Vector3.UP*.72,Vector3(1.5,.1,.76))
			for side in [-1,1]:
				var seat_p=p+Vector3(0,0,side*.84)
				chair(seat_p,0 if side==1 else PI)
				seats.append(seat_p)
				cabin_facing.append(p)
		for z in [4.1,6.45]:
			var p=Vector3(2.94,0,z)
			_block(IVORY,p+Vector3.UP*.72,Vector3(1.25,.1,.76))
			for side in [-1,1]:
				var seat_p=p+Vector3(0,0,side*.83)
				chair(seat_p,0 if side==1 else PI)
				seats.append(seat_p)
				cabin_facing.append(p)
	else:
		cone.radial_segments=72
		rounded(CARPET,CENTER+Vector3.UP*.013,Vector3(5.8,.025,5.8))
		rounded(BRASS,CENTER+Vector3.UP*.031,Vector3(5.45,.013,5.45))
		for j in 90:
			var a=j*TAU/90
			var loc=CENTER+Vector3(0,.034,2.788).rotated(Vector3.UP,a)
			_block("b57845",loc,Vector3(.064,.002,.064),Vector3(0,a+.785,0))
		rounded(VELVET_DARK,CENTER+Vector3.UP*.042,Vector3(5.36,.017,5.36))
		rounded(WOOD,CENTER+Vector3.UP*.42,Vector3(.47,.84,.47))
		rounded(BRASS,CENTER+Vector3.UP*.729,Vector3(2.61,.12,2.61))
		rounded("19463f",CENTER+Vector3.UP*.793,Vector3(2.58,.027,2.58))
		for r in [.81,.84,1.18]:
			rounded(BRASS,CENTER+Vector3.UP*(.822-r*.01),Vector3(r*2,.005,r*2))
			rounded("19463f",CENTER+Vector3.UP*(.823-r*.01),Vector3(r*2-.016,.005,r*2-.016))
		rounded("102320",CENTER+Vector3.UP*.825,Vector3(.51,.008,.51))
		for j in 24:
			var a=TAU*j/24.
			var rot=Vector3(0,a,0)
			_block(TRIM,CENTER+Vector3(0,.831,.186).rotated(Vector3.UP,a),Vector3(.008,.003,.085 if j%2==0 else .036),rot)
			var mark=CENTER+Vector3(0,.819,.71).rotated(Vector3.UP,a)
			_block(BRASS,mark,Vector3(.011,.005,.107 if j%3==0 else .048),rot)
			if j%3==0: rounded(IVORY,mark,Vector3(.036,.008,.036))
		rounded(BRASS,CENTER+Vector3.UP*.832,Vector3(.211,.008,.211))
		rounded("102320",CENTER+Vector3(.04,.839,0),Vector3(.17,.008,.17))
		cone.radial_segments=18
		for i in 9:
			var yaw=TAU*i/9.
			var dir=Vector3.BACK.rotated(Vector3.UP,yaw)
			chair(CENTER+dir*1.69,yaw)
			for j in 3:
				var a=yaw+.09*(j-1)
				var p=CENTER+Vector3(0,.821+j*.002,.99).rotated(Vector3.UP,a)
				_block(IVORY,p,Vector3(.112,.003,.18),Vector3(0,a,0))
				_block(VELVET_DARK,p+Vector3.UP*.002,Vector3(.094,.003,.16),Vector3(0,a,0))
				rounded(TRIM,p+Vector3.UP*.005,Vector3(.05,.002,.05))
		_finish(region)
		for i in 7:
			var p=CENTER+Vector3(0,.83,.44).rotated(Vector3.UP,TAU*i/7.)
			rounded(BRASS,p,Vector3(.19,.049,.19))
			var h=.21+.08*cos(4*i)
			rounded(IVORY,p+Vector3.UP*h*.5,Vector3(.064,h,.064))
		_finish(region)
		for i in 7:
			var p=CENTER+Vector3(0,1.091+.08*cos(4*i),.44).rotated(Vector3.UP,TAU*i/7.)
			rounded(GLOW,p,Vector3(.036,.103,.036),true)
		_finish(fire)
	_finish(region)

func drapes():
	if train:
		_block(DARK,Vector3(1,3.25,-12),Vector3(5.9,.14,50))
		_block(CARPET,Vector3(0,.012,-12),Vector3(1.52,.022,49.8))
		for side in [-1,1]:
			for i in 200:
				_block("ae794b",Vector3(.63*side,.026,12.9-i*.25),Vector3(.068,.004,.068),Vector3(0,PI/4,0))
		for x in [-.71,.71]:
			_block(TRIM,Vector3(x,.026,-12),Vector3(.016,.004,49.8))
		window(Vector3(GLASS,1.61,-12),50,1.72,PI/2)
		for y in [.39,2.83]:
			_block(WOOD,Vector3(GLASS,y,-12),Vector3(.12,.79,50))
			for off in [-.34,.34]:
				_block(BRASS,Vector3(GLASS,y+off,-12),Vector3(.23,.05,50))
		for z in [-6.9,-3.6]:
			rounded(TRIM,Vector3(GLASS+.12,.83,z),Vector3(.044,3.16,.044),false,Vector3(PI/2,0,0))
		for i in 16:
			var z=10.76-3.3*i
			_block(WOOD,Vector3(GLASS,1.6,z),Vector3(.17,2.1,.19))
			for side in [-1,1]:
				_block(TRIM,Vector3(GLASS+.07,1.6,z+side*.1),Vector3(.055,1.79,.035))
			_block(BRASS,Vector3(-.39,3.1,z),Vector3(2.74,.083,.05))
			rounded(BRASS,Vector3(-.45,3.06,z-1.65),Vector3(.61,.11,.61))
			rounded(GLOW,Vector3(-.45,2.99,z-1.65),Vector3(.49,.16,.49),true)
		_block("030407",Vector3(-8,1.6,-12),Vector3(.1,10,90))
	else:
		for side in [-1,1]:
			var p=Vector3(side*1.41,2.,5.72)
			_block(BRASS,p,Vector3(.19,.62,.06))
			_block(BRASS,p+Vector3(0,-.17,.14),Vector3(.061,.053,.31))
			rounded(GLOW,p+Vector3(0,.044,.27),Vector3(.104,.44,.104),true)
			for y in [-.15,.22]: rounded(TRIM,p+Vector3(0,y,.27),Vector3(.157,.056,.157))
			for j in 3:
				_block(DECK,Vector3(side*(1.09+.12*j),1.62,5.739),Vector3(.066,3.2,.085))
		for i in 12:
			var x=i*.89-4.9
			_block(DECK,Vector3(x,1.11,-6.84),Vector3(.07,2.2,.13))
			for z in [5.74,-6.84]:
				for y in [.21,1.12,3.91,4.07]: _block(BRASS,Vector3(x,y,z),Vector3(.9,.04,.14))
		for i in [-1,0,1]:
			var x=i*3.48
			window(Vector3(x,2.6,-6.77),2.72,2.96,0)
			for j in [-1,0,1]:
				_block(BRASS,Vector3(x+j*1.36,2.6,-6.72),Vector3(.052,3.1,.09))
				_block(BRASS,Vector3(x,2.6+j*1.48,-6.72),Vector3(2.77,.049,.09))
			for side in [-1,1]:
				for j in 8:
					rounded("480f26",Vector3(x+side*(1.17+.07*j),2.31,-6.46+.085*cos(j*2.)),Vector3(.141,4.6,.151))
		for side in [-1,1]:
			for i in 10:
				var p=Vector3(5.34*side,1.98,i*1.25-6.15)
				_block(DECK,p,Vector3(.2,4.5,.073))
				_block(BRASS,p+Vector3(-side*.076,.14,0),Vector3(.095,3.87,.047))
				for y in [.15,1.,3.84,4.1]: _block(BRASS,Vector3(p.x,y,p.z),Vector3(.15,.06,1.25))
	_finish(region)

func lighting(world):
	var env=Environment.new()
	world.environment=env
	key_light=env
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("050512")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("9fb6e3")
	env.ambient_light_energy=.42
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.glow_enabled=true
	env.glow_intensity=.89
	env.glow_bloom=.075
	env.ssao_enabled=true
	env.ssao_radius=.62
	if train:
		for i in 15:
			var p=Vector3(-.45,2.79,9.11-3.3*i)
			_light(p,"ffbf85",2.21,4.78,i==4 or i==5)
			if i%2==0: _light(p+Vector3(3.03,-.57,0),"ffdaaa",2.3,4.6)
		_light(Vector3(-2.39,1.79,-5.7),"ffce9d",1.16,4.3)
	else:
		_light(CENTER+Vector3.UP*1.26,"ffad5c",8.,9.,true)
		lamps.append(region.get_child(-1))
		_light(CENTER+Vector3.UP*2.9,"ffe3b5",2.,8.)
		lamps.append(region.get_child(-1))
		for p in [Vector3(-3,2.6,7.8),Vector3(3,2.6,7.8),Vector3(7,2.6,4),Vector3(7,2.6,-3)]:
			_light(p,"ffa854",6.,7.)
			lamps.append(region.get_child(-1))
	effects()

func mirror(body):
	var copy=MeshInstance3D.new()
	region.add_child(copy)
	copy.skeleton=copy.get_path_to(body)
	copy.skin=body.outfit.skin
	copy.mesh=body.outfit.mesh
	copy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reflections.append([body,copy])

func animate(scene,dt):
	var seconds=scene.seconds
	var t=seconds-scene.moment_time
	panes.set_shader_parameter("time",seconds)
	if train:
		var tunnel=smoothstep(-3.,-1.,t)*(1.-smoothstep(8.,11.,t))
		var dawn=smoothstep(1840.,1920.,seconds)
		panes.set_shader_parameter("tunnel",tunnel)
		panes.set_shader_parameter("night",1.-dawn)
		key_light.ambient_light_energy=.42+.85*dawn-.17*tunnel
		if reflections.is_empty():
			mirror(scene.player.body)
			mirror(scene.actors[0].body)
		for pair in reflections:
			var body=pair[0]
			var copy=pair[1]
			copy.visible=tunnel>0. and body.is_visible_in_tree() and body.global_position.x<1.
			if copy.visible:
				if copy.mesh!=body.outfit.mesh: copy.mesh=body.outfit.mesh
				copy.transform=Transform3D(Basis.FLIP_X,Vector3(2*GLASS,0,0))*body.global_transform
				copy.set_instance_shader_parameter("expression",body.last_expression)
	else:
		var black=smoothstep(-1.6,-1.23,t)*(1.-smoothstep(-.23,.1,t))
		var focus=smoothstep(-3.,-2.,t)*(1.-smoothstep(1.3,3.,t))
		lamps[0].light_energy=(4.6+.21*sin(seconds*11.)+.13*cos(seconds*17.))*(1.-black)
		lamps[1].light_energy=(1.76-.43*focus)*(1.-black)
		key_light.ambient_light_energy=.42-.37*focus
		for i in range(2,lamps.size()): lamps[i].visible=focus<.9
		fire.visible=black<.7
		fire.position.y=.006*sin(14.*seconds)
	update_rigs(scene,dt)

func attend(scene,dt):
	var p=scene.player
	var t=scene.seconds-scene.moment_time
	var at=p.position.distance_to(places.stage)<.92 and not scene.hidden
	if not at: joined=false
	if joined and at and p.velocity.slide(Vector3.UP).length()<.02:
		p.body.rotation.y=rotate_toward(p.body.rotation.y,PI/2 if train else 0.,dt*3.)
	var sit=joined and not train
	if not train and scene.game.costume==0:
		var outfit=p.body.model_for(20 if sit else 0)
		if p.body.outfit.mesh!=outfit: p.body.outfit.mesh=outfit
	p.body.sitting=move_toward(p.body.sitting,float(sit),dt*1.65)
	p.body.table=p.body.sitting
	var mix_in=smoothstep(-3.,-.36,t)*(1.-smoothstep(1.12,3.,t)) if joined else 0.
	scene.camera_blend=move_toward(scene.camera_blend,mix_in,dt*1.9)
	var mix=scene.camera_blend
	if train:
		var margin=smoothstep(.25,1.,absf(sin(p.orbit)))
		p.viewpoint=Vector3(.32,-.54,-.82)*mix-Vector3(.75-.98*margin,0,0)
		p.pitch_adjust=12.*mix
		p.angle_adjust=.63*mix

	else:
		p.viewpoint=Vector3(-.32,3.77,-3.7)*mix-Vector3(.62,0,0)
		p.pitch_adjust=-68.*mix
	var fov=57.+(1.8 if train else 1.)*mix
	if not is_equal_approx(p.camera.fov,fov): p.camera.fov=fov
	if t>=1.1 and t<8 and joined and not reveal and not scene.run.victim:
		reveal=true
		scene.say("Gries flüstert ins Glas. »Fünf Aufträge. Fünf Buchstaben. Der Käufer hat schon bezahlt.«" if train else "Voss hat deine Stimme. »Im Nachtzug sitzt ein Mann mit deinem Namen im Koffer.«",10)

func assignment(n,scene,goal):
	var dest=goal if n.id==0 else n.seat
	var face=CENTER if not train else Vector3(-2,0,n.position.z)
	var sit=false
	var t=scene.seconds
	if train:
		if n.id==4 and t>640 and t<760:
			dest=Vector3(.1,0,-18.05)
		elif n.id>=11:
			sit=true
			if n.id-11<cabin_facing.size(): face=cabin_facing[n.id-11]
		elif n.id==1:
			dest=scene.homes[1] if scene.station.begins_with("route") or scene.station in ["cue","bow"] else goal+Vector3(-.44,0,1.14)
		elif n.id>1:
			dest=n.post(scene,t)
			face=Vector3(0,0,dest.z+2.6) if n.guard else dest+Vector3.RIGHT
	elif n.id==0:
		sit=scene.station in ["cue","bow"]
	elif n.id==1 or (n.id>=5 and n.id<11):
		dest=scene.homes[n.id]
		sit=true
		if n.id==1 and scene.station not in ["cue","bow"] and not scene.station.begins_with("route"):
			dest=goal+Vector3(.32,0,1.03)
			sit=false
		if n.id==7 and t>=718.48 and t<760:
			dest=CENTER+(dest-CENTER)*1.58
			sit=false
	elif n.id<11:
		dest=n.post(scene,t)
		face=places.portal if n.id==4 else places.yard
	else: sit=true
	n.seated=sit and n.position.distance_to(dest)<.38
	return [dest,face]
