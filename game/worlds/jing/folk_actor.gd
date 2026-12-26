extends Node3D
## The root faces -Z. All offsets are measured from the feet, except the
## mounted pose whose root is the saddle. No actor owns an extra process loop.
const Tailor = preload("folk_tailor.gd")
const J = Tailor.Joint
const P = Tailor.CENTRES
var body := Skeleton3D.new()
var model := MeshInstance3D.new()
var accessory: MeshInstance3D
var _kind := ""
var _clock := 0.
var _step := 0.
var _pose := ""
var _tool := ""
var _tailor: Tailor
var _blend := 1.
var _stride := 0.

func fit(tailor: Tailor, role: String, variant: int, phase: float) -> void:
	_kind = role
	_tailor = tailor
	_clock = phase
	_step = phase
	add_child(body)
	for j in P.size():
		body.add_bone("joint_" + str(j))
		var parent: int = Tailor.PARENTS[j]
		var offset: Vector3 = P[j]
		if parent >= 0:
			body.set_bone_parent(j,parent)
			offset -= P[parent]
		body.set_bone_rest(j,Transform3D(Basis.IDENTITY,offset))
	body.reset_bone_poses()
	body.add_child(model)
	model.mesh = tailor.mesh(role,variant)
	model.skeleton = NodePath("..")
	model.skin = body.create_skin_from_rest_transforms()
	model.custom_aabb = AABB(Vector3(-1.1,-1,-1.2),Vector3(2.2,3.21,2.4))

func hand() -> Vector3:
	return to_global(_hand_local())

func _hand_local() -> Vector3:
	return body.get_bone_global_pose(J.R_HAND) * Vector3(0,-.055,0)

func _turn(j: int,x: float,y := 0.,z := 0.) -> void:
	var q := Quaternion.from_euler(Vector3(x,y,z))
	if _blend < .995: q = body.get_bone_pose_rotation(j).slerp(q,_blend)
	body.set_bone_pose_rotation(j,q)

func _prop(kind: String) -> void:
	if kind != _tool:
		_tool = kind
		if not kind.is_empty():
			if not accessory:
				accessory = MeshInstance3D.new()
				add_child(accessory)
			accessory.mesh = _tailor.prop(kind)
			accessory.visible = true
		elif accessory: accessory.visible = false
	if kind.is_empty(): return
	accessory.position = _hand_local()
	if kind == "rod":
		accessory.rotation.x = .037 * sin(_clock*1.4)
	else:
		accessory.rotation = Vector3(.064 * sin(_clock*2.),.28*sin(_clock*.98),.11*sin(_clock*1.7))

func pose(action: String, speed: float, dt: float) -> void:
	_clock += dt
	var t := _clock
	var mounted := action == "horse"
	var seated := action == "sit" or action == "meditate"
	var moving := action in ["walk","run"] or (action == "idle" and speed > .09)
	_blend = 1. if _pose.is_empty() else 1.-exp(-dt*19.)
	if action != _pose and (mounted or _pose == "horse"): _blend = 1.
	_pose = action
	_step += dt * clampf(2.05 + speed * 2.94,3.1,14.1)
	_stride = lerpf(_stride,clampf(speed*.75,0.,1.) if moving else 0.,_blend)
	var swing := sin(_step) * _stride
	var run := smoothstep(2.2,7.,speed)
	var gait := swing * (.36 + .37 * run)
	var breath := sin(2.4*t)*.012
	var chest := -.027 + breath - .12 * run * _stride
	var look := .026 * sin(t*.83)
	var head_y := .17 * sin(t*.67)
	var hip := .939 - (.052 + .081*run) * swing * swing
	if mounted: hip = .094 + .022 * sin(_step*2.) * minf(speed,1.)
	elif action == "meditate": hip = .164 + breath*.42
	elif action == "sit": hip = .566
	elif action == "bow":
		chest = -.77 - .101*sin(3.*t)
		look = -.26
	elif action == "cast": chest = -.142
	elif action == "sword": chest = -.163
	elif action == "talk":
		look = -.057 + .057 * sin(t*5.)
		head_y *= .29
	elif action == "kite": look = .37
	elif action == "fish": look = -.19
	elif action == "work":
		chest = -.27 + .19*sin(t*1.92)
		look = -.23
	var offset := Vector3(.018 * swing,hip,0)
	body.set_bone_pose_position(J.WAIST,body.get_bone_pose_position(J.WAIST).lerp(offset,_blend))
	_turn(J.WAIST,0,.101*swing)
	_turn(J.CHEST,chest,-.193*swing,.024*swing)
	_turn(J.HEAD,look,head_y)
	_turn(J.HAIR,-.046-.074*absf(swing)-.046*sin(t*2.7),.052*sin(3.1*t),.063*sin(_step))
	_turn(J.SASH,-.063-.16*_stride-.052*sin(3.6*t),.042*cos(3.*t),.09*swing)
	for side in 2:
		var s := side*2-1
		var leg := J.L_LEG + 3*side
		var arm := J.L_ARM + 3*side
		var high := maxf(0.,cos(_step)*s)*_stride
		var thigh := .04 + gait*s + high*(.34+.28*run)
		var knee := -.078-high*(.72+.52*run)
		var spread := .018
		var shoulder := -.16 - .93 * gait * s
		var elbow := .31 + .055*sin(1.7*t+s) + run*.57*_stride
		var away := .185 + .03*sin(1.34*t+s)
		var wrist := .0
		var turn := .0
		if mounted:
			thigh = .92
			knee = -1.03
			spread = .68
			shoulder = .23
			elbow = 1.05
			away = .108
			turn = .132
		elif seated:
			var crossed := action == "meditate"
			thigh = 1.47 if crossed else 1.51
			knee = -1.96 if crossed else -1.47
			spread = 1.08 if crossed else .12
			shoulder = .42
			elbow = 1.16
			away = .21
			turn = .38
		elif action == "sword":
			thigh = s*.41+.19
			knee = -.32
			away = .96 + .098*sin(t*2.)
			shoulder = -.41
		elif action == "fish":
			shoulder = .73 if side == 1 else .57
			away = .05
			turn = .32
			elbow = .67 + .11*sin(1.7*t)
		elif action == "cast":
			shoulder = 1.52 if side == 1 else .65
			away = .29 if side == 1 else .15
			turn = .19 if side == 1 else .49
			elbow = .36 if side == 1 else 1.78
		elif action in ["bow","talk"]:
			shoulder = .56 if action == "bow" else .3
			elbow = 1.47 if action == "bow" else .77+.47*sin(t*3.+s)
			turn = .392
		elif action == "kite" and side == 1:
			shoulder = 1.05+.13*sin(t*2.72)
			elbow = 1.24
		elif action == "flute":
			shoulder = .79
			elbow = 1.86
			turn = .46 if side == 0 else -.17
			away = .45
		elif action == "serve":
			shoulder = .37
			elbow = 1.32
			turn = .19
		elif action == "work":
			shoulder = .83 + .19*sin(t*2.5+s)
			elbow = .47 + .23*sin(t*1.71)
			turn = .27
		_turn(leg,thigh,0.,s*spread)
		_turn(leg+1,knee,0.,-s*(spread*.61 if mounted else spread*.33))
		_turn(leg+2,-thigh-knee-.14*high)
		_turn(arm,shoulder,s*turn,away*s)
		_turn(arm+1,elbow)
		_turn(arm+2,wrist)
	_prop("rod" if action == "fish" else ("kite" if action == "kite" and _kind == "child" else ""))
