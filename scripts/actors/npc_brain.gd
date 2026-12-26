extends Node3D

const P = preload("res://data/venues/toolchain_test.tres")
var body := preload("res://scripts/actors/figure.gd").new()
var agent: NavigationAgent3D
var follower: PathFollow3D
var start: Vector3
var end: Vector3
var speed: float

func setup(index: int, path: PathFollow3D = null):
	add_child(body)
	body.setup(1 if index==0 else 2+index%14)
	body.phase = index * 2.4
	speed = P.get_meta("crowd_speed")
	follower = path
	if path: return
	agent = NavigationAgent3D.new()
	agent.radius = 0.35
	agent.path_desired_distance = 0.2
	agent.target_desired_distance = 0.05
	add_child(agent)
	if index==0:
		start = P.get_meta("observer_start")
		end = P.get_meta("observer_end")
		speed = P.get_meta("observer_speed")
		rotation.y = PI/2
	else:
		start = Vector3((index%3-1)*1.12,0,-8-index*3)
		end = Vector3(start.x,0,-37 if index%2 else -6)
	position = start
	agent.target_position = end

func advance(delta: float, face_path := true):
	if follower:
		follower.progress += speed*delta
		body.step(speed*delta,delta)
		return
	if agent.is_navigation_finished():
		if start.x < 4:
			agent.target_position = start if agent.target_position == end else end
		body.step(0,delta)
		return
	var before := position
	var next := agent.get_next_path_position()
	next.y = 0
	position = position.move_toward(next, speed*delta)
	var moved := position-before
	if face_path and not moved.is_zero_approx():
		rotation.y = rotate_toward(rotation.y,atan2(-moved.x,-moved.z),delta*5)
	body.step(moved.length(),delta)
