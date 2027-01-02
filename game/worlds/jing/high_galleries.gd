extends RefCounted
## Upper galleries and the two projecting purlins of a high eave.
## Stay in the prototype's indexed surface. Wall origin is the centre of
## the shaft, so each face ends against the next one at a mitred corner.
const Y:=Vector3.UP

## A rain ledge, recessed course, then individual quoins. Stop either
## side of the existing flight of steps. No additional walkable slab.
static func foot(k,w:float,d:float,h:float)->void:
	var limestone:int=k.ASHLAR if k._photo else k.COPING
	var dressed:int=k.CARVED if k._photo else k.STONE
	if k._lod!=0:
		k._box(k.COPING,0.,h-.095,0.,w+.56,.19,d+.56)
		var steps:=maxi(2,ceili(h/.2))
		for step in range(1,steps):
			var y:=h*(steps-step)/steps
			k._box(k.COPING,0.,y*.5,d*.5+.12+step*.35,minf(w*.46,6.8),y,.36)
	k._box(dressed,0.,.065,0.,w+.63,.264,d+.63)
	k._box(limestone,0.,.219,0.,w+.495,.087,d+.495)
	k._box(dressed,0.,h-.241,0.,w+.458,.097,d+.458)
	if k._lod==2:return
	for side in 4:
		k._rot=k.ROT[side]
		var half:float=(w if side%2==0 else d)*.5
		var z:float=(d if side%2==0 else w)*.5
		var courses:=maxi(3,roundi(half*.65))
		for j in courses:
			var x:float=-half+2.*half*j/courses
			if side==0 and absf(x)<minf(w*.23,3.4):continue
			k._box(limestone,x,h*.5,z+.125,.513,h-.386,.273)
			k._box(dressed,x,h-.348,z+.136,.596,.083,.296)
			if k._lod==0:
				k._box(limestone,x,.302,z+.122,.623,.109,.351)
				k._box(dressed,x,h*.5,z+.265,.312,.257,.04)
	k._rot=Basis.IDENTITY

## Six diminishing gilt chatras. The inner returns on the bells matter
## when the player looks up from underneath them. Their lips register
## with the extra pierced bronze rings on the celestial pagodas.
static func finial(k)->void:
	var fine:bool=k._photo and k._lod==0
	var n:=16 if fine else (10 if k._lod==1 else 7)
	var bronze:int=k.IRON if k._photo else k.TIMBER
	k._ring(bronze,Y*35.33,4.11,.249,.083,n)
	k._ring(k.GILT,Y*35.41,.266,.431,.723,n)
	k._ring(bronze,Y*35.676,.183,.723,.46,n)
	for i in 6:
		var y:=35.92+.48*i
		var r:=.816-.09*i
		k._ring(bronze,Y*(y-.04),.058,r,r,n)
		k._ring(k.GILT,Y*(y+.018),.113,r,r*.77,n)
		k._ring(k.GILT,Y*(y+.131),.125,r*.77,.145,n)
		k._ring(bronze,Y*(y+.041),-.081,.133,r,n)
		if fine:
			k._ring(k.GILT,Y*(y+.255),.077,.219,.242,n)
			k._ring(k.GILT,Y*(y+.332),.039,.242,.145,n)
	k._ring(k.GILT,Y*38.76,.264,.124,.287,n)
	k._ring(k.GILT,Y*39.024,.213,.287,.254,n)
	k._ring(k.GILT,Y*39.237,.263,.254,.074,n)
	k._ring(k.GILT,Y*39.5,.5,.077,.007,n)

static func gallery(k,y:float,w:float,d:float,pagoda:bool)->void:
	var near:bool=k._lod==0 and k._photo
	var middle:bool=k._lod<2
	var floor_y:=y+(.74 if pagoda else 1.065)
	var width:=.994 if pagoda else .876
	var rail_y:=floor_y+(.87 if pagoda else .72)
	var lip:=width-.061
	for side in 4:
		k._rot=k.ROT[side]
		var half:float=(w if side%2==0 else d)*.5
		var back:float=(d if side%2==0 else w)*.5
		var span:=half+width
		var z:=back+width
		var a:=Vector3(-span,floor_y,z)
		var b:=Vector3(span,floor_y,z)
		var c:=Vector3(half,floor_y,back)
		var e:=Vector3(-half,floor_y,back)
		k._quad(a,b,c,e,k.TIMBER)
		k._quad(a-Y*.267,b-Y*.267,b,a,k.POST)
		k._quad(e-Y*.267,c-Y*.267,b-Y*.267,a-Y*.267,k.SOFFIT)
		var wide:float=2.*(half+lip)
		var stiles:=3 if pagoda else (6 if side%2==0 else 4)
		var pitch:=wide/stiles
		var axis:=back+lip
		# Project the handrail at every LOD. The middle tier keeps both
		# bands and structural posts while the smaller fillers drop out.
		k._box(k.POST,0.,rail_y,axis,wide+.062,.114,.143)
		if middle:
			k._box(k.TIMBER,0.,floor_y+.228,axis,wide,.112,.093)
			k._box(k.PAINT,0.,floor_y-.179,z+.012,span*2.,.116,.046)
		if near:
			k._box(k.TIMBER,0.,floor_y-.038,z+.029,span*2.+.058,.066,.089)
			k._box(k.TIMBER,0.,rail_y+.066,axis,wide+.101,.038,.167)
		for j in stiles:
			var x:=pitch*j-wide*.5
			var corner:=j==0
			var r:=.091 if corner else .074
			var h:=rail_y-floor_y+(.27 if corner else .167)
			k._box(k.POST,x,floor_y+.5*h,axis,2.*r,h,2.*r,middle)
			if not middle:continue
			k._box(k.TIMBER,x,floor_y-.223,axis-.38,.177,.238,1.06)
			if not near:
				k._box(k.TIMBER,x+.5*pitch,(floor_y+rail_y)*.5,axis,.088,rail_y-floor_y,.084,false)
				continue
			var top:=Vector3(x,floor_y+h,axis)
			k._ring(k.GILT if corner else k.TIMBER,top-.071*Y,.096,r*1.49,r*.81,8)
			k._ring(k.TIMBER,top+.025*Y,.079,r*.93,.004,8)
			k._box(k.PAINT,x,floor_y+.104,axis,.248,.17,.231)
			var bars:=maxi(3,roundi(pitch/.51))
			for m in range(1,bars):
				var u:=x+pitch*m/bars
				var bottom:=floor_y+.245
				k._box(k.TIMBER,u,(bottom+rail_y)*.5,axis,.054,rail_y-bottom,.064,false)
			var center:=x+.5*pitch
			k._box(k.POST,center,floor_y+.373,axis,pitch*.37,.063,.089)
			for s in [-1.,1.]:
				k._box(k.POST,center+s*pitch*.184,floor_y+.317,axis,.055,.164,.083,false)
	k._rot=Basis.IDENTITY

# The soffit is lowered .38 m on these roofs. Place the visible bearing
# steps below it, towards the purlin. A raking corner beam supports both
# adjacent runs. No brackets float in front of the lantern seats.
static func bracket_set(k,y:float,w:float,d:float,bays:int,projection:float)->void:
	if k._lod==2:return
	var near:bool=k._photo and k._lod==0
	var height:=y-.38
	for side in 4:
		k._rot=k.ROT[side]
		var half:float=(w if side%2==0 else d)*.5
		var back:float=(d if side%2==0 else w)*.5
		var n:=bays if side%2==0 or w==d else maxi(2,roundi(d/3.1))
		var z:=back+projection
		k._box(k.TIMBER,0.,height-.091,z+.122,2.*(half+projection)+.39,.22,.209)
		k._box(k.PAINT,0.,height-.265,z+.114,2.*(half+projection)+.24,.134,.143)
		var base:=Vector3(-half,height-.547,back)
		var tip:=Vector3(-half-projection-.27,height-.136,z+.27)
		k._rib(k.TIMBER,base,tip,.28,.231,true)
		var count:=2*n if near else n
		for j in count+1:
			var x:=half*(2.*j/count-1.)
			var central:=near and j%2!=0
			var reach:=.86 if central else 1.
			var post:=Vector3(x,height-.716*reach,back+.088)
			var end:=Vector3(x,height-.336,z+.185)
			k._rib(k.POST,post,end,.176,.194,true)
			if not near:continue
			k._box(k.PAINT,x,height-.474,z-.21,.759*reach,.163,.207)
			k._box(k.TIMBER,x,height-.331,z-.185,.914*reach,.104,.144)
			k._box(k.GILT,x,height-.197,z+.239,.145,.068,.042)
			for s in [-1.,1.]:
				k._box(k.POST,x+s*.289*reach,height-.372,z-.038,.112,.123,.522)
				k._box(k.PAINT,x+s*.289*reach,height-.293,z+.18,.165,.072,.178)
	k._rot=Basis.IDENTITY
