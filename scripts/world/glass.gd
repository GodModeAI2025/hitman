extends RefCounted

# Richtung je Meter in X, gemeinsam für Sonne, Oberflächen und Nebel.
const RAY := Vector3(1,-0.49,0.58)
const OPENING := Vector3(-4.68,3.0,2.74) # Wandposition, Mitte über Boden, Seitenlänge

# Die Bleifassung sperrt das Sonnenlicht. Die farbigen Felder lassen es durch.
static func pattern() -> ImageTexture:
	var size := 1024
	var img := Image.create_empty(size,size,false,Image.FORMAT_RGBA8)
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
			color.a = 1.0 if color==lead else 0.0
			img.set_pixel(x,y,color)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func mount(parent: Node3D, z: float, pattern_texture: Texture2D):
	var glass := MeshInstance3D.new()
	var pane := QuadMesh.new()
	pane.size = Vector2.ONE*OPENING.z
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = pattern_texture
	mat.emission_enabled = true
	mat.emission_texture = pattern_texture
	mat.emission = Color.BLACK
	mat.emission_energy_multiplier = 1.86
	mat.roughness = 0.4
	mat.metallic_specular = 0.16
	pane.material = mat
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.mesh = pane
	glass.position = Vector3(OPENING.x,OPENING.y,z)
	glass.rotation.y = PI/2
	parent.add_child(glass)
	# Die Schattenmaske teilt sich UVs und Textur mit der sichtbaren Scheibe.
	var lead := MeshInstance3D.new()
	var mask := StandardMaterial3D.new()
	mask.albedo_texture = pattern_texture
	mask.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mask.alpha_scissor_threshold = 0.30
	mask.cull_mode = BaseMaterial3D.CULL_DISABLED
	lead.mesh = pane
	lead.material_override = mask
	lead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	glass.add_child(lead)
	if z>=-6:
		var air := FogVolume.new()
		air.size = Vector3(9,4.5,8)
		air.position = Vector3(-0.3,2.26,z+3.1)
		var rays := ShaderMaterial.new()
		rays.shader = preload("res://scripts/world/shafts.gdshader")
		rays.set_shader_parameter("pane",pattern_texture)
		rays.set_shader_parameter("source",glass.position)
		rays.set_shader_parameter("direction",RAY)
		rays.set_shader_parameter("pane_size",OPENING.z)
		air.material = rays
		parent.add_child(air)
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
		point.size = Vector2(0.019,0.019)
		var speck := GradientTexture2D.new()
		speck.width = 32
		speck.height = 32
		speck.fill = GradientTexture2D.FILL_RADIAL
		speck.fill_from = Vector2(0.5,0.5)
		speck.fill_to = Vector2(1.0,0.5)
		speck.gradient = Gradient.new()
		speck.gradient.colors = [Color.WHITE,Color(1,1,1,0)]
		var gold := StandardMaterial3D.new()
		gold.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gold.albedo_texture = speck
		gold.albedo_color = Color(1.0,0.86,0.59,0.6)
		gold.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		point.material = gold
		dust.process_material = motes
		dust.draw_pass_1 = point
		dust.amount = 145
		dust.lifetime = 7.0
		dust.preprocess = 0.6
		dust.use_fixed_seed = true
		dust.seed = preload("res://data/venues/toolchain_test.tres").get_meta("seed")
		dust.position = Vector3(-2.2,1.93,z+1.85)
		dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(dust)
