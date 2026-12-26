extends RefCounted

# Geometrie gleicher Oberfläche wird beim Laden zu einem Mesh zusammengefasst.
var batches := {}
var region: NavigationRegion3D
var box := BoxMesh.new()
const WINDOWS := [6.0,0.0,-6.0,-18.0,-30.0]
const Glass = preload("res://scripts/world/glass.gd")
var glass: ImageTexture
var doors: Array[Node3D] = []
const CARPET = "772c37"
const DARK = "172329"
const WOOD = "493131"
const BRASS = "ae7840"
const TRIM = "deb370"
const WALL = "246062"
const GLOW = "ffd292"
const IVORY = "dfc497"

func _block(color: String, p: Vector3, size: Vector3, rot := Vector3.ZERO):
	if not batches.has(color):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		batches[color] = st
	var basis := Basis.from_euler(rot) * Basis.from_scale(size)
	batches[color].append_from(box,0,Transform3D(basis,p))

func _finish(parent: Node3D):
	for color in batches:
		var mat: Material
		if color == GLOW:
			mat = StandardMaterial3D.new()
			mat.albedo_color = Color(color)
			mat.emission_enabled = true
			mat.emission = Color(color)
			mat.emission_energy_multiplier = 1.05
		else:
			mat = ShaderMaterial.new()
			mat.shader = preload("res://scripts/world/finish.gdshader")
			mat.set_shader_parameter("pigment", Color(color))
			mat.set_shader_parameter("brass",color in [BRASS,TRIM])
			mat.set_shader_parameter("fabric",color==CARPET)
			if color==CARPET or color==DARK:
				mat.set_shader_parameter("pane",glass)
				mat.set_shader_parameter("ray",Glass.RAY)
				mat.set_shader_parameter("centers",PackedFloat32Array(WINDOWS))
				mat.set_shader_parameter("opening",Glass.OPENING)
		var m := MeshInstance3D.new()
		batches[color].set_material(mat)
		m.mesh = batches[color].commit()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if color==GLOW else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		parent.add_child(m)
	batches.clear()

func _solid(p: Vector3, size: Vector3, parent: Node3D = region):
	var body := StaticBody3D.new()
	body.position = p
	body.collision_layer = 1 | 512 if parent==region else 64 | 512
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	parent.add_child(body)

func _light(pos: Vector3, tint: String, energy: float, reach: float, shadow := false):
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = Color(tint)
	light.light_specular = 0.085
	light.light_energy = energy
	light.omni_range = reach
	light.shadow_enabled = shadow
	light.shadow_bias = 0.035
	light.light_volumetric_fog_energy = 0.05
	light.light_size = 0.085
	region.add_child(light)

func _door(side: int, z: float):
	var x := 4.8*side
	var pivot := Node3D.new()
	pivot.position = Vector3(x,0,z+1.06)
	region.add_child(pivot)
	doors.append(pivot)
	_solid(Vector3(0,1.58,-1.06),Vector3(0.12,3.16,2.12),pivot)
	_block(WOOD,Vector3(0,1.58,-1.06),Vector3(0.12,3.16,2.12))
	for k in [-1,1]:
		_block(BRASS,Vector3(0,1.55,-1.06+k*0.92),Vector3(0.14,2.94,0.038))
		_block(DARK,Vector3(0,1.55,-1.06+k*0.44),Vector3(0.134,2.65,0.76))
		_block(TRIM,Vector3(0,1.55,-1.06+k*0.44),Vector3(0.142,2.48,0.034))
	_block(TRIM,Vector3(0,1.1,-1.81),Vector3(0.33,0.39,0.066))
	_finish(pivot)
	for k in [-1,1]:
		_block(BRASS,Vector3(x,1.65,z+1.15*k),Vector3(0.46,3.3,0.18))
		_block(WOOD,Vector3(x+1.6*side,1.6,z+k*1.16),Vector3(3.2,3.2,0.19))
		_solid(Vector3(x+1.6*side,1.6,z+k*1.16),Vector3(3.2,3.2,0.19))
	_block(TRIM,Vector3(x,3.21,z),Vector3(0.48,0.12,2.54))
	_block(DARK,Vector3(x,4.35,z),Vector3(0.24,2.3,2.32))
	_block(WOOD,Vector3(x+side*3.1,1.6,z),Vector3(0.18,3.2,2.32))
	_solid(Vector3(x+side*3.1,1.6,z),Vector3(0.18,3.2,2.32))
	_block(IVORY,Vector3(x+side*1.5,3.29,z),Vector3(3,0.2,2.32))
	# Der Türflügel selbst blendet das Seitenlicht beim Öffnen auf.
	var spill := SpotLight3D.new()
	region.add_child(spill)
	spill.position = Vector3(x+side*1.72,2.42,z-0.18)
	spill.look_at(Vector3(0,0.3,z+1.8))
	spill.spot_range = 9.0
	spill.spot_angle = 33.0
	spill.light_color = Color("ffbc6c")
	spill.light_energy = 12.0
	spill.light_volumetric_fog_energy = 4.5
	spill.light_size = 0.1
	spill.shadow_enabled = true
	_light(Vector3(x+side*2.35,2.1,z),"ffe3ad",1.3,2.6)

func _bay(s: int, z: float, has_door: bool):
	var x := s*4.92
	if not has_door:
		# Nur die sichtbare Wand bekommt eine Fensteröffnung. Die Kollision bleibt durchgehend.
		if s<0 and z in WINDOWS:
			for side in [-1,1]:
				_block(WALL,Vector3(x,2.7,z+side*2.18),Vector3(0.26,5.4,1.64))
			_block(WALL,Vector3(x,0.82,z),Vector3(0.26,1.64,2.72))
			_block(WALL,Vector3(x,4.88,z),Vector3(0.26,1.04,2.72))
		else:
			_block(WALL,Vector3(x,2.7,z),Vector3(0.26,5.4,6))
		_block(WOOD,Vector3(x-0.1*s,0.65,z),Vector3(0.22,1.3,6))
		for y in [0.16,1.18,1.3,4.62,4.76]:
			_block(BRASS,Vector3(4.66*s,y,z),Vector3(0.11,0.05,6))
		for off in [-2.46,-0.14,0.14,2.46]:
			_block(BRASS,Vector3(4.76*s,2.97,z+off),Vector3(0.06,2.89,0.041))
		for y in [1.525,4.415]:
			_block(BRASS,Vector3(4.76*s,y,z),Vector3(0.06,0.04,4.94))
	else:
		for k in [-1,1]:
			_block(WALL,Vector3(x,2.7,z+2.03*k),Vector3(0.26,5.4,1.91))
			_block(WOOD,Vector3(4.71*s,0.65,z+2.135*k),Vector3(0.2,1.3,1.73))
		for j in range(-4,5):
			_block(BRASS,Vector3(4.72*s,3.92,z+j*0.21),Vector3(0.07,1.16-0.15*abs(j),0.065))
	_block(DARK,Vector3(4.56*s,2.7,z-3),Vector3(0.57,5.4,0.68))
	for k in [-1,1]:
		_block(BRASS,Vector3(4.26*s,2.7,z-3+k*0.27),Vector3(0.075,5.4,0.046))
	for y in [0.2,4.77,5.03]:
		_block(BRASS,Vector3(4.54*s,y,z-3),Vector3(0.71,0.16,0.82))
	for i in [-1,0,1]:
		_block(GLOW,Vector3(4.17*s,2.6,z-3+i*0.12),Vector3(0.14,1.1-abs(i)*0.32,0.093))
	for h in [2.26,2.32,2.9,2.95]:
		_block(BRASS,Vector3(4.16*s,h,z-3),Vector3(0.21,0.035,0.45))
	for j in [-1,1]:
		_block(TRIM,Vector3(4.075*s,2.6,z-3+j*0.168),Vector3(0.025,0.69,0.026))
		_block(TRIM,Vector3(4.075*s,2.6,z-3+j*0.054),Vector3(0.025,1.08,0.018))
	for k in range(-4,5):
		_block(BRASS,Vector3(4.21*s,1.94,z-3+k*0.046),Vector3(0.08,0.61-abs(k)*0.096,0.02))
	for y in [0.12,0.23,1.24,3.83,4.0,4.38]:
		_block(TRIM,Vector3(4.55*s,y,z-3),Vector3(0.71,0.044,0.77))
	_light(Vector3(3.88*s,2.7,z-3),"ffb66d",0.48,3.8)

func _ceiling(z: float):
	_block(WOOD,Vector3(0,5.07,z-3),Vector3(9.6,0.66,0.54))
	_block(BRASS,Vector3(0,4.74,z-3),Vector3(9.6,0.08,0.39))
	_block(BRASS,Vector3(0,5.24,z),Vector3(3.2,0.24,1.05))
	_block(GLOW,Vector3(0,5.105,z),Vector3(2.94,0.1,0.85))
	for k in [-1,1]:
		_block(DARK,Vector3(3.03*k,5.24,z),Vector3(0.54,0.37,6))
		_block(TRIM,Vector3(3.03*k,5.04,z),Vector3(0.24,0.035,6))
		_block(WOOD,Vector3(3.68*k,4.32,z-3),Vector3(1.89,0.27,0.5),Vector3(0,0,-k*0.82))
		_block(BRASS,Vector3(3.68*k,4.19,z-3),Vector3(1.83,0.067,0.57),Vector3(0,0,-k*0.82))
	for i in range(-7,8):
		_block(BRASS,Vector3(0.19*i,5.04,z),Vector3(0.033,0.068,0.91))
		_block(TRIM,Vector3(0.104*i,4.495-abs(i)*0.032,z-3),Vector3(0.055,0.44-abs(i)*0.04,0.2))
	_light(Vector3(0,4.55,z),"ffd597",0.86,7.2,absf(z)<=6)

func build(parent: NavigationRegion3D, world: WorldEnvironment, left_z: float):
	region = parent
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("12212d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8bb3d5")
	env.ambient_light_energy = 0.116
	env.fog_enabled = true
	env.fog_density = 0.006
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.003
	env.volumetric_fog_length = 36.0
	env.volumetric_fog_albedo = Color("c4dbed")
	env.volumetric_fog_anisotropy = 0.43
	env.volumetric_fog_temporal_reprojection_amount = 0.67
	env.ssao_enabled = true
	env.ssao_radius = 0.76
	env.ssao_intensity = 2.4
	env.ssao_light_affect = 0.64
	env.ssil_enabled = true
	env.ssil_radius = 3.2
	env.ssil_intensity = 1.28
	env.ssr_enabled = true
	env.ssr_max_steps = 48
	env.fog_light_color = Color("2a505f")
	env.fog_light_energy = 0.39
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.85
	env.glow_hdr_luminance_cap = 6.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.03
	world.environment = env
	var sun := DirectionalLight3D.new()
	region.add_child(sun)
	sun.look_at(Glass.RAY)
	sun.light_color = Color("ffdfaa")
	sun.light_energy = 6.4
	sun.light_volumetric_fog_energy = 0.66
	sun.shadow_enabled = true
	sun.shadow_blur = 0.86
	sun.shadow_normal_bias = 0.65
	sun.directional_shadow_max_distance = 48.0
	sun.directional_shadow_blend_splits = true
	glass = Glass.pattern()
	for z in WINDOWS:
		Glass.mount(region,z,glass)
		_light(Vector3(-3.75,3.0,z+0.72),"ffca88",1.9,5.5)
		for s in [-1,1]:
			_block(BRASS,Vector3(-4.65,3+s*1.41,z),Vector3(0.14,0.08,2.92))
			_block(TRIM,Vector3(-4.64,3,z+s*1.41),Vector3(0.15,2.82,0.065))
	_finish(region)
	_door(1,0)
	_finish(region)
	_door(-1,left_z)
	_solid(Vector3(0,-0.1,-12),Vector3(16,0.2,54))
	_block(DARK,Vector3(0,-0.1,-12),Vector3(16,0.2,54))
	_block(CARPET,Vector3(0,0.004,-12),Vector3(4.34,0.008,54))
	_block(DARK,Vector3(0,5.52,-12),Vector3(10,0.25,54))
	for side in [-1,1]:
		for x in [1.92,2.04,2.84,4.18]:
			_block(BRASS,Vector3(x*side,0.011,-12),Vector3(0.041,0.006,54))
		var gap := left_z if side == -1 else 0.0
		for ends in [[-39,gap-1.06],[gap+1.06,15]]:
			_solid(Vector3(side*4.92,2.7,(ends[0]+ends[1])*0.5),Vector3(0.26,5.4,ends[1]-ends[0]))
		for i in range(-6,3):
			var z := float(i*6)
			if side==1: _ceiling(z)

			_bay(side,z,is_equal_approx(gap,z))
			_solid(Vector3(4.56*side,2.7,z-3),Vector3(0.57,5.4,0.68))

	for z in [-39,15]:
		_block(WALL,Vector3(0,2.7,z),Vector3(10,5.4,0.24))
		for j in range(-10,11):
			var a := j*0.115
			_block(GLOW if j%3==0 else BRASS,Vector3(sin(a)*2.1,1.3+cos(a)*2.1,z-signf(z)*0.18),Vector3(0.054,3.33,0.096),Vector3(0,0,-a))
		_solid(Vector3(0,2.7,z),Vector3(10,5.4,0.24))
	_light(Vector3(0,2.6,-37.4),"ffbd7e",3.9,8.0)
	_light(Vector3(-2.6,2.7,10.5),"ffcf92",1.25,4.7)
	_light(Vector3(1.7,2.3,12.7),"91c4df",1.35,5.6)
	_light(Vector3(-3.65,2.9,1.1),"ffb66d",0.48,7.0,true)
	_light(Vector3(2.95,3.34,-2.36),"ffcb8c",1.6,6.0,true)
	_light(Vector3(2.4,3.2,-8.4),"ffd494",3.9,8.0)
	_light(Vector3(0,3.1,-21.0),"5ea2ca",5.2,10.0)
	_light(Vector3(1.4,2.7,3.5),"ffcb8f",0.76,5.5)
	_light(Vector3(-2,3,-12),"6bccff",4.3,11)
	_finish(region)
