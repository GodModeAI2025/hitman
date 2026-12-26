extends RefCounted

func run(tree):
	var scene := preload("res://scenes/venues/toolchain_test.tscn").instantiate()
	tree.root.add_child(scene)
	for i in 180:
		if scene.running: break
		await tree.physics_frame
	tree.check(scene.running,"Testszene startet")
	if not scene.running: return
	var eye = scene.sight
	var player = scene.player
	var npc = scene.actors[0]
	tree.check(ProjectSettings.get_setting("physics/3d/physics_engine") == "Jolt Physics" and player.is_on_floor(),"Jolt konfiguriert, Kapsel steht auf dem Boden")
	tree.check(scene.path.size()>=2 and scene.path[0].x>4.8 and scene.path[-1].x<3.0,"Navigationspfad durch Tür")
	tree.check(scene.hall.doors.size()==2,"Zwei Türen")
	var sun = scene.find_children("*","DirectionalLight3D",true,false)
	var spots = scene.find_children("*","SpotLight3D",true,false)
	tree.check(sun.size()==1 and sun[0].shadow_enabled and sun[0].light_volumetric_fog_energy>0,"Sonne mit Schatten im Nebel")
	tree.check(spots.size()==2 and spots.all(func(lamp): return lamp.shadow_enabled),"Beide Türen schirmen Seitenlicht ab")
	var masks = scene.find_children("*","MeshInstance3D",true,false).filter(func(m): return m.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	tree.check(masks.size()==5 and masks.all(func(m): return m.material_override.albedo_texture==scene.hall.glass),"Fünf Schattenmasken verwenden die Glaszeichnung")
	tree.check(not eye.is_processing(),"Kein Impuls vor der Erkennung")
	tree.check(scene.actors.size()==70 and scene.actors.filter(func(n): return n.follower!=null).size()==60 and scene.actors.filter(func(n): return n.agent!=null).size()==10,"60 Pfadfiguren und 10 Agenten")
	for action in ["move_forward","move_back","move_left","move_right","walk_slow","crouch"]:
		tree.check(not InputMap.action_get_events(action).is_empty(),"Eingabe "+action)
	tree.check(eye.in_cone(Vector3.FORWARD*25,25) and not eye.in_cone(Vector3.FORWARD*25.1,25),"Grenze der Reichweite")
	tree.check(not eye.in_cone(Vector3.BACK,25),"Keine Sicht nach hinten")
	for axis in [Vector3.UP,Vector3.RIGHT]:
		var limit := 50 if axis==Vector3.UP else 30
		tree.check(eye.in_cone(Vector3.FORWARD.rotated(axis,deg_to_rad(limit-1)),25) and not eye.in_cone(Vector3.FORWARD.rotated(axis,deg_to_rad(limit+1)),25),"Sichtwinkel %d°" % (limit*2))
	var pos: Vector3 = player.position
	player.position = Vector3(1,0,0)
	tree.check(not eye.sees(npc,player),"Geschlossene Tür verdeckt den Spieler")
	player.position = pos
	var figure: Skeleton3D = player.body
	var arm := figure.find_bone("UpperArmL")
	var arm_idle := figure.get_bone_pose_rotation(arm)
	var guest: Vector3 = scene.actors[10].global_position
	var agent: Vector3 = scene.actors[1].position
	Input.action_press("move_forward")
	for tick in 158: await tree.physics_frame
	tree.check(absf(pos.z-player.position.z-158*3.4/60)<0.02,"Laufen 3,4 m/s")
	tree.check(not arm_idle.is_equal_approx(figure.get_bone_pose_rotation(arm)),"Armschwung am animierten Skelett")
	tree.check(guest.distance_to(scene.actors[10].global_position)>1 and agent.distance_to(scene.actors[1].position)>1,"Beide Bewegungsarten aktiv")
	tree.check(npc.position.x<4.2 and npc.rotation.y>1.7 and eye.detected and eye.visible,"Erster Blick beim Austritt")
	tree.check(eye.corners.size()==41 and eye.rays<=42,"Bodenkeil und Strahlbudget")
	var radius = eye.paint.get_shader_parameter("reach")
	tree.check(eye.is_processing() and radius is float and absf(radius-npc.position.distance_to(player.position))<0.7,"Lichtbogen erreicht den Magier beim ersten Blick")
	var z: float = player.position.z
	Input.action_press("walk_slow")
	for tick in 30: await tree.physics_frame
	tree.check(absf(z-player.position.z-0.8)<0.02,"Gehen 1,6 m/s")
	Input.action_release("walk_slow")
	z = player.position.z
	Input.action_press("crouch")
	for tick in 30: await tree.physics_frame
	tree.check(absf(z-player.position.z-0.45)<0.02 and is_equal_approx(player.detection_scale,0.7),"Schleichen 0,9 m/s, Sichtfaktor 0,7")
	tree.check(eye.detected and not eye.is_processing(),"Impuls endet bei weiter sichtbarem Keil")
	tree.check(figure.get_bone_pose_position(0).y < -0.18,"Körper senkt sich beim Schleichen")
	Input.action_release("move_forward")
	Input.action_release("crouch")
	player.position = Vector3(3.9,0,-0.2)
	for tick in 2: await tree.physics_frame
	tree.check(not eye.visible and not eye.detected,"Verlassen des Sichtkegels")
	player.position = Vector3(-1,0,1.2)
	for tick in 2: await tree.physics_frame
	tree.check(eye.detected and eye.is_processing(),"Neuer Blick startet den Impuls erneut")
	player.position = Vector3(3.9,0,-0.2)
	for tick in 2: await tree.physics_frame
	tree.check(not eye.is_processing() and not eye.visible,"Sichtverlust beendet den laufenden Impuls")
	player.position = Vector3(0,0,-12)
	for tick in 48: await tree.physics_frame
	tree.check(scene.hall.doors[1].rotation.y>1.5,"Zweite Tür öffnet bei Annäherung")
	player.position = Vector3(3,0,6)
	Input.action_press("move_right")
	for tick in 60: await tree.physics_frame
	Input.action_release("move_right")
	tree.check(player.position.x<4.6 and player.position.x>4,"Seitenwand stoppt die Spielerfigur")
	scene.queue_free()
	await tree.process_frame
