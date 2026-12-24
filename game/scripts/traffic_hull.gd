extends RefCounted
## Only the closing component of a contact costs integrity. Persistent
## pressure against a bulkhead cannot trigger the same impact every frame.
var integrity:=100.
var flash:=0.
var cooldown:=0.
var service:=0.
var last_loss:=0

func tick(dt:float):
	cooldown=maxf(0.,cooldown-dt)
	flash=maxf(0.,flash-dt*1.85)

func strike(closing:float)->int:
	if cooldown>0.:
		cooldown=maxf(cooldown,.19)
		return 0
	if closing<=4.6 or integrity<=0.:return 0
	last_loss=mini(ceili(integrity),ceili(pow((closing-4.)*.49,1.45)))
	integrity=maxf(0.,integrity-last_loss)
	cooldown=.66
	flash=1.
	service=0.
	return last_loss

func thrust()->float:
	return .21+.79*smoothstep(0.,74.,integrity)

func repair(dt:float,held:bool)->bool:
	if not held or integrity>=100. or flash>0.:
		service=0.
		return false
	service=minf(1.,service+dt/2.6)
	if service<1.:return false
	integrity=100.
	service=0.
	last_loss=0
	return true
