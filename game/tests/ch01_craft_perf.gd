extends "res://tests/ch01_light.gd"
## Repeat a continuous route within one process. Keep the first sample
## to expose stalls when materials and scene batches first become visible.
## -- test=relay ch=1 q=2 docked=1 measure=1 only=lift secs=5 tag=lift_check
func _fly(cam:Camera3D,r:Array,from:float,secs:float,keep:bool):
	await super._fly(cam,r,from,secs,keep)
	if not keep:return
	for pass_id in [2,3]:
		var repeat:Array=r.duplicate()
		repeat[0]=str(r[0])+"_"+str(pass_id)
		await super._fly(cam,repeat,from,1.65,false)
		await super._fly(cam,repeat,from,secs,true)
