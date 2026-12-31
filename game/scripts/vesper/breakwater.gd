extends RefCounted
## Cross section, road to sea: flush inspection doors, pile cap, laminated
## flood screens. Maintain the original six metre invisible safety limit.
const Y:=Vector3.UP
const COPING:=Color("888074")
const STEEL:=Color("42535b")
const SEAL:=Color("20292c")
const BRASS:=Color("b6783e")
const AMBER:=Color("ffa151")
static var _mix:ShaderMaterial
static var _laminate:ShaderMaterial

static func build(b,at:Vector3,yaw:float,c:Vector2i) -> void:
	if not _mix:
		_mix=ShaderMaterial.new()
		_mix.shader=preload("res://shaders/vesper/breakwater.gdshader")
		_mix.set_shader_parameter("casting",preload("res://assets/surfaces/concrete_diff_1k.jpg"))
		_mix.set_shader_parameter("grit",preload("res://assets/surfaces/concrete_nor_gl_1k.jpg"))
		_mix.set_shader_parameter("oxidation",preload("res://assets/surfaces/rusty_metal_sheet_diff_1k.jpg"))
		_laminate=ShaderMaterial.new()
		_laminate.shader=preload("res://shaders/vesper/salt_glass.gdshader")
	var axis:=Basis(Y,yaw)
	var x:=axis.x
	var street:=-axis.z
	# The bottom 15 m is continuous, including below the waterline.
	b.box(at-Y*6.55,Vector3(192.,14.9,1.),COPING,_mix,yaw)
	var section:=posmod(c.x*5+c.y*7,3)
	for i in 24:
		var p:=at+x*(8.*i-92.)
		var joint:=p-x*4.
		var bay:=i%12
		# Alternating short and long sight lines give the maintenance
		# alcoves shelter and leave the outer railway visible from the road.
		var screen:=bay in [1,2,6,7,8,10] or (bay==4 and section==1)
		var service:=bay in [3,9]
		b.box(joint+Y*1.99,Vector3(.326,4.014,1.17),STEEL,null,yaw)
		b.box(joint+street*.569+Y*.367,Vector3(.461,.746,.17),SEAL,null,yaw)
		b.box(joint+street*.603+Y*.771,Vector3(.463,.068,.116),BRASS,null,yaw)
		if screen:
			# The glass sits behind the road-side apron, leaving a deep
			# sill to collect salt and a recess for the frame at each end.
			b.box(p+Y*.966,Vector3(7.72,.146,1.113),STEEL,null,yaw)
			b.box(p+Y*2.398,Vector3(7.73,2.768,.049),Color.WHITE,_laminate,yaw)
			b.box(p+Y*3.879,Vector3(7.77,.258,.49),STEEL,null,yaw)
			for s:float in [-1.,1.]:
				b.box(p+x*s*1.306+Y*2.393,Vector3(.069,2.746,.147),SEAL,null,yaw)
				var seat:=joint+street*s*.421+Y*1.021
				b.beam(seat,seat-street*s*.321+Y*.803,.112,.128,STEEL)
			b.box(p+Y*1.065+street*.337,Vector3(7.67,.072,.074),BRASS,null,yaw)
			for a:float in [-3.6,-1.29,1.29,3.6]:
				b.box(p+Y*1.021+street*.336+x*a,Vector3(.103,.103,.098),SEAL,null,yaw)
		else:
			var tone:=COPING.lerp(Color("70807d"),float((i+section)%3)*.269)
			b.box(p+Y*2.416,Vector3(7.736,3.032,.994),tone,_mix,yaw)
			b.box(p+Y*3.959,Vector3(7.783,.126,1.147),STEEL,null,yaw)
			if service:
				_hatch(b,p+street*.501,x,street,yaw)
			else:
				# Flashing, a recessed weep and the narrow lintel above it.
				var slot:=p+street*.504+Y*.243+x*(1.82 if i%2 else -2.36)
				b.box(slot,Vector3(1.164,.214,.039),SEAL,null,yaw)
				b.box(slot+Y*.115,Vector3(1.22,.063,.131),STEEL,null,yaw)
				for k in 3:
					b.box(slot+Y*(k-1)*.056+street*.022,Vector3(1.14,.016,.06),STEEL,null,yaw)
		# Slip joints interrupt the old continuous light strip. The glass
		# fascia has a shallower seat than the cast section.
		var fascia:=p+Y*(3.806 if screen else 3.657)+street*(.251 if screen else .506)
		b.box(fascia,Vector3(7.74,.156,.066),SEAL,null,yaw)
		b.box(fascia+street*.036,Vector3(7.627,.081,.02),AMBER,b.glow,yaw)

static func _hatch(b,p:Vector3,x:Vector3,street:Vector3,yaw:float) -> void:
	# A pressure door into the service duct, visibly locked on the road
	# side. All of its hardware remains inside the pier's projection.
	var seal:=p+Y*1.469
	b.box(seal,Vector3(2.441,2.632,.052),SEAL,null,yaw)
	b.box(seal+Y*1.37,Vector3(2.78,.121,.262),STEEL,null,yaw)
	b.box(seal+Y*1.313+street*.091,Vector3(1.43,.042,.048),Color("ffdb99"),b.glow,yaw)
	for s:float in [-1.,1.]:
		var leaf:=seal+x*.564*s
		b.box(leaf+street*.039,Vector3(1.113,2.492,.067),Color("566663"),null,yaw)
		b.box(leaf+street*.089+Y*.727,Vector3(.979,.139,.031),BRASS,null,yaw)
		b.box(leaf+street*.086-x*s*.406-Y*.247,Vector3(.118,.424,.077),SEAL,null,yaw)
		for h:float in [-.942,.817]:
			b.box(leaf+x*.578*s+street*.091+Y*h,Vector3(.139,.221,.117),BRASS,null,yaw)
		b.box(leaf+street*.081-Y*.931,Vector3(.961,.298,.039),STEEL,null,yaw)
