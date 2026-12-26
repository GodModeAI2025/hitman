extends Skeleton3D

# Ein Netz je Farbvariante, die Gelenke werden pro Figur animiert.
const BONES = ["Root","UpperArmL","ForearmL","UpperArmR","ForearmR",
	"ThighL","CalfL","ThighR","CalfR","Chest","Head","FootL","FootR"]
const PARENTS = [-1,9,1,9,3,0,5,0,7,0,9,6,8]
const JOINTS = [Vector3.ZERO,Vector3(-0.219,1.44,0),Vector3(-0.235,1.12,0),
	Vector3(0.219,1.44,0),Vector3(0.235,1.12,0),Vector3(-0.098,0.89,0),
	Vector3(-0.098,0.46,0),Vector3(0.098,0.89,0),Vector3(0.098,0.46,0),
	Vector3(0,1.0,0),Vector3(0,1.53,0),Vector3(-0.098,0.08,0),Vector3(0.098,0.08,0)]
const COATS = ["281a32","ca9052","354a4c","91414e","283955","502f28","24352d",
	"614433","493770","613543","20484a","446673","512239","392831","334437","3b2837","cec0a3","da963d","743373","9d9a95","281a32"]
const GOLD = Color("d3974c")
const LINEN = Color("ebd8b8")
const INK = Color("15101e")
var phase := 0.0
var stride := 0.0
var surface: SurfaceTool
var vertex_count := 0
var detail := 14
var age := 0.0
var previous_phase := 0.0
var bend := 0.0
var close := false
var table := 0.
var glance := 0.
var sway := 0.
var sitting := 0.0
var clap := 0.0
var bow := 0.0
var flourish := 0.0
var conducting := 0.0
var playing := 0.0
var legs_at_rest := false
var cycle := 1.38
var run := 0.
var incline := 0.
var turn := 0.
var pulse := 0.
var grip_age := 1.
var grip_at := Vector3.ZERO
var grip_hand := 1.
var grip := 0.
var palm := Vector3.ZERO
var collapse_time := 0.
var last_expression := Vector2(-1,-1)
var reach := 0.0
var style_id := 0
var outfit := MeshInstance3D.new()
static var models := {}

func setup(style: int):
	style_id = style
	close = style<2 or style>=16
	if close: detail = 40
	for name_id in BONES: add_bone(name_id)
	for i in BONES.size():
		var parent: int = PARENTS[i]
		set_bone_parent(i,parent)
		var offset: Vector3 = JOINTS[i] if parent<0 else JOINTS[i]-JOINTS[parent]
		set_bone_rest(i,Transform3D(Basis.IDENTITY,offset))
	reset_bone_poses()
	outfit.mesh = model_for(style)
	add_child(outfit)
	outfit.skeleton = ".."
	if not close:
		scale = Vector3(1.0+(style%3-1)*0.085,0.91+(style%4)*0.055,1)
	age = style*0.383
	set_process(close)

func model_for(style:int):
	if not models.has(style): models[style] = _model(style)
	return models[style]

func individual(id:int,venue:String):
	var variety = Vector4(1.+0.036*sin(id*2.3),1.+.037*cos(id*1.7),.94+.14*sin(id*7.1),0)
	if style_id in [1,2,4,5,7,8,10,13,14]: variety.w = .32+.31*cos(id*1.7)
	if venue=="salon": scale.y=1.
	if id==0:
		if venue=="opera": variety = Vector4(.91,.97,.96,.08)
		if venue=="circus": variety = Vector4(1.12,1.05,1.29,.49)
	if id>0 and venue=="opera" and (id>=11 or id==5):
		outfit.set_instance_shader_parameter("uniform_color",Vector3(.012,.017,.024))
	outfit.set_instance_shader_parameter("character",variety)

# Ringe mit Höhe, Breite, Tiefe und optionalem Versatz bilden eine geglättete Oberfläche.
func _profile(bone: int, color: Color, x: float, z: float, rings: Array, kind := 0.0, sides := 0):
	var n := detail if sides==0 else sides
	surface.set_color(color.srgb_to_linear())
	surface.set_bones(PackedInt32Array([bone,0,0,0]))
	surface.set_weights(PackedFloat32Array([1,0,0,0]))
	var base := vertex_count
	vertex_count += (n+1)*rings.size()
	for i in rings.size():
		var lo: Array = rings[maxi(i-1,0)]
		var hi: Array = rings[mini(i+1,rings.size()-1)]
		var v: Array = rings[i]
		var dy := maxf(hi[0]-lo[0],0.00001)
		for j in n+1:
			var u := float(j)/n
			var a := u*TAU
			var c := cos(a)
			var s := sin(a)
			var slope: float = ((lo[1]-hi[1])*c*c+(lo[2]-hi[2])*s*s)/dy
			var radial := Vector3(c,slope,s*maxf(v[1],0.001)/maxf(v[2],0.001))
			surface.set_normal(radial.normalized())
			surface.set_uv(Vector2(u,kind))
			surface.set_uv2(Vector2(0,v[0]))
			surface.add_vertex(Vector3(x+c*v[1]+(v[4] if v.size()>4 else 0.0),v[0],z+s*v[2]+(v[3] if v.size()>3 else 0.0)))
			if i>0 and j>0:
				var k := base+(i-1)*(n+1)+j-1
				for idx in [k,k+1,k+n+1,k+1,k+n+2,k+n+1]: surface.add_index(idx)

func _oval(bone: int, shade: Color, x: float, y: float, z: float, w: float, h: float, d: float, kind:=1.0):
	var rings := []
	for i in 9:
		var a := i*PI/8
		rings.append([y-h*cos(a),w*sin(a),d*sin(a)])
	_profile(bone,shade,x,z,rings,kind,12)

# Drahtfassung in der lokalen Ebene der Augen, am Kopfknochen befestigt.
func _rim(side:int):
	const N = 40
	var base=vertex_count
	surface.set_bones(PackedInt32Array([10,0,0,0]))
	surface.set_weights(PackedFloat32Array([1,0,0,0]))
	surface.set_uv(Vector2(0,2))
	surface.set_uv2(Vector2.ZERO)
	surface.set_color(Color("91663b").srgb_to_linear())
	for i in N+1:
		var a=TAU*i/N
		var point=Vector3(.033*side+.024*cos(a),1.668+.019*sin(a),-.133+.004*side*cos(a))
		for j in 7:
			var b=TAU*j/6
			var norm=Vector3(cos(a)*cos(b),sin(a)*cos(b),sin(b))
			surface.set_normal(norm)
			surface.add_vertex(point+.00132*norm)
			vertex_count+=1
			if i>0 and j>0:
				var k=base+(i-1)*7+j-1
				for idx in [k,k+1,k+7,k+1,k+8,k+7]: surface.add_index(idx)

func _model(style: int) -> ArrayMesh:
	vertex_count = 0
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cloth := Color(COATS[style])
	var role = [0,1,5,3,0,2,4,0,1,3,5,2,4,1,5,3,5,2,3,1,0][style]
	var model = load("res://assets/ensemble/role%d.res"%role).duplicate()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/actors/cloth.gdshader")
	var cut = 3 if role in [3,4] else 0
	mat.set_shader_parameter("tint",cloth)
	mat.set_shader_parameter("brushed",role==5)
	if style>=5:
		mat.set_shader_parameter("hair_tone",[Vector3(0.35,0.19,0.12),Vector3.ONE,Vector3(1.32,0.68,0.42),Vector3(0.19,0.14,0.11)][style%4])
	mat.set_shader_parameter("brow_map",load("res://assets/ensemble/map6_%d.res"%cut))
	mat.set_shader_parameter("suit_map",load("res://assets/ensemble/map5_%d.res"%cut))
	mat.set_shader_parameter("face_map",load("res://assets/ensemble/map1_%d.res"%role))
	mat.set_shader_parameter("hair_map",load("res://assets/ensemble/map3_%d.res"%role))
	mat.set_shader_parameter("iris_map",preload("res://assets/ensemble/map2_0.res"))
	mat.set_shader_parameter("artist",style in [0,20])
	model.surface_set_material(0,mat)
	if style not in [0,1,2,4,16,17,20]:
		surface = null
		return model
	if style==16:
		for s in [-1,1]:
			_rim(s)
			_oval(10,Color("432c1b"),s*.068,1.671,-.067,.0016,.0017,.061,2)
			_oval(10,GOLD,s*.062,1.671,-.128,.007,.0017,.002,2)
			_profile(9,Color("332735"),.027*s,-.112,[[1.438,.002,.001,0,s*.02],[1.443,.015,.006,0,s*.014],[1.457,.028,.012],[1.464,.028,.009],[1.478,.016,.006,0,s*.014],[1.483,.002,.001,0,s*.02]])
		_oval(10,GOLD,0,1.675,-.135,.011,.0014,.0012,2)
		_oval(9,INK,0,1.46,-.114,.013,.014,.013)
	if style==17:
		_profile(9,Color("771628"),0,0,[[1.453,.079,.115,0,.022],[1.468,.095,.123],[1.474,.096,.122],[1.478,.094,.116],[1.488,.098,.119],[1.506,.093,.106],[1.531,.079,.086]])
		_profile(9,GOLD,0,0,[[1.49,.098,.119],[1.492,.098,.119]],2)
		_profile(9,Color("9b3341"),0,0,[[1.504,.095,.108],[1.514,.088,.103]])
		for j in 3:
			_oval(9,GOLD,-.067,1.29+j*.046,-.149+j*.006,.008,.008,.004,2)
	if style==2:
		_oval(9,LINEN,0,1.31,-0.146,0.028,0.014,0.008)
	if style==4:
		for s in [-1,1]:
			_oval(9,GOLD,s*0.189,1.47,0,0.055,0.011,0.083,2)
			_profile(1 if s==-1 else 3,GOLD,s*0.224,0,[[1.297,0.074,0.082],[1.317,0.074,0.082]],2)

	if style==4:
		_profile(10,INK,0,0,[[1.698,0.105,0.113],[1.72,0.118,0.155,-0.028],[1.748,0.114,0.142],[1.79,0.132,0.159],[1.81,0,0]])
		_oval(10,GOLD,0,1.767,-0.151,0.017,0.019,0.012,2)
	if style==1:
		for i in 9:
			var a = TAU*i/9
			_oval(9,Color("a21d23").lightened(0.09*sin(i)),-0.096+0.013*cos(a),1.394+0.013*sin(a),-0.144+0.003*sin(a),0.012,0.012,0.01)
		_oval(9,Color("620e1c"),-0.096,1.394,-0.156,0.011,0.01,0.006)
	if style==0:
		_profile(10,INK,0,0,[[1.705,0,0],[1.71,0.139,0.156],[1.719,0.174,0.189],[1.726,0.182,0.195],[1.731,0.182,0.195],[1.736,0.174,0.189],[1.734,0.121,0.13],[1.758,0.121,0.135],[1.815,0.117,0.131],[1.894,0.128,0.14],[1.907,0.128,0.14],[1.915,0.124,0.138],[1.919,0.103,0.119],[1.919,0,0]])
		_profile(10,Color("88213d"),0,0,[[1.74,0.124,0.138],[1.747,0.125,0.139],[1.784,0.122,0.136],[1.796,0.124,0.138]])
		for y in [1.745,1.79]:
			_profile(10,GOLD,0,0,[[y,0.126,0.14],[y+0.002,0.126,0.14]],2)
	if style in [0,20]:
		_profile(9,Color("502038"),0,0,[[1.429,0.234,0.144],[1.454,0.244,0.133],[1.489,0.198,0.118],[1.506,0.151,0.107],[1.53,0.111,0.101],[1.564,0.107,0.095],[1.565,0.071,0.074]])
		_profile(9,GOLD,0,0,[[1.56,0.109,0.098],[1.564,0.109,0.098]],2)
		_profile(9,Color("722d48"),0,0,[[1.031,0.19,0.141],[1.085,0.174,0.134]])
		for s in [-1,1]:
			_oval(9,GOLD,s*0.09,1.058,0.12,0.015,0.015,0.009,2)
			_profile(9,cloth,s*0.094,0.11,[[0.404,0.008,0.008,0.088,s*0.064],[0.614,0.079,0.022,0.077,s*0.031],[0.777,0.115,0.042,0.026,s*0.01],[0.966,0.097,0.044,0.003],[1.03,0.084,0.029,-0.009]])
	surface.set_material(mat)
	surface.commit(model)
	surface = null
	return model

# Eine Periode umfasst zwei Schritte. Die Standzeit bestimmt die Strecke, die
# der Fuß unter der Hüfte zurücklegt. So bleibt die Sohle im Raum stehen.
func step(distance: float, delta: float, crouch := 0.0, slope := 0.0, steering := 0.0):
	age += delta
	grip_age = minf(1.,grip_age+delta)
	previous_phase = phase
	var speed := minf(4., distance/maxf(delta,.001))
	var moving := smoothstep(.025,.68,speed)
	stride = move_toward(stride,moving,delta*(7.5 if moving>stride else 5.2))
	bend = crouch
	incline = lerpf(incline,clampf(slope,-.5,.5),1.-exp(-delta*15.))
	turn = lerpf(turn,clampf(steering,-1.,1.),1.-exp(-delta*12.))
	if speed>.025:
		var length_m := clampf(.74+.40*speed-.12*bend, .82, 2.3)
		cycle = move_toward(cycle,length_m,delta*6.)
		phase += TAU*distance/cycle
	elif stride>0.:
		phase += delta*5.2*stride
	run = move_toward(run,smoothstep(1.83,3.15,speed),delta*5.5)
	if not close: _pose(phase,age)

func touch(point: Vector3):
	grip_age=0.
	grip_at=point
	grip_hand=1. if to_local(point).x>=0. else -1.

# Erst geben die Knie nach, dann kippt die Schulter. Kein Sprung aus der Laufpose.
func collapse(dt: float):
	if collapse_time>=.78: return
	collapse_time=minf(.78,collapse_time+dt)
	var fall := smoothstep(.16,.71,collapse_time)
	var settle := smoothstep(.65,.78,collapse_time)
	rotation.z=1.61*fall-.0392*settle
	position=Vector3(.82*fall,.26*fall-.04*settle,0)
	bow=smoothstep(.02,.38,collapse_time)*.79
	flourish=0.
	conducting=0.
	clap=0.
	grip_age=1.
	sitting=move_toward(sitting,0.,dt*3.)
	step(0.,dt,smoothstep(0.,.39,collapse_time)*.98)
	if close: _pose(phase,age)

func _process(_delta):
	var f := Engine.get_physics_interpolation_fraction()
	_pose(lerpf(previous_phase,phase,f),age+f/Engine.physics_ticks_per_second)

func expression(t: float) -> Vector2:
	# Jeder Gast hat eine eigene Startphase. Der Lidschluss ist schneller als das Öffnen.
	var beat_time := fposmod(t,3.8+0.12*(style_id%5))
	var blink := smoothstep(0.0,0.07,beat_time)-smoothstep(0.09,0.22,beat_time)
	var smile := 0.045*sin(t*1.52)+clap*(0.39+0.12*sin(t*3.1))
	return Vector2(blink,smile)

# Die Hüfte sitzt 43 cm über dem Knie, der Knöchel 38 cm darunter.
# Das Knie beugt sich in Laufrichtung, der Fuß rollt von der Ferse zur Spitze.
func _leg(i: int, p: float, side: float, hip: Vector3):
	var stance := lerpf(.52,.32,run)
	var front := lerpf(.475,.40,run)
	var swing := maxf(0.,(p-stance)/(1.-stance))
	var arc := sin(PI*swing)
	var z := (minf(p,stance)-front*stance)*cycle
	if swing>0.:
		# Gleiche Geschwindigkeit beim Abheben und Aufsetzen.
		z += cycle*((1.-stance)*swing-smoothstep(0.,1.,swing))
	z *= stride
	var roll := .17*(1.-smoothstep(0.,.11,p))-(.56+.18*run)*smoothstep(stance-.125,stance+.065,p)
	roll += (.73+.18*run)*smoothstep(.19,.85,swing)
	roll = roll*stride*(1.-.73*bend)
	var lift := arc*arc*(.10+.226*run-.045*bend)*(1.+.56*cos(PI*swing))*stride
	var ankle := .017+lift+(.083 if roll>0. else .177)*absf(sin(roll))-.092*(1.-cos(roll))
	var x := -hip.x-side*.029*stride
	var down := .81+hip.y-ankle+z*incline
	var forward := hip.z-z
	var height := sqrt(down*down+x*x)
	var d := clampf(sqrt(height*height+forward*forward),.06,.80998)
	var knee := -acos(clampf((d*d-.43*.43-.38*.38)/(2.*.43*.38),-1.,1.))
	var thigh := atan2(forward,height)+atan2(-.38*sin(knee),.43+.38*cos(knee))
	# Beim Hinsetzen die Füße unter den Stuhl ziehen.
	thigh = lerpf(thigh,1.48,sitting)
	knee = lerpf(knee,-1.46,sitting)
	var bank := Quaternion(Vector3.BACK,atan2(x,down)*(1.-sitting))
	set_bone_pose_rotation(i+4,bank*Quaternion(Vector3.RIGHT,thigh))
	set_bone_pose_rotation(i+5,Quaternion(Vector3.RIGHT,knee))
	var level := Quaternion(Vector3.RIGHT,(roll+atan(incline))*(1.-sitting))
	set_bone_pose_rotation(11 if i==1 else 12,Quaternion(Vector3.RIGHT,-thigh-knee)*bank.inverse()*level)

func _arm(i: int, side: float, swing: float, t: float, ease: float):
	var rhythm := sin(t*1.17+side*.81)
	var shoulder := -.135+.042*ease*rhythm-.38*run+.25*bend
	var elbow := .30+.063*ease*sin(t*.93+side)+1.14*run+.54*bend
	shoulder += swing*(.335+.32*run-.13*bend)
	elbow += .15*swing+.09*stride
	var spread := .102+.018*rhythm+.07*run
	var yaw := 0.
	var inward := .06
	if sitting>0.:
		shoulder = lerpf(shoulder,.24,sitting)
		elbow = lerpf(elbow,.99,sitting)
		inward += .24*sitting
	if playing>0.:
		# Die linke Hand hält den Hals, die rechte führt den Bogen.
		var stroke := sin(.5*pulse+style_id*.019)
		shoulder += playing*(.51 if side<0. else .27+.09*stroke)
		elbow += playing*(.18 if side<0. else -.17+.13*stroke)
		inward += playing*(.22 if side<0. else .36+.43*stroke)
	if conducting>0.:
		var beat := pulse + (.55 if side>0. else 0.)
		shoulder = lerpf(shoulder,1.73+.16*sin(beat),conducting)
		elbow = lerpf(elbow,.69+.26*sin(beat-.76),conducting)
		spread += conducting*(.57+.087*cos(beat*.5))
	if flourish>0.:
		var lead := 1. if side>0. else .66
		shoulder = lerpf(shoulder,1.23*lead+.14*sin(t*4.3+side),flourish)
		elbow = lerpf(elbow,.65*lead+.22*sin(t*4.3+side-.9),flourish)
		spread += flourish*(.43+.23*cos(t*3.1+side))
		yaw = -side*flourish*.19
	if reach>0.:
		shoulder = lerpf(shoulder,1.06,reach)
		elbow = lerpf(elbow,.58,reach)
		inward += .16*reach
	var upper := Quaternion.from_euler(Vector3(shoulder,yaw,side*spread))
	var fore := Quaternion.from_euler(Vector3(elbow,side*inward,-side*inward*.42))
	if clap>0.:
		var beat := .5+.5*cos(t*(15.7+style_id*.26))
		var space := .044+.197*beat*beat
		upper = upper.slerp(Quaternion.from_euler(Vector3(.66,0,side*(-.19+.38*beat))),clap)
		var wrist := Vector3(side*space,1.40-.044*beat,-.44)
		var to_palm: Vector3 = wrist-JOINTS[i]-upper*(JOINTS[i+1]-JOINTS[i])
		fore = fore.slerp(Quaternion(Vector3.DOWN,(upper.inverse()*to_palm).normalized()),clap)
	var grasp := grip if side==grip_hand else 0.
	if grasp>0. or table>0.:
		var hand := Vector3(side*(.18+.061*sin(style_id*2.+side)),1.356,-.54+.044*cos(style_id*1.77+side))
		var goal: Vector3 = hand.lerp(palm,grasp)-JOINTS[i] if table>0. else palm-JOINTS[i]
		var contact := maxf(grasp,table)
		goal.z=minf(goal.z,-.12)
		var dir := goal.normalized()
		var span := clampf(goal.length(),.14,.66)
		var pole := Vector3(side*.35,-1.,.1).slide(dir).normalized()
		var along := (.32*.32+span*span-.35*.35)/(2.*span)
		var joint := dir*along+pole*sqrt(maxf(0.,.32*.32-along*along))
		var arm := Quaternion((JOINTS[i+1]-JOINTS[i]).normalized(),joint.normalized())
		upper=upper.slerp(arm,contact)
		fore=fore.slerp(Quaternion(Vector3.DOWN,arm.inverse()*(dir*span-joint).normalized()),contact)
	set_bone_pose_rotation(i,upper)
	set_bone_pose_rotation(i+1,fore)

func _pose(a: float, t: float):
	var face := Vector2(1,0) if collapse_time>0. else expression(t)
	if face.distance_squared_to(last_expression)>.000025:
		outfit.set_instance_shader_parameter("expression",face)
		last_expression=face
	var wave := cos(a-.18)*stride
	var weight := sin(a-.12)*stride
	var breath := sin(t*2.19)
	var ease := (1.-stride)*(1.-sitting)*(1.-clap)
	var shift := ease*(sin(t*.72+style_id)+.31*sin(t*1.27))
	var settle := .5+.5*cos(2.*a)
	var drop := lerpf(.018+.066*settle,.065+.049*cos(2.*a-1.93),run)
	var hip := Vector3(.012*shift-(.033-.019*run)*weight,.008-stride*drop*(1.-.78*bend)-.212*bend-.40*sitting,.065*bend-.017*run)
	set_bone_pose_position(0,hip)
	grip=smoothstep(0.,.245,grip_age)*(1.-smoothstep(.31,.67,grip_age))
	var lean := -.037-.012*breath-.04*stride-.19*run-.35*bend-.16*reach-.49*bow-.31*grip-.13*table-.84*sitting*(1.-sitting)
	var twist := wave*(.11+.084*run)+.018*sin(t)+.18*turn-.17*flourish+grip*grip_hand*.16
	var roll := .031*weight-.026*shift+.095*turn+sway
	var chest := Quaternion.from_euler(Vector3(lean,twist,roll))
	set_bone_pose_rotation(9,chest)
	if grip>0.:
		palm=JOINTS[9]+chest.inverse()*(to_local(grip_at)-hip-JOINTS[9])
	var gaze := .063*sin(t*.91)+.029*sin(t*1.57)+.24*turn+glance
	set_bone_pose_rotation(10,Quaternion.from_euler(Vector3(-.69*lean-.044-.29*bow+.61*table+.011*sin(t*1.69),-.71*twist+gaze,-roll*.63)))
	if close:
		outfit.set_instance_shader_parameter("motion",Vector2(wave,clampf(.42+.51*run+.35*reach+.36*grip-.37*flourish,0.,1.)))
	var still := sitting==1. and stride==0.
	for i in [1,3]:
		var side := -1. if i==1 else 1.
		_arm(i,side,side*wave,t,ease)
		if not still or not legs_at_rest:
			_leg(i,fposmod(a/TAU+(.5 if i==3 else 0.),1.),side,hip)
	legs_at_rest=still
