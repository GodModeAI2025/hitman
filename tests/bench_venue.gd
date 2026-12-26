extends Node

# Derselbe Weg mit normalen Eingaben, fester Physikzeit und frei laufendem Renderer.
const DIR := "user://selfcheck/M0/"
const CAPTURES := [1,158,198,287]
const NAMES := ["01_start","moment_a","04_nah","03_ende"]
var stage
var mode: String
var previous := 0
var frames := 0
var total_us := 0
var peak_us := 0
var moment_us := 0
var moment_total := 0
var moment_frames := 0
var logic_us := 0
var physics_ms := 0.0
var calls := 0
var peak_rays := 0
var memory := 0
var capture := 0
var images: Array[Image] = []
var tick_started := 0
var take_images := false
var peak_tick := 0
var timings := PackedInt32Array()
var long_frames := 0
var stalls := 0
var viewport_rid: RID
var gpu_max := 0.0
var cpu_max := 0.0
var seen_at := -1
var measured := false
var rays := 0

func _ready():
	stage = get_parent()
	stage.running = false
	process_physics_priority = 10
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless":
		push_error("Leistungsmessung erfordert ein gerendertes Fenster")
		get_tree().quit(1)
		return
	for option in ["bench","normal","hd"]:
		if args.has("--"+option):
			mode = option
			break
	take_images = mode == "hd"
	get_tree().physics_frame.connect(func(): tick_started = Time.get_ticks_usec())
	viewport_rid = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport_rid,true)
	for i in 120: await get_tree().process_frame
	print("LAUF ",mode," | ",RenderingServer.get_video_adapter_name()," | Fenster ",get_viewport().size," | VSync ",DisplayServer.window_get_vsync_mode()," | Seed ",stage.P.get_meta("seed"))
	stage.running = true
	stage.ticks = 0
	stage.player.position = stage.P.get_meta("start")
	measured = mode != "bench"

func _physics_process(_dt):
	if not stage.running: return
	var t: int = stage.ticks
	rays += stage.sight.rays + stage.player.camera_rays
	if t == 1: Input.action_press("move_forward")
	if t == 166: Input.action_press("walk_slow")
	if t == 203:
		Input.action_release("walk_slow")
		Input.action_press("crouch")
	if t == 250:
		Input.action_release("crouch")
		Input.action_release("move_forward")
	if stage.sight.detected and seen_at < 0: seen_at = t
	if mode == "bench" and t == 128: measured = true
	if measured: logic_us = maxi(logic_us,Time.get_ticks_usec()-tick_started)

func _process(_dt):
	if not measured: return
	var t: int = stage.ticks
	var now := Time.get_ticks_usec()
	if previous > 0:
		var elapsed := now-previous
		total_us += elapsed
		timings.append(elapsed)
		if elapsed > 16666: long_frames += 1
		if elapsed > 33000: stalls += 1
		cpu_max = maxf(cpu_max,RenderingServer.viewport_get_measured_render_time_cpu(viewport_rid))
		gpu_max = maxf(gpu_max,RenderingServer.viewport_get_measured_render_time_gpu(viewport_rid))
		if elapsed > peak_us:
			peak_us = elapsed
			peak_tick = t
		frames += 1
		if seen_at>=0 and t-seen_at < 60:
			moment_us = maxi(moment_us,elapsed)
			moment_total += elapsed
			moment_frames += 1
		physics_ms = maxf(physics_ms,Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0)
		calls = maxi(calls,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		memory = maxi(memory,OS.get_static_memory_usage())
		peak_rays = maxi(peak_rays,rays)
	previous = now
	rays = 0
	if take_images and capture < CAPTURES.size() and t >= CAPTURES[capture]:
		capture += 1
		_grab(t)
	if (mode=="bench" and frames>=300) or (mode!="bench" and t>=300):
		measured = false
		_finish()

func _grab(t: int):
	var count := 0
	for npc in stage.actors:
		if stage.player.camera.is_position_in_frustum(npc.global_position+Vector3.UP): count += 1
	print("BILD ",NAMES[capture-1]," t=",t," im Frustum=",count," Sicht=",stage.sight.detected," Position=",stage.player.position," NPC=",stage.actors[0].position," Drehung=",stage.actors[0].rotation.y)
	await RenderingServer.frame_post_draw
	images.append(get_viewport().get_texture().get_image())

func _finish():
	if mode=="bench":
		Input.action_release("move_forward")
		Input.action_release("walk_slow")
		Input.action_release("crouch")
	if seen_at<0 or moment_frames<1 or total_us==0 or (take_images and images.size()!=4):
		push_error("Sichtmoment oder Aufnahme fehlt")
		get_tree().quit(1)
		return
	print("FPS min %.2f Ø %.2f | Moment min %.2f Ø %.2f | Frames %d | Spitze %.3f ms" % [1e6/peak_us,frames*1e6/total_us,1e6/moment_us,moment_frames*1e6/moment_total,frames,peak_us/1000.0])
	timings.sort()
	print("ZEITEN p99 %.3f ms | >16,67 ms %d | >33 ms %d | Render CPU max %.3f ms | GPU max %.3f ms" % [timings[ceili(0.99*frames)-1]/1000.0,long_frames,stalls,cpu_max,gpu_max])
	print("Physik inkl. Logik max %.3f ms (Godot-Monitor) | längstes Bild bei Tick %d" % [physics_ms,peak_tick])
	print("MESSUNG NPC %d | Logik Spiel+NPC+Sicht max %.3f ms | Draw Calls max %d | Rays max %d | Speicher statisch max %.1f MB" % [stage.actors.size(),logic_us/1000.0,calls,peak_rays,memory/1e6])
	if take_images:
		var folder := ProjectSettings.globalize_path(DIR + str(Time.get_unix_time_from_system()))
		if DirAccess.make_dir_recursive_absolute(folder)!=OK:
			push_error("Aufnahmeordner nicht verfügbar")
			get_tree().quit(1)
			return
		for i in images.size():
			var target := folder.path_join(NAMES[i]+".png")
			if images[i].is_empty() or images[i].get_size()!=images[0].get_size() or images[i].save_png(target)!=OK:
				push_error("Aufnahme fehlgeschlagen: "+target+" "+str(images[i].get_size()))
				get_tree().quit(1)
				return
		print("PNG ",images[0].get_size())
		print("AUFNAHMEN ",folder)
	get_tree().quit()
