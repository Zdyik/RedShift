extends Node
## All weather voices go through the ordinary Environment bus, including
## its pause / dialogue ducking. Independent, prime-length beds don't loop
## together. Loud close rain is attenuated more by a roof than low thunder.
const Forecast=preload("planet_forecast.gd")
const Cycle=preload("air_cycle.gd")
var drops:AudioStreamPlayer
var sheets:AudioStreamPlayer
var gust:AudioStreamPlayer
var thunder:AudioStreamPlayer
var paving:AudioStreamPlayer
var film:AudioStreamPlayer
var canopy:AudioStreamPlayer
var _world:Node
var _last_strike:=-1.
var _boom:=0.
var _cover:=0.

func _voice(sound:AudioStreamWAV=null)->AudioStreamPlayer:
	var player:=AudioStreamPlayer.new()
	add_child(player)
	player.bus=Sfx.AMBIENCE
	player.volume_db=-70.
	player.stream=sound
	return player

func _ready()->void:
	drops=_voice(preload("res://audio/weather_drops.wav"))
	sheets=_voice(preload("res://audio/weather_sheets.wav"))
	gust=_voice(preload("res://audio/weather_gust.wav"))
	thunder=_voice()
	paving=_voice(preload("res://audio/weather_paving.wav"))
	film=_voice(preload("res://audio/weather_film.wav"))
	canopy=_voice(preload("res://audio/weather_canopy.wav"))
	# AirCycle is installed on the planet's sky node. Standalone mixer
	# tests and forecasts without a player use the hard ground defaults.
	if get_parent() is Cycle:_world=get_parent().get_parent().get_parent()

func _mix(player:AudioStreamPlayer,gain:float,pitch:float,weight:float)->void:
	var volume:=lerpf(player.volume_linear,gain,weight)
	player.volume_linear=maxf(.0001,volume)
	player.pitch_scale=pitch
	if volume>.001:
		if not player.playing:player.play()
	elif player.playing:player.stop()

func _impacts(system:Forecast,fade:float)->void:
	var rain:=system.front.x
	if rain<=.001 and not (paving.playing or film.playing or canopy.playing):return
	# Like the wet shader, vary the part played by surface water separately
	# from rainfall. After a pause in the rain the first drops can hit puddles.
	var force:=smoothstep(.09,.89,rain)*(.62+.38*rain)
	var pool:=smoothstep(.015,.84,.76*system.runoff.x+.24*system.runoff.w)
	var hard:=1.
	var metal:=0.
	var cover:=_cover
	var nearby:=1.
	var pitch:=.95
	var vesper:=system.region==Forecast.Climate.VESPER
	if _world:
		if vesper:
			# Match the 192 m streets and wet channel in surface_water.gd.
			# Inside shops there is no direct route to an exposed awning.
			if _world.hud.aerial or _world.visits.inside:nearby=0.
			cover=clampf(cover/.66,.0,1.)
			if is_instance_valid(_world.player):
				var foot:Vector3=_world.player.global_position
				var lane:=minf(absf(wrapf(foot.x,-96.,96.)),absf(wrapf(foot.z,-96.,96.)))
				var drain:=1.-smoothstep(.14,1.25,absf(lane-7.79))
				pool*=lerpf(.47 if lane>8. else .68,1.,drain)
				metal=.24*drain
				pitch=.89
		else:
			if _world.overhead:nearby=0.
			if is_instance_valid(_world.walker):
				match _world.walker.surface:
					"green":
						hard=.19
						pool*=.38
					"metal":
						hard=.45
						metal=.8
	# The shed in Brumere has a longer, lower resonance than the shop
	# roofs. Under Jinglan's deep timber eaves only soft impacts survive.
	var roof_mix:=.22
	var roof_pitch:=.83
	if system.region==Forecast.Climate.BRUMERE:
		roof_mix=.95
		roof_pitch=.76
	elif vesper:
		roof_mix=.77
		roof_pitch=1.13
	var open:=nearby*(1.-cover)
	_mix(paving,.32*force*hard*open*(1.-.46*pool),pitch+.08*rain,fade)
	_mix(film,.34*force*pool*open,.88+.13*system.wind.w,fade)
	_mix(canopy,.25*force*(metal*open+roof_mix*cover*nearby),roof_pitch+.04*rain,fade)

func update(dt:float,t:float,system:Forecast,roof:float)->void:
	var fade:=1.-exp(-dt*3.4)
	_cover=lerpf(_cover,roof,fade)
	var rain:=system.front.x
	var speed:=system.wind.w
	_mix(drops,.29*smoothstep(.0,.36,rain)*(1.-.54*rain)*(1.-.93*_cover),.89+.21*rain,fade)
	_mix(sheets,.29*smoothstep(.17,.98,rain)*(1.-.74*_cover),.82+.19*speed,fade)
	_mix(gust,.22*smoothstep(.16,.92,speed)*(1.-.86*_cover),.72+.42*speed,fade)
	_impacts(system,fade)
	if system.strike_at>=0. and system.strike_at!=_last_strike:
		var distance:=system.strike_distance
		var arrival:=system.strike_at+distance/343.
		if t>=arrival:
			_last_strike=system.strike_at
			# Seeking into the tail must not re-trigger an old event.
			if t-dt<=arrival:
				thunder.stream=preload("res://audio/weather_close.wav") if distance<1450. else preload("res://audio/weather_distant.wav")
				thunder.pitch_scale=1.07-.16*distance/2700.+.045*cos(t)
				_boom=.77/(1.+.00047*distance)
				thunder.volume_linear=_boom*(1.-.42*_cover)
				thunder.play()
	if thunder.playing:thunder.volume_linear=_boom*(1.-.42*_cover)
