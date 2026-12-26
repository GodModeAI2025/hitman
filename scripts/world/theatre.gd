extends "res://scripts/world/corridor.gd"

var V: Resource = preload("res://data/venues/variete.tres")
var places: Dictionary = V.get_meta("places")
var cash_door := Node3D.new()

func wall(at: Vector3, size: Vector3, tint:=WOOD, pitch:=0.0, roll:=0.0):
	_block(tint,at,size,Vector3(pitch,0,roll))
	_solid(at,size)
	region.get_child(-1).rotation = Vector3(pitch,0,roll)

func layout(root):
	region = root
	places = V.get_meta("places").duplicate()
	cone.radial_segments = 20
	cone.rings = 1
	sphere.radial_segments = 16
	sphere.rings = 7
	wall(Vector3(0,-0.12,-11),Vector3(25,0.24,18),CARPET)
	wall(Vector3(0,0.21,-1),Vector3(25,0.24,2.14),WOOD,-atan(0.325))
	_solid(Vector3(0,0.53,6),Vector3(20,0.24,12))
	for s in [-1,1]: _block(DECK,Vector3(s*5.625,0.53,6),Vector3(8.75,0.24,12))
	_block(DECK,Vector3(0,0.53,1.51),Vector3(2.5,0.24,3.02))
	_block(DECK,Vector3(0,0.53,8.49),Vector3(2.5,0.24,7.02))
	_block(DARK,Vector3(0,-1.4,4),Vector3(2.6,0.15,2.1))
	wall(Vector3(16.5,-0.12,-3),Vector3(8,0.24,6))
	wall(Vector3(-20.5,-2.12,-4),Vector3(8,0.24,8),DARK)
	wall(Vector3(-14.5,-1.13,-4),Vector3(4.5,0.24,8),DARK,0,atan(0.5))
	wall(Vector3(0,5,-20),Vector3(25,10,0.25))
	wall(Vector3(0,5,12),Vector3(20,10,0.25))
	for s in [-1,1]:
		wall(Vector3(s*10,5,6),Vector3(0.2,10,12))
		wall(Vector3(s*11.25,4,0),Vector3(2.5,8,0.2))
		wall(Vector3(s*12.5,5,-12.1),Vector3(0.25,10,15.8))
		wall(Vector3(s*12.5,5,-0.95),Vector3(0.25,10,1.9))
		wall(Vector3(s*12.5,6.6,-3.05),Vector3(0.25,6.8,2.3))
		for z in [-6 if s==1 else -8,0]:
			wall(Vector3(16.5 if s==1 else -18.5,2,z),Vector3(8 if s==1 else 12,9,0.2))
		wall(Vector3(20.5 if s==1 else -24.5,2,-3 if s==1 else -4),Vector3(0.22,9,6 if s==1 else 8))
	for span in [[-7.5,5],[0,6],[7.5,5]]:
		wall(Vector3(span[0],3.7,8),Vector3(span[1],6.1,0.16))
	for x in [-4,4]:
		wall(Vector3(x,5.3,8),Vector3(2,3,0.16))
	_finish(region)
	region.add_child(cash_door)
	cash_door.position = places.cashdoor+Vector3(-1,0,0)
	_solid(Vector3(1,1.55,0),Vector3(2,3.1,0.11),cash_door)
	_block(WOOD,Vector3(1,1.55,0),Vector3(2,3.1,0.11))
	_block(TRIM,Vector3(1.81,1.24,0),Vector3(0.07,0.09,0.32))
	_finish(cash_door)
	cash_door.rotation.y = -PI/2

func area(p: Vector3) -> int:
	if p.x>12.5: return 2
	if p.x< -12.5: return 3
	if p.z>=0 or (absf(p.x)>9.7 and absf(p.z+8)<1.9): return 1
	return 0

func floor_y(p: Vector3) -> float:
	if p.x< -12.5: return maxf(-2,(p.x+12.5)*0.5)
	return clampf((p.z+2)*0.325,0,0.65)

func seat(row: int, n: int) -> Vector3:
	var x := (1+n%9*0.9)*(1 if n>=9 else -1)
	return Vector3(x,0,-3.6-row*1.25)


const DECK = "86533e"
const VELVET = "86162b"
const VELVET_DARK = "480e20"
const PLASTER = "5e3931"
const LIGHT = "ffb35a"
var material_cache := {}
var moving := {}
var curtains := []
var cards := []
var light_rig := []
var ramp: SpotLight3D
var backdrop := Node3D.new()
var dummy
var handlamp := OmniLight3D.new()
var glassware := []
var opened := {}
var lid := {}
var trap_panel := Node3D.new()
var crate: Node3D
var key_light
var cone := CylinderMesh.new()
var sphere := SphereMesh.new()
var focus_light
var spotlights := []
var rim: SpotLight3D
var last_glow := -1.0
var was_flying := true

func paint(col):
	if material_cache.has(col): return material_cache[col]
	var m = ShaderMaterial.new()
	m.shader = preload("res://scripts/world/patina.gdshader")
	m.set_shader_parameter("pigment",Color(col))
	var kind = 0
	if col in [BRASS,TRIM]: kind=1
	if col in [VELVET,VELVET_DARK,CARPET]: kind=2
	if col==DECK: kind=3
	if col in [GLOW,LIGHT]: kind=4
	if col==WOOD: kind=5
	if col=="334135": kind=6
	if col in ["8a1b29","cdb993","d2c19a","9b2530"]: kind=7
	m.set_shader_parameter("kind",kind)
	material_cache[col] = m
	return m

func _finish(parent: Node3D):
	for color in batches:
		var inst := MeshInstance3D.new()
		batches[color].set_material(paint(color))
		inst.mesh = batches[color].commit()
		if color in [LIGHT,GLOW]: inst.cast_shadow = 0
		parent.add_child(inst)
	batches.clear()

func rounded(col,p,size,ball=false,rot=Vector3.ZERO):
	if not batches.has(col):
		batches[col] = SurfaceTool.new()
		batches[col].begin(Mesh.PRIMITIVE_TRIANGLES)
	batches[col].append_from(sphere if ball else cone,0,Transform3D(Basis.from_euler(rot)*Basis.from_scale(size*Vector3(1,1 if ball else 0.5,1)),p))

func door(id,p,yaw,width=2.1):
	var pivot = Node3D.new()
	region.add_child(pivot)
	pivot.position = p
	pivot.rotation.y = yaw
	var leaf = Node3D.new()
	pivot.add_child(leaf)
	leaf.position.x = -width/2
	moving[id] = leaf
	opened[id] = false
	places[id] = p
	_solid(Vector3(width/2,1.52,0),Vector3(width,3.04,0.11),leaf)
	_block(WOOD,Vector3(width/2,1.52,0),Vector3(width,3.04,0.12))
	for j in [0.2,0.8]:
		_block(BRASS,Vector3(width*j,1.52,0),Vector3(0.035,2.77,0.15))
	for y in [0.17,0.92,2.88]:
		_block(BRASS,Vector3(width/2,y,0),Vector3(width*0.64,0.038,0.15))
	for s in [-1,1]:
		rounded(TRIM,Vector3(width-0.18,1.08,s*0.13),Vector3(0.11,0.11,0.11),true)
	_finish(leaf)
	for s in [-1,1]:
		_block(BRASS,Vector3(s*(width/2+0.04),1.53,0),Vector3(0.12,3.14,0.26))
	_block(TRIM,Vector3(0,3.12,0),Vector3(width+0.24,0.17,0.26))
	_finish(pivot)

func chest(k,p):
	var base = Node3D.new()
	region.add_child(base)
	base.position = p
	if k=="crate": crate = base
	else: places[k] = p
	for s in [-1,1]:
		_block(WOOD,Vector3(s*0.86,0.45,0),Vector3(0.08,0.86,0.96))
		_block(WOOD,Vector3(0,0.45,s*0.45),Vector3(1.74,0.86,0.07))
		for y in [0.08,0.8]:
			_block(BRASS,Vector3(0,y,s*0.49),Vector3(1.81,0.06,0.03))
		for x in [-0.66,0.66]:
			_block(TRIM,Vector3(x,0.45,s*0.49),Vector3(0.08,0.86,0.04))
	_solid(Vector3(0,0.44,0),Vector3(1.8,0.87,0.94),base)
	_finish(base)
	var top = Node3D.new()
	base.add_child(top)
	top.position = Vector3(0,0.89,0.49)
	lid[k] = top
	opened[k] = false
	_block(DECK,Vector3(0,0,-0.49),Vector3(1.82,0.1,1))
	_block(TRIM,Vector3(0,-0.09,-1.01),Vector3(0.12,0.25,0.032))
	_finish(top)

func fittings():
	moving.cashdoor = cash_door
	opened.cashdoor = true
	door("office",Vector3(12.5,0,-3.05),PI/2,2.28)
	door("cellar",Vector3(-12.5,0,-3.05),-PI/2,2.28)
	door("wings",Vector3(-4,0.65,8),0,2)
	chest("crate",places.crate)
	chest("coal",Vector3(-21,-2,-1.4))
	chest("trunk",Vector3(6,0.65,10.8))
	region.add_child(trap_panel)
	trap_panel.position = places.trap + Vector3(0,0.02,0.98)
	_block(DARK,Vector3(0,-0.032,-0.98),Vector3(2.5,0.065,1.96))
	for s in [-1,1]:
		_block(BRASS,Vector3(s*1.14,0.014,-0.98),Vector3(0.065,0.052,1.9))
	_finish(trap_panel)
	for k in ["suit","staff","closet","ledger","case","portal","hatch","yard","mirror","window"]:
		var p = places[k]
		var side = k in ["yard","hatch","ledger","closet"]
		var h = 1.0 if k=="case" else (1.45 if k=="hatch" else 2.85)
		var b = Vector3(0.6,h,1.88) if side else Vector3(1.88,h,0.64)
		_block("33414a" if k in ["mirror","window","ledger"] else WOOD,p+Vector3.UP*h/2,b)
		for y in [0.15,h*0.34,h-0.15]:
			_block(BRASS,p+Vector3.UP*y,Vector3(b.x+0.04,0.035,b.z+0.04))
		for s in [-1,1]:
			_block(TRIM,p+Vector3.UP*h/2+(Vector3.BACK if side else Vector3.RIGHT)*s*0.75,Vector3(0.65,h,0.035) if side else Vector3(0.035,h,0.69))
		if k in ["suit","staff"]:
			for s in [-1,1]:
				var pin = p+Vector3(s*0.367,0,0)
				_block(DECK,pin+Vector3.UP*1.41,Vector3(.687,2.52,.667))
				for y in [0.26,1.76,2.66]:
					_block(TRIM,pin+Vector3.UP*y,Vector3(.666,.015,.69))
				rounded(BRASS,p+Vector3(s*.068,1.17,0),Vector3(.055,.34,.8))
				for j in 6:
					_block(WOOD,pin+Vector3(0,2.44+j*.033,0),Vector3(.45,.019,.7))
			_light(p+Vector3(0,2.88,-1.23 if k=="staff" else 1.23),"ffca88",1.24,3.8)
			_block(WOOD,p+Vector3.UP*2.85,Vector3(2,.13,.8))
	_light(places.complaint+Vector3(0.35,2.05,-1.17),"ffca91",1.75,3.1)
	for k in ["desk","listen","complaint"]:
		var p = places[k]
		_block(DECK,p+Vector3.UP*0.85,Vector3(2.1,0.14,0.87))
		for s in [-1,1]:
			_block(WOOD,p+Vector3(s*0.84,0.44,0),Vector3(0.19,0.86,0.8))
		_block(IVORY,p+Vector3(0,0.927,0.15),Vector3(0.36,0.018,0.24))
	_finish(region)
	table_items()
	signs()

func table_items():
	for i in 2:
		var obj = Node3D.new()
		region.add_child(obj)
		obj.position = places.desk+Vector3(-0.4+i*0.85,1.01,0)
		rounded(IVORY if i else BRASS,Vector3.ZERO,Vector3(0.12,0.08 if i else 0.18,0.12))
		_finish(obj)
		glassware.append(obj)

func signs():
	for k in ["office","wings","cellar","cashdoor","suit","staff","case","closet","hatch","portal","yard","ledger","window"]:
		var label = Label3D.new()
		label.text = {"office":"VERWALTUNG","wings":"FUNDUS","cellar":"KELLER","cashdoor":"KASSE","suit":"GARDEROBE","staff":"PERSONAL","case":"KOFFER","closet":"SCHRANK","hatch":"KOHLEN","portal":"AUSGANG","yard":"HOF","ledger":"ARCHIV","window":"HOF"}[k]
		label.font_size = 35 if k in ["suit","staff"] else 60
		label.modulate = Color("ffe2aa")
		label.pixel_size = 0.0038
		label.outline_size = 5
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		var p = places[k]
		label.position = p + Vector3.UP*(3.28 if k in moving else (1.34 if k=="case" else 2.18))
		if k not in moving:
			if k in ["suit","staff"]: label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			if k in ["suit","case","portal","window"]: label.position.z += 0.46
			elif k in ["yard","ledger","closet"]: label.position.x -= 0.48
			elif k=="hatch": label.position.x += 0.48
			else: label.position.z -= 0.45
		label.visibility_range_end = 8.0
		region.add_child(label)

func exchange():
	var a = glassware[0].position
	glassware[0].position = glassware[1].position
	glassware[1].position = a

func collect(p,distance):
	for obj in glassware:
		if p.distance_to(obj.position)<distance: obj.hide()

func place_effect(id,p,yaw):
	if id=="stimme": return
	var obj = dummy if id=="doppel" else backdrop
	obj.position = p
	obj.rotation.y = yaw

func mechanisms(dt,scene):
	for k in moving:
		var open = opened[k]
		for i in 11:
			var n = scene.actors[i]
			if n.down or (k=="cashdoor" and scene.cash_closed and n.id!=0): continue
			if n.position.distance_to(places[k])<1.6 and n.last_target.distance_to(n.position)>0.42:
				open = true
				break
		var yaw=-PI/2 if open else 0.
		if not is_equal_approx(moving[k].rotation.y,yaw):
			moving[k].rotation.y = move_toward(moving[k].rotation.y,yaw,dt*3)
	for k in lid:
		var angle=1.85 if opened[k] else 0.
		if not is_equal_approx(lid[k].rotation.x,angle):
			lid[k].rotation.x=move_toward(lid[k].rotation.x,angle,dt*3)
	if crate and scene.run.progress[3]>=2:
		crate.position = crate.position.move_toward(places.trap-Vector3.UP*1.25,dt*3.5)
		places.crate = crate.position
		trap_panel.rotation.x = move_toward(trap_panel.rotation.x,-1.45,dt*1.7)

func arch(p,r):
	for i in 32:
		var a = PI*(i+0.5)/32
		var axis = Vector3(cos(a),sin(a),0)
		_block(BRASS,p+axis*r,Vector3(0.13,r*0.102,0.28),Vector3(0,0,a))
		_block(TRIM,p+axis*(r-0.18),Vector3(0.034,r*0.11,0.28),Vector3(0,0,a))
		if i%2==0: rounded(LIGHT,p+axis*(r-0.33),Vector3.ONE*0.085,true)

func lamp(p,large=false):
	rounded(BRASS,p+Vector3.UP*0.15,Vector3(0.04,0.32,0.04))
	rounded(TRIM,p,Vector3(0.18,0.045,0.18))
	cone.top_radius = 0.3
	rounded(LIGHT,p+Vector3.UP*0.36,Vector3(0.38,0.255,0.38))
	cone.top_radius = 0.5
	rounded(BRASS,p+Vector3.UP*0.24,Vector3(0.393,0.029,0.393))
	rounded(TRIM,p+Vector3.UP*0.49,Vector3(0.237,0.021,0.237))
	if large: _light(p+Vector3.UP*0.25,"ff9849",0.48,3.5)

func auditorium():
	for row in 10:
		for n in 18:
			var p = seat(row,n)
			_block(VELVET_DARK,p+Vector3(0,0.42,0),Vector3(0.68,0.17,0.51))
			_block(WOOD,p+Vector3(0,0.696,-0.255),Vector3(0.662,0.48,0.075),Vector3(-0.12,0,0))
			rounded(VELVET,p+Vector3(0,0.72,-0.247),Vector3(0.655,0.59,0.18),true)
			rounded(BRASS,p+Vector3(0,0.94,-0.296),Vector3(0.67,0.04,0.094),true)
			_block(BRASS,p+Vector3(0,0.79,-0.347),Vector3(0.143,0.068,0.016))
			for s in [-1,1]:
				_block(WOOD,p+Vector3(0.35*s,0.37,0),Vector3(0.055,0.74,0.42))
				_block(BRASS,p+Vector3(0.35*s,0.72,0),Vector3(0.067,0.029,0.46))
	for s in [-1,1]:
		for i in 5:
			var z = -2.35-i*3.35
			for y in [0.2,0.4,2.4,3.6,4.2,6.45,7.32,7.62]:
				_block(TRIM,Vector3(12.32*s,y,z),Vector3(0.18,0.06,3.38))
			var p = Vector3(s*11.83,0,z-1.6)
			rounded(WOOD,p+Vector3.UP*3.85,Vector3(0.64,7.7,0.64))
			for y in [0.26,0.48,1,3.12,3.34,6.58,7.3,7.51]:
				rounded(BRASS,p+Vector3.UP*y,Vector3(0.82,0.155,0.82))
			for j in 9:
				var a = PI*j/8
				rounded(TRIM,p+Vector3(-s*0.31*sin(a),4.97,0.31*cos(a)),Vector3(0.04,3.04,0.04))
			lamp(p+Vector3(-s*0.5,2.28,0),true)
			_block(VELVET_DARK,Vector3(11*s,4.15,z),Vector3(0.38,1.24,3.34))
			for y in [3.52,3.73,4.60,4.8]:
				_block(BRASS,Vector3(10.98*s,y,z),Vector3(0.53,0.09,3.36))
			for j in 11:
				_block(TRIM,Vector3(10.78*s,4.19,z-1.5+j*0.3),Vector3(0.053,0.77,0.036),Vector3(0.45,0,0))
			for j in 16:
				rounded(VELVET,Vector3(12*s,5.92,z-1.6+j*0.21),Vector3(0.43,2.7,0.27))
		for j in 4:
			var p = Vector3(s*5.15,0,-3.04-j*2.5)
			rounded(WOOD,p+Vector3.UP*0.36,Vector3(0.093,0.73,0.093))
			rounded(DECK,p+Vector3.UP*0.72,Vector3(0.62,0.066,0.62))
			lamp(p+Vector3.UP*0.75,true)
		var box_pos = Vector3(s*10.67,0,-8)
		for y in [0.45,3.17]:
			_block(VELVET_DARK,box_pos+Vector3(-0.98*s,y,0),Vector3(0.17,0.88,3.48))
			for off in [-0.38,0.41]: _block(BRASS,box_pos+Vector3(-s,y+off,0),Vector3(0.24,0.08,3.56))
		for z in [-1.7,1.7]:
			rounded(BRASS,box_pos+Vector3(-0.94*s,1.57,z),Vector3(0.13,3.15,0.13))
		_block(WOOD,Vector3(s*6.66,0,-10.65),Vector3(0.055,0.02,18.3))
		for x in [0.71,0.79,8.35,8.47]:
			_block(TRIM,Vector3(s*x,0,-11),Vector3(0.027,0.018,17.92))
	for i in range(-2,3):
		var x = i*4.74
		arch(Vector3(x,4.18,-19.45),2.25)
		for j in 2:
			rounded(BRASS,Vector3(x+(-1 if j==0 else 1)*2.23,2.15,-19.45),Vector3(0.32,4.3,0.32))
		if i!=0:
			for j in 18:
				rounded(VELVET_DARK,Vector3(x-2+j*0.24,3,-19.68),Vector3(0.29,5.85,0.24))
		_light(Vector3(x,4,-18.5),"ffb66c",1.8,5.0)
	for y in [3.18,3.42,6.82,7.15,7.4]:
		_block(BRASS,Vector3(0,y,-19.16),Vector3(25,0.117,0.56))
	_block(WOOD,Vector3(0,8,-4),Vector3(42,0.22,32))
	for z in range(-19,12,3):
		_block(BRASS,Vector3(0,7.75,z),Vector3(25,0.16,0.13))
	for x in [-7,0,7]:
		for z in [-13,-5]:
			var p = Vector3(x,5.6,z)
			rounded(BRASS,p+Vector3.UP*1.1,Vector3(0.068,2.2,0.068))
			for j in 3:
				var r = 0.36+j*0.29
				rounded(BRASS,p+Vector3.UP*(0.39*j),Vector3(r*2,0.07,r*2))
				for i in 22:
					var v = p+Vector3(r*sin(TAU*i/22),j*0.39,r*cos(TAU*i/22))
					rounded(TRIM,v+Vector3.UP*0.132,Vector3(0.05,0.27,0.05))
					rounded(GLOW,v+Vector3.UP*0.31,Vector3(0.092,0.175,0.092),true)
					rounded(LIGHT,v-Vector3.UP*0.13,Vector3(0.04,0.19+0.12*sin(i*3),0.04),true)
			_light(p-Vector3.UP*0.32,"ffbd7e",1.35,4.8)
			light_rig.append(region.get_child(-1))
	_finish(region)

func drapes():
	for s in [-1,1]:
		var drape = Node3D.new()
		region.add_child(drape)
		curtains.append(drape)
		for j in 40:
			var p = Vector3(s*(j*0.23+0.12),4,0.16+0.132*sin(j*2.33))
			if j==0:
				for side in [-1,1]:
					rounded(TRIM,p+Vector3(-s*0.128,0,side*0.139),Vector3(0.028,6.8,0.028))
			if j%2==0:
				rounded(VELVET_DARK,p+Vector3(s*0.16,0,0.14),Vector3(0.23,6.8,0.26))
			rounded(VELVET,p,Vector3(0.34,6.8,0.37))
			for y in [0.82,0.87,1.0,6.92]:
				rounded(BRASS,Vector3(p.x,y,p.z),Vector3(0.352,0.056,0.39))
			rounded(TRIM,Vector3(p.x,0.72,p.z+0.16),Vector3(0.042,0.19,0.042))
		_finish(drape)
		for i in 5:
			var p = Vector3(s*(7.3+i*0.32),4.04,0)
			rounded(BRASS,p,Vector3(0.26,7.86,0.26))
		for i in 8:
			rounded(BRASS,Vector3(s*(5.2+i*0.178),4.35,4.5),Vector3(0.021,7,0.021))
		for j in 5:
			_block(BRASS,Vector3(0,6.41+j*0.21,0),Vector3(19,0.1,0.4))
		_finish(region)
	for j in range(-19,20):
		var bulb = Vector3(0.36*j,0.72,0.055)
		rounded(BRASS,bulb-Vector3.UP*0.047,Vector3(0.185,0.073,0.185))
		rounded(LIGHT,bulb+Vector3.UP*0.018,Vector3(0.081,0.096,0.081),true)
		rounded(DARK,bulb+Vector3(0,0.061,-0.023),Vector3(0.147,0.053,0.122),true)
	for i in 84:
		rounded(VELVET_DARK,Vector3(-9.85+i*0.236,5.5,7.62+0.065*sin(i*2.3)),Vector3(0.33,4.2,0.34))
	for j in 25:
		var a = PI*(j+.5)/25
		_block(TRIM,Vector3(cos(a)*2.94,3.21+sin(a)*1.24,7.25),Vector3(0.045,2.44,0.1),Vector3(0,0,a-PI/2))
	var p = Vector3(1.21,0.65,2.25)
	rounded(WOOD,p+Vector3.UP*0.5,Vector3(0.18,1,0.18))
	rounded(BRASS,p+Vector3.UP*0.06,Vector3(0.63,0.108,0.63))
	rounded(BRASS,p+Vector3.UP*0.92,Vector3(1.04,0.071,1.04))
	rounded("173f32",p+Vector3.UP*0.96,Vector3(1.02,0.043,1.02))
	for j in 5:
		_block(IVORY,p+Vector3(-0.22+j*0.08,0.988+0.003*j,0),Vector3(0.116,0.004,0.174),Vector3(0,j*0.31,0))
	_finish(region)
	for i in 18:
		var card = Node3D.new()
		region.add_child(card)
		cards.append(card)
		_block("fff3d4",Vector3.ZERO,Vector3(0.119,0.003,0.179))
		for j in [-1,1]:
			_block("9e0a12" if i%2 else DARK,Vector3(j*0.033,0,j*0.055),Vector3(0.025,0.005,0.025),Vector3(0,0.785,0))
		_finish(card)

func spot(p,to,color,energy,angle,shadow=true):
	var l = SpotLight3D.new()
	region.add_child(l)
	l.position = p
	l.look_at(to)
	l.light_color = Color(color)
	l.spot_range = p.distance_to(to)*1.9
	l.spot_angle = angle
	l.spot_angle_attenuation = 0.9
	l.light_energy = energy
	l.light_volumetric_fog_energy = 0.92
	l.light_size = 0.15
	l.shadow_enabled = shadow
	l.shadow_bias = 0.04
	return l

func lighting(world):
	var env = Environment.new()
	world.environment = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0d0d15")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b4c3df")
	env.ambient_light_energy = 0.27
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.86
	env.glow_enabled = true
	env.glow_intensity = 0.58
	env.glow_bloom = 0.07
	env.ssao_enabled = true
	env.ssao_radius = 0.65
	env.ssao_intensity = 1.6
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0065
	env.volumetric_fog_albedo = Color("dfd0bc")
	env.volumetric_fog_length = 36
	env.volumetric_fog_detail_spread = 2.5
	key_light = env
	for s in [-1,1]:
		spot(Vector3(5.5*s,6.6,-4),Vector3(-0.6*s,1,2.12),"ffd196" if s==1 else "99c9ff",8,20)
		spotlights.append(region.get_child(-1))
		spot(Vector3(s*7,6,6),Vector3(s*2,1.6,3),"ffb264",5,33,false)
		spotlights.append(region.get_child(-1))
		_light(Vector3(s*6,3,9),"ffcf92",5.5,8)
	_light(Vector3(16,3.55,-3),"ffd48a",7.5,7)
	_light(Vector3(-20,1,-4),"9bc3e6",5.0,7)
	_light(Vector3(-13,2,-3),"ffc178",1.9,4)
	_light(Vector3(0,3,-16),"ffc776",3.9,8)
	_light(Vector3(0,3,5),"ffcf9c",3.1,7)
	_light(Vector3(10.3,2.4,-8),"ffc477",2.0,4)
	rim = spot(Vector3(0,6.9,-9.6),Vector3(0,1.3,-5.95),"ffcf81",0,10.5,false)
	rim.light_volumetric_fog_energy = 5.3
	ramp = spot(Vector3(0,0.95,-0.5),Vector3(0,1.57,-6.1),"ffd194",0,6.5,false)
	focus_light = spot(Vector3(2.35,4.8,1.9),Vector3(1.7,1.65,2.49),"ffda9d",4.4,24,false)
	effects()

func effects():
	region.add_child(handlamp)
	handlamp.light_color = Color("ff9f45")
	handlamp.omni_range = 4
	region.add_child(backdrop)
	_block(VELVET,Vector3.UP,Vector3(3,2,0.08))
	_solid(Vector3.UP,Vector3(3,2,0.08),backdrop)
	_finish(backdrop)
	backdrop.get_child(0).collision_layer = 0
	dummy = preload("res://scripts/actors/figure.gd").new()
	region.add_child(dummy)
	dummy.setup(0)

func animate(scene,dt):
	var t = scene.seconds-1320.0
	var a = smoothstep(-0.25,0.42,t)*(1-smoothstep(1.12,2.7,t))
	var alive = not scene.run.victim
	var glow = a if alive else 0
	if last_glow!=a or glow>0:
		last_glow = a
		ramp.light_energy = glow*5.4
		rim.light_energy = glow*10.0
		if glow>0: ramp.look_at(scene.actors[0].position+Vector3.UP*1.54)
		key_light.ambient_light_energy = 0.32-a*0.15
		for i in spotlights.size():
			spotlights[i].light_energy = (8 if i%2==0 else 4)*(1-0.89*a)
		focus_light.light_energy = 2.4-1.6*a
		for light in light_rig: light.light_energy = 1.35-0.84*a
		for i in 2:
			curtains[i].position.x = (1 if i else -1)*(7.45-a*4.48)
	var flying = t>=-0.4 and t<2.3
	if flying or was_flying:
		for i in cards.size():
			var card = cards[i]
			var flight = t+0.38-i*0.036
			card.visible = flight>=0 and flight<1.6
			if card.visible:
				var f = clampf(flight,0,1.1)
				card.position = Vector3(1.21+0.276*sin(3.43*i+f),maxf(1.665+0.003*i,1.72+3.48*f-3.49*f*f),2.25+0.206*cos(i*4.21+f))
				var air = 1.0-smoothstep(0.93,1.05,f)
				card.rotation = Vector3(sin(f*9+i)*1.12*air,3*f+i,cos(i-f*6)*0.61*air)
		was_flying = flying
	update_effects(scene)

func update_effects(scene):
	handlamp.visible = scene.game.lit
	if handlamp.visible: handlamp.position = scene.player.position+Vector3(0.37,1.2,0)
	dummy.visible = "doppel" in scene.magic.active
	if backdrop.visible!=("kulisse" in scene.magic.active):
		backdrop.visible = "kulisse" in scene.magic.active
		backdrop.get_child(0).collision_layer = 64 if backdrop.visible else 0
