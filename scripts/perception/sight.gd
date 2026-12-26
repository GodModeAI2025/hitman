extends MeshInstance3D

const P = preload("res://data/venues/toolchain_test.tres")
const SEGMENTS = 40
const WALLS = 1 | 64
var half_angle := deg_to_rad(float(P.get_meta("horizontal_fov"))/2)
var half_vertical := deg_to_rad(float(P.get_meta("vertical_fov"))/2)
var rays := 0
var drawn_frame := -1
var detected := false
var first_seen_tick := 0
var coat: MeshInstance3D
var corners := PackedVector3Array()
var fan := ImmediateMesh.new()
var paint := ShaderMaterial.new()

func _ready():
	set_process(false)
	paint.shader = preload("res://scripts/perception/cone.gdshader")
	paint.set_shader_parameter("outer_cos",cos(half_angle))
	mesh = fan
	# Beim Laden das Material unter dem Boden vorbereiten, bevor der erste Blick es braucht.
	fan.surface_begin(Mesh.PRIMITIVE_TRIANGLES,paint)
	for point in [Vector3(0,-1,0),Vector3(1,-1,0),Vector3(0,-1,1)]:
		fan.surface_add_vertex(point)
	fan.surface_end()

func in_cone(offset: Vector3, reach: float) -> bool:
	return offset.length() <= reach and absf(atan2(offset.x,-offset.z)) <= half_angle and absf(offset.y) <= Vector2(offset.x,offset.z).length()*tan(half_vertical)

func _ray(origin: Vector3, destination: Vector3):
	rays += 1
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(origin,destination,WALLS))

func sees(npc: Node3D, player: CharacterBody3D) -> bool:
	var eye := Vector3.UP * float(P.get_meta("eye_height"))
	var target: Vector3 = player.global_position + eye - Vector3.UP*0.21*player.crouch
	var origin := npc.global_position + eye
	return in_cone(npc.global_basis.inverse() * (target-origin),P.get_meta("range") * player.detection_scale) and _ray(origin,target).is_empty()

func observe(npc: Node3D, player: CharacterBody3D, delta: float):
	var seen := sees(npc,player)
	if seen:
		var dir := player.global_position - npc.global_position
		var goal := atan2(-dir.x,-dir.z)
		npc.rotation.y = rotate_toward(npc.rotation.y,goal,delta*P.get_meta("turn_speed"))
		if not detected:
			coat = player.body.outfit
			first_seen_tick = Engine.get_physics_frames()
			set_process(true)
			print("BLICK erkannt | Spieler ",player.position," | Beobachter ",npc.position)
	elif detected:
		set_process(false)
		coat.set_instance_shader_parameter("glint",0.0)
	detected = seen
	visible = seen
	if not seen: return
	global_position = npc.global_position + Vector3.UP * 0.025
	# Bei mehreren Physikschritten je Bild genügt ein einziger Satz Randstrahlen.
	if drawn_frame != Engine.get_process_frames():
		drawn_frame = Engine.get_process_frames()
		_draw_cone(npc,player.detection_scale)

func _process(_delta):
	# Der Lichtbogen folgt der Spielzeit, auch wenn Bilder unterschiedlich lange dauern.
	var ticks := Engine.get_physics_frames()-first_seen_tick+Engine.get_physics_interpolation_fraction()
	var radius: float = P.get_meta("sweep_speed")*ticks/Engine.physics_ticks_per_second
	paint.set_shader_parameter("reach",radius)
	var distance := global_position.distance_to(coat.global_position)
	var shine := 1.0-smoothstep(0.15,2.15,absf(radius-distance))
	if radius>=11.0:
		shine = 0.0
		set_process(false)
	coat.set_instance_shader_parameter("glint",shine)

func _draw_cone(npc: Node3D, factor: float):
	fan.clear_surfaces()
	var eye := npc.global_position + Vector3.UP * float(P.get_meta("eye_height"))
	paint.set_shader_parameter("facing",Vector2(-npc.global_basis.z.x,-npc.global_basis.z.z))
	corners.clear()
	for i in SEGMENTS+1:
		var dir := -npc.global_basis.z.rotated(Vector3.UP,lerpf(-half_angle,half_angle,float(i)/SEGMENTS))
		var limit: float = P.get_meta("range") * factor
		var hit: Dictionary = _ray(eye,eye + dir*limit)
		corners.append(dir*(limit if hit.is_empty() else eye.distance_to(hit.position)))
	fan.surface_begin(Mesh.PRIMITIVE_TRIANGLES,paint)
	for i in SEGMENTS:
		fan.surface_add_vertex(Vector3.ZERO)
		fan.surface_add_vertex(corners[i])
		fan.surface_add_vertex(corners[i+1])
	fan.surface_end()
