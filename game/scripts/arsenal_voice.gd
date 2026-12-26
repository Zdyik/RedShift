extends Node
## Everything the weapons say. The hands use one polyphonic player, so a burst never cuts off its own
## tail. Impacts and brass are placed in the world.
const D=preload("res://scripts/arsenal_data.gd")
const Sounds=preload("res://audio/arsenal.res")
const SURFACE:={"metal":"on_metal","stone":"on_stone","glass":"ward","green":"on_soft","sand":"on_soft","snow":"on_soft","body":"body","shield":"ward"}
var c
var close:=AudioStreamPlayer.new()
var placed:Array[AudioStreamPlayer3D]=[]
var turn:=0
var bank:={}
var last:={}
var loops:={}
var rng:=RandomNumberGenerator.new()

func setup(system):
	c=system
	name="WeaponVoice"
	var poly:=AudioStreamPolyphonic.new()
	poly.polyphony=40
	close.stream=poly
	close.bus=&"Effects"
	add_child(close)
	for i in 12:
		var s:=AudioStreamPlayer3D.new()
		s.bus=&"Effects"
		s.unit_size=4.5
		s.max_distance=70.
		s.attenuation_filter_db=-9.
		add_child(s)
		placed.append(s)
	for key in ["beam_loop","spin_loop","charge_loop"]:
		var s:=AudioStreamPlayer.new()
		s.bus=&"Effects"
		s.volume_db=-70.
		add_child(s)
		loops[key]={"node":s,"goal":0.,"now":0.,"pitch":1.}

func _sound(key:String)->AudioStream:
	if not bank.has(key):
		# A loose file of the same name in audio/arsenal replaces the one in the bank.
		var path:="res://audio/arsenal/%s.ogg"%key
		bank[key]=AudioStreamOggVorbis.load_from_file(path) if FileAccess.file_exists(path) else Sounds.get_meta("sounds").get(key)
	return bank[key]

func _pick(key:String,count:int)->String:
	var i:=(int(last.get(key,0))+rng.randi_range(1,count-1))%count
	last[key]=i
	return "%s_%d"%[key,i]

func say(key:String,db:=0.,pitch:=1.):
	var s:=_sound(key)
	if not s or not is_inside_tree():return
	if not close.playing:close.play()
	var play:=close.get_stream_playback() as AudioStreamPlaybackPolyphonic
	if play:play.play_stream(s,0.,db,pitch)

## One of several takes, never the same twice in a row.
func any(key:String,count:=3,db:=0.,pitch:=1.,vary:=.03):say(_pick(key,count),db,pitch*rng.randf_range(1.-vary,1.+vary))

func at(key:String,pos:Vector3,db:=0.,pitch:=1.):
	var s:=_sound(key)
	if not s or not is_inside_tree():return
	var q:=placed[turn]
	turn=(turn+1)%placed.size()
	q.stop()
	q.stream=s
	q.volume_db=db
	q.pitch_scale=pitch
	q.global_position=pos
	q.play()

func at_any(key:String,count:int,pos:Vector3,db:=0.,pitch:=1.):at(_pick(key,count),pos,db,pitch*rng.randf_range(.94,1.06))

func shot(id:int,i:int,db:=-3.):
	# The Rook climbs through three notes and the Iris plays a chord, so those takes go in order.
	var key:String=D.SPEC[id].shot
	if key in ["smg","burst"]:say("%s_%d"%[key,i%3],db,rng.randf_range(.985,1.015))
	else:any(key,3,db,1.,.025)

func surface(what:String,pos:Vector3,db:=-7.):
	var key:String=SURFACE.get(what,"on_stone")
	at_any(key,3 if key in ["on_soft","body","ward"] else 4,pos,db)

func casing(id:int,pos:Vector3,volume:=1.):
	at_any("case",4,pos,-19.+linear_to_db(volume),.62 if D.SPEC[id].case and D.SPEC[id].case[0]>.009 else (1.12 if D.SPEC[id].weight<.9 else 1.))

func hum(key:String,level:float,pitch:=1.):
	loops[key].goal=level
	loops[key].pitch=pitch

func quiet():
	for k in loops:loops[k].goal=0.

func _process(dt:float):
	for key in loops:
		var q:Dictionary=loops[key]
		q.now=move_toward(q.now,q.goal,dt*(14. if q.goal>q.now else 6.))
		var s:AudioStreamPlayer=q.node
		if q.now>.004 and not s.playing:
			var sound:=_sound(key) as AudioStreamOggVorbis
			if not sound:continue
			sound.loop=true
			s.stream=sound
			s.play()
		if s.playing:
			s.volume_db=linear_to_db(maxf(.0008,q.now))-7.
			s.pitch_scale=maxf(.1,q.pitch)
			if q.now<=.004:s.stop()
