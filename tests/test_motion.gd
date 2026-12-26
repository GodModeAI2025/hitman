extends RefCounted

func gait(t, body, speed: float, crouch: float):
	var drift := 0.
	var lowest := INF
	var peak := 0.
	var contact := 0
	var last := Vector3.ZERO
	var dt := 1./60.
	for frame in 200:
		body.step(dt*speed,dt,crouch)
		var ankle: Transform3D = body.get_bone_global_pose(11)
		var ground := ankle.origin+Vector3.FORWARD*(frame*speed*dt)
		if frame>40:
			var p := fposmod(body.phase/TAU,1.)
			var sole := minf((ankle*Vector3(0,-.097,-.177)).y,(ankle*Vector3(0,-.097,.083)).y)
			lowest=minf(lowest,sole)
			peak=maxf(peak,sole)
			if p>.12 and p<(.19 if speed>2 else .37):
				drift=maxf(drift,ground.distance_to(last))
				contact+=1
		last=ground
	print("GANG %.1f m/s · %d Standproben · Versatz max %.2f mm · Sohle %.1f bis %.1f mm"%[speed,contact,drift*1000.,lowest*1000.,peak*1000.])
	t.check(contact>=8 and drift<.002,"Standfuß bleibt am Ort · "+str(speed))
	t.check(lowest>-.005 and peak>(.18 if speed>2 else .038),"Fuß rollt ab und hebt sich · "+str(speed))

func run(t):
	var body=preload("res://scripts/actors/figure.gd").new()
	t.root.add_child(body)
	body.setup(2)
	body.scale=Vector3.ONE
	gait(t,body,1.6,0.)
	gait(t,body,3.4,0.)
	gait(t,body,.9,1.)
	for i in 30: body.step(0.,1./60.)
	t.check(body.stride==0. and body.run==0. and body.get_bone_global_pose(11).origin.distance_to(Vector3(-.098,.097,0))<.003,"Stillstand ohne eingefrorenen Schritt")
	body.sitting=1.
	body.clap=1.
	var near := INF
	var far := 0.
	for i in 60:
		body.step(0.,1./60.)
		var palm := Vector3(0,-.35,0)
		var left: Vector3=body.get_bone_global_pose(2)*palm
		var right: Vector3=body.get_bone_global_pose(4)*palm
		near=minf(near,left.distance_to(right))
		far=maxf(far,left.distance_to(right))
	print("BEIFALL Abstand %.3f bis %.3f m"%[near,far])
	t.check(near<.14 and near>.02 and far>.39,"Hände schließen und öffnen sich beim Beifall")
	body.clap=0.
	body.table=1.
	body.step(0.,1./60.)
	var palm_at_table=body.get_bone_global_pose(4)*Vector3(0,-.35,0)
	t.check(palm_at_table.y>.79 and palm_at_table.y<1. and palm_at_table.z<-.4,"Sitzhaltung führt die Hand über die Tischkante")
	body.table=0.
	body.sitting=0.
	var knob=Vector3(.32,1.12,-.57)
	body.touch(knob)
	for i in 16: body.step(0.,1./60.)
	var hand: Vector3=body.get_bone_global_pose(4)*Vector3(0,-.35,0)
	t.check(hand.distance_to(knob)<.025,"Die Hand erreicht einen nahen Griff")
	for i in 29: body.step(0.,1./60.)
	t.check(body.grip==0.,"Die Hand löst sich wieder")
	body.collapse(.26)
	t.check(body.rotation.z>0 and body.rotation.z<.6 and body.bend>0.,"Knie vor der Seitenlage gebeugt")
	body.collapse(.6)
	t.check(absf(body.rotation.z-PI/2)<.01,"Seitenlage nach dem Fall")
	body.free()
