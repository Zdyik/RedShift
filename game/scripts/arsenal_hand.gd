extends RefCounted
## One gloved arm of the first-person view. Finger curls are blended between
## named grips, so a hand can open, travel and close on something else.
const FINGERS:=["thumb","index","middle","ring","pinky"]
# Per finger: the three joints in degrees, then how far the finger swings sideways.
const GRIPS:={
	"relax":[[6,14,10,4],[16,22,14,0],[20,26,16,0],[24,30,18,0],[28,32,18,0]],
	"open":[[-6,4,4,-14],[2,10,6,-4],[2,10,6,0],[4,12,6,3],[6,14,8,7]],
	"trigger":[[20,16,10,26],[16,40,22,-2],[58,66,34,0],[62,64,34,0],[64,60,34,0]],
	"post":[[26,18,12,22],[54,62,32,0],[58,64,34,0],[60,62,34,0],[62,58,34,0]],
	"cradle":[[4,14,10,10],[36,42,22,-2],[40,44,24,0],[42,44,24,0],[44,42,22,2]],
	"cup":[[14,14,10,30],[50,54,30,0],[54,56,32,0],[56,56,32,0],[58,54,30,0]],
	"pinch":[[16,20,16,14],[34,36,20,0],[38,38,22,0],[42,40,24,0],[46,42,24,0]],
	"fist":[[34,30,24,24],[66,74,42,0],[68,76,42,0],[70,74,42,0],[72,70,40,0]],
	"handle":[[40,28,22,30],[62,68,36,0],[64,70,38,0],[66,70,38,0],[68,66,36,0]]}
var root:Skeleton3D
var side:=1.
var axes:={}
var now:=[]
var goal:=[]
var rate:=16.
var pull:=0.

func _init(left:bool,material:Material):
	root=load("res://assets/arsenal/hand_%s.scn"%("l" if left else "r")).instantiate()
	side=root.get_meta("side")
	axes=root.get_meta("axes")
	var glove:MeshInstance3D=root.get_node("Glove")
	glove.material_override=material
	glove.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glove.extra_cull_margin=2.
	now=GRIPS.relax.duplicate(true)
	goal=GRIPS.relax

func close_on(grip:String,speed:=16.):
	goal=GRIPS[grip]
	rate=speed

func snap(grip:String):
	goal=GRIPS[grip]
	now=goal.duplicate(true)

func step(dt:float):
	var k:=1.-exp(-dt*rate)
	for f in 5:
		for j in 4:now[f][j]=lerpf(now[f][j],goal[f][j],k)
		var first:=2+f*3
		var axis:Vector3=axes[FINGERS[f]]
		var swing:=Basis(Vector3.UP,deg_to_rad(-float(now[f][3])*side))
		for j in 3:
			var bend:float=now[f][j]
			if f==1:bend+=pull*[2.,15.,9.][j]
			var turn:=Basis(axis,deg_to_rad(bend))
			root.set_bone_pose_rotation(first+j,(swing*turn if j==0 else turn).get_rotation_quaternion())

## Point the forearm at an elbow given in the same space as the hand's parent.
func reach(elbow:Vector3):
	var to:Vector3=(root.transform.affine_inverse()*elbow).normalized()
	# The wrist only gives so far before the forearm has to follow the hand.
	var bend:=Vector3.LEFT.angle_to(to)
	if bend>1.15:to=Vector3.LEFT.slerp(to,1.15/bend)
	root.set_bone_pose_rotation(1,Quaternion(Vector3.LEFT,to))
