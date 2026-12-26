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
	"614433","493770","613543","20484a","446673","512239","392831","334437","3b2837"]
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
var sitting := 0.0
var clap := 0.0
var bow := 0.0
var flourish := 0.0
var reach := 0.0
var style_id := 0
var outfit := MeshInstance3D.new()
static var models := {}

func setup(style: int):
	style_id = style
	close = style<2
	if close: detail = 40
	for name_id in BONES: add_bone(name_id)
	for i in BONES.size():
		var parent: int = PARENTS[i]
		set_bone_parent(i,parent)
		var offset: Vector3 = JOINTS[i] if parent<0 else JOINTS[i]-JOINTS[parent]
		set_bone_rest(i,Transform3D(Basis.IDENTITY,offset))
	reset_bone_poses()
	if not models.has(style): models[style] = _model(style)
	outfit.mesh = models[style]
	add_child(outfit)
	outfit.skeleton = ".."
	if not close:
		scale = Vector3(1.0+(style%3-1)*0.085,0.91+(style%4)*0.055,1)
	age = style*0.383
	set_process(close)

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

func _model(style: int) -> ArrayMesh:
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cloth := Color(COATS[style])
	var role = [0,1,5,3,0,2,4,0,1,3,5,2,4,1,5,3][style]
	var model = load("res://assets/ensemble/role%d.res"%role).duplicate()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/actors/cloth.gdshader")
	var cut = 3 if role in [3,4] else 0
	mat.set_shader_parameter("tint",cloth)
	if style>=5:
		mat.set_shader_parameter("hair_tone",[Vector3(0.35,0.19,0.12),Vector3.ONE,Vector3(1.32,0.68,0.42),Vector3(0.19,0.14,0.11)][style%4])
	mat.set_shader_parameter("brow_map",load("res://assets/ensemble/map6_%d.res"%cut))
	mat.set_shader_parameter("suit_map",load("res://assets/ensemble/map5_%d.res"%cut))
	mat.set_shader_parameter("face_map",load("res://assets/ensemble/map1_%d.res"%role))
	mat.set_shader_parameter("hair_map",load("res://assets/ensemble/map3_%d.res"%role))
	mat.set_shader_parameter("iris_map",preload("res://assets/ensemble/map2_0.res"))
	mat.set_shader_parameter("artist",style==0)
	model.surface_set_material(0,mat)
	if style not in [0,1,2,4]:
		surface = null
		return model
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

func step(distance: float, delta: float, crouch := 0.0):
	age += delta
	previous_phase = phase
	phase += distance*4.22
	stride = move_toward(stride,minf(distance/maxf(delta,0.001)*0.77,1.0),delta*7)
	bend = crouch
	if not close: _pose(phase,age)

func _process(_delta):
	var f := Engine.get_physics_interpolation_fraction()
	_pose(lerpf(previous_phase,phase,f),age+f/Engine.physics_ticks_per_second)

func expression(t: float) -> Vector2:
	# Jeder Gast hat eine eigene Startphase. Der Lidschluss ist schneller als das Öffnen.
	var beat_time := fposmod(t,3.8+0.12*(style_id%5))
	var blink := smoothstep(0.0,0.07,beat_time)-smoothstep(0.09,0.22,beat_time)
	var smile := 0.045*sin(t*1.52)+clap*(0.39+0.12*sin(t*3.1))
	return Vector2(blink,smile)

func _pose(a: float, t: float):
	outfit.set_instance_shader_parameter("expression",expression(t))
	var wave := sin(a)*stride
	var breath := sin(t*2.35)
	var sway := cos(a)*stride
	set_bone_pose_position(0,Vector3(0.024*sway,-wave*wave*0.067-bend*0.21-0.395*sitting,0))
	set_bone_pose_rotation(9,Quaternion.from_euler(Vector3(-bow*0.47-0.02-0.009*breath-0.11*bend,0.114*wave+0.019*sin(t),-0.035*sway)))
	set_bone_pose_rotation(10,Quaternion.from_euler(Vector3(0.013*breath+0.078*bend,-0.084*wave+0.09*sin(t*1.14),0.021*sway)))
	for i in [1,3]:
		var sign_x := 1 if i==1 else -1
		var swing: float = wave*sign_x
		var lift := maxf(0.0,sway*sign_x)
		var beat = 0.5+0.5*sin(t*(16.0+style_id*0.24))
		var arm = -0.44*swing-0.083+0.02*breath+0.35*sitting+0.28*clap+flourish*(1.26+0.13*sin(t*5+sign_x))+reach*1.25
		var spread = 0.1+0.02*breath+flourish*(0.49+0.37*sin(t*3))
		set_bone_pose_rotation(i,Quaternion.from_euler(Vector3(arm,0,-sign_x*spread)))
		set_bone_pose_rotation(i+1,Quaternion.from_euler(Vector3(0.22+stride*0.19-0.118*swing+0.7*sitting+0.57*clap,-sign_x*clap*(0.7+beat*0.39),sign_x*(sitting*0.17+clap*0.39))))
		var thigh := swing*0.445+0.076*stride+bend*0.72+0.3*lift+1.48*sitting
		var knee := -0.78*lift-1.44*bend-1.46*sitting
		set_bone_pose_rotation(i+4,Quaternion(Vector3.RIGHT,thigh))
		set_bone_pose_rotation(i+5,Quaternion(Vector3.RIGHT,knee))
		set_bone_pose_rotation(11 if i==1 else 12, Quaternion(Vector3.RIGHT,-thigh-knee-0.26*lift))
