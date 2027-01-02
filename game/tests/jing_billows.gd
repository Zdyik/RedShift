extends SceneTree
const Banks=preload("res://worlds/jing/cloud_banks.gd")
const Realm=preload("res://worlds/jing/realm.gd")
const Light=preload("res://worlds/jing/daylight.gd")
var faults:=0

class Host extends Node3D:
	var photo:=true
	var offset:=Vector2.ZERO

func check(ok:bool,label:String)->void:
	if ok:return
	faults+=1
	push_error(label)

func _initialize()->void:
	var texture:=Banks.billows()
	var n:=Banks.SLICES.get_width()
	check(texture!=null and texture==Banks.billows(),"shared texture")
	check(texture.get_height()==n and texture.get_width()==n and texture.get_depth()==n,"volume dimensions")
	check(Banks.SLICES.get_height()==n*n and Banks.SLICES.get_format()==Image.FORMAT_RG8,"atlas dimensions")
	var pixels:=Banks.SLICES.get_data()
	for c in 2:
		var mean:=0.
		var square:=0.
		for i in n*n*n:
			var val:=pixels[2*i+c]/255.
			mean+=val
			square+=val*val
		mean/=n*n*n
		var sigma:=sqrt(square/(n*n*n)-mean*mean)
		print("Field ",c," mean ",snappedf(mean,.001)," sigma ",snappedf(sigma,.001))
		check(absf(mean-.50)<.015 and sigma>.14 and sigma<.21,"dynamic range")
		for stride in [1,n,n*n]:
			var inside:=0.
			var edge:=0.
			for i in range(n*n*n):
				if (i/stride)%n==n-1:
					edge+=absi(pixels[2*i+c]-pixels[2*(i-(n-1)*stride)+c])
				else:
					inside+=absi(pixels[2*i+c]-pixels[2*(i+stride)+c])
			var ratio:=edge*(n-1)/inside
			print("Periodic edge / interior stride ",stride," ",snappedf(ratio,.001))
			check(ratio>.61 and ratio<1.48,"periodicity")
	_check_cloud_scene(texture)
	print("Jinglan billows ",faults," failures")
	quit(int(faults!=0))

func _check_cloud_scene(field:Texture3D)->void:
	var host:=Host.new()
	var realm:=Realm.new()
	host.add_child(realm)
	realm.world=host
	var art:=realm.art
	var court:=Node3D.new()
	host.add_child(court)
	art.mists(court)
	art.high_valleys(realm)
	check(court.get_child_count()==1,"continuous cloud at palace")
	var palace:=court.get_child(0) as MeshInstance3D
	var valley:=realm.get_child(0) as MeshInstance3D
	var domain:=palace.transform*palace.get_aabb()
	for ledge:Vector4 in Realm.Heights.REAR:
		check(domain.has_point(Vector3(ledge.x,ledge.y-23.,ledge.z)),"cloud below rear hall")
	check(domain.has_point(Vector3(0,-89,0)),"cloud below bridge")
	check(palace.mesh.material==art.cloud and valley.mesh.material==art.cloud,"shared air")
	check(art.cloud.get_shader_parameter("billows")==field,"shared turbulent field")
	for i in 4:
		art.set_period(i)
		var direction:Vector3=art.cloud.get_shader_parameter("sun_dir")
		check(direction.is_equal_approx(Light.sun_vector(i)),"light axis for hour %d"%i)
	for p:Vector2 in [Vector2(30720,1024),Vector2(-30720,2048),Vector2.ZERO]:
		host.offset=p
		realm.rebase()
		check(art.cloud.get_shader_parameter("datum")==p,"valley atlas origin")
		check(domain==palace.transform*palace.get_aabb(),"court origin")
	host.free()
