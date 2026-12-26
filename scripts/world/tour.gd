extends "res://scripts/world/theatre.gd"

var opera := false
var signs_3d := []
var shields := {}
var rigs := []
var drops := {}
var flap := Node3D.new()
var flash := Node3D.new()
var baton := Node3D.new()
var cue := false
var last_bar := -1
var lifted := false
var beat: Dictionary

func layout(root):
	region = root
	V = Database.V
	opera = Database.current=="opera"
	beat = Database.TOUR.get_meta("beat")
	cash_door.free()
	trap_panel.free()
	if opera: flap.free()
	else: baton.free()
	places = V.get_meta("places").duplicate()
	cone.radial_segments=14
	cone.rings=1
	sphere.radial_segments=12
	sphere.rings=6
	if opera:
		wall(Vector3(0,-.12,1.5),Vector3(38,.24,33),DECK)
		for s in [-1,1]:
			wall(Vector3(s*19,5,1.5),Vector3(.32,10,33),DARK)
			wall(Vector3(s*12,2,-5.7),Vector3(.3,4,17.4),WOOD)
			wall(Vector3(s*12,2,7.1),Vector3(.3,4,3.8),WOOD)
			wall(Vector3(s*12,3.64,4.1),Vector3(.3,.72,2.4),WOOD)
			wall(Vector3(s*10.35,1.234,-8),Vector3(3.2,.22,7.57),DECK,atan(2.7/7))
		wall(Vector3(0,1.35,-13.25),Vector3(24,2.7,3.5),WOOD)
		for z in [-15,18]: wall(Vector3(0,6,z),Vector3(38,12,.32),DARK)
		_block("101521",Vector3(0,11.9,1),Vector3(38,.3,34))
	else:
		wall(Vector3(0,-.13,0),Vector3(40,.26,38),"334135")
		for s in [-1,1]:
			_solid(Vector3(s*19.7,2,0),Vector3(.1,4,38))
			_solid(Vector3(0,2,s*18.7),Vector3(40,4,.1))
			_solid(Vector3(s*7,1,6),Vector3(2.6,2.25,4.6))
		for j in 40:
			var a=TAU*(j+.5)/40
			if cos(a)>.91 or cos(a)<-.98: continue
			var p=Vector3(sin(a)*7,1.88,-10+cos(a)*7)
			_solid(p,Vector3(1.13,3.76,.08))
			region.get_child(-1).rotation.y=a
	_finish(region)

func area(p:Vector3) -> int:
	if opera:
		if p.x>12 and p.z<9: return 4
		if p.x< -12 and p.z<9: return 2
		if p.z< -2 and absf(p.x)<8: return 3
		return 1 if p.z<1.6 else 0
	if p.distance_to(Vector3(0,0,-10))<7: return 1
	if p.x>12 and p.z<9: return 3
	return 2 if absf(p.x)>4 and absf(p.x)<9 and absf(p.z-6)<2 else 0

func floor_y(p:Vector3) -> float:
	if not opera or absf(p.x)>12: return 0
	if p.z<=-11.5: return 2.7
	if absf(p.x)>8.7: return clampf((-4.5-p.z)*2.7/7,0,2.7)
	return 0

func spot_for(i):
	if opera:
		if i>=49: return Vector3(-16+(i-49)%15*2.2,0,10.2+floorf((i-49)/15.)*1.1)
		var row = floorf(i/7.)
		var k=i%7-3
		return Vector3(k*(1.46+row*.12)+(.38 if i/7%2 else -.38),0,-2.84-row*1.24+.36*absf(k))
	var n = i/2
	if i>=29: return Vector3((1 if i%2 else -1)*(9.+(n-14)%8*1.25),0,-3.3-int((n-14)/8)*2.3)
	# Zwischen den Köpfen der vorderen Gruppe bleibt die zweite Reihe zu sehen.
	var back=n%2
	var z=-2.6-2.25*back+.22*sin(i*1.8)
	var x=(.415+.088*floorf(n/2.)+.044*back)*(8.-z)
	return Vector3(x if i%2 else -x,0,z)

func sign_at(p,title,size=38):
	var l = Label3D.new()
	l.text = title.to_upper()
	l.font_size=size
	l.modulate=Color("f2ce90")
	l.pixel_size=.0041
	l.outline_size=4
	l.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	l.position=p
	region.add_child(l)
	signs_3d.append(l)

func fittings():
	if opera:
		door("office",Vector3(12,0,4.1),PI/2)
		door("wings",Vector3(-12,0,4.1),-PI/2)
	furnish({"staff":"Personal","suit":"Gäste","desk":"Abrechnung","ledger":"Archiv","case":"Koffer","portal":"Ausgang","yard":"Personalweg","hatch":"Seitentor","office":"Büro","wings":"Unterbühne"})

func furnish(labels, tall=true):
	chest("trunk",places.trunk)
	table_items()
	for k in labels:
		if not places.has(k): continue
		var p = places[k]
		var exit_point=k in ["portal","yard","hatch"]
		var h = 2.4 if exit_point else (1.85 if k in ["suit","staff"] else .92)
		if k in moving:
			sign_at(p+Vector3.UP*3.4,labels[k])
			continue
		sign_at(p+Vector3.UP*(h+.19),labels[k])
		if exit_point:
			for s in [-1,1]:
				var pole=p+Vector3(s*(2.14 if k=="portal" else .95),1.12,0)
				rounded(BRASS,pole,Vector3(.08,2.23,.08))
				rounded(GLOW,pole+Vector3.UP*1.15,Vector3.ONE*.2,true)
			continue
		var coat=k in ["suit","staff"]
		_block(WOOD,p+Vector3.UP*.43,Vector3(1.52,.86,.63))
		for y in [.08,.78]: _block(BRASS,p+Vector3.UP*y,Vector3(1.57,.046,.68))
		_block(DECK,p+Vector3.UP*.89,Vector3(1.66,.08,.72))
		if coat:
			for s in [-1,1]: rounded(BRASS,p+Vector3(s*.72,1.39,0),Vector3(.04,1.25,.04))
			_block(TRIM,p+Vector3.UP*1.93,Vector3(1.46,.04,.04))
			_block(WOOD,p+Vector3.UP*1.41,Vector3(1.47,1.02,.58))
			for j in 2:
				var handle=p+Vector3(.358*(j*2-1),1.37,0)
				_block(DECK,handle,Vector3(.677,1.01,.636))
				for side in [-1,1]:
					for h0 in 6:
						_block(WOOD,handle+Vector3(0,.27+h0*.032,side*.327),Vector3(.49,.017,.021))
					rounded(TRIM,handle+Vector3(.244*(1-2*j),-.021,.352*side),Vector3(.051,.239,.052))
			_block(BRASS,p+Vector3.UP*1.977,Vector3(1.64,.071,.73))
		else:
			_block(IVORY,p+Vector3(.1,.955,0),Vector3(.38,.043,.34))
	for i in Database.opportunities.size():
		var note=places["note"+str(i)]
		rounded(BRASS,note+Vector3.UP*.65,Vector3(.064,1.25,.064))
		rounded(DARK,note+Vector3.UP*.04,Vector3(.57,.08,.57))
		_block(BRASS,note+Vector3.UP*1.12,Vector3(.83,.69,.07))
		_block(IVORY,note+Vector3.UP*1.12,Vector3(.74,.59,.08))
		for j in 7: _block(WOOD,note+Vector3(0,1.28-j*.055,0),Vector3(.43+.12*sin(j),.014,.09))
		sign_at(note+Vector3.UP*(1.71 if tall else 2.19),V.get_meta("opportunities")[i],32)
		var p=places["rig"+str(i)]
		_block(DECK,p+Vector3.UP*.42,Vector3(.94,.84,.68))
		_block(BRASS,p+Vector3.UP*.84,Vector3(.98,.06,.7))
		rounded(WOOD,p+Vector3.UP*1.09,Vector3(.08,.51,.08))
		sign_at(p+Vector3.UP*(1.94 if tall else 2.26),V.get_meta("opportunities")[i],38 if tall else 29)
		if tall: _light(note+Vector3(0,2.15,1),"ffc978",1.3,3.5)
	_finish(region)
	for i in Database.opportunities.size():
		var arm=Node3D.new()
		region.add_child(arm)
		arm.position=places["rig"+str(i)]+Vector3.UP*1.3
		arm.rotation.z=-.85
		_block(TRIM,Vector3.UP*.19,Vector3(.065,.4,.065))
		rounded("cd2433",Vector3.UP*.4,Vector3.ONE*.15,true)
		_finish(arm)
		rigs.append(arm)
		if tall and i%2==0:
			var obj=Node3D.new()
			region.add_child(obj)
			obj.position=V.get_meta("stations")["route"+str(i)]+Vector3.UP*4.4
			_block(BRASS,Vector3.ZERO,Vector3(2.2,.27,.87))
			for j in 6: rounded(DARK,Vector3(.33*j-.8,-.25,0),Vector3(.3,.5,.3))
			_finish(obj)
			drops[i]=obj
			for s in [-1,1]:
				_block(WOOD,obj.position+Vector3(s*1.38,-1.7,0),Vector3(.1,5.4,.1))
			_block(WOOD,obj.position+Vector3.UP*.65,Vector3(2.91,.13,.14))
			_finish(region)

func auditorium():
	if opera: orchestra()
	else: meadow()

func drapes():
	region.add_child(flash)
	rounded(GLOW,Vector3.ZERO,Vector3.ONE*.08,true)
	for i in 9:
		var a=TAU*i/9
		rounded(GLOW,Vector3(.26*cos(a),.21*sin(a),.14*cos(3*a)),Vector3.ONE*(.017+.003*i),true)
	_finish(flash)
	flash.visible=false

func orchestra():
	# Empore mit zwei seitlichen Aufgängen und durchbrochener Brüstung.
	for j in 91:
		var x = (j-45)*.187
		rounded(BRASS,Vector3(x,3.11,-11.46),Vector3(.039,.87,.039))
	for h in [2.78,3.54]:
		_block(TRIM,Vector3(0,h,-11.45),Vector3(17.2,.075,.09))
	rounded(BRASS,Vector3(0,.039,-.6),Vector3(1.87,.078,1.49))
	rounded("231b1f",Vector3(0,.088,-.6),Vector3(1.83,.042,1.44))
	for j in 49:
		var x=(j-24)*.34
		var h=1.6+.47*cos(x*1.65)
		rounded(BRASS,Vector3(x,1.42,-11.39),Vector3(.22,h,.22))
		rounded(TRIM,Vector3(x,1.41+h*.48,-11.39),Vector3(.241,.03,.241))
	for y in [.17,2.52,2.66]: _block(BRASS,Vector3(0,y,-11.3),Vector3(17.27,.064,.175))
	for j in 121:
		var x=(j-60)*.189
		rounded(VELVET if j%3 else VELVET_DARK,Vector3(x,7,-14.5+sin(j*.71)*.14),Vector3(.35,8.7,.45))
	for s in [-1,1]:
		for j in 10:
			var x=s*(11.22+j*.117)
			rounded(VELVET,Vector3(x,5,-3+cos(j*.72)*.24),Vector3(.38,10,.37))
		for j in 6:
			var p = Vector3(s*11.88,0,-12+4.9*j)
			rounded(DARK,p+Vector3.UP*5.5,Vector3(.7,11,.7))
			for y in [.06,.26,4.05,4.24,7.92,8.17]:
				rounded(BRASS,p+Vector3.UP*y,Vector3(.87,.098,.87))
		for j in 4:
			var base=Vector3(s*11.59,4.25,-9+j*5.1)
			for k in 19:
				var angle=(k+.5)*PI/19.
				_block(TRIM,base+Vector3(0,1.75+1.6*sin(angle),2.29*cos(angle)),Vector3(.115,.082,.402),Vector3(atan2(-1.6*cos(angle),-2.29*sin(angle)),0,0))
			for k in 14:
				var bar=base+Vector3(0,.45,k*.327-2.12)
				rounded(BRASS,bar,Vector3(.041,.9,.041))
			_block(TRIM,base+Vector3.UP*.92,Vector3(.16,.05,4.89))
		for y in [4.1,7.9]:
			_block(WOOD,Vector3(s*12,y,2),Vector3(.9,.38,30))
			_block(TRIM,Vector3(s*11.51,y+.1,2),Vector3(.05,.037,30))
		for row in 6:
			for chair in 8:
				var p=Vector3(s*(2.05+chair*.81),0,5.9+row*1.04)
				_block(VELVET_DARK,p+Vector3.UP*.44,Vector3(.68,.16,.66))
				_block(WOOD,p+Vector3(0,.79,.34),Vector3(.71,.71,.12),Vector3(.06,0,0))
				_block(VELVET_DARK,p+Vector3(0,.82,.39),Vector3(.635,.63,.1))
				_block(TRIM,p+Vector3(0,1.05,.445),Vector3(.132,.066,.016))
				rounded(VELVET_DARK,p+Vector3(0,1.135,.35),Vector3(.7,.202,.16),true)
				rounded(BRASS,p+Vector3.UP*.21,Vector3(.11,.42,.11))
	for j in 57:
		var a=PI*(j+.5)/57.
		for r in [10.9,11.3]:
			_block(BRASS,Vector3(r*cos(a),3.+r*.66*sin(a),-2.75),Vector3(.68,.13,.19),Vector3(0,0,atan2(.66*cos(a),-sin(a))))
	for i in 49:
		var p=spot_for(i)
		rounded(DARK,p+Vector3.UP*.43,Vector3(.58,.13,.58))
		_block(WOOD,p+Vector3(0,.77,-.27),Vector3(.5,.71,.07))
		for s in [-1,1]: rounded(BRASS,p+Vector3(s*.21,.22,0),Vector3(.04,.44,.04))
		var lectern=p+Vector3(.19,0,.61)
		rounded(DARK,lectern+Vector3.UP*.57,Vector3(.037,1.1,.037))
		_block("241c1c",lectern+Vector3.UP*.98,Vector3(.58,.35,.028),Vector3(.32,0,0))
		_block(IVORY,lectern+Vector3(0,1,-.027),Vector3(.53,.32,.022),Vector3(.32,0,0))
		_block(BRASS,lectern+Vector3.UP*1.21,Vector3(.37,.061,.083))
		_block(GLOW,lectern+Vector3(0,1.18,.018),Vector3(.32,.038,.071))
		if i%3==0: _light(lectern+Vector3(0,1.28,-.17),"ffbc68",.68,1.55)
		# Lackierte Streichinstrumente, Steg und Griffbrett.
		var inst=p+Vector3(-.2,.82,.16)
		rounded("9c4625",inst,Vector3(.3,.41,.13),true)
		rounded("8c381b",inst+Vector3(0,.2,0),Vector3(.245,.275,.14),true)
		_block(DARK,inst+Vector3(0,.31,.05),Vector3(.046,.59,.037))
		_block(TRIM,inst+Vector3(0,.12,.08),Vector3(.019,.42,.008))
	_finish(region)
	region.add_child(baton)
	rounded(IVORY,Vector3.UP*.18,Vector3(.014,.42,.014))
	_finish(baton)

func canvas_vertex(a,h,r):
	return Vector3(sin(a)*r,h,-10+cos(a)*r)

func meadow():
	# Die Dachbahnen laufen vom geschwungenen Saum bis zur Mastspitze.
	for j in 80:
		var a=TAU*(j+.5)/80.
		var col="8a1b29" if (j/4)%2 else "cdb993"
		var p = canvas_vertex(a,1.9,7)
		if cos(a)<.91 and cos(a)>-.98:
			rounded(col,p,Vector3(.68,3.8,.28),false,Vector3(0,a,0))
		rounded(col,canvas_vertex(a,3.84,7),Vector3(.76,.92,.46),true,Vector3(0,a,0))
		for k in 6:
			var r = .61+k*1.17
			var h = 3.92+5.88*pow(1.-r/7.12,1.66)
			var pitch = atan(1.37*pow(1.-r/7.12,.66))
			_block(col,canvas_vertex(a,h,r),Vector3((r+.61)*.079,.115,1.24/cos(pitch)),Vector3(pitch,a,0))
		for y in [3.65,4.05]:
			_block(BRASS,canvas_vertex(a,y,7.19),Vector3(.59,.045,.05),Vector3(0,a,0))
		if j%2==0: rounded(GLOW,canvas_vertex(a,3.85,7.26),Vector3.ONE*.138,true)
	rounded(WOOD,Vector3(0,5.55,-10),Vector3(.21,11.1,.21))
	_block(VELVET,Vector3(.84,10.6,-10),Vector3(1.7,.76,.038))
	for s in [-1,1]:
		var cart=Vector3(s*7,0,6)
		_block("234347",cart+Vector3.UP*.94,Vector3(2.62,.45,4.52))
		_block(WOOD,cart+Vector3.UP*2.83,Vector3(2.79,.16,4.69))
		for j in 15:
			for side in [-1,1]:
				rounded(BRASS,cart+Vector3(side*1.28,1.93,j*.304-2.12),Vector3(.064,1.83,.064))
		for side in [-1,1]:
			for z in [-1.34,1.34]:
				var wheel=cart+Vector3(side*1.37,.52,z)
				rounded(WOOD,wheel,Vector3(1.07,.15,1.07),false,Vector3(0,0,PI/2))
				rounded(TRIM,wheel,Vector3(.36,.21,.36),false,Vector3(0,0,PI/2))
			_block("963523",cart+Vector3(0,1.64,side*2.22),Vector3(2.61,1.04,.12))
			_block(BRASS,cart+Vector3(0,2.1,side*2.22),Vector3(2.66,.08,.17))
		for j in 9:
			var pole=Vector3(s*17.65,0,16-j*4.12)
			rounded(WOOD,pole+Vector3.UP*2.26,Vector3(.117,4.52,.117))
			for k in 6:
				var pos=pole+Vector3(0,4.42-sin(k*PI/6)*.46,-k*.68)
				rounded(GLOW,pos,Vector3.ONE*.127,true)
				_block(DARK,pos,Vector3(.026,.026,.76),Vector3(.35*cos(k*PI/6),0,0))
		for j in 53:
			rounded("101d2c",Vector3((j-26)*2.,.06,-29-2*cos(j)),Vector3(7,4+3*sin(j*.91),7),true)
	for s in [-1,1]:
		for j in 4:
			var a=s*(.64+.44*j)
			var start=canvas_vertex(a,4.04,7.24)
			var end=canvas_vertex(a,0,10.5)
			var rope=Vector3(0,1,0).cross((end-start).normalized()).normalized()
			var align=Basis(rope,Vector3.UP.angle_to((end-start).normalized()))
			_block("bba688",(start+end)*.5,Vector3(.034,start.distance_to(end),.034),align.get_euler())
			rounded(WOOD,end,Vector3(.13,.74,.13))
			rounded(BRASS,start,Vector3(.21,.17,.21))
		for j in 3:
			var row=Vector3(s*(4.4+j*.67),0,1.8-j*.8)
			for k in 27:
				var blade=row+Vector3(.45*sin(k*2.7),.12,.66*cos(k*.73))
				_block("647651",blade,Vector3(.017,.24,.013),Vector3(0,0,sin(k)*.41))
	for i in 4600:
		var p = Vector3(randf_range(-19,19),.021,randf_range(-18,18))
		if absf(p.x)>2: _block("48553b",p,Vector3(.012,randf_range(.032,.119),.021),Vector3(.23,.18,sin(i)*.63))
	_finish(region)
	region.add_child(flap)
	flap.position=Vector3(0,3.85,-3)
	for j in 19:
		rounded("d2c19a" if (j/5)%2==0 else "9b2530",Vector3((j-9)*.309,-1.89,.042*sin(j*1.6)),Vector3(.48,3.81,.095))
	for h in [-.19,-3.62,-3.76]:
		_block(BRASS,Vector3(0,h,0),Vector3(5.96,.05,.19))
	for j in 17:
		rounded("65331f",Vector3((j-8)*.34,-3.69,.097),Vector3(.045,.044,.02),true)
	_solid(Vector3(0,-1.89,0),Vector3(5.94,3.79,.12),flap)
	_finish(flap)
	for k in ["screen0","screen1"]:
		var roll=Node3D.new()
		region.add_child(roll)
		roll.position=places[k]
		rounded(BRASS,Vector3.UP*.136,Vector3(.27,2.71,.27),false,Vector3(0,0,PI/2))
		_finish(roll)
		var shield=Node3D.new()
		roll.add_child(shield)
		_block(VELVET,Vector3.UP,Vector3(2.6,2.,.097))
		for side in [-1,1]: _block(BRASS,Vector3(side*1.29,1,0),Vector3(.074,2.08,.14))
		_solid(Vector3.UP,Vector3(2.6,2.,.097),shield)
		_finish(shield)
		shield.visible=false
		shield.get_child(0).collision_layer=0
		shields[k]=shield

func lighting(world):
	var env=Environment.new()
	world.environment=env
	key_light=env
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("090e1b" if opera else "203150")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("bbc6db" if opera else "91aedc")
	env.ambient_light_energy=.29 if opera else .54
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.glow_enabled=true
	env.glow_intensity=.74
	env.glow_bloom=.075
	env.ssao_enabled=true
	env.ssao_radius=.68
	env.volumetric_fog_enabled=true
	env.volumetric_fog_density=.009 if opera else .012
	env.volumetric_fog_albedo=Color("90a5ba")
	env.volumetric_fog_length=41
	if opera:
		for side in [-1,1]:
			_light(Vector3(9*side,5,-4),"768ad4",4.1,9)
			var beam = spot(Vector3(8.9*side,10,-10),Vector3(-3.4*side,1,-1.7),"aacfff",9.7,10,false)
			beam.light_volumetric_fog_energy=5.1
		for x in [-6,0,6]: _light(Vector3(x,2,-9.6),"a6cfff",1.56,4.7)
		rim=spot(Vector3(0,9,-10),Vector3(0,4.1,-13.6),"eaf1ff",12,24,false)
		ramp=spot(Vector3(1.7,9,1),Vector3(0,1,0),"c4daff",12,14)
		for s in [-1,1]:
			spot(Vector3(7*s,10,-7),Vector3(2*s,1,-3),"90c3fa",7,24,false)
			_light(Vector3(15*s,3,4),"efd5ad",6,9)
			_light(Vector3(8*s,4,9),"8f96c4",3,11)
	else:
		rim=spot(Vector3(2.2,4,4.7),Vector3(0,1.3,0),"ffdaa0",0,16,false)
		ramp=spot(Vector3(0,8,-2.62),Vector3(0,.1,4),"b5d6ff",19,48)
		_light(Vector3(0,3,-7),"ffbf65",9,9)
		for j in 11:
			var a=(j-5)*.24
			var p=canvas_vertex(a,3.47,6.93)
			rounded(GLOW,p,Vector3.ONE*.12,true)
		_finish(region)
		spot(Vector3(0,8.5,-4),Vector3(0,8.85,-10),"ffb66c",3.9,42,false)
		for s in [-1,1]:
			spot(Vector3(s*12,7,9),Vector3(s*6,1,-1),"8ebdff",7,39,false)
			_light(Vector3(s*6,3,-1),"ffb66c",3.1,6.8)
			_light(Vector3(s*14,3,6),"e59f5f",4.1,6.8)
	for s in [-1,1]: _light(Vector3(4*s,3.7,15),"ffb76a",6,8)
	effects()

func audible(t):
	return opera and fposmod(t,beat.period)<beat.duration

func animate(scene,dt):
	var t=scene.seconds-V.get_meta("applause")
	var a=smoothstep(-.85,.18,t)*(1-smoothstep(1.05,1.94,t))
	var target=scene.actors[0]
	if opera:
		var n=scene.actors[5]
		var music=audible(scene.seconds)
		target.body.conducting=a if scene.station=="bow" else 0.
		n.body.conducting=maxf(a,move_toward(n.body.conducting,.60 if music else 0.,dt*2.7))
		baton.global_position=n.body.global_transform*(n.body.get_bone_global_pose(2)*Vector3(0,-.335,0))
		baton.rotation.z=.55*n.body.conducting
		var bar=floori(scene.seconds/beat.pulse)
		if music and bar!=last_bar:
			last_bar=bar
			Audio.click(bar%4==0)
		if not target.down: rim.look_at(target.position+Vector3.UP*1.3)
		if ramp.light_energy!=10+6*a: ramp.light_energy=10+6*a
		flash.visible=cue and t>=0 and t<=1.2
		if flash.visible:
			flash.position=places.stage+Vector3(.41,1.56+t*.35,-1.24-t*2.)
			flash.rotation.z=t*4.7
			flash.scale=Vector3.ONE*maxf(.001,(.55+t)*smoothstep(0,.1,t)*(1.-smoothstep(.87,1.2,t)))
	else:
		if not lifted:
			flap.rotation.x=-a*1.42+.019*sin(t*2.9)
			flap.get_child(0).collision_layer=0 if a>.55 else 64
		if not is_equal_approx(ramp.light_energy,8.2+4*a):
			ramp.light_energy=8.2+4*a
			rim.light_energy=a*4.45
			key_light.ambient_light_energy=.55+.47*a
		if a>0: rim.look_at(target.position+Vector3.UP*1.52)

	update_rigs(scene,dt)

func update_rigs(scene,dt):
	var target=scene.actors[0]
	for i in rigs.size():
		if scene.run.progress[i]>=2:
			rigs[i].rotation.z=move_toward(rigs[i].rotation.z,.85,dt*3)
		if drops.has(i) and scene.run.progress[i]==3 and scene.run.method=="Unfall" and drops[i].position.distance_to(target.position)<5:
			drops[i].position.y=move_toward(drops[i].position.y,.43,dt*8)
	update_effects(scene)
