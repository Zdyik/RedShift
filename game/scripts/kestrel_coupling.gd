extends RefCounted
## The two mechanical locks share one hydraulic interlock. Either lock
## releasing immediately drops the lift authority and its blue witness lights.
var charge := 0.

func tick(delta: float, seated: bool, power: float) -> float:
	if not seated or power <= .01:
		charge = 0.
		return 0.
	charge = minf(1.,charge+delta*2.55)
	return smoothstep(0.,.22,charge)*power
