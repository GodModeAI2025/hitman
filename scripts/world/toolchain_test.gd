extends Node3D

const P = preload("res://data/venues/toolchain_test.tres")
const NPC = preload("res://scenes/actors/npc_base.tscn")
var hall := preload("res://scripts/world/corridor.gd").new()
var actors: Array[Node3D] = []
var running := false
var entered := false
var ticks := 0
var path := PackedVector3Array()
@onready var player = $Player
@onready var sight = $Sight

func _ready():
	seed(P.get_meta("seed"))
	print("ENGINE ",Engine.get_version_info().string," | Physik ",ProjectSettings.get_setting("physics/3d/physics_engine")," | ",PhysicsServer3D.get_class())
	var nav := get_world_3d().navigation_map
	var mesh: NavigationMesh = $Corridor.navigation_mesh
	NavigationServer3D.map_set_cell_size(nav,mesh.cell_size)
	NavigationServer3D.map_set_cell_height(nav,mesh.cell_height)
	hall.build($Corridor,$World,P.get_meta("second_door_z"))
	$Corridor.bake_navigation_mesh(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	for wait_tick in 120:
		if NavigationServer3D.map_get_iteration_id(nav)>0 and NavigationServer3D.map_get_closest_point_owner(nav,player.position).is_valid(): break
		await get_tree().physics_frame
	path = NavigationServer3D.map_get_path(nav,P.get_meta("observer_start"),P.get_meta("observer_end"),true)
	print("NAV ",mesh.get_polygon_count()," Polygone | Pfad ",path)
	if path.size()<2:
		push_error("Kein Pfad durch die Tür")
		return
	for i in int(P.get_meta("agents")):
		var npc = NPC.instantiate()
		add_child(npc)
		npc.setup(i)
		npc.agent.path_height_offset = path[0].y
		actors.append(npc)
	var args := OS.get_cmdline_user_args()
	var dev := args.has("--dev")
	var count: int = P.get_meta("paths")
	if dev and args.has("--bench"): count = 120 - actors.size()
	_crowd(count)
	print("FIGUREN ",actors.size()," | Pfade ",count," | Agenten ",actors.size()-count)
	reset_physics_interpolation()
	running = true
	if dev and (args.has("--bench") or args.has("--normal") or args.has("--hd")):
		add_child(load("res://tests/bench_venue.gd").new())

func _crowd(count: int):
	# Drei geschlossene Bahnen halten das Blickfeld am ersten Durchgang frei.
	for lane in 3:
		var track := Path3D.new()
		track.curve = Curve3D.new()
		var x := 1.65 + lane*0.94
		var front := -5.0 - lane*1.14
		var back := -35.0 - lane*1.14
		for point in [Vector3(x,0,front-1),Vector3(x,0,back+1),Vector3(x-1,0,back),Vector3(-x+1,0,back),Vector3(-x,0,back+1),Vector3(-x,0,front-1),Vector3(-x+1,0,front),Vector3(x-1,0,front),Vector3(x,0,front-1)]:
			track.curve.add_point(point)
		add_child(track)
		var total := ceili((count-lane)/3.0)
		for j in total:
			var follower := PathFollow3D.new()
			track.add_child(follower)
			follower.progress_ratio = (j+lane*0.29)/total
			var npc = NPC.instantiate()
			follower.add_child(npc)
			npc.setup(actors.size(),follower)
			actors.append(npc)

func _physics_process(delta):
	if not running: return
	ticks += 1
	sight.rays = 0
	player.camera_rays = 0
	entered = entered or player.position.z <= P.get_meta("door_trigger_z")
	for i in 2:
		var door := hall.doors[i]
		var open: bool = entered if i==0 else absf(door.position.z-player.position.z) < 3.0 or player.position.x < -4.0
		door.rotation.y = move_toward(door.rotation.y,(-PI/2 if i==0 else PI/2) if open else 0.0,delta*P.get_meta("door_speed"))
	var observer = actors[0]
	if absf(hall.doors[0].rotation.y)>1.1:
		observer.advance(delta,not sight.detected)
		if observer.position.x<4.2:
			sight.observe(observer,player,delta)
	for i in range(1,actors.size()):
		actors[i].advance(delta)
