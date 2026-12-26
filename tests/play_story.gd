extends SceneTree

# Prüft die echte Menüfolge über Szenenwechsel hinweg. Die Auftragsausgänge
# werden hier simuliert, die vollständigen Wege spielen die drei play_*-Skripte.
var folder=OS.get_environment("M1_OUT")
var completed=0

func _initialize():
	story.call_deferred()

func verify(screen):
	for i in 240:
		await physics_frame
		if current_scene and current_scene.screen==screen:
			await process_frame
			await process_frame
			print("SEITE ",current_scene.db.current," ",screen)
			if not folder.is_empty() and DisplayServer.get_name()!="headless":
				await RenderingServer.frame_post_draw
				var img=root.get_texture().get_image()
				var path=folder.path_join("%02d_%s.png"%[completed,screen])
				if img.save_png(path)!=OK: return false
			return true
	push_error("Fehlende Seite "+screen)
	return false

func story():
	var game=root.get_node("GameState")
	var db=root.get_node("Database")
	if not OS.get_cmdline_user_args().has("--dev"):
		quit(2)
		return
	game.completed.clear()
	if not folder.is_empty(): DirAccess.make_dir_recursive_absolute(folder)
	if change_scene_to_file("res://scenes/venues/variete.tscn")!=OK:
		quit(2)
		return
	if not await verify("main"):
		quit(2)
		return
	current_scene.hud.choose("prologue")
	if not await verify("prologue"):
		quit(2)
		return
	current_scene.hud.choose("opening")
	for id in db.venues:
		if not await verify("prep") or db.current!=id or not current_scene.dev:
			quit(2)
			return
		current_scene.hud.choose("go")
		if not current_scene.running:
			quit(2)
			return
		current_scene.run.kill(720,"Unfall",0)
		current_scene.run.escaped="portal"
		current_scene.finish("")
		if not await verify("score"):
			quit(2)
			return
		game.completed[id]={"rank":"Sauber","tasks":[],"found":id=="train"}
		current_scene.hud.choose("story")
		if not await verify("story"):
			quit(2)
			return
		current_scene.hud.choose("letter")
		if not await verify("letter"):
			quit(2)
			return
		var next=game.next_chapter()
		if current_scene.hud.hotspots[0][1]!=next:
			quit(2)
			return
		completed+=1
		current_scene.hud.choose(next)
	if not await verify("end"):
		quit(2)
		return
	current_scene.hud.choose("restart")
	if not await verify("main"):
		quit(2)
		return
	current_scene.hud.choose("chapters")
	if not await verify("chapters"):
		quit(2)
		return
	current_scene.hud.choose("page_train")
	if not await verify("dossier"):
		quit(2)
		return
	print("GESCHICHTE ",completed,"/5, Briefe und Archiv erreichbar")
	quit(0)
