extends RefCounted

# Dieselbe Glaszeichnung für die Scheibe und ihr farbiges Licht auf dem Boden.
static func pattern() -> ImageTexture:
	var size := 1024
	var img := Image.create_empty(size,size,false,Image.FORMAT_RGB8)
	var lead := Color("180f1d")
	var palette := [Color("ffcd76"),Color("fc914b"),Color("51cedc"),Color("ffe3a2"),Color("ee4638"),Color("1985a7")]
	for y in size:
		for x in size:
			var p := (Vector2(x,y)+Vector2(0.5,0.5))/size*2.0-Vector2.ONE
			var radius := p.length()
			var angle := atan2(p.y,p.x)
			var petal := absf(cos(8*angle))
			var inset := maxf(absf(p.x),absf(p.y))
			var ring := radius + petal*0.135
			var color: Color = palette[2 if cos(16*angle)>0 else 5]
			if radius<0.92: color = palette[0 if sin(16*angle)>0 else 3]
			if ring<0.85: color = palette[2 if petal>0.71 else 5]
			if ring<0.69: color = palette[1 if petal>0.38 else 4]
			if radius<0.38: color = palette[0 if sin(16*angle)>0 else 3]
			if radius<0.19: color = palette[3]
			if inset>0.93: color = palette[0]
			if (radius>0.18 and absf(sin(angle*16))*radius<0.073) or absf(ring-0.85)<0.013 or absf(ring-0.69)<0.012 or absf(radius-0.38)<0.01 or absf(radius-0.92)<0.016 or absf(radius-0.18)<0.01 or absf(inset-0.93)<0.014 or inset>0.975:
				color = lead
			img.set_pixel(x,y,color)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func mount(parent: Node3D, z: float, pattern_texture: Texture2D, strength: float):
	var glass := MeshInstance3D.new()
	var pane := QuadMesh.new()
	pane.size = Vector2(2.74,2.74)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = pattern_texture
	mat.emission_enabled = true
	mat.emission_texture = pattern_texture
	mat.emission = Color.BLACK
	mat.emission_energy_multiplier = 1.5
	mat.roughness = 0.4
	mat.metallic_specular = 0.16
	pane.material = mat
	glass.mesh = pane
	glass.position = Vector3(-4.68,3.0,z)
	glass.rotation.y = PI/2
	parent.add_child(glass)
	var shaft := SpotLight3D.new()
	parent.add_child(shaft)
	shaft.position = Vector3(-4.55,3.45,z)
	shaft.look_at(Vector3(0,0,z+2.7))
	shaft.light_projector = pattern_texture
	shaft.spot_range = 13
	shaft.spot_angle = 16.5
	shaft.spot_angle_attenuation = 0.34
	shaft.shadow_enabled = true
	shaft.shadow_bias = 0.045
	shaft.light_energy = strength
	shaft.light_volumetric_fog_energy = 0.3
	shaft.light_size = 0.045
	shaft.spot_attenuation = 0.77
	if z>=-6:
		var air := FogVolume.new()
		air.size = Vector3(8,5,7)
		air.position = Vector3(-1,2.4,z+1.6)
		var rays := ShaderMaterial.new()
		rays.shader = preload("res://scripts/world/shafts.gdshader")
		rays.set_shader_parameter("pane",pattern_texture)
		rays.set_shader_parameter("source",shaft.position)
		rays.set_shader_parameter("axis",-shaft.basis.z)
		rays.set_shader_parameter("right",shaft.basis.x)
		rays.set_shader_parameter("angle_tan",tan(deg_to_rad(shaft.spot_angle)))
		air.material = rays
		parent.add_child(air)
		# Nur im Lichtkegel schwebende Staubkörner.
		var dust := GPUParticles3D.new()
		var motes := ParticleProcessMaterial.new()
		motes.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		motes.emission_box_extents = Vector3(1.34,0.88,0.95)
		motes.direction = Vector3(1,0,0.4)
		motes.initial_velocity_min = 0.02
		motes.initial_velocity_max = 0.12
		motes.gravity = Vector3(0,-0.011,0)
		motes.scale_min = 0.28
		motes.scale_max = 1.0
		var point := QuadMesh.new()
		point.size = Vector2(0.009,0.009)
		var gold := StandardMaterial3D.new()
		gold.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gold.albedo_color = Color(1.0,0.81,0.48,0.52)
		gold.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		point.material = gold
		dust.process_material = motes
		dust.draw_pass_1 = point
		dust.amount = 145
		dust.lifetime = 7.0
		dust.preprocess = 0.6
		dust.use_fixed_seed = true
		dust.seed = 1978
		dust.position = air.position
		dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(dust)
