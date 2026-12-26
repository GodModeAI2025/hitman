extends CharacterBody3D

const P = preload("res://data/venues/toolchain_test.tres")
var body := preload("res://scripts/actors/figure.gd").new()
var crouch := 0.0
var yaw := 0.0
var detection_scale := 1.0
var camera_rays := 0
var mission := false
var speed_scale := 1.0
var hands_busy := false
var shoulder := 0.0
var boom := 3.2
var viewpoint := Vector3.ZERO
var pitch_adjust := 0.0
var angle_adjust := 0.
var orbit := 0.0
@onready var camera: Camera3D = $Camera3D

func _ready():
	position = P.get_meta("start")
	add_child(body)
	body.setup(0)
	camera.fov = P.get_meta("camera_fov")
	_place_camera()

func _unhandled_input(event):
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		yaw -= event.relative.x * 0.004
	if not mission and event.is_action_pressed("ui_cancel"):
		get_tree().quit()

func _physics_process(delta):
	var axis := Input.get_vector("move_left","move_right","move_forward","move_back")
	var dir := Vector3(axis.x,0,axis.y).rotated(Vector3.UP,yaw)
	var sneak := Input.is_action_pressed("crouch")
	var walk := Input.is_action_pressed("walk_slow")
	var speed: float = P.get_meta("sneak_speed" if sneak else ("walk_speed" if walk else "run_speed"))
	detection_scale = P.get_meta("sneak_factor") if sneak else (P.get_meta("run_factor") if not walk and dir.length_squared()>0 else 1.0)
	var desired := dir * speed * speed_scale if not hands_busy else Vector3.ZERO
	if mission and not hands_busy:
		var grounded=velocity.slide(Vector3.UP)
		var rate=19. if desired.length_squared()>grounded.length_squared() else 32.
		velocity=grounded.move_toward(desired,delta*rate)
	else: velocity=desired
	velocity.y = -1.0
	move_and_slide()
	var travel := get_position_delta().slide(Vector3.UP)
	var steer := 0.
	if travel.length_squared()>.000001:
		var heading := atan2(-travel.x,-travel.z)
		steer = angle_difference(body.rotation.y,heading)
		body.rotation.y = rotate_toward(body.rotation.y,heading,delta*9)
	elif body.grip_age<.32:
		var offset := body.grip_at-global_position
		body.rotation.y=rotate_toward(body.rotation.y,atan2(-offset.x,-offset.z),delta*9.)
	crouch = move_toward(crouch,1.0 if sneak else 0.0,delta*6.0)
	var normal := get_floor_normal() if is_on_floor() else Vector3.UP
	var grade := normal.dot(body.basis.z)/maxf(.1,normal.y)
	body.step(travel.length(),delta,crouch,grade,steer)
	_place_camera()

func _place_camera():
	var offset: Vector3 = P.get_meta("camera_offset")
	if mission:
		orbit = lerp_angle(orbit,yaw,0.34)
		offset += viewpoint
		shoulder = lerpf(shoulder,Input.get_axis("peek_left","peek_right"),0.18)
		offset.x += shoulder*0.8
	var pivot: Vector3 = global_position + Vector3.UP*(P.get_meta("eye_height")-0.21*crouch)
	var desired := global_position + offset.rotated(Vector3.UP,orbit if mission else yaw) - Vector3.UP*0.21*crouch
	var query := PhysicsRayQueryParameters3D.create(pivot,desired,1|64)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	camera_rays += 1
	var resolved = desired if hit.is_empty() else hit.position + hit.normal*0.15
	if mission:
		# Bei einer freien Ecke gleitet die Kamera zurück, vor einer Wand stoppt sie sofort.
		var gap = resolved.distance_to(pivot)
		boom = minf(gap,lerpf(boom,gap,.138))
		resolved = pivot.move_toward(resolved,boom)
		body.outfit.visible = boom>0.72 and viewpoint.y> -0.78
	camera.global_position = resolved
	camera.rotation = Vector3(deg_to_rad(P.get_meta("camera_pitch")+pitch_adjust),orbit+angle_adjust if mission else yaw,0)
