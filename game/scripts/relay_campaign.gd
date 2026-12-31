extends RefCounted
## Ad faces for the side shops and the rain market. The frame and mounting
## brackets belong to the caller. +Z faces the street, sizes are in metres.
const DetailGrid=preload("res://scripts/relay_detail_grid.gd")
const KEY:=&"_pending_campaigns"

static func billboard(host:Node3D,pose:Transform3D,width:float,height:float,style_id:int,window:=false):
	# Small prints must retire before their frames, regardless of which
	# batches of rooftop advertising are still visible across the street.
	var key:=&"_pending_shop_prints" if window else KEY
	if not host.has_meta(key):
		host.set_meta(key,[[],[]])
		_flush.call_deferred(host,key,window)
	var batch:Array=host.get_meta(key)
	var style:=posmod(style_id,12)
	batch[0].append(pose.scaled_local(Vector3(width,height,1.)))
	batch[1].append(Color(style%3,style/3,.94+.06*sin(pose.origin.z),1.))

static func _flush(host:Node3D,key:StringName,window:bool):
	if not is_instance_valid(host):return
	var batch:Array=host.get_meta(key)
	host.remove_meta(key)
	var mat:=Mats.sm("relay_campaign",{"campaign":preload("res://assets/ui/prints/campaign.png")})
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE
	if window:
		DetailGrid.many(host,"Campaigns",quad,mat,batch[0],batch[1],121.,false,.02,113.)
	else:
		DetailGrid.Forge.many(host,"Campaigns",quad,mat,batch[0],batch[1],0.,false,.02,110.)
