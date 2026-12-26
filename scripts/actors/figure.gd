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
var outfit := MeshInstance3D.new()
static var models := {}

func setup(style: int):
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

func _head(style: int, skin: Color, hair: Color):
	var jaw := 0.073 if style%3==0 else 0.068
	_profile(10,skin,0,-0.012,[[1.538,0.018,0.025,-0.052],[1.545,0.045,0.053,-0.04],[1.566,jaw,0.076,-0.021],[1.598,0.083,0.093,-0.014],[1.631,0.091,0.101,-0.008],[1.659,0.092,0.098,-0.004],[1.69,0.093,0.108],[1.729,0.087,0.099],[1.766,0.058,0.068],[1.777,0,0]],1.0)
	_profile(10,hair,0,0.023,[[1.568,0.06,0.06],[1.6,0.081,0.081],[1.644,0.096,0.089],[1.68,0.1,0.11],[1.718,0.1,0.143],[1.761,0.079,0.098],[1.788,0.025,0.039],[1.79,0,0]])
	if style%3==0 and style>1:
		_oval(10,hair,0,1.642,0.09,0.099,0.13,0.064)
		_oval(10,hair,0,1.775,0.087,0.067,0.07,0.065)
	for s in [-1,1]:
		_oval(10,skin,s*0.089,1.624,0,0.014,0.03,0.017)
		if not close: continue
		_oval(10,hair,s*0.037,1.66,-0.110,0.025,0.004,0.006)
		_oval(10,skin.darkened(0.24),s*0.036,1.643,-0.111,0.021,0.008,0.006)
		_oval(10,LINEN,s*0.036,1.644,-0.115,0.014,0.0048,0.004)
		_oval(10,INK,s*0.036,1.644,-0.119,0.0045,0.005,0.002)
	_profile(10,skin,0,-0.119,[[1.598,0.005,0.003],[1.609,0.015,0.018],[1.617,0.013,0.022],[1.646,0.008,0.004],[1.66,0,0]],1.0)
	if close:
		_oval(10,Color("824645"),0,1.581,-0.116,0.022,0.004,0.004)
		for j in 35:
			var a := TAU*j/35
			_oval(10,hair.lightened((j%5)*0.018),0.081*cos(a),1.69+0.05*minf(0,-sin(a)),0.019+0.096*sin(a),0.015,0.060,0.016)

func _model(style: int) -> ArrayMesh:
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cloth := Color(COATS[style])
	var skin := Color(["b7805b","c58b65","845039","dab08c"][style%4])
	var pants := cloth.darkened(0.42) if style!=1 else Color("362536")
	var hair := Color(["211719","493028","291e1a","705b51"][style%4])
	_profile(0,pants,0,0,[[0.83,0.12,0.103],[0.94,0.186,0.138],[1.06,0.163,0.121]])
	_profile(9,cloth,0,0,[[0.766,0,0],[0.77,0.207,0.15],[0.783,0.213,0.154],[0.96,0.196,0.145],[1.075,0.168,0.13],[1.14,0.167,0.126],[1.254,0.197,0.142],[1.34,0.217,0.148],[1.4,0.236,0.143],[1.44,0.257,0.13],[1.466,0.245,0.121],[1.48,0.21,0.112],[1.502,0.134,0.098],[1.52,0.081,0.075],[1.53,0,0]],-1.0 if style==0 else 0.0)
	if style>1 and style%3==0:
		_profile(0,cloth,0,0,[[0.31,0.242,0.275],[0.38,0.23,0.25],[0.7,0.213,0.174],[0.91,0.21,0.164],[1.1,0.175,0.135]])
	_profile(9,skin,0,0,[[1.46,0.065,0.07],[1.59,0.061,0.066]],1.0)
	_profile(9,LINEN,0,0,[[1.47,0.104,0.096],[1.536,0.087,0.08],[1.537,0.063,0.06]])
	_head(style,skin,hair)
	for s in [-1,1]:
		var arm := 1 if s==-1 else 3
		var leg := arm+4
		var x: float = s*0.098
		_profile(leg,pants,x,0,[[0.417,0.06,0.071],[0.443,0.075,0.082],[0.49,0.076,0.082],[0.65,0.089,0.102],[0.79,0.095,0.117],[0.88,0.092,0.112],[0.901,0.08,0.091]])
		_profile(leg+1,pants,x,0,[[0.073,0.079,0.091],[0.086,0.083,0.098],[0.109,0.078,0.089],[0.129,0.08,0.09],[0.234,0.068,0.08],[0.327,0.078,0.086],[0.4,0.069,0.08],[0.46,0.075,0.081],[0.485,0.06,0.067]])
		var foot := 11 if s==-1 else 12
		_profile(foot,INK,x,0,[[0,0,0],[0.005,0.072,0.154,-0.063],[0.02,0.072,0.151,-0.062],[0.033,0.068,0.147,-0.062],[0.054,0.068,0.146,-0.062],[0.076,0.062,0.118,-0.04],[0.12,0.058,0.073],[0.143,0.046,0.069]],1.0)
		_profile(arm,cloth,s*0.23,0,[[1.077,0.054,0.06],[1.115,0.066,0.07],[1.21,0.068,0.076],[1.31,0.076,0.089],[1.404,0.071,0.105],[1.443,0.065,0.094],[1.464,0.048,0.077],[1.476,0.018,0.038],[1.478,0,0]])
		_profile(arm+1,cloth,s*0.235,0,[[0.85,0.054,0.058],[0.862,0.057,0.059],[1.01,0.068,0.076],[1.082,0.066,0.068],[1.12,0.061,0.067],[1.141,0.036,0.049]])
		_profile(arm+1,LINEN,s*0.235,0,[[0.833,0.049,0.056],[0.86,0.052,0.057]])
		_oval(arm+1,skin,s*0.235,0.793,0,0.033,0.064,0.049)
		if close:
			for i in 4:
				_oval(arm+1,skin,s*0.23,0.726+abs(i-1)*0.004,(i-1.5)*0.02,0.014,0.042,0.01)
			_oval(arm+1,skin,s*0.207,0.778,-0.042,0.015,0.037,0.017)
			for i in 3: _oval(arm+1,GOLD,s*0.286,0.87+i*0.022,0.018,0.008,0.008,0.008,2)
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
	elif style%3!=0:
		_profile(9,LINEN,0,-0.124,[[1.18,0.002,0.002],[1.4,0.067,0.027],[1.483,0.072,0.018,0.015],[1.5,0.036,0.01,0.031]])
		_profile(9,Color("602332"),0,-0.15,[[1.192,0,0,0.014],[1.238,0.031,0.012,0.008],[1.42,0.016,0.009],[1.45,0.027,0.016],[1.48,0.018,0.018,0.016]])
		for i in 3: _oval(9,GOLD,0,1.01+i*0.06,-0.137,0.009,0.009,0.007,2)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/actors/cloth.gdshader")
	surface.set_material(mat)
	var result := surface.commit()
	surface = null
	return result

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

func _pose(a: float, t: float):
	var wave := sin(a)*stride
	var breath := sin(t*2.35)
	var sway := cos(a)*stride
	set_bone_pose_position(0,Vector3(0.024*sway,-wave*wave*0.067-bend*0.21,0))
	set_bone_pose_rotation(9,Quaternion.from_euler(Vector3(-0.02-0.009*breath-0.11*bend,0.114*wave+0.019*sin(t),-0.035*sway)))
	set_bone_pose_rotation(10,Quaternion.from_euler(Vector3(0.013*breath+0.078*bend,-0.084*wave+0.09*sin(t*1.14),0.021*sway)))
	for i in [1,3]:
		var sign_x := 1 if i==1 else -1
		var swing: float = wave*sign_x
		var lift := maxf(0.0,sway*sign_x)
		set_bone_pose_rotation(i,Quaternion.from_euler(Vector3(-0.44*swing-0.083+0.02*breath,0,-sign_x*(0.1+0.02*breath))))
		set_bone_pose_rotation(i+1,Quaternion(Vector3.RIGHT,0.22+stride*0.19-0.118*swing))
		var thigh := swing*0.445+0.076*stride+bend*0.72+0.3*lift
		var knee := -0.78*lift-1.44*bend
		set_bone_pose_rotation(i+4,Quaternion(Vector3.RIGHT,thigh))
		set_bone_pose_rotation(i+5,Quaternion(Vector3.RIGHT,knee))
		set_bone_pose_rotation(11 if i==1 else 12, Quaternion(Vector3.RIGHT,-thigh-knee-0.26*lift))
