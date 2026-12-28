extends RefCounted
## Local origin at the drive core. Bow points down -Z. All variants share
## the same 4.44 m parking envelope and retractable forward hatch.
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const BLACK:=Color("151d25")
const SILVER:=Color("939fa5")
const COOL:=Color("8bdcff")
const RED:=Color("ff4528")
const HONEY:=Color("ffc369")
const Coach=preload("res://scripts/traffic_coachwork.gd")
const Gear=preload("res://scripts/traffic_running_gear.gd")
const NAMES:=["LYNX  /  GT","WREN  /  TRANSIT","KEEL  /  CARGO","SWIFT  /  PATROL","ATLAS  /  SEDAN","RAIL  /  VAN",
	"SABLE  /  RS","MANTA  /  TOURING","ORYX  /  CROSS","COMET  /  SPRINT"]
const COLORS:=[Color("a53724"),Color("d89729"),Color("677372"),Color("31526c"),Color("aaa99d"),Color("284942"),
	Color("ae2227"),Color("316c6b"),Color("bf6c36"),Color("e2ae2e")]
const PAINTS:=[
	["e6e4d7","1e3449","a21c19","c13420"],
	["f89e18","f4c541","b77a18","efaf24"],
	["d4d7c6","365963","ce6526","728b8b"],
	["b8c5ce","243f56","e1e0d4","456481"],
	["dfd8cd","1e3a4e","611c2a","a3acb6"],
	["c3baad","38514b","92573b","52768b"],
	["becacb","382c4c","dd4022","9f1a2b"],
	["e6d9b8","224d49","7c3924","257873"],
	["c1ad8e","36454a","6a7355","d9782f"],
	["d9dde1","293557","41749c","efb323"]]
static func flies(kind:int)->bool:return kind in [0,1,2,3,6,7]
static func livery(kind:int,variant:int)->Color:return Color(PAINTS[kind][variant])
var models:={}
var bridge:=gangway()
var material:=Mats.sm("relay_prop")
var finishes:={}
var footprints:={}

# Static radial deflection at each axle in metres. The van carries more
# on its rear axle, the low-profile sprint tyres have stiffer sidewalls.
static func tyre_sag(kind:int)->Vector2:
	match kind:
		5:return Vector2(.023,.029)
		8:return Vector2(.025,.022)
		9:return Vector2(.014,.016)
		_:return Vector2(.020,.017)

# Project one cached mask per running-gear profile. The underbody, soft
# shoulder penumbra and narrow contact core share the existing decal.
func footprint(air:bool,kind:=4)->Texture2D:
	var key:=-1 if air else kind
	if footprints.has(key):return footprints[key]
	footprints[key]=ImageTexture.create_from_image(_mask(air,kind))
	return footprints[key]

static func _mask(air:bool,kind:int)->Image:
	var half:=48 if air else 96
	var rows:=128 if air else 256
	var pitch:=6.4/rows
	var sag:=tyre_sag(kind)
	var image:=Image.create(half*2,rows,false,Image.FORMAT_RGBA8)
	for j in rows:
		var z:=(j+.5-rows*.5)*pitch
		var drop:=sag.x if z<0. else sag.y
		var reach:=sqrt(drop*(.842-drop))
		z=absf(z if air else z-.01)
		for i in half:
			var x:=(i+.5)*pitch
			var d:=Vector2(maxf(x-.529,0.),maxf(z-1.361,0.)).length()
			var hub:=Vector2(x-(1.025 if air else .967),z-1.372)
			var body:=1.-smoothstep(.09,1.35 if air else 1.033,d)
			var pod:=1.-smoothstep(.044,.848,hub.length())
			var shade:=.48*body+.224*pod
			if not air:
				var edge:=(hub.abs()-Vector2(.065,reach*.51)).max(Vector2.ZERO).length()
				var core:=1.-smoothstep(.034,.096,edge)
				var skirt:=1.-smoothstep(.034,.26,edge)
				shade=lerpf(.54*body+.13*pod,.865,skirt)
				shade=lerpf(shade,.97,core)
			var tint:=Color(.008,.012,.021,shade)
			image.set_pixel(half+i,j,tint)
			image.set_pixel(half-1-i,j,tint)
	image.generate_mipmaps()
	return image

func finish(deck:int)->Array:
	if not finishes.has(deck):
		const Coat=preload("res://scripts/relay_finish.gd")
		finishes[deck]=[Coat.material("traffic_body",deck),Coat.material("traffic_glass",deck)]
	return finishes[deck]

func build(kind:int,variant:int,distant:=false)->Array:
	# Four liveries share one detailed mesh. Far commuters share a batch
	# per finish and have baked colours for the generic city shader.
	var key:=Vector3i(kind,variant if distant else 0,int(distant))
	if models.has(key):return models[key]
	return _upload(key,_geometry(kind,variant,distant))

func _upload(key:Vector3i,pieces:Array)->Array:
	models[key]=[pieces[0].mesh(),null if key.z else pieces[1].mesh()]
	return models[key]

static func _geometry(kind:int,variant:int,distant:bool)->Array:
	var f:=F.new()
	var glass:=F.new()
	var tone:=livery(kind,variant if distant else 3)
	var air:=flies(kind)
	var die:=Coach.new(kind,tone,air)
	die.shell(f,glass,distant)
	if distant:_commuter(f,die)
	else:
		_seats(f)
		Gear.new().mount(f,kind,tone,air)
	return [f,glass]

static func _seats(f:F):
	f.paint(BLACK)
	f.box(Vector3(0,-.111,.696),Vector3(1.29,.777,.142))
	f.box(Vector3(0,.045,-.948),Vector3(1.56,.138,.391))
	for s:float in [-1.,1.]:
		f.paint(BLACK,.35,.16)
		var seat:=Vector3(s*.336,-.104,.297)
		f.bevel(seat+Y*.203,Vector3(.439,.593,.124),Basis(X,.163),.049)
		f.bevel(seat+Vector3(0,-.155,-.217),Vector3(.472,.114,.476),Basis.IDENTITY,.043)
		f.bevel(seat+Vector3(0,.543,.066),Vector3(.298,.145,.129),Basis(X,.057),.047)
		f.paint(Color("3e434b"),.68,.085)
		for n in [-1.,1.]:
			f.bevel(seat+Vector3(.185*n,.167,-.059),Vector3(.092,.546,.121),Basis(X,.161),.038)
		for j in 6:
			f.bevel(seat+Vector3(0.,-.042+j*.077,-.104+j*.013),Vector3(.286,.074,.079),Basis(X,.163),.021)

static func _commuter(f:F,die:Coach):
	if die.kind in [2,5]:
		f.paint(die.tone,.29,.45)
		f.box(Vector3(0,.396,1.34),Vector3(1.69,.865,1.36))
	if die.kind in [1,3]:
		f.paint(COOL if die.kind==3 else HONEY,.17,.12,1.32)
		f.box(Vector3(0,die.top+.13,0),Vector3(.934,.091,.277))
	if die.kind in [6,9]:
		f.paint(BLACK)
		f.box(Vector3(0,.381,1.914),Vector3(1.963,.066,.217))
	if die.kind==8:
		f.paint(Color("857259"))
		f.box(Vector3(0,.89,.23),Vector3(1.153,.183,1.196))
	for x:float in [-1.,1.]:
		for dir:float in [-1.,1.]:
			f.paint(RED if dir>0 else Color("cff3ff"),.21,.2,1.94)
			f.box(Vector3(x*.454,-.111,dir*2.157),Vector3(.49,.057,.111))
			var pod:=Vector3(x*(1.025 if die.air else .967),-.48,dir*1.372+.01)
			f.paint(BLACK)
			if die.air:
				f.rod(pod-Y*.11,pod+Y*.39,.372,.391,10)
				f.paint(die.tone,.241,.41)
				f.rod(pod+Y*.283,pod+Y*.439,.404,.363,10)
				f.paint(COOL if die.kind!=2 else HONEY,.22,.35,1.72)
				f.rod(pod-Y*.17,pod-Y*.096,.265,-1.,8)
			else:
				f.rod(pod-X*.13,pod+X*.13,.421,-1.,12)
				f.paint(SILVER,.28,.79)
				f.rod(pod+X*x*.13,pod+X*x*.139,.251,-1.,8)

func gangway()->Mesh:
	var f:=F.new()
	f.paint(BLACK)
	f.box(Vector3.ZERO,Vector3(1.47,.12,1.))
	for j in 8:
		f.paint(SILVER,.35,.46)
		f.box(Vector3(0,.071,-.436+.125*j),Vector3(1.28,.036,.092))
	for x in [-.694,.694]:
		f.paint(COOL,.22,.19,1.11)
		f.box(Vector3(x,.092,0),Vector3(.057,.035,.996))
		f.paint(SILVER)
		f.box(Vector3(x,.191,.438),Vector3(.122,.33,.11))
	return f.mesh()

# No world, nodes or shared material cache on the worker. Keep the
# ordinary synchronous build path for direct spawns and early arrivals.
class Fleet:
	var meshes: Dictionary = {}
	var masks: Dictionary = {}

static func _bake(fleet:Fleet) -> void:
	for kind in NAMES.size():
		var air:=flies(kind)
		if not air or not fleet.masks.has(-1):
			fleet.masks[-1 if air else kind]=_mask(air,kind)
		for variant in range(-1,4):
			var key:=Vector3i(kind,maxi(0,variant),int(variant>=0))
			var pieces:=_geometry(kind,key.y,variant>=0)
			for f in pieces:f.prepare_lods()
			fleet.meshes[key]=pieces

var _fleet: Fleet
var _task:=-1
var _warmed:=false

func prepare() -> void:
	if _warmed or _fleet:return
	_fleet=Fleet.new()
	_task=WorkerThreadPool.add_task(_bake.bind(_fleet))

func advance() -> void:
	if not _fleet:return
	if _task>=0:
		if not WorkerThreadPool.is_task_completed(_task):return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task=-1
		for key in _fleet.masks:
			if not footprints.has(key):footprints[key]=ImageTexture.create_from_image(_fleet.masks[key])
	# Limit resource uploads even when the worker finishes everything at once.
	var end:=Time.get_ticks_usec()+1200
	for key in _fleet.meshes.keys():
		if not models.has(key):_upload(key,_fleet.meshes[key])
		_fleet.meshes.erase(key)
		if Time.get_ticks_usec()>=end:return
	_fleet=null
	_warmed=true

func stop() -> void:
	if _task>=0:WorkerThreadPool.wait_for_task_completion(_task)
	_task=-1
	_fleet=null
